#!/usr/bin/env bash
# [RELEASE-INSTALLERS] [STUDIO-VST] Packs the "Perception Modular.vst3" that `make _modular-vst3` built into a Windows setup program. It runs in
# MSYS2's UCRT64 shell on Windows, after windows.sh.
# Usage: scripts/installers/vst3-windows.sh <version>   prints the setup program's path
set -euo pipefail
cd "$(dirname "$0")/../.."
version=$1
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "'$version' is not a version such as 1.2.3" >&2; exit 1; }
name="Perception Modular.vst3"
built="target/modular/$name"
library="$built/Contents/x86_64-win/$name"
[[ -s $library ]] || { echo "$library is missing: make _modular-vst3" >&2; exit 1; }
out=target/installers/vst3-windows
plugin="$out/$name"
rm -rf "$out"
mkdir -p "$out"
exec 3>&1 1>&2
cp -R "$built" "$plugin"
# A DAW finds no library beside the plug-in's own, and a user's Windows has none of MinGW's.
# Read from its import table: ldd refuses a library that isn't named .dll.
imports=$(llvm-objdump -p "$library" | awk '/DLL Name:/ { print $3 }' | tr -d '\r')
[[ -n $imports ]] || { echo "vst3-windows.sh: $library names no library at all" >&2; exit 1; }
needs=$(for name in $imports; do [[ ! -e /ucrt64/bin/$name ]] || echo "$name"; done)
[[ -z $needs ]] || { echo "vst3-windows.sh: the plug-in needs libraries Windows lacks: $needs" >&2; exit 1; }
magick src/studio/skins/perception/logo.png -background none -define icon:auto-resize=256,128,64,48,32,16 "$out/modular.ico"
# What the uninstaller removes: exactly these files, then the folders they leave empty.
# shellcheck disable=SC2016 # ${BUNDLE} is for NSIS.
(cd "$plugin" && find . -type f | sed 's|^\./||; s|/|\\|g; s|.*|Delete "${BUNDLE}\\&"|' && find . -mindepth 1 -depth -type d | sed 's|^\./||; s|/|\\|g; s|.*|RMDir "${BUNDLE}\\&"|') > "$out/uninstall.nsh"
setup=$out/Perception-Modular-windows-x64-setup.exe
windows() { cygpath -w "$PWD/$1"; }
MSYS2_ARG_CONV_EXCL='*' makensis -V2 "-DVERSION=$version" "-DPLUGIN=$(windows "$plugin")" "-DLIST=$(windows "$out/uninstall.nsh")" \
    "-DICON=$(windows "$out/modular.ico")" "-DOUT=$(windows "$setup")" "$(windows src/studio/plugin/windows/installer.nsi)"
echo "$setup" >&3
