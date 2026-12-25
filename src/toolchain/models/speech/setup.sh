#!/bin/sh
# [PROMPT-VOICE-LISTENER] Fetch Studio's speech to text once, about 660 MB, into SPEECH_HOME (~/.perception-studio/speech).
# After that everything runs on this machine. Needs curl, Python 3.10 or newer, and on Linux PortAudio (libportaudio2).
# Model: NVIDIA Nemotron Speech Streaming 0.6b, under NVIDIA's open model licence: https://huggingface.co/nvidia/nemotron-speech-streaming-en-0.6b
# Runtime: sherpa-onnx, Apache-2.0: https://github.com/k2-fsa/sherpa-onnx. Any of its streaming transducers can replace model/.
set -eu
home=${SPEECH_HOME:-$HOME/.perception-studio/speech}
source=https://huggingface.co/csukuangfj2/sherpa-onnx-nemotron-speech-streaming-en-0.6b-560ms-int8-2026-04-25/resolve/52056fdc070914a48dcd68b31b44d6a6f5b85902
mkdir -p "$home/model"

sum() { if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }

# A file is used only if it is the one that was tested.
fetch() {
  file=$home/model/$1
  [ -f "$file" ] && [ "$(sum "$file")" = "$2" ] && return
  curl -fsSL -o "$file.part" "$source/$1"
  [ "$(sum "$file.part")" = "$2" ] || { rm -f "$file.part"; echo "$1 is not the file this was tested with." >&2; exit 1; }
  mv "$file.part" "$file"
}

fetch encoder.int8.onnx 7d932213491ad355c6e5576705dc3494731a52af87d7a1b954559340147909d8
fetch decoder.int8.onnx 0be9702c2f427a2b6bb241d298e0d3836a558de1f5b9fd3018f1cce6e2b3fa98
fetch joiner.int8.onnx a35eac38a22ebceb04d230ed7afe0d68f446ba6914a036b97f14fece95967e23
fetch tokens.txt dc0b4584ab2e4ddbf888425c076c61b736e7356a015250db7d307e6f1a8188ff

[ -x "$home/python/bin/python3" ] || python3 -m venv "$home/python"
"$home/python/bin/pip" install -q sherpa-onnx==2.0.4 sherpa-onnx-core==2.0.4 sounddevice==0.5.6 numpy
echo "Speech to text is ready in $home. Start Studio with --ear $(cd "$(dirname "$0")" && pwd)/listen.sh"
