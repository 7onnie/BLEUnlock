import Foundation

// Pure decision logic for the one-time keychain item rewrite after switching
// to a team-signed (Developer ID) build.
//
// Background: a legacy login-keychain item's ACL and partition list are bound
// to the code identity that CREATED it. Items written by earlier self-signed
// or ad-hoc builds therefore keep prompting a Developer ID build. Deleting the
// item and adding it again from the team-signed build re-binds the ACL to the
// team's designated requirement (partition teamid:<TEAM>), which stays stable
// across future releases. The rewrite happens once per team; the team it was
// done for is remembered in the preferences.

/// Trims whitespace and maps empty strings to nil.
func normalizedTeamID(_ teamID: String?) -> String? {
    guard let trimmed = teamID?.trimmingCharacters(in: .whitespacesAndNewlines),
          !trimmed.isEmpty else {
        return nil
    }
    return trimmed
}

/// True if the running build is signed with a team ID and the keychain item
/// has not yet been rewritten by a build of that team. Builds without a team
/// ID (ad-hoc, self-signed, unsigned dev builds) never rewrite.
func shouldRewriteKeychainItem(currentTeamID: String?, migratedTeamID: String?) -> Bool {
    guard let current = normalizedTeamID(currentTeamID) else {
        return false
    }
    return current != normalizedTeamID(migratedTeamID)
}

/// Result of one delete+add rewrite attempt.
enum KeychainRewriteOutcome {
    /// Item deleted and re-added by this build: ACL now bound to the team.
    case rewritten
    /// Delete was refused (user denied the "make changes" prompt, foreign
    /// owner ACL, ...). The old item and the password in it are untouched.
    case keptExistingItem
    /// Delete succeeded but the add failed: the password item is gone.
    case itemLost
}

/// errSecItemNotFound: nothing to delete, which is fine before an add.
private let keychainItemNotFoundStatus: Int32 = -25300

/// An add may only follow a delete that removed the item or found none;
/// after a refused delete the add would just fail with errSecDuplicateItem.
func shouldAddAfterDelete(deleteStatus: Int32) -> Bool {
    return deleteStatus == 0 || deleteStatus == keychainItemNotFoundStatus
}

/// Classifies a rewrite attempt. addStatus is nil if no add was attempted.
func keychainRewriteOutcome(deleteStatus: Int32, addStatus: Int32?) -> KeychainRewriteOutcome {
    guard shouldAddAfterDelete(deleteStatus: deleteStatus) else {
        return .keptExistingItem
    }
    return addStatus == 0 ? .rewritten : .itemLost
}

/// The migration marker is only set after a real rewrite; otherwise the
/// rewrite is attempted again on a later (interactive) launch.
func shouldMarkKeychainItemMigrated(_ outcome: KeychainRewriteOutcome) -> Bool {
    return outcome == .rewritten
}

/// Only a lost item is worth an error dialog; a kept item still works.
func shouldReportKeychainRewriteFailure(_ outcome: KeychainRewriteOutcome) -> Bool {
    return outcome == .itemLost
}

/// The rewrite can show a keychain "make changes" prompt and, on failure, an
/// error dialog. Only attempt it from an interactive context (launch, screen
/// unlocked; never the locked-screen unlock path) and at most once per launch.
func shouldAttemptKeychainRewrite(needsRewrite: Bool, interactive: Bool, attemptedThisLaunch: Bool) -> Bool {
    return needsRewrite && interactive && !attemptedThisLaunch
}
