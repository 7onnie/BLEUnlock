import Foundation

var failures = 0
func check(_ cond: Bool, _ msg: String) {
    if cond { print("ok   - \(msg)") } else { print("FAIL - \(msg)"); failures += 1 }
}

// No team ID (ad-hoc, self-signed, unsigned dev build) -> never rewrite
check(shouldRewriteKeychainItem(currentTeamID: nil, migratedTeamID: nil) == false,
      "no team ID, no marker -> no rewrite")
check(shouldRewriteKeychainItem(currentTeamID: nil, migratedTeamID: "PSDRTAXA65") == false,
      "no team ID, marker set -> no rewrite")
check(shouldRewriteKeychainItem(currentTeamID: "", migratedTeamID: nil) == false,
      "empty team ID treated as none -> no rewrite")

// Team-signed build, item not yet migrated -> rewrite
check(shouldRewriteKeychainItem(currentTeamID: "PSDRTAXA65", migratedTeamID: nil) == true,
      "team ID, no marker -> rewrite")
check(shouldRewriteKeychainItem(currentTeamID: "PSDRTAXA65", migratedTeamID: "") == true,
      "team ID, empty marker -> rewrite")

// Already migrated for this team -> no rewrite
check(shouldRewriteKeychainItem(currentTeamID: "PSDRTAXA65", migratedTeamID: "PSDRTAXA65") == false,
      "team ID equals marker -> no rewrite")

// Team changed (e.g. different signing team) -> rewrite again
check(shouldRewriteKeychainItem(currentTeamID: "ABCDE12345", migratedTeamID: "PSDRTAXA65") == true,
      "team ID differs from marker -> rewrite")

// shouldAddAfterDelete: only a successful or "nothing to delete" delete may
// be followed by an add (otherwise the add just hits errSecDuplicateItem)
check(shouldAddAfterDelete(deleteStatus: 0) == true, "delete errSecSuccess -> add")
check(shouldAddAfterDelete(deleteStatus: -25300) == true, "delete errSecItemNotFound -> add (first store)")
check(shouldAddAfterDelete(deleteStatus: -25293) == false, "delete errSecAuthFailed -> no add")
check(shouldAddAfterDelete(deleteStatus: -128) == false, "delete errSecUserCanceled -> no add")
check(shouldAddAfterDelete(deleteStatus: -25244) == false, "delete errSecInvalidOwnerEdit -> no add")

// keychainRewriteOutcome: what to do after delete (+ add)
check(keychainRewriteOutcome(deleteStatus: 0, addStatus: 0) == .rewritten,
      "delete ok, add ok -> rewritten")
check(keychainRewriteOutcome(deleteStatus: -25300, addStatus: 0) == .rewritten,
      "delete not found, add ok -> rewritten")
check(keychainRewriteOutcome(deleteStatus: -128, addStatus: nil) == .keptExistingItem,
      "delete canceled, add skipped -> existing item kept")
check(keychainRewriteOutcome(deleteStatus: -25293, addStatus: nil) == .keptExistingItem,
      "delete auth failed, add skipped -> existing item kept")
check(keychainRewriteOutcome(deleteStatus: 0, addStatus: -25299) == .itemLost,
      "delete ok, add failed -> item lost")
check(keychainRewriteOutcome(deleteStatus: 0, addStatus: nil) == .itemLost,
      "delete ok, add missing -> item lost")

// Marker only after a real rewrite; a kept item is retried on a later launch
check(shouldMarkKeychainItemMigrated(.rewritten) == true, "rewritten -> mark")
check(shouldMarkKeychainItemMigrated(.keptExistingItem) == false, "kept existing -> do not mark")
check(shouldMarkKeychainItemMigrated(.itemLost) == false, "item lost -> do not mark")

// Error modal only when the password item is actually gone
check(shouldReportKeychainRewriteFailure(.itemLost) == true, "item lost -> report")
check(shouldReportKeychainRewriteFailure(.keptExistingItem) == false, "kept existing -> silent")
check(shouldReportKeychainRewriteFailure(.rewritten) == false, "rewritten -> silent")

// shouldAttemptKeychainRewrite: never from the unlock path / locked screen,
// at most once per launch
check(shouldAttemptKeychainRewrite(needsRewrite: true, interactive: true, attemptedThisLaunch: false) == true,
      "needed, interactive, first attempt -> attempt")
check(shouldAttemptKeychainRewrite(needsRewrite: false, interactive: true, attemptedThisLaunch: false) == false,
      "not needed -> no attempt")
check(shouldAttemptKeychainRewrite(needsRewrite: true, interactive: false, attemptedThisLaunch: false) == false,
      "not interactive (unlock path / locked screen) -> no attempt")
check(shouldAttemptKeychainRewrite(needsRewrite: true, interactive: true, attemptedThisLaunch: true) == false,
      "already attempted this launch -> no attempt")

// normalizedTeamID
check(normalizedTeamID(nil) == nil, "nil -> nil")
check(normalizedTeamID("") == nil, "empty -> nil")
check(normalizedTeamID("  ") == nil, "whitespace -> nil")
check(normalizedTeamID("PSDRTAXA65") == "PSDRTAXA65", "team ID kept")

if failures > 0 {
    print("\(failures) failure(s)")
    exit(1)
}
print("all passed")
