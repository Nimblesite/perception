#!/usr/bin/env bash
# Builds Perception Studio into the released FerroUI host [DAW-HOST-FERROUI], bundles it as "Perception Studio.app"
# with the Perception logo (skins/perception/logo.png) as its Dock icon, and opens Perception Studio's signal-flow editor.
# The host is ferroui.sh (osprey-native's released FerroUI kit) unless FERROUI_HOST names another; nothing is built from host source [REPO-SPLIT].
#   run.sh            build, bundle and open
#   run.sh --bundle   build and bundle only; prints the bundle's path
#   run.sh --app      compile the app into its host only, unless nothing it reads has changed [BUILD-UNCHANGED]
#   run.sh --smoke    replay smoke.jsonl through the host without a window
#   run.sh --goldens         run every Studio golden journey headless and diff against goldens/ferroui
#   run.sh --update-goldens  regenerate every Studio golden in goldens/ferroui
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
host=${FERROUI_HOST:-$here/ferroui.sh}
# A kit serves one compiler version [REPO-SPLIT-HOSTS]: osprey-native 0.14.1's FerroUI kit targets
# osprey 0.46.3 (Nimblesite/osprey-native#124), while the audio renderer uses scripts/osprey-version.
kit_tag=""
[ "$(osprey-native --version 2>/dev/null | awk '{print $2}')" = "0.14.1" ] && kit_tag="v0.46.3"
compiler=$(OSPREY_TAG="$kit_tag" bash "$repo/scripts/osprey-compiler.sh")
export OSPREY_REAL="$compiler" OSPREY_BIN="$repo/scripts/osprey-once.sh" PATH="${compiler%/*}:$PATH"
machine="$repo/src/osprey/packages/signal_flow/signal_flow.machine.json"
if [ "${1:-}" = --smoke ]; then
    exec "$host" --smoke --machine "$machine" --journey "$here/smoke.jsonl"
fi
# [DAW-HOST-FERROUI] [STUDIO-GOLDENS] Every Studio golden journey (Patch editor, Timeline, Mix, dialogs, keymaps,
# and all projects in src/studio/tracks) verified against goldens/ferroui with one build.
if [ "${1:-}" = --goldens ] || [ "${1:-}" = --update-goldens ]; then
    flag=()
    [ "${1:-}" = --update-goldens ] && flag=(--update)
    # Our own ferroui.sh would fetch the kit and rebuild the app inside every journey's private HOME: use the built host.
    if [ -n "${FERROUI_HOST:-}" ] && [ "$FERROUI_HOST" != "$here/ferroui.sh" ]; then
        exec node "$repo/scripts/make/studio-goldens.mjs" "$FERROUI_HOST" ${flag[@]+"${flag[@]}"}
    fi
    (cd "$here" && osprey-native build --host ferroui >/dev/null)
    ver=$(osprey-native --version | awk '{print $2}')
    bin="${OSPREY_NATIVE_HOME:-$HOME/.osprey}/hosts/ferroui/$ver/bin/ferroui-osprey-native"
    OSPREY_NATIVE_APP="$here/build/native/ferroui/libOspreyApp.dylib" \
        exec node "$repo/scripts/make/studio-goldens.mjs" "$bin" ${flag[@]+"${flag[@]}"}
fi
# [DAW-HOST-FERROUI] The window settings osprey-native's FerroUI host reads.
export OSPREY_NATIVE_TITLE="Perception Studio" OSPREY_NATIVE_WINDOW=1152x756 OSPREY_NATIVE_APPEARANCE=dark
app="$here/build/Perception Studio.app"
settings="$compiler $host $(osprey-native --version 2>/dev/null) $OSPREY_NATIVE_TITLE $OSPREY_NATIVE_WINDOW $OSPREY_NATIVE_APPEARANCE"
"$repo/scripts/unless-unchanged.sh" studio-app "$app/Contents/Info.plist" "$settings" \
    "$here"/osprey.* "$here/ferroui.sh" "$here/skins/perception/logo.png" "$repo/src/synth/src" "$repo/src/osc/src" "$repo/src/osprey/packages" -- \
    "$host" --bundle "$here/build" "Perception Studio" dev.ospreylang.synth "$here/skins/perception/logo.png" "$machine" >&2
[ "${1:-}" != --app ] || exit 0
python3 "$repo/src/toolchain/hosts/synth_vst/build.py"
# [DAW-MACOS-INSTALL] Everything the app runs goes inside it, and its launcher finds them beside itself, so the bundle
# works wherever it is copied: the VST worker, the song renderer (make's _daw-renderer), the machine, its skin art and the example project.
cp "$repo/target/vst-worker/osprey-vst-worker" "$repo/target/daw/daw" "$app/Contents/MacOS/"
cp "$machine" "$repo/src/studio/tracks/codex-version.$(bash "$repo/scripts/project-extension.sh")" "$app/Contents/Resources/"
# The skin art the machine draws as {{assets}}/skins/... (Perception's own copy: the registry can't carry PNGs, osprey-packages#126).
rm -rf "$app/Contents/Resources/skins"
ditto "$here/skins" "$app/Contents/Resources/skins"
# [LIVE-NOTES-CONDUCTOR] The note models' player and its adapters.
mkdir -p "$app/Contents/Resources/notes"
cp "$repo/src/toolchain/models/midi/"*.{sh,py} "$app/Contents/Resources/notes/"
# [SINGING-ADAPTER] [PROMPT-VOICE-LISTENER] The singer and the listener, laid out as in the repository: they share events.py.
# macOS opens the microphone only for an app that says why it wants it.
for part in singing speech; do
    mkdir -p "$app/Contents/Resources/models/$part"
    cp "$repo/src/toolchain/models/$part/"*.{sh,py} "$app/Contents/Resources/models/$part/"
done
# [SYNTH-ADVANCED-NEURAL-INSTRUMENT] The sound models' adapters and manifests, which Studio and the renderer both read.
cp "$repo/src/toolchain/models/"*.{sh,py,json} "$app/Contents/Resources/models/"
cp "$repo/src/toolchain/models/singing/requirements.txt" "$app/Contents/Resources/models/singing/"
plutil -replace NSMicrophoneUsageDescription -string "Perception Studio listens while you talk to its prompt box." "$app/Contents/Info.plist"
bash "$here/launcher.sh" > "$app/Contents/MacOS/Perception Studio"
if [ "${1:-}" = --bundle ]; then
    echo "$app"
    exit 0
fi
open "$app"
