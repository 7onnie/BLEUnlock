import Foundation

var failures = 0
func check(_ cond: Bool, _ msg: String) {
    if cond { print("ok   - \(msg)") } else { print("FAIL - \(msg)"); failures += 1 }
}

// shouldShowDeveloperIDNotice: full truth table (hasTeamID, alreadyShown, isExistingInstall)
check(shouldShowDeveloperIDNotice(hasTeamID: true, alreadyShown: false, isExistingInstall: true) == true,
      "team-signed, not shown, existing install -> show")
check(shouldShowDeveloperIDNotice(hasTeamID: true, alreadyShown: false, isExistingInstall: false) == false,
      "team-signed, not shown, fresh install -> no show")
check(shouldShowDeveloperIDNotice(hasTeamID: true, alreadyShown: true, isExistingInstall: true) == false,
      "team-signed, already shown, existing install -> no show")
check(shouldShowDeveloperIDNotice(hasTeamID: true, alreadyShown: true, isExistingInstall: false) == false,
      "team-signed, already shown, fresh install -> no show")
check(shouldShowDeveloperIDNotice(hasTeamID: false, alreadyShown: false, isExistingInstall: true) == false,
      "no team ID, not shown, existing install -> no show")
check(shouldShowDeveloperIDNotice(hasTeamID: false, alreadyShown: false, isExistingInstall: false) == false,
      "no team ID, not shown, fresh install -> no show")
check(shouldShowDeveloperIDNotice(hasTeamID: false, alreadyShown: true, isExistingInstall: true) == false,
      "no team ID, already shown, existing install -> no show")
check(shouldShowDeveloperIDNotice(hasTeamID: false, alreadyShown: true, isExistingInstall: false) == false,
      "no team ID, already shown, fresh install -> no show")

// shouldMarkDeveloperIDNoticeShown: only team-signed builds consume the marker
// (a local unsigned/self-signed run must not burn it), and only once.
check(shouldMarkDeveloperIDNoticeShown(hasTeamID: true, alreadyShown: false) == true,
      "team-signed, not marked -> mark (also for fresh installs)")
check(shouldMarkDeveloperIDNoticeShown(hasTeamID: true, alreadyShown: true) == false,
      "team-signed, already marked -> nothing to do")
check(shouldMarkDeveloperIDNoticeShown(hasTeamID: false, alreadyShown: false) == false,
      "no team ID -> never mark")
check(shouldMarkDeveloperIDNoticeShown(hasTeamID: false, alreadyShown: true) == false,
      "no team ID, marked -> nothing to do")

// isExistingBLEUnlockInstall: snapshot taken BEFORE the legacy-defaults migration
check(isExistingBLEUnlockInstall(launchedBefore: false, hasStoredDevices: false, hasLegacyStoredDevices: false) == false,
      "no launch marker, no devices, no legacy devices -> fresh install")
check(isExistingBLEUnlockInstall(launchedBefore: true, hasStoredDevices: false, hasLegacyStoredDevices: false) == true,
      "launch marker present -> existing install")
check(isExistingBLEUnlockInstall(launchedBefore: false, hasStoredDevices: true, hasLegacyStoredDevices: false) == true,
      "stored devices present -> existing install")
check(isExistingBLEUnlockInstall(launchedBefore: true, hasStoredDevices: true, hasLegacyStoredDevices: false) == true,
      "both present -> existing install")
check(isExistingBLEUnlockInstall(launchedBefore: false, hasStoredDevices: false, hasLegacyStoredDevices: true) == true,
      "devices only in a legacy bundle ID domain -> existing install")


// shouldResetStaleTCCGrants: one-time reset of the self-signed era's TCC
// entries, only for existing installs on a team-signed build, once per team.
check(shouldResetStaleTCCGrants(currentTeamID: "PSDRTAXA65", resetForTeamID: nil, isExistingInstall: true) == true,
      "team-signed, never reset, existing install -> reset")
check(shouldResetStaleTCCGrants(currentTeamID: "PSDRTAXA65", resetForTeamID: nil, isExistingInstall: false) == false,
      "team-signed, fresh install -> no reset")
check(shouldResetStaleTCCGrants(currentTeamID: "PSDRTAXA65", resetForTeamID: "PSDRTAXA65", isExistingInstall: true) == false,
      "already reset for this team -> no reset")
check(shouldResetStaleTCCGrants(currentTeamID: "PSDRTAXA65", resetForTeamID: "OTHERTEAM1", isExistingInstall: true) == true,
      "reset for another team -> reset again")
check(shouldResetStaleTCCGrants(currentTeamID: nil, resetForTeamID: nil, isExistingInstall: true) == false,
      "no team ID -> never reset")
check(shouldResetStaleTCCGrants(currentTeamID: "", resetForTeamID: nil, isExistingInstall: true) == false,
      "empty team ID -> never reset")

// tccResetArguments: per-bundle reset of all services, never global
check(tccResetArguments(bundleID: "com.github.7onnie.BLEUnlock") == ["reset", "All", "com.github.7onnie.BLEUnlock"],
      "reset All scoped to the bundle ID")
check(tccResetArguments(bundleID: "") == nil, "empty bundle ID -> no reset (would reset every app)")
check(tccResetArguments(bundleID: nil) == nil, "nil bundle ID -> no reset")

if failures > 0 {
    print("\(failures) failure(s)")
    exit(1)
}
print("all passed")
