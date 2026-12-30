#!/usr/bin/env bash
# [DAW-MACOS-INSTALL] Packs the "Perception Studio.app" that `make _studio-bundle` built into a disk image with a link to
# /Applications, then proves the app copied out of that image. With Nimblesite's "Developer ID Application" certificate in the
# keychain the app is signed with it, and with the notary's login there too it is notarized [RELEASE-SIGNING]; without them it
# gets only a local signature, and this says so.
# Usage: scripts/installers/macos.sh <version>   prints the disk image's path
#   NOTARY_PROFILE  the keychain profile `xcrun notarytool store-credentials` saved (perception-notary)
set -euo pipefail
cd "$(dirname "$0")/../.."
version=$1
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "'$version' is not a version such as 1.2.3" >&2; exit 1; }
built="src/studio/build/Perception Studio.app"
[[ -d $built ]] || { echo "$built is missing: make _studio-bundle" >&2; exit 1; }
out=target/installers/macos
image=$out/Perception-Studio-$version-macos-arm64.dmg
rm -rf "$out"
mkdir -p "$out/disk"
work=$(mktemp -d)
mounted=""
trap '[ -z "$mounted" ] || hdiutil detach -quiet "$mounted"; rm -rf "$work"' EXIT
exec 3>&1 1>&2

app="$out/disk/Perception Studio.app"
ditto "$built" "$app"
for key in CFBundleShortVersionString CFBundleVersion; do plutil -replace $key -string "$version" "$app/Contents/Info.plist"; done
identity=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: .*(M8F8L5N745)\)".*/\1/p' | head -1)
sign=(--force --sign "${identity:--}")
[[ -z $identity ]] || sign+=(--timestamp --options runtime)
# Inside out: a signature covers what is already signed within it.
codesign "${sign[@]}" "$app/Contents/MacOS/"*.dylib
for program in "$app/Contents/MacOS/"*; do
    [[ $program == *.dylib || $program == */"Perception Studio" ]] || codesign "${sign[@]}" --entitlements src/studio/entitlements.plist "$program"
done
codesign "${sign[@]}" --entitlements src/studio/entitlements.plist "$app"
codesign --verify --deep --strict "$app"

ln -s /Applications "$out/disk/Applications"
hdiutil create -quiet -volname "Perception Studio $version" -srcfolder "$out/disk" -fs HFS+ -format UDZO "$image"
rm -rf "$out/disk"
profile=${NOTARY_PROFILE:-perception-notary}
if [[ -z $identity ]]; then
    echo "macos.sh: NOT signed by Nimblesite: this keychain has no Developer ID Application certificate"
elif ! xcrun notarytool history --keychain-profile "$profile" > /dev/null 2>&1; then
    codesign --sign "$identity" --timestamp "$image"
    echo "macos.sh: signed, NOT notarized: no notary login named $profile"
else
    codesign --sign "$identity" --timestamp "$image"
    xcrun notarytool submit "$image" --keychain-profile "$profile" --wait --timeout 30m
    xcrun stapler staple "$image"
    spctl --assess --type open --context context:primary-signature "$image"
fi

# As a user installs it: opened, and the app copied out.
mounted="$work/disk"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mounted" "$image"
[[ $(readlink "$mounted/Applications") == /Applications ]] || { echo "macos.sh: the image has no Applications link" >&2; exit 1; }
ditto "$mounted/Perception Studio.app" "$work/Perception Studio.app"
codesign --verify --deep --strict "$work/Perception Studio.app"
bash src/studio/bundle-check.sh "$work/Perception Studio.app"
echo "$image" >&3
