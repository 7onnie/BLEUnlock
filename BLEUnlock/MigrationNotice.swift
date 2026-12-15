import Foundation

// Pure decision logic for the one-time "BLEUnlock is now notarized" notice
// shown on the first launch of a Developer ID (team-signed) build.
//
// Switching from the self-signed 1.15.x builds to Developer ID changes the
// code identity macOS keys TCC grants and the keychain ACL on, so existing
// users have to re-grant Accessibility/Bluetooth (and maybe the keychain
// "Always Allow") exactly once. Fresh installs go through the regular
// first-run prompts anyway and must not see the notice, but they are still
// marked so a later update never shows it either.

/// Show the notice only on a team-signed build, only once, and only for users
/// upgrading an existing installation.
func shouldShowDeveloperIDNotice(hasTeamID: Bool, alreadyShown: Bool, isExistingInstall: Bool) -> Bool {
    return hasTeamID && !alreadyShown && isExistingInstall
}

/// Consume the one-time marker on every team-signed launch that has not done
/// so yet (fresh installs included). Builds without a team ID (local dev,
/// ad-hoc, self-signed) never touch it, so the real release still shows it.
func shouldMarkDeveloperIDNoticeShown(hasTeamID: Bool, alreadyShown: Bool) -> Bool {
    return hasTeamID && !alreadyShown
}

/// Existing installation = preferences from an earlier launch existed before
/// this launch touched them: the launch marker every build since 1.15.0
/// writes on first start, or a stored device selection (older builds), or a
/// stored device selection in a legacy bundle ID's domain (upstream builds,
/// whose prefs are only copied over by the migration after the snapshot).
func isExistingBLEUnlockInstall(launchedBefore: Bool, hasStoredDevices: Bool, hasLegacyStoredDevices: Bool) -> Bool {
    return launchedBefore || hasStoredDevices || hasLegacyStoredDevices
}

/// One-time cleanup of the TCC entries left behind by the self-signed 1.15.x
/// builds. macOS keeps those entries (bound to the old code requirement) next
/// to the bundle ID, so the Developer ID build gets prompted repeatedly and
/// the user has to remove the stale rows by hand. Resetting them once, before
/// the app asks again, yields exactly one prompt per service. Only existing
/// installs on a team-signed build, once per team ID.
func shouldResetStaleTCCGrants(currentTeamID: String?, resetForTeamID: String?, isExistingInstall: Bool) -> Bool {
    guard let team = currentTeamID, !team.isEmpty else { return false }
    return isExistingInstall && team != resetForTeamID
}

/// Arguments for /usr/bin/tccutil. Always scoped to our bundle ID: an empty
/// bundle ID would turn into a global reset of every app's grants.
func tccResetArguments(bundleID: String?) -> [String]? {
    guard let bid = bundleID, !bid.isEmpty else { return nil }
    return ["reset", "All", bid]
}
