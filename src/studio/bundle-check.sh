#!/usr/bin/env bash
# [DAW-MACOS-INSTALL] [DAW-HOST-FERROUI] Checks the "Perception Studio.app" that run.sh --bundle built with osprey-native's
# released FerroUI kit: a launchable application named Perception Studio, the Perception Studio logo as its Dock icon, and
# a launcher that, wherever the bundle is copied, runs only what is inside it (host, machine and its skin art, song renderer, VST worker),
# copies the example project into Application Support on first launch and keeps the user's edits to it after.
# usage: bundle-check.sh <Perception Studio.app>
set -euo pipefail
bundle=${1:?usage: bundle-check.sh <Perception Studio.app>}
repo=$(cd "$(dirname "$0")/../.." && pwd)
extension=$(bash "$repo/scripts/project-extension.sh")
contents="$bundle/Contents"
plist="$contents/Info.plist"
# Normalised (TMPDIR ends in /), so paths compare equal to those the launcher resolves.
work=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/bundle-check.XXXXXX")" && pwd)
trap 'rm -rf "$work"' EXIT
fail() { echo "bundle-check: $*" >&2; exit 1; }
plutil -lint "$plist" >/dev/null || fail "$plist is not a valid property list"
value() { /usr/libexec/PlistBuddy -c "Print :$1" "$plist"; }
[[ $(value CFBundlePackageType) == APPL ]] || fail "CFBundlePackageType is not APPL"
[[ $(value CFBundleName) == "Perception Studio" ]] || fail "CFBundleName is not Perception Studio"
[[ $(value CFBundleIdentifier) == dev.ospreylang.synth ]] || fail "CFBundleIdentifier is not dev.ospreylang.synth"
[[ -x "$contents/MacOS/$(value CFBundleExecutable)" ]] || fail "the launcher $(value CFBundleExecutable) is not executable"
# The 1024px Dock icon is the Perception logo, compared pixel for pixel with PNG metadata normalised.
# CFBundleIconFile may leave out the .icns extension, as macOS allows.
icon=$(value CFBundleIconFile)
iconutil -c iconset "$contents/Resources/${icon%.icns}.icns" -o "$work/icon.iconset"
sips -s format bmp "$repo/src/studio/skins/perception/logo.png" --out "$work/logo.bmp" >/dev/null
sips -s format bmp "$work/icon.iconset/icon_512x512@2x.png" --out "$work/icon.bmp" >/dev/null
cmp -s "$work/logo.bmp" "$work/icon.bmp" || fail "the Dock icon is not the Perception Studio logo"
# A copy in another folder, its host swapped for one that prints the arguments it was given, one per line, then the
# window settings it was launched with.
moved="$work/Applications/Perception Studio.app"
mkdir -p "$work/Applications" && ditto "$bundle" "$moved"
cat > "$moved/Contents/MacOS/ferroui-osprey-native" <<'HOST'
#!/usr/bin/env bash
printf '%s\n' "$@" "title=$OSPREY_NATIVE_TITLE" "window=$OSPREY_NATIVE_WINDOW" "appearance=$OSPREY_NATIVE_APPEARANCE" "adapters=$PERCEPTION_ADAPTERS" "gpu=$OSPREY_GPU"
HOST
launcher=$(value CFBundleExecutable)
# One launch of the copy, from /, with a home of its own; a launch that runs a real host is stopped after 30 s and fails.
launched() {
    (cd / && HOME="$work/home" "$moved/Contents/MacOS/$launcher" "$@") &
    local pid=$! watchdog
    (sleep 30 && kill "$pid" 2>/dev/null) & watchdog=$!
    wait "$pid" || fail "the launcher did not run the bundle's own host"
    kill "$watchdog" 2>/dev/null || true
}
# The value after the first `flag` in the arguments a launch gave the host.
after() { awk -v flag="$1" 'found { print; exit } $0 == flag { found = 1 }' "$2"; }
song="$work/home/Library/Application Support/Perception Studio/codex-version.$extension"
launched > "$work/first"
cmp -s "$repo/src/studio/tracks/codex-version.$extension" "$song" || fail "the first launch did not copy the example project"
[[ $(after --song "$work/first") == "$song" ]] || fail "the app did not open the example project in Application Support"
[[ $(after --machine "$work/first") == "$moved/Contents/Resources/signal_flow.machine.json" && -r "$moved/Contents/Resources/signal_flow.machine.json" ]] ||
    fail "the machine is not the bundle's own"
[[ "window=$(after --window "$work/first")" == "$(grep '^window=' "$work/first")" ]] || fail "the app is not told the size its window opens at"
for tool in renderer:daw vst-worker:osprey-vst-worker; do
    [[ $(after "--${tool%%:*}" "$work/first") == "$moved/Contents/MacOS/${tool#*:}" && -x "$moved/Contents/MacOS/${tool#*:}" ]] ||
        fail "--${tool%%:*} is not the bundle's own ${tool#*:}"
done
[[ $(after --note-player "$work/first") == "$moved/Contents/Resources/notes/note-player.sh" && -r "$moved/Contents/Resources/notes/note_model.py" ]] ||
    fail "--note-player is not the bundle's own"
for tool in singer:singing/sing.sh ear:speech/listen.sh; do
    [[ $(after "--${tool%%:*}" "$work/first") == "$moved/Contents/Resources/models/${tool#*:}" && -r "$moved/Contents/Resources/models/${tool#*:}" ]] ||
        fail "--${tool%%:*} is not the bundle's own ${tool#*:}"
done
# [SYNTH-ADVANCED-NEURAL-INSTRUMENT] Every sound model of the repository is in the bundle, and the renderer plays one from there.
grep -qxF "adapters=$moved/Contents/Resources/models" "$work/first" || fail "the app is not told where its sound models are"
for file in "$repo/src/toolchain/models/"*.{sh,py,json}; do
    cmp -s "$file" "$moved/Contents/Resources/models/${file##*/}" || fail "the sound models' ${file##*/} is not in the bundle"
done
(cd / && PERCEPTION_ADAPTERS="$moved/Contents/Resources/models" "$moved/Contents/MacOS/daw" "$repo/src/studio/test/render-clock.$extension" "$work/song") > "$work/song.log" ||
    { cat "$work/song.log"; fail "the bundle's renderer cannot play an AI instrument"; }
[[ -n $(value NSMicrophoneUsageDescription) ]] || fail "the app does not say why it wants the microphone"
# Every skin image the machine draws ({{assets}}/skins/...) is in the bundle beside it, and not empty.
missing=$(grep -o '{{assets}}/[^"]*' "$moved/Contents/Resources/signal_flow.machine.json" | sort -u |
    while IFS= read -r asset; do [[ -s "$moved/Contents/Resources/${asset#'{{assets}}/'}" ]] || echo "$asset"; done)
[[ -z $missing ]] || fail "the bundle lacks the machine's skin images: ${missing//$'\n'/ }"
# [DAW-HOST-FERROUI] [SYNTH-GPU-RULES] The window is titled Perception Studio, at the design's size, dark, GPU auto.
for setting in "title=Perception Studio" window=1152x756 appearance=dark gpu=auto; do
    grep -qxF "$setting" "$work/first" || fail "the host was not launched with $setting"
done
OSPREY_GPU=host launched > "$work/host-gpu"
grep -qxF "gpu=host" "$work/host-gpu" || fail "explicit OSPREY_GPU=host was overwritten"
outside=$(grep '^/' "$work/first" | grep -v -F -e "$moved/" -e "$song" || true)
[[ -z $outside ]] || fail "the launcher runs files outside its bundle: $outside"
printf 'kept\n' > "$song"
launched > /dev/null
[[ $(cat "$song") == kept ]] || fail "a launch replaced the user's edited project"
launched --song "/elsewhere.$extension" > "$work/explicit"
[[ $(after --song "$work/explicit") == "/elsewhere.$extension" ]] || fail "--song did not open the chosen project"
echo "bundle-check: $bundle ok"
