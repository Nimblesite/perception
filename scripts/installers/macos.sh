#!/usr/bin/env bash
# [DAW-MACOS-INSTALL] Packs the "Perception Studio.app" that `make _studio-bundle` built into a disk image with a link to
# /Applications, then proves the app copied out of that image. With Nimblesite's "Developer ID Application" certificate in the
# keychain the app is signed with it, and with the notary's login there too it is notarized [RELEASE-SIGNING]; without them it
# gets only a local signature, and this says so.
# Usage: scripts/installers/macos.sh <version> [installed-dir]   prints the disk image's path
#   installed-dir   when set, keeps the verified Perception Studio.app copied out of the .dmg there so CI tests that exact build
#   NOTARY_KEYCHAIN  the keychain holding the perception-notary login that `xcrun notarytool store-credentials` saved (the login keychain)
set -euo pipefail
cd "$(dirname "$0")/../.."
version=$1
installed_out=${2:-}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "'$version' is not a version such as 1.2.3" >&2; exit 1; }
built="src/studio/build/Perception Studio.app"
[[ -d $built ]] || { echo "$built is missing: make _studio-bundle" >&2; exit 1; }
out=target/installers/macos
image=$out/Perception-Studio-macos-arm64.dmg
rm -rf "$out"
mkdir -p "$out/disk"
work=$(mktemp -d)
mounted=""
trap '[ -z "$mounted" ] || hdiutil detach -quiet "$mounted"; rm -rf "$work"' EXIT
exec 3>&1 1>&2

app="$out/disk/Perception Studio.app"
ditto "$built" "$app"
for key in CFBundleShortVersionString CFBundleVersion; do plutil -replace $key -string "$version" "$app/Contents/Info.plist"; done
identity=$(bash scripts/installers/sign.sh "$app" "Developer ID Application: .*(M8F8L5N745)" --timestamp --options runtime)

ln -s /Applications "$out/disk/Applications"
hdiutil create -quiet -volname "Perception Studio $version" -srcfolder "$out/disk" -fs HFS+ -format UDZO "$image"
rm -rf "$out/disk"
notary=(--keychain-profile perception-notary ${NOTARY_KEYCHAIN:+--keychain "$NOTARY_KEYCHAIN"})
if [[ -z $identity ]]; then
    echo "macos.sh: NOT signed by Nimblesite: this keychain has no Developer ID Application certificate"
# A release that was given the login must notarize or fail; only a laptop may have none.
elif [[ -z ${NOTARY_KEYCHAIN:-} ]] && ! xcrun notarytool history "${notary[@]}" > /dev/null 2>&1; then
    codesign --sign "$identity" --timestamp "$image"
    echo "macos.sh: signed, NOT notarized: no notary login named perception-notary"
else
    codesign --sign "$identity" --timestamp "$image"
    xcrun notarytool submit "$image" "${notary[@]}" --wait --timeout 30m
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
# [RELEASE-TESTFLIGHT] The store's copy of it starts in the sandbox, where it may read only its own folder, and asks for a song.
store="$work/store/Perception Studio.app"
ditto "$work/Perception Studio.app" "$store"
bash scripts/installers/store-app.sh "$store"
echo '{"steps": [{"wait": "Open song"}, {"shot": "start"}]}' > "$store/Contents/Resources/store-check.json"
ENTITLEMENTS=src/studio/store.entitlements.plist TOOL_ENTITLEMENTS=src/studio/store-tool.entitlements.plist \
    bash scripts/installers/sign.sh "$store" "no certificate: only TestFlight's is signed by Apple's"
host="$store/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$store/Contents/Info.plist")"
[[ $(file -b "$host") == Mach-O* ]] || { echo "macos.sh: the store's app starts with a script" >&2; exit 1; }
(cd / && OSPREY_NATIVE_WINDOW=1152x756 "$host" --headless --self-test "$store/Contents/Resources/store-check.json" \
    "$HOME/Library/Containers/com.nimblesite.PerceptionStudio/Data/tmp/store-check")
if [[ -n $installed_out ]]; then
    rm -rf "$installed_out"
    mkdir -p "$installed_out"
    ditto "$work/Perception Studio.app" "$installed_out/Perception Studio.app"
fi
echo "$image" >&3
