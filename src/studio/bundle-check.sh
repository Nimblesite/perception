#!/usr/bin/env bash
# [DAW-MACOS-INSTALL] [DAW-HOST-FERROUI] Checks the "Perception Studio.app" that run.sh --bundle built with osprey-native's
# released FerroUI kit: a launchable application named Perception Studio, the Perception Studio logo as its Dock icon,
# and Perception's own VST worker with the arguments that point the app at it.
# usage: bundle-check.sh <Perception Studio.app>
set -euo pipefail
bundle=${1:?usage: bundle-check.sh <Perception Studio.app>}
repo=$(cd "$(dirname "$0")/../.." && pwd)
contents="$bundle/Contents"
plist="$contents/Info.plist"
work=$(mktemp -d "${TMPDIR:-/tmp}/bundle-check.XXXXXX")
trap 'rm -rf "$work"' EXIT
fail() { echo "bundle-check: $*" >&2; exit 1; }
plutil -lint "$plist" >/dev/null || fail "$plist is not a valid property list"
value() { /usr/libexec/PlistBuddy -c "Print :$1" "$plist"; }
[[ $(value CFBundlePackageType) == APPL ]] || fail "CFBundlePackageType is not APPL"
[[ $(value CFBundleName) == "Perception Studio" ]] || fail "CFBundleName is not Perception Studio"
[[ $(value CFBundleIdentifier) == dev.ospreylang.synth ]] || fail "CFBundleIdentifier is not dev.ospreylang.synth"
[[ -x "$contents/MacOS/$(value CFBundleExecutable)" ]] || fail "the launcher $(value CFBundleExecutable) is not executable"
# The 1024px Dock icon is the Perception Studio logo, compared pixel for pixel with PNG metadata normalised.
# CFBundleIconFile may leave out the .icns extension, as macOS allows.
icon=$(value CFBundleIconFile)
iconutil -c iconset "$contents/Resources/${icon%.icns}.icns" -o "$work/icon.iconset"
sips -s format bmp "$repo/src/studio/logo.png" --out "$work/logo.bmp" >/dev/null
sips -s format bmp "$work/icon.iconset/icon_512x512@2x.png" --out "$work/icon.bmp" >/dev/null
cmp -s "$work/logo.bmp" "$work/icon.bmp" || fail "the Dock icon is not the Perception Studio logo"
[[ -x "$contents/MacOS/osprey-vst-worker" ]] || fail "osprey-vst-worker is missing from Contents/MacOS"
[[ $(cat "$contents/MacOS/osprey-arguments.json") == "[\"--vst-worker\", \"\${RESOURCES}/osprey-vst-worker\"]" ]] ||
    fail "osprey-arguments.json does not point the app at its VST worker"
echo "bundle-check: $bundle ok"
