#!/bin/sh
# [LIVE-NOTES-MODELS] Install what the AI notes module runs on: a Python with the models' runtime, and MIDI-LLM's weights
# (1 GB, Llama 3.2 Community License). note-player.sh reads the settings this writes, however the app was started.
#   setup.sh [home]      home defaults to ~/.perception/notes
set -eu
home=${1:-$HOME/.perception/notes}
weights=$home/midi-llm_llama-3.2-1b-q4_k_m.gguf
source=https://huggingface.co/rhymeswithlion/MIDI-LLM_Llama-3.2-1B-Q4_K_M-GGUF/resolve/4dcad20158b5052a15ea0079c71acb2334b42685/midi-llm_llama-3.2-1b-q4_k_m.gguf
sha256=e87ff13c32eadbb1ff30944f781ba6d9e3ef21df68b07363c30d12b53752da6a
mkdir -p "$home"
python3 -m venv "$home/venv"
"$home/venv/bin/pip" install --quiet "numpy==2.5.5" "llama-cpp-python==0.3.38"
[ -s "$weights" ] || curl --fail --location --output "$weights" "$source"
"$home/venv/bin/python" - "$weights" "$sha256" <<'P' || { rm -f "$weights"; echo "The weights are not the pinned file." >&2; exit 1; }
import hashlib, sys
with open(sys.argv[1], "rb") as file:
    sys.exit(hashlib.file_digest(file, "sha256").hexdigest() != sys.argv[2])
P
cat > "$home/settings" <<S
NOTE_PYTHON='$home/venv/bin/python'
MIDI_LLM_GGUF='$weights'
S
echo "AI notes are ready: $home"
