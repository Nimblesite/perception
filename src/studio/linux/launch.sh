#!/usr/bin/env bash
# [DAW-LINUX-INSTALL] Opens the installed Perception Studio on Linux: everything it runs lives beside this launcher.
# It opens no song of its own [DAW-PROJECT-START]; a song file or `--song <project>` opens one.
set -euo pipefail
export OSPREY_NATIVE_TITLE="Perception Studio"
export OSPREY_NATIVE_WINDOW="1152x756"
export OSPREY_NATIVE_APPEARANCE="dark"
# [SYNTH-GPU-RULES] Enable GPU synthesis/analysis by default while preserving explicit OSPREY_GPU overrides.
export OSPREY_GPU="${OSPREY_GPU:-auto}"
here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
root=$(cd "$here/.." && pwd)
export OSPREY_NATIVE_APP="$root/lib/libOspreyApp.so"
export PERCEPTION_ADAPTERS="$root/share/models"
if [[ $# -eq 1 && ${1:-} != -* && -f $1 ]]; then
    set -- --song "$1"
fi
exec "$root/bin/ferroui-osprey-native" "$@" \
    --timeline \
    --renderer "$root/bin/daw" \
    --note-player "$root/share/notes/note-player.sh" \
    --singer "$root/share/models/singing/sing.sh" \
    --ear "$root/share/models/speech/listen.sh" \
    --machine "$root/share/signal_flow.machine.json" \
    --window "$OSPREY_NATIVE_WINDOW"
