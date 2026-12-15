# Release Notes

## 1.16.0

- BLEUnlock is now signed with an Apple **Developer ID** and **notarized** by Apple. Gatekeeper opens it normally — the `xattr` / "Open Anyway" workaround is no longer needed.
- One-time step when updating from 1.15.x or earlier: because the app's signature changed, macOS asks **once** to re-grant **Accessibility** and **Bluetooth** (and possibly to choose **Always Allow** for the saved-password Keychain item). BLEUnlock shows a short notice with a **Check Permissions** button on the first launch. Future updates keep all grants without asking again.
- On that first launch BLEUnlock removes the permission entries left behind by the old signature, so each permission is requested exactly once — no need to delete stale entries in System Settings by hand.
- The saved password's Keychain item is rewritten once by the Developer ID build, so future updates no longer trigger a Keychain prompt.
- Removed the **Trust Updater Certificate…** feature (menu item, update-dialog button, Check Permissions row) — no longer needed with Developer ID signing. If you trusted the old "BLEUnlock Fork Signing" certificate, you can delete it in Keychain Access.

## 1.15.10

- Fixed auto-lock/unlock silently never firing on macOS 27: the OS now hides the ARP table from normal apps (even with Local Network permission), so BLEUnlock could not identify the current network and stayed paused — the menu showed **Disable on this network** checked although you never set it. The router is now identified via macOS' own network state (no extra permission), with the old ARP lookup as fallback.

- Check Permissions: clicking **Open Settings** now registers BLEUnlock with macOS first, so the app actually appears in System Settings → Privacy & Security → Accessibility and → Bluetooth and the checkbox can be enabled (previously both lists could be empty with no way to add the app — the Bluetooth pane has no "+" button). If the Bluetooth entry is still missing because an old build's stale permission record blocks it, run `tccutil reset BluetoothAlways com.github.7onnie.BLEUnlock` (no sudo needed) and click Open Settings again.

## 1.15.9

- Fixed repeated macOS Bluetooth pairing popups ("Bluetooth request from…", e.g. for a nearby Apple Pencil or other device you don't unlock with). BLEUnlock briefly connected to *every* nearby device — even in the background — just to read its name for the picker, which made macOS demand pairing over and over. It now connects to non-selected devices only while the device menu is actually open, adds a connection timeout, and permanently skips any device that demands pairing for the rest of the session. Monitoring of your selected device is unchanged.

## 1.15.8

- Maintenance build. (Note: trusting the updater certificate makes Accessibility/Bluetooth permissions persist across updates, but the saved-password Keychain item still prompts once per update on self-signed builds — a limitation without an Apple Developer ID.)

## 1.15.7

- New **Trust Updater Certificate…** menu item: trust the fork's signing certificate for code signing (one Touch ID prompt, no sudo) so Bluetooth/Accessibility/Keychain permissions persist across updates instead of being re-requested each time. The Update Available dialog offers this before updating, and Check Permissions shows the trust status.
- About box now credits this as 7onnie's fork (based on Skyearn, originally by Takeshi Sone).

## 1.15.6

- Faster, smarter auto-lock: BLEUnlock now reacts to the *trajectory* of the signal, not just its level. When you walk away and the signal falls off and drops out, the Mac locks within a few seconds instead of waiting the full no-signal timeout; a brief Bluetooth dropout while you are present still waits a short grace period. Unlocking is unchanged. (Active-mode connections only; passive-scan monitoring keeps the configured timeout.)

## 1.15.5

- Update checks now detect Intel Macs and no longer offer updates there. Upcoming BLEUnlock releases will be built for Apple Silicon only; this is the last version that runs on Intel hardware

## 1.15.4

- Releases are now signed with a stable self-signed certificate instead of ad-hoc. The code signature no longer changes on every build, so Accessibility/Bluetooth permissions and the saved-password Keychain access survive updates (no more re-approving after each update)

## 1.15.3

- New "Check Permissions…" menu item: reports the real Accessibility/Bluetooth/Automation/notification/event-script state (the System Settings list can be stale for ad-hoc-signed builds) with guidance and a Settings deeplink
- German localization for the permission check

## 1.15.2

- Bundle identifier renamed to com.github.7onnie.BLEUnlock (settings migrate automatically; macOS will ask once to allow access to the saved password and will re-ask for Bluetooth/Accessibility)
- Event script: legacy script locations (Skyearn/ts1) are found automatically
- German localization completed; missing translations now fall back to English instead of showing raw keys

## 1.15.1

- Update-pipeline end-to-end test release

## 1.15.0

- Maintained fork continues at [7onnie/BLEUnlock](https://github.com/7onnie/BLEUnlock) (based on Skyearn/BLEUnlock 1.14.x)
- Unlock is now gated on the smoothed (median-filtered) RSSI plus a minimum sample count — a single spurious RSSI spike can no longer unlock the Mac
- New "Disable on This Network" menu item: BLEUnlock pauses automatically outside allow-listed networks, keyed on the default gateway's MAC address (permission-free)
- In-app update installer for fork releases (zip asset, no Gatekeeper friction)
- Update checker now follows 7onnie/BLEUnlock releases

## 1.14.3

- **Fix:** macOS 13+ now uses SMAppService.mainApp to register the main app as a login item — replaces the legacy Launcher helper. The app shows as running in background in System Settings.
- **Fix:** All legacy login item registrations are cleaned up on startup, and state is read from the system instead of cached.
- **Fix:** RSSI median filter increased from 3 to 5 samples — signal display is even smoother with single outliers fully suppressed.
- **Fix:** Launch-at-login operations moved to async queue — avoids blocking the main thread from SMAppService XPC calls.
- **Fix:** Device list expansion no longer freezes in edge cases (e.g. rapid open).
- **Fix:** Duplicate device entries properly cleaned when UUIDs rotate, preventing stale entries from accumulation.
- **Fix:** Device submenu no longer reopens unexpectedly after closing the parent menu.
- **Fix:** Submenu width properly resets after Option-key detail mode.
- **Style:** MAC-resolved devices shown in standard text, unresolved UUID-only devices in gray — clearer at-a-glance distinction, especially in dark mode.


## 1.14.2

- **Fix:** RSSI signal display is more stable — switched from 5-sample moving average to median-of-3 filter. Single outliers are completely eliminated, while real signal changes track with lower latency.
- **Fix:** When a monitored device's Bluetooth UUID rotates (privacy feature), the app now correctly detects and inherits the new UUID in real time. Previously it could get stuck showing 'Not Detected' until restart.
- **Fix:** Screen lock no longer stops background scanning — UUID rotations and proximity detection continue working as long as any device is monitored.
- **Fix:** RSSI 0 dBm no longer appears — treated as disconnected.
- **Fix:** Separator and 'Scanning…' now work correctly in all cases: when unmonitored devices arrive, when the first device is checked during menu tracking, and when no devices are checked.
- **Fix:** MAC resolution no longer fails when a device broadcasts both classic Bluetooth and BLE with the same name (e.g. RedMagic) — prefers the classic entry.
- **Fix:** Device detection count (e.g. '1/2') is accurate immediately on menu open.
- **Fix:** Monitored device list order no longer flickers during scans.

- **Feat:** Hold ⌥ (Option) to show full MAC address and UUID — default menu displays device name and RSSI only.
- **Feat:** UUID-only devices show collapsed `XXXX…YYYY` format for readability.
- **Feat:** Clickable "Pair to stabilize random address tracking →" hint opens Bluetooth settings.
- **Feat:** ⌥ indicator on "Device List" main menu item.

## 1.14.1

- Resolve MAC addresses from system paired Bluetooth devices via IOBluetooth and display them in the device list.
- Automatically remap device tracking when BLE UUID changes after disconnect or reboot, using MAC-based cross-correlation. No reconfiguration needed.
- Monitored devices are now sorted to the top of the device list, with unmonitored devices following in discovery order.
- Add Bluetooth entitlement for broader macOS compatibility.
- Fix MAC persistence: changed from `{UUID → MAC}` to `{MAC → UUID}` format with merge-on-write, preventing MAC entries from being overwritten when BLE correlation runs concurrently.
- Ensure monitored devices always appear in the runtime device dictionary, so MAC-based correlation can match rotated BLE UUIDs after app restart.
- Fix device menu not refreshing unmonitored devices after quick reopen caused by aggressive stale-device cleanup.
- Fix group separator line not appearing on first launch.
- Improve menu stability during tracking: defer full menu rebuilds while the menu is open, updating only separator visibility in real time.
- Fall back to macOS Bluetooth LE database for MAC address resolution when IOBluetooth name lookup fails.


## 1.14.0

- Resolve MAC addresses from system paired Bluetooth devices via IOBluetooth and display them in the device list.
- Automatically remap device tracking when BLE UUID changes after disconnect or reboot, using MAC-based cross-correlation. No reconfiguration needed.
- Monitored devices are now sorted to the top of the device list, with unmonitored devices following in discovery order.
- Add Bluetooth entitlement for broader macOS compatibility.


## 1.13.6

- Add an Updates submenu with automatic update checks and manual update actions.
- Let manual update checks open the latest DMG download directly, with a fallback to the release page.
- Show pending update status in the menu even when notifications are disabled.
- Make automatic update notifications silent to reduce interruptions.
- Move BLE name-resolution logs into the current user's Library/Logs directory.
- Harden password handling, timer lifecycle, manual-lock recovery, and media pause state synchronization.
- Fix iBeacon prefix parsing and improve launcher path validation.
- Migrate the app bundle identifier to `com.github.Skyearn.BLEUnlock` with compatibility for legacy settings, Keychain data, and login items.


## 1.13.5

- Improve media pause handling when locking the Mac.
- Enhance lock-triggered automation timing when playback is controlled by a remote device.
- Improve stale-update state handing so incorrectly cached states are automatically cleared after an app upgrade or reinstall.
- Update the secure password retrieval to cover BLE-unlock-specific access failures without blocking other keychain operations.


## 1.13.4

- Reorganized the unlock and lock controls by grouping logic and RSSI settings into `Unlock Settings` and `Lock Settings` submenus.
- Disable the logic choices when only one device is being monitored, and refresh that state immediately after device selections change.
- Keep monitored devices in the name-resolution path even when their RSSI temporarily drops below the scan list threshold, reducing UUID fallback for devices such as Apple Watch.
- Updated the README files to match the revised menu structure and installation notes for this fork.


## 1.13.3

- Reorganized the unlock and lock controls by grouping logic and RSSI settings into `Unlock Settings` and `Lock Settings` submenus.
- Disable the logic choices when only one device is being monitored, and refresh that state immediately after device selections change.
- Keep monitored devices in the name-resolution path even when their RSSI temporarily drops below the scan list threshold, reducing UUID fallback for devices such as Apple Watch.
- Updated the README files to match the revised menu structure and installation notes for this fork.


## 1.13.2

- Reduced BLE scan, connection, and RSSI polling activity during the system sleep transition to lower the chance of the Mac waking immediately after being put to sleep.
- Resume BLE monitoring automatically after the system wakes, while keeping normal proximity detection and unlock behavior intact.
- Preserved wake-on-proximity behavior for display sleep without letting the app keep aggressively probing devices at the system sleep boundary.


## 1.13.1

- Reduced aggressive display wake retries around sleep/wake transitions to avoid getting stuck in a half-wake display state.
- Added automatic recovery after required permissions are granted, so BLEUnlock can resume work without forcing an app restart.
- Fixed temporary mismatches between the menu bar summary and the monitored device list when scan cache entries expire.
- Refined the monitored-device summary text to show the detected count and strongest RSSI more clearly.


## 1.13.0

- Added support for monitoring multiple BLE devices at the same time, with configurable unlock and lock logic.
- Improved wake-from-sleep unlock reliability by waiting for the lock screen to become ready before sending the password, and retrying when the first attempt lands too early.
- Simplified the menu bar summary into a single status line that shows the number of selected devices, how many are currently detected, and the strongest monitored signal.
- Unified RSSI display between the summary line and the monitored devices in the device list so the values are easier to understand.
- Restored live updates in the device scan list while keeping monitored-but-currently-undetected devices visible.
- Added a Simplified Chinese README and linked it from the English documentation.
