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

// shouldMarkKeychainItemMigrated: only on successful add
check(shouldMarkKeychainItemMigrated(addStatus: 0) == true, "errSecSuccess -> mark")
check(shouldMarkKeychainItemMigrated(addStatus: -25299) == false, "errSecDuplicateItem -> do not mark")
check(shouldMarkKeychainItemMigrated(addStatus: -25308) == false, "errSecInteractionNotAllowed -> do not mark")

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
