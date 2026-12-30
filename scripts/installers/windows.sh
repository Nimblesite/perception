#!/usr/bin/env bash
# [DAW-WINDOWS-INSTALL] Builds Perception Studio's Windows installer. It runs in MSYS2's UCRT64 shell on Windows, on the
# project src/studio/.osprey/build that osprey-pkg has already derived (it cannot on Windows: osprey-packages#127), with
# osprey-native from scoop [DAW-HOST-FERROUI].
# Usage: scripts/installers/windows.sh <version>   prints the setup program's path
set -euo pipefail
cd "$(dirname "$0")/../.."
version=$1
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "'$version' is not a version such as 1.2.3" >&2; exit 1; }
out=target/installers/windows
app=$out/app
rm -rf "$out"
mkdir -p "$app"
exec 3>&1 1>&2

osprey-native hosts add ferroui
kit=$(cygpath -u "${OSPREY_NATIVE_HOME:-$USERPROFILE/.osprey}")/hosts/ferroui/$(osprey-native --version | tr -d '\r' | awk '{print $2}')
# A kit serves one compiler version, and its kit.json names it.
kit_osprey=$(tr -d '\r' < "$kit/kit.json" | sed -n 's/^  "osprey": "\(.*\)",*$/\1/p')
compiler=$(OSPREY_TAG="v$kit_osprey" bash scripts/osprey-compiler.sh)
"$compiler" build src/studio/.osprey/build --target=windows-x64 --no-warnings -o "$(cygpath -m "$PWD/$app/app.dll")"
"$(bash scripts/osprey-compiler.sh)" build src/studio/render --memory=arc --quiet -o "$(cygpath -m "$PWD/$app/daw.exe")"
cp "$kit/bin/ferroui_capi.dll" "$app/"
cp "$kit/bin/ferroui-osprey-native.exe" "$app/Perception Studio.exe"
# The MinGW libraries the two programs load; Windows has the rest.
for built in "$app/app.dll" "$app/daw.exe"; do
    ldd "$built" | awk '$3 ~ /^\/ucrt64\// { print $3 }'
done | sort -u | while read -r library; do cp "$library" "$app/"; done
cp src/osprey/packages/signal_flow/signal_flow.machine.json src/studio/tracks/codex-version.json src/studio/windows/launch.cmd "$app/"
cp -R src/studio/skins "$app/skins"
unix2dos -q "$app/launch.cmd"
magick src/studio/skins/perception/logo.png -background none -define icon:auto-resize=256,128,64,48,32,16 "$app/Perception Studio.ico"
# Both are console programs: marked as windowed ones, they open no black window.
python3 - "$app/Perception Studio.exe" "$app/daw.exe" <<'PY'
import struct
import sys

for path in sys.argv[1:]:
    with open(path, "r+b") as program:
        data = program.read()
        header = struct.unpack_from("<I", data, 0x3C)[0]
        subsystem = header + 24 + 68
        if data[header : header + 4] != b"PE\0\0" or struct.unpack_from("<H", data, subsystem)[0] not in (2, 3):
            raise SystemExit(f"{path} is not a Windows program")
        program.seek(subsystem)
        program.write(struct.pack("<H", 2))
PY
# What the uninstaller removes: exactly these files, then the folders they leave empty.
# shellcheck disable=SC2016 # $INSTDIR is for NSIS.
(cd "$app" && find . -type f | sed 's|^\./||; s|/|\\|g; s|.*|Delete "$INSTDIR\\&"|' && find . -mindepth 1 -depth -type d | sed 's|^\./||; s|/|\\|g; s|.*|RMDir "$INSTDIR\\&"|') > "$out/uninstall.nsh"
setup=$out/Perception-Studio-windows-x64-setup.exe
windows() { cygpath -w "$PWD/$1"; }
MSYS2_ARG_CONV_EXCL='*' makensis -V2 "-DVERSION=$version" "-DAPP=$(windows "$app")" "-DLIST=$(windows "$out/uninstall.nsh")" "-DOUT=$(windows "$setup")" "$(windows src/studio/windows/installer.nsi)"
echo "$setup" >&3
