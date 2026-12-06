#!/usr/bin/env bash
# Builds Perception Studio into the released FerroUI host [DAW-HOST-FERROUI], bundles it as "Perception Studio.app"
# with the Perception logo (skins/perception/logo.png) as its Dock icon, and opens Perception Studio's signal-flow editor.
# The host is ferroui.sh (osprey-native's released FerroUI kit) unless FERROUI_HOST names another; nothing is built from host source [REPO-SPLIT].
#   run.sh            build, bundle and open
#   run.sh --bundle   build and bundle only; prints the bundle's path
#   run.sh --smoke    replay smoke.jsonl through the host without a window
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
host=${FERROUI_HOST:-$here/ferroui.sh}
machine="$repo/src/osprey/packages/signal_flow/signal_flow.machine.json"
if [ "${1:-}" = --smoke ]; then
    exec "$host" --smoke --machine "$machine" --journey "$here/smoke.jsonl"
fi
# [DAW-HOST-FERROUI] The window settings osprey-native's FerroUI host reads.
export OSPREY_NATIVE_TITLE="Perception Studio" OSPREY_NATIVE_WINDOW=1152x756 OSPREY_NATIVE_APPEARANCE=dark
app=$("$host" --bundle "$here/build" "Perception Studio" dev.ospreylang.synth \
    "$here/skins/perception/logo.png" "$machine" | tail -1)
python3 "$repo/src/toolchain/hosts/synth_vst/build.py"
# [DAW-MACOS-INSTALL] Everything the app runs goes inside it, and its launcher finds them beside itself, so the bundle
# works wherever it is copied: the VST worker, the song renderer (make's _daw-renderer), the machine, its skin art and the example project.
cp "$repo/target/vst-worker/osprey-vst-worker" "$repo/target/daw/daw" "$app/Contents/MacOS/"
cp "$machine" "$repo/src/studio/tracks/codex-version.json" "$app/Contents/Resources/"
# The skin art the machine draws as {{assets}}/skins/... (Perception's own copy: the registry can't carry PNGs, osprey-packages#126).
ditto "$here/skins" "$app/Contents/Resources/skins"
bash "$here/launcher.sh" > "$app/Contents/MacOS/Perception Studio"
if [ "${1:-}" = --bundle ]; then
    echo "$app"
    exit 0
fi
open "$app"
