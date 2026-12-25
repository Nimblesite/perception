#!/usr/bin/env bash
# [SYNTH-ADVANCED-NEURAL-INSTRUMENT] Hear a prompt-driven instrument play a track of a project live, on an Apple Silicon Mac.
#   ai-live.sh "rusty bowed metal, one voice" [project.json] [track] [seconds]
# The first run installs Magenta RealTime 2 small into target/models (needs uv and ffmpeg). Later runs start at once.
set -euo pipefail
cd "$(dirname "$0")/../.."
prompt=${1:?say how the instrument should sound} song=${2:-src/studio/tracks/rust-choir.json} track=${3:-0} seconds=${4:-21}
need() { command -v "$1" >/dev/null || { echo "ai-live: $1 is not installed (brew install $2)" >&2; exit 1; }; }
need uv uv && need ffplay ffmpeg && need jq jq
backend=jax
[ "$(uname -sm)" != "Darwin arm64" ] || backend=mlx
export MAGENTA_HOME=$PWD/target/models/magenta MODEL_PYTHON=$PWD/target/models/venv/bin/python
if [ ! -e target/models/ready ]; then
  uv venv --python 3.12 --allow-existing target/models/venv
  uv pip install --python "$MODEL_PYTHON" "magenta-rt[$backend]==3.0.0"
  mrt=("$PWD/target/models/venv/bin/mrt")
  "${mrt[@]}" models init --download-path "$MAGENTA_HOME/magenta-rt-v3"
  if [ "$backend" = mlx ]; then "${mrt[@]}" models download mrt2_small --download-path "$MAGENTA_HOME/magenta-rt-v3"; else "${mrt[@]}" checkpoints download mrt2_small --download-path "$MAGENTA_HOME/magenta-rt-v3"; fi
  touch target/models/ready
fi
compiler=$(scripts/osprey-compiler.sh)
mkdir -p target/daw
"$compiler" build src/studio/render --memory=arc --quiet -o target/daw/daw
exec bash scripts/make/prompt-take.sh "$song" "$track" "$seconds" "$prompt" live
