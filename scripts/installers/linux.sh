#!/usr/bin/env bash
# [DAW-LINUX-INSTALL] Builds Perception Studio's Linux installer (.deb) on 64-bit Linux, on the project
# src/studio/.osprey/build that osprey-pkg has already derived, with osprey-native from Homebrew [DAW-HOST-FERROUI].
# Usage: scripts/installers/linux.sh <version>   prints the .deb package's path
set -euo pipefail
cd "$(dirname "$0")/../.."
version=$1
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "'$version' is not a version such as 1.2.3" >&2; exit 1; }
extension=$(bash scripts/project-extension.sh)
out=target/installers/linux
pkg=$out/pkg
root=$pkg/opt/perception-studio
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
rm -rf "$out"
mkdir -p "$pkg/DEBIAN" "$pkg/usr/bin" "$pkg/usr/share/applications" "$pkg/usr/share/icons/hicolor/512x512/apps" \
    "$root/bin" "$root/lib" "$root/share/notes" "$root/share/models/singing" "$root/share/models/speech"
exec 3>&1 1>&2

# A kit serves one compiler version, scripts/osprey-version, and its kit.json says which.
kit_osprey=$(tr -d '[:space:]v' < scripts/osprey-version)
compiler=$(bash scripts/osprey-compiler.sh)
OSPREY_BIN=$compiler
OSPREY_NATIVE_HOME=${OSPREY_NATIVE_HOME:-$HOME/.osprey/hosts}
OSPREY_CC=${OSPREY_CC:-$(command -v clang || command -v cc)}
OSPREY_AR=${OSPREY_AR:-$(command -v llvm-ar || command -v ar)}
export OSPREY_BIN OSPREY_NATIVE_HOME OSPREY_CC OSPREY_AR
osprey-native hosts add ferroui
kit="$OSPREY_NATIVE_HOME/ferroui/$(osprey-native --version | tr -d '\r' | awk '{print $2}')"
grep -q "\"osprey\": \"$kit_osprey\"" "$kit/kit.json" || { echo "the FerroUI kit is not for osprey $kit_osprey: $(cat "$kit/kit.json")" >&2; exit 1; }

"$compiler" src/studio/.osprey/build --compile --quiet --no-warnings --target=linux-x64 -o "$work/libOspreyApp.a" & p_app=$!
"$compiler" build src/studio/render --memory=arc --quiet -o "$root/bin/daw" & p_daw=$!
wait "$p_app" && wait "$p_daw"
cc -shared -fPIC -o "$root/lib/libOspreyApp.so" \
    -Wl,--whole-archive "$work/libOspreyApp.a" -Wl,--no-whole-archive \
    "$kit/app_shim.c" -lpthread -ldl -lm

install -m 0755 "$kit/bin/ferroui-osprey-native" "$root/bin/ferroui-osprey-native"
install -m 0644 "$kit/lib/libferroui_capi.so" "$root/lib/libferroui_capi.so"
# Every dynamic library resolves before packaging.
for binary in "$root/bin/ferroui-osprey-native" "$root/lib/libferroui_capi.so" "$root/lib/libOspreyApp.so" "$root/bin/daw"; do
    deps=$(ldd "$binary")
    if grep -q 'not found' <<< "$deps"; then
        echo "linux.sh: unresolved library in $binary:" >&2
        echo "$deps" >&2
        exit 1
    fi
done

cp src/osprey/packages/signal_flow/signal_flow.machine.json "src/studio/tracks/codex-version.$extension" "$root/share/"
cp -R src/studio/skins "$root/share/skins"
cp src/toolchain/models/midi/*.{sh,py} "$root/share/notes/"
for part in singing speech; do
    cp "src/toolchain/models/$part/"*.{sh,py} "$root/share/models/$part/"
done
cp src/toolchain/models/*.{sh,py,json} "$root/share/models/"
cp src/toolchain/models/singing/requirements.txt "$root/share/models/singing/"

sed "s/@extension@/$extension/g" src/studio/linux/launch.sh > "$root/bin/perception-studio"
chmod 0755 "$root/bin/perception-studio"
ln -s /opt/perception-studio/bin/perception-studio "$pkg/usr/bin/perception-studio"

if command -v magick >/dev/null 2>&1; then
    magick src/studio/skins/perception/logo.png -resize 512x512 "$pkg/usr/share/icons/hicolor/512x512/apps/perception-studio.png"
else
    convert src/studio/skins/perception/logo.png -resize 512x512 "$pkg/usr/share/icons/hicolor/512x512/apps/perception-studio.png"
fi

cat > "$pkg/usr/share/applications/perception-studio.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Perception Studio
Comment=Transparent modular synth DAW
Exec=/usr/bin/perception-studio %f
Icon=perception-studio
Terminal=false
Categories=AudioVideo;Audio;Music;
StartupWMClass=Perception Studio
DESKTOP
chmod 0644 "$pkg/usr/share/applications/perception-studio.desktop"

installed_kb=$(du -sk "$pkg/opt" "$pkg/usr" | awk '{ s += $1 } END { print s }')
cat > "$pkg/DEBIAN/control" <<CONTROL
Package: perception-studio
Version: $version
Section: sound
Priority: optional
Architecture: amd64
Installed-Size: $installed_kb
Maintainer: Nimblesite Pty Ltd <support@nimblesite.co>
Homepage: https://perceptionsynth.studio/
Depends: libc6, libstdc++6, libgcc-s1, libfontconfig1, libfreetype6
Recommends: zenity, libx11-6, libegl1
Description: Perception Studio modular synth DAW
 Transparent modular synthesizer and digital audio workstation built in Osprey.
CONTROL
chmod 0644 "$pkg/DEBIAN/control"

deb=$out/Perception-Studio-linux-x64.deb
dpkg-deb --build --root-owner-group "$pkg" "$deb"
rm -rf "$pkg"
echo "$deb" >&3
