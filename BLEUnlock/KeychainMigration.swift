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

/// The migration marker may only be set once the re-add succeeded
/// (errSecSuccess == 0); otherwise the rewrite is attempted again next time.
func shouldMarkKeychainItemMigrated(addStatus: Int32) -> Bool {
    return addStatus == 0
}
