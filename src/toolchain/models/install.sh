#!/bin/sh
# [SYNTH-ADVANCED-NEURAL-INSTRUMENT] Install Magenta RealTime 2 small, a model an AI instrument plays, into
# ~/.cache/perception/models/sound (or PERCEPTION_MODELS). clock.sh reads the settings this writes, however the app was
# started. Needs uv. An Apple Silicon Mac takes the MLX runtime, any other computer the JAX one.
set -eu
home=${PERCEPTION_MODELS:-$HOME/.cache/perception/models}/sound
[ ! -e "$home/settings" ] || exit 0
command -v uv >/dev/null || { echo "The sound models' installer needs uv (brew install uv)." >&2; exit 1; }
export MAGENTA_HOME="$home/magenta"
backend=jax weights=checkpoints
if [ "$(uname -sm)" = "Darwin arm64" ]; then backend=mlx weights=models; fi
uv venv --python 3.12 --allow-existing "$home/venv"
uv pip install --python "$home/venv/bin/python" "magenta-rt[$backend]==3.0.0"
"$home/venv/bin/mrt" models init --download-path "$MAGENTA_HOME/magenta-rt-v3"
"$home/venv/bin/mrt" "$weights" download mrt2_small --download-path "$MAGENTA_HOME/magenta-rt-v3"
cat > "$home/settings" <<S
: "\${MODEL_PYTHON_magenta_rt2:=$home/venv/bin/python}" "\${MAGENTA_HOME:=$MAGENTA_HOME}"
export MODEL_PYTHON_magenta_rt2 MAGENTA_HOME
S
echo "Magenta RealTime 2 is ready: $home"
