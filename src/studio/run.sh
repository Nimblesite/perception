#!/usr/bin/env bash
# Builds Perception Studio into the released FerroUI host [DAW-HOST-FERROUI], bundles it as "Perception Studio.app"
# with the Perception Studio logo as its Dock icon, and opens Perception Studio's signal-flow editor.
# FERROUI_HOST names the released FerroUI host (the osprey-native release); nothing is built from host source [REPO-SPLIT].
#   run.sh            build, bundle and open
#   run.sh --bundle   build and bundle only; prints the bundle's path
#   run.sh --smoke    replay smoke.jsonl through the host without a window
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
host=${FERROUI_HOST:?FERROUI_HOST must name the released FerroUI host [DAW-HOST-FERROUI]}
machine="$repo/src/osprey/packages/signal_flow/signal_flow.machine.json"
mkdir -p "$here/build"
"${OSPREY_BIN:-osprey}" "$here" --compile --target=macos -o "$here/build/libOspreyApp.a"
export OSPREY_NATIVE_APP_DIR="$here/build"
if [ "${1:-}" = --smoke ]; then
    exec "$host" --smoke --machine "$machine" --journey "$here/smoke.jsonl"
fi
export OSPREY_FERROUI_APP_NAME=synth OSPREY_FERROUI_TITLE="Perception Studio" OSPREY_FERROUI_WINDOW=1152x756 OSPREY_FERROUI_LIGHTS=16,18
app=$("$host" --bundle "$here/build" "Perception Studio" dev.ospreylang.synth \
    "$repo/src/osprey/packages/signal_flow/skins/prism/logo.png" "$machine" | tail -1)
python3 "$repo/src/toolchain/hosts/synth_vst/build.py"
python3 - "$app" "$repo/target/vst-worker/osprey-vst-worker" <<'BUNDLE_WORKER'
import json
import pathlib
import shutil
import sys
folder = pathlib.Path(sys.argv[1]) / "Contents/MacOS"
shutil.copy2(sys.argv[2], folder / "osprey-vst-worker")
(folder / "osprey-arguments.json").write_text(json.dumps(["--vst-worker", "${RESOURCES}/osprey-vst-worker"]))
BUNDLE_WORKER
if [ "${1:-}" = --bundle ]; then
    echo "$app"
    exit 0
fi
open "$app"
