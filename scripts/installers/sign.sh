#!/usr/bin/env bash
# [DAW-MACOS-INSTALL] [RELEASE-SIGNING] Signs a "Perception Studio.app" from the inside out and checks it. macOS keeps a permission
# (Documents, the microphone) for whoever signed the app; an unsigned app loses every one of them at each rebuild.
# Usage: scripts/installers/sign.sh <app> <certificate name, a sed pattern> [codesign option...]   prints the certificate used, or nothing
# when the keychain has no such certificate and the app gets only a local signature.
set -euo pipefail
cd "$(dirname "$0")/../.."
app=$1 name=$2
shift 2
# Sorted, so a keychain with several always gives the same one.
identity=$(security find-identity -v -p codesigning | sed -n "s/.*\"\($name\)\".*/\1/p" | sort | head -1)
sign=(codesign --force --sign "${identity:--}")
[[ -z $identity ]] || sign+=("$@")
# A signature covers what is already signed within it. The host the launcher runs asks for the app's permissions, so it has the app's name.
id=$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")
"${sign[@]}" "$app/Contents/MacOS/"*.dylib
for program in "$app/Contents/MacOS/"*; do
    [[ $program == *.dylib || $program == */"Perception Studio" ]] || "${sign[@]}" --identifier "$id" --entitlements src/studio/entitlements.plist "$program"
done
"${sign[@]}" --entitlements src/studio/entitlements.plist "$app"
codesign --verify --deep --strict "$app"
echo "$identity"
