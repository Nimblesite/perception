#!/usr/bin/env bash
# [SYNTH-ADVANCED-NEURAL-INSTRUMENT] Hear a prompt-driven instrument play a track of a project live, on an Apple Silicon Mac.
#   ai-live.sh "rusty bowed metal, one voice" [project] [track] [seconds]
# The first run installs Magenta RealTime 2 small (needs uv and ffmpeg). Later runs start at once.
set -euo pipefail
cd "$(dirname "$0")/../.."
prompt=${1:?say how the instrument should sound} song=${2:-src/studio/tracks/rust-choir.$(bash scripts/project-extension.sh)} track=${3:-0} seconds=${4:-21}
need() { command -v "$1" >/dev/null || { echo "ai-live: $1 is not installed (brew install $2)" >&2; exit 1; }; }
need uv uv && need ffplay ffmpeg && need jq jq
sh src/toolchain/models/install.sh
# shellcheck source=/dev/null
. "${PERCEPTION_MODELS:-$HOME/.cache/perception/models}/sound/settings"
export MODEL_PYTHON="${MODEL_PYTHON_magenta_rt2:?the installer wrote no settings}"
compiler=$(scripts/osprey-compiler.sh)
mkdir -p target/daw
"$compiler" build src/studio/render --memory=arc --quiet -o target/daw/daw
exec bash scripts/make/prompt-take.sh "$song" "$track" "$seconds" "$prompt" live
