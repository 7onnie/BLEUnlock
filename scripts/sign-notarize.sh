#!/bin/bash
#
# sign-notarize.sh — Developer ID signing, notarization and packaging for BLEUnlock.
#
# Used by CI (.github/workflows/release.yml, test-build.yml) and locally.
# Flow: sign Launcher.app (inside-out, no --deep) -> sign BLEUnlock.app with hardened
# runtime -> gate on designated requirement / team / runtime flag -> notarize the .app
# (zip is only the upload container) -> staple + validate the .app -> build the final
# zip and DMG from the stapled app -> sign, notarize, staple and validate the DMG.
#
# Zero-Touch: every input comes from the environment variables below (with defaults).
# Notary auth: either _NotaryProfile (notarytool keychain profile, local) OR
# _NotaryKeyFile + _NotaryKeyID + _NotaryIssuerID (App Store Connect API key, CI).
# _SkipNotarize=1 signs and gates only (no upload, no packaging).

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
_RepoRoot="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

_AppPath="${_AppPath:-${_RepoRoot}/build/Build/Products/Release/BLEUnlock.app}"
_SigningIdentity="${_SigningIdentity:-Developer ID Application: Jonas Haderer (PSDRTAXA65)}"
_TeamID="${_TeamID:-PSDRTAXA65}"
_EntitlementsPath="${_EntitlementsPath:-${_RepoRoot}/BLEUnlock/BLEUnlock.entitlements}"
_OutDir="${_OutDir:-$(dirname "${_AppPath}")}"
_ReleaseTag="${_ReleaseTag:-dev}"
_SignKeychain="${_SignKeychain:-}"
_NotaryProfile="${_NotaryProfile:-}"
_NotaryKeyFile="${_NotaryKeyFile:-}"
_NotaryKeyID="${_NotaryKeyID:-}"
_NotaryIssuerID="${_NotaryIssuerID:-}"
_SkipNotarize="${_SkipNotarize:-0}"
_DefaultNotaryProfile="BLEUnlock-Notary"

_AppName="$(basename "${_AppPath}" .app)"
_LauncherPath="${_AppPath}/Contents/Library/LoginItems/Launcher.app"
_FinalZip="${_OutDir}/${_AppName}-${_ReleaseTag}.zip"
_FinalDmg="${_OutDir}/${_AppName}-${_ReleaseTag}.dmg"
_WorkDir="$(mktemp -d "${TMPDIR:-/tmp}/sign-notarize.XXXXXX")"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
cleanup() {
    rm -rf "${_WorkDir}"
}
trap cleanup EXIT

log() {
    echo "==> $*"
}

fail() {
    echo "ERROR: $*" >&2
    exit 1
}

# Signs one bundle/file with hardened runtime and a secure timestamp.
# Extra codesign arguments (e.g. --entitlements) are passed through.
sign_item() {
    local _Target="$1"
    shift
    local _Args=(--force --options runtime --timestamp --sign "${_SigningIdentity}")
    if [ -n "${_SignKeychain}" ]; then
        _Args+=(--keychain "${_SignKeychain}")
    fi
    /usr/bin/codesign "${_Args[@]}" "$@" "${_Target}"
}

# Submits a file to the notary service and waits; prints the log and fails
# unless the status is "Accepted".
notarize() {
    local _File="$1"
    local _ResultPlist="${_WorkDir}/notary-$(basename "${_File}").plist"
    local _Status=""
    local _SubmissionID=""

    log "Submitting $(basename "${_File}") to the notary service"
    if ! xcrun notarytool submit "${_File}" "${_NotaryAuth[@]}" --wait --output-format plist > "${_ResultPlist}"; then
        cat "${_ResultPlist}" || true
        echo "notarytool submit returned non-zero, evaluating result" >&2
    fi

    _Status="$(/usr/bin/plutil -extract status raw -o - "${_ResultPlist}" 2>/dev/null || true)"
    _SubmissionID="$(/usr/bin/plutil -extract id raw -o - "${_ResultPlist}" 2>/dev/null || true)"
    log "Notary submission ${_SubmissionID:-<none>}: status=${_Status:-<none>}"

    if [ "${_Status}" != "Accepted" ]; then
        if [ -n "${_SubmissionID}" ]; then
            echo "---- notarytool log ${_SubmissionID} ----" >&2
            xcrun notarytool log "${_SubmissionID}" "${_NotaryAuth[@]}" >&2 || true
        fi
        fail "Notarization of $(basename "${_File}") not accepted (status: ${_Status:-unknown})"
    fi
}

# ---------------------------------------------------------------------------
# Preconditions
# ---------------------------------------------------------------------------
[ -d "${_AppPath}" ] || fail "App not found: ${_AppPath}"
[ -f "${_EntitlementsPath}" ] || fail "Entitlements not found: ${_EntitlementsPath}"
[ -n "${_SigningIdentity}" ] || fail "_SigningIdentity is empty"
mkdir -p "${_OutDir}"

_NotaryAuth=()
if [ "${_SkipNotarize}" != "1" ]; then
    if [ -n "${_NotaryKeyFile}" ]; then
        [ -f "${_NotaryKeyFile}" ] || fail "_NotaryKeyFile not found: ${_NotaryKeyFile}"
        [ -n "${_NotaryKeyID}" ] || fail "_NotaryKeyID is empty"
        [ -n "${_NotaryIssuerID}" ] || fail "_NotaryIssuerID is empty"
        _NotaryAuth=(--key "${_NotaryKeyFile}" --key-id "${_NotaryKeyID}" --issuer "${_NotaryIssuerID}")
    else
        if [ -z "${_NotaryProfile}" ]; then
            _NotaryProfile="${_DefaultNotaryProfile}"
        fi
        _NotaryAuth=(--keychain-profile "${_NotaryProfile}")
    fi
fi

# ---------------------------------------------------------------------------
# 1. Sign inside-out
# ---------------------------------------------------------------------------
if [ -d "${_LauncherPath}" ]; then
    log "Signing nested Launcher.app"
    sign_item "${_LauncherPath}"
else
    log "No nested Launcher.app found, skipping"
fi

log "Signing ${_AppName}.app"
sign_item "${_AppPath}" --entitlements "${_EntitlementsPath}"

# ---------------------------------------------------------------------------
# 2. Verify + gate
# ---------------------------------------------------------------------------
log "Verifying signature"
/usr/bin/codesign --verify --strict --deep --verbose=2 "${_AppPath}"

_Requirement="$(/usr/bin/codesign -d -r- "${_AppPath}" 2>&1)"
grep -i "designated" <<< "${_Requirement}" || true
if ! grep -q "anchor apple generic" <<< "${_Requirement}"; then
    fail "Designated requirement lacks 'anchor apple generic' (not a Developer ID signature)"
fi
if ! grep -q "${_TeamID}" <<< "${_Requirement}"; then
    fail "Designated requirement does not reference team ${_TeamID}"
fi

for _Bundle in "${_AppPath}" "${_LauncherPath}"; do
    if [ ! -d "${_Bundle}" ]; then
        continue
    fi
    _Details="$(/usr/bin/codesign -dv "${_Bundle}" 2>&1)"
    if ! grep -q "flags=.*(runtime)" <<< "${_Details}"; then
        echo "${_Details}" >&2
        fail "Hardened runtime flag missing on $(basename "${_Bundle}")"
    fi
    if ! grep -q "TeamIdentifier=${_TeamID}" <<< "${_Details}"; then
        echo "${_Details}" >&2
        fail "TeamIdentifier is not ${_TeamID} on $(basename "${_Bundle}")"
    fi
done
log "Signature gate passed (Developer ID, team ${_TeamID}, hardened runtime)"

if [ "${_SkipNotarize}" = "1" ]; then
    log "_SkipNotarize=1: stopping after signing"
    exit 0
fi

# ---------------------------------------------------------------------------
# 3. Notarize + staple the app
# ---------------------------------------------------------------------------
_SubmitZip="${_WorkDir}/${_AppName}-notarize.zip"
/usr/bin/ditto -c -k --keepParent "${_AppPath}" "${_SubmitZip}"
notarize "${_SubmitZip}"

log "Stapling ${_AppName}.app"
xcrun stapler staple "${_AppPath}"
xcrun stapler validate "${_AppPath}"

_Assessment="$(/usr/sbin/spctl -a -vvv -t exec "${_AppPath}" 2>&1 || true)"
echo "${_Assessment}"
if ! grep -q "Notarized Developer ID" <<< "${_Assessment}"; then
    fail "Gatekeeper does not report 'Notarized Developer ID' for ${_AppName}.app"
fi

# ---------------------------------------------------------------------------
# 4. Final zip (from the stapled app)
# ---------------------------------------------------------------------------
log "Creating ${_FinalZip}"
rm -f "${_FinalZip}"
/usr/bin/ditto -c -k --keepParent "${_AppPath}" "${_FinalZip}"

# ---------------------------------------------------------------------------
# 5. DMG: build, sign, notarize, staple
# ---------------------------------------------------------------------------
rm -f "${_FinalDmg}"
if command -v create-dmg >/dev/null 2>&1; then
    log "Building DMG with create-dmg"
    _DmgStage="${_WorkDir}/dmg-out"
    mkdir -p "${_DmgStage}"
    create-dmg \
        --overwrite \
        --no-code-sign \
        --no-version-in-filename \
        "${_AppPath}" \
        "${_DmgStage}"
    _BuiltDmg="$(find "${_DmgStage}" -maxdepth 1 -name "*.dmg" | head -n 1)"
    [ -n "${_BuiltDmg}" ] || fail "create-dmg produced no DMG"
    mv "${_BuiltDmg}" "${_FinalDmg}"
else
    log "create-dmg not available, building DMG with hdiutil"
    _DmgSrc="${_WorkDir}/dmg-src"
    mkdir -p "${_DmgSrc}"
    /usr/bin/ditto "${_AppPath}" "${_DmgSrc}/${_AppName}.app"
    ln -s /Applications "${_DmgSrc}/Applications"
    /usr/bin/hdiutil create \
        -volname "${_AppName}" \
        -srcfolder "${_DmgSrc}" \
        -fs HFS+ \
        -format UDZO \
        -ov \
        "${_FinalDmg}"
fi

log "Signing DMG"
_DmgSignArgs=(--force --timestamp --sign "${_SigningIdentity}")
if [ -n "${_SignKeychain}" ]; then
    _DmgSignArgs+=(--keychain "${_SignKeychain}")
fi
/usr/bin/codesign "${_DmgSignArgs[@]}" "${_FinalDmg}"
/usr/bin/codesign --verify --strict --verbose=2 "${_FinalDmg}"

notarize "${_FinalDmg}"

log "Stapling DMG"
xcrun stapler staple "${_FinalDmg}"
xcrun stapler validate "${_FinalDmg}"

_DmgAssessment="$(/usr/sbin/spctl -a -vvv -t open --context context:primary-signature "${_FinalDmg}" 2>&1 || true)"
echo "${_DmgAssessment}"
if ! grep -q "Notarized Developer ID" <<< "${_DmgAssessment}"; then
    fail "Gatekeeper does not report 'Notarized Developer ID' for the DMG"
fi

log "Done:"
log "  ${_FinalZip}"
log "  ${_FinalDmg}"
