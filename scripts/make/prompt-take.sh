#!/usr/bin/env bash
# [SYNTH-ADVANCED-NEURAL] Play one track of a project on a prompt-driven instrument, into a WAV or the speakers.
#   prompt-take.sh <project.json> <track> <seconds> <prompt> <out.wav|live> [adapter options]
# MODEL names the adapter (default magenta_rt2.py), MODEL_PYTHON the interpreter that has its runtime.
set -euo pipefail
project=$1 track=$2 seconds=$3 prompt=$4 out=$5
shift 5
root=$(cd "$(dirname "$0")/../.." && pwd)
say() {
  "$root/target/daw/daw" "$project" "$root/target/prompt" 0 0 context "$track"
  jq -cn --arg text "$prompt" '{event: "prompt", text: $text, seed: 0}'
  # A quarter second at a time, so a reader hears the first sound early.
  for _ in $(seq $((seconds * 4))); do echo '{"event":"render","frames":12000}'; done
}
play() {
  local pcm=(-hide_banner -loglevel error -f f32le -ar 48000 -ch_layout stereo -i -)
  if [ "$out" = live ]; then ffplay -nodisp -autoexit "${pcm[@]}"; else ffmpeg -y "${pcm[@]}" -c:a pcm_f32le "$out"; fi
}
mkdir -p "$root/target/prompt"
say | "${MODEL_PYTHON:-python3}" "$root/src/toolchain/models/${MODEL:-magenta_rt2.py}" "$@" | play
