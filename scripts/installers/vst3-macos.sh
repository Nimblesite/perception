#!/usr/bin/env bash
# [RELEASE-INSTALLERS] [STUDIO-VST] Packs the "Perception Modular.vst3" that `make _modular-vst3-test` built into a Mac installer, which puts
# it in the folder every DAW looks in, then plays the copy inside that installer in a VST3 host. With Nimblesite's "Developer ID Application"
# and "Developer ID Installer" certificates in the keychain both are signed, and notarized when the notary's login is there too
# [RELEASE-SIGNING]; without them this says so.
# Usage: scripts/installers/vst3-macos.sh <version>   prints the installer's path
#   NOTARY_KEYCHAIN  the keychain holding the perception-notary login (the login keychain)
#   INSTALL=1        also installs it on this Mac, for everyone, and plays that copy; needs sudo, so only CI sets it
set -euo pipefail
cd "$(dirname "$0")/../.."
# shellcheck source=scripts/installers/apple-sign.sh
source scripts/installers/apple-sign.sh
version=$1
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "'$version' is not a version such as 1.2.3" >&2; exit 1; }
name="Perception Modular.vst3"
built="target/modular/$name"
worker=target/vst-worker/osprey-vst-worker
for needed in "$built" "$worker" target/daw/daw; do [[ -e $needed ]] || { echo "$needed is missing: make _modular-vst3-test" >&2; exit 1; }; done
out=target/installers/vst3-macos
package=$out/Perception-Modular-macos-arm64.pkg
folder=/Library/Audio/Plug-Ins/VST3
id=com.nimblesite.PerceptionModular
rm -rf "$out"
mkdir -p "$out"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
exec 3>&1 1>&2

plugin="$work/root/$name"
mkdir "$work/root"
ditto --norsrc --noextattr "$built" "$plugin"
for key in CFBundleShortVersionString CFBundleVersion; do plutil -replace $key -string "$version" "$plugin/Contents/Info.plist"; done
identity=$(certificate "Developer ID Application: .*(M8F8L5N745)")
installer=$(certificate "Developer ID Installer: .*(M8F8L5N745)")
[[ -n $installer || -z ${NOTARY_KEYCHAIN:-} ]] || { echo "vst3-macos.sh: the release's keychain has no Developer ID Installer certificate" >&2; exit 1; }
if [[ -n $identity ]]; then
    codesign --force --sign "$identity" --timestamp --options runtime "$plugin"
else
    codesign --force --sign - "$plugin"
fi

# Always into the folder, never over a copy the user keeps somewhere else.
pkgbuild --analyze --root "$work/root" "$work/parts.plist"
[[ $(plutil -extract 0.RootRelativeBundlePath raw "$work/parts.plist") == "$name" ]] || { echo "vst3-macos.sh: the package does not see the plug-in as a bundle" >&2; exit 1; }
plutil -replace 0.BundleIsRelocatable -bool false "$work/parts.plist"
COPYFILE_DISABLE=1 pkgbuild --root "$work/root" --component-plist "$work/parts.plist" --identifier "$id.pkg" --version "$version" \
    --install-location "$folder" ${installer:+--sign "$installer" --timestamp} "$package"
if [[ -z $identity || -z $installer ]]; then
    echo "vst3-macos.sh: NOT signed by Nimblesite: this keychain has no Developer ID Application and Installer certificates"
else
    notarize "$package" --type install
fi

# The copy a user gets: whole, and it plays.
plays() {
    codesign --verify --deep --strict "$1"
    [[ $(plutil -extract CFBundleShortVersionString raw "$1/Contents/Info.plist") == "$version" ]] || { echo "vst3-macos.sh: $1 is not $version" >&2; return 1; }
    node scripts/make/vst3-plugin.mjs "$1" "$worker" target/daw/daw
}
pkgutil --expand-full "$package" "$work/packed"
plays "$work/packed/Payload/$name"
if [[ ${INSTALL:-} == 1 ]]; then
    sudo installer -pkg "$package" -target /
    plays "$folder/$name"
fi
echo "$package" >&3
