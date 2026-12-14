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

if failures > 0 {
    print("\(failures) failure(s)")
    exit(1)
}
print("all passed")
