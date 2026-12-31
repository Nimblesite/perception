#!/usr/bin/env bash
# [DAW-LINUX-INSTALL] Opens the installed Perception Studio on Linux: everything it runs lives beside this launcher,
# and the first launch copies the example song to the user's XDG data folder, keeping later edits.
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
project="codex-version.@extension@"
support="${XDG_DATA_HOME:-$HOME/.local/share}/Perception Studio"
song="$support/$project"
mkdir -p "$support"
[ -e "$song" ] || cp "$root/share/$project" "$song"
if [[ $# -eq 1 && ${1:-} != -* && -f $1 ]]; then
    set -- --song "$1"
fi
exec "$root/bin/ferroui-osprey-native" "$@" \
    --song "$song" \
    --renderer "$root/bin/daw" \
    --note-player "$root/share/notes/note-player.sh" \
    --singer "$root/share/models/singing/sing.sh" \
    --ear "$root/share/models/speech/listen.sh" \
    --machine "$root/share/signal_flow.machine.json" \
    --window "$OSPREY_NATIVE_WINDOW"
