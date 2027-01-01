#!/usr/bin/env bash
# [RELEASE-TESTFLIGHT] Sends the app inside the released disk image to TestFlight. Apple takes only a sandboxed app whose main program
# is native, so this signs a copy that way, wraps it as the archive Xcode would have made, and has xcodebuild sign it for the App
# Store and upload it. Xcode makes the certificates and the profile itself, which needs an App Store Connect key with the Admin role.
# Usage: scripts/installers/testflight.sh <disk image>
#   APP_STORE_CONNECT_PRIVATE_KEY, APP_STORE_CONNECT_KEY_ID, APP_STORE_CONNECT_ISSUER_ID   the key; without it nothing is sent
set -euo pipefail
cd "$(dirname "$0")/../.."
source scripts/installers/apple-secrets.sh
apple_secrets "The release is NOT sent to TestFlight" APP_STORE_CONNECT_PRIVATE_KEY APP_STORE_CONNECT_KEY_ID APP_STORE_CONNECT_ISSUER_ID || exit 0
work=$(mktemp -d)
trap 'hdiutil detach -quiet "$work/disk" 2> /dev/null || true; rm -rf "$work"' EXIT
archive=$work/studio.xcarchive
app="$archive/Products/Applications/Perception Studio.app"
mkdir -p "${app%/*}"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/disk" "$1"
ditto "$work/disk/Perception Studio.app" "$app"

info="$app/Contents/Info.plist"
value() { plutil -extract "$1" raw "$info"; }
file -b "$app/Contents/MacOS/$(value CFBundleExecutable)" | grep -q '^Mach-O' ||
    { echo "testflight.sh: the app's main program, $(value CFBundleExecutable), is a script, which the App Store refuses" >&2; exit 1; }
plutil -replace LSApplicationCategoryType -string public.app-category.music "$info"
ENTITLEMENTS=src/studio/store.entitlements.plist TOOL_ENTITLEMENTS=src/studio/store-tool.entitlements.plist \
    bash scripts/installers/sign.sh "$app" "no certificate: xcodebuild signs it again"

python3 - "$archive/Info.plist" "$work/export.plist" "$(value CFBundleIdentifier)" "$(value CFBundleShortVersionString)" "$(value CFBundleVersion)" <<'PLISTS'
import plistlib, sys
archive, export, identifier, version, build = sys.argv[1:]
team = "M8F8L5N745"
properties = {"ApplicationPath": "Applications/Perception Studio.app", "Architectures": ["arm64"], "CFBundleIdentifier": identifier,
              "CFBundleShortVersionString": version, "CFBundleVersion": build, "SigningIdentity": "-", "Team": team}
plistlib.dump({"ApplicationProperties": properties, "ArchiveVersion": 2, "Name": "Perception Studio", "SchemeName": "Perception Studio"}, open(archive, "wb"))
plistlib.dump({"method": "app-store-connect", "destination": "upload", "signingStyle": "automatic", "teamID": team,
               "manageAppVersionAndBuildNumber": False}, open(export, "wb"))
PLISTS
(umask 077; printf '%s\n' "$APP_STORE_CONNECT_PRIVATE_KEY" > "$work/key.p8")
xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$work/export.plist" -exportPath "$work/out" -allowProvisioningUpdates \
    -authenticationKeyPath "$work/key.p8" -authenticationKeyID "$APP_STORE_CONNECT_KEY_ID" -authenticationKeyIssuerID "$APP_STORE_CONNECT_ISSUER_ID"
echo "testflight.sh: $(value CFBundleShortVersionString) is with App Store Connect, which shows it in TestFlight once processed"
