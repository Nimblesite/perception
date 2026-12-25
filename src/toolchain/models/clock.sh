#!/bin/sh
# [DAW-RENDER-CLOCK] The song's clock waits here: `ask` returns only when the model has made its frames.
#   clock.sh start <take folder> <adapter>    run src/toolchain/models/<adapter>.py on the folder's events.jsonl
#   clock.sh ask <take folder> <frames>       append that many stereo float32 frames to the folder's take.raw
#   clock.sh stop <take folder>               end the model; returns once it has gone
# MODEL_PYTHON_<adapter>, or else MODEL_PYTHON, is the interpreter that has the model's runtime; what the environment
# leaves out comes from install.sh's settings, however the app was started.
# The model never outlives CALLER_PID, the program playing the song: a stopped play is killed and cannot say stop.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
folder=$2
case $1 in
start)
  settings=${PERCEPTION_MODELS:-$HOME/.cache/perception/models}/sound/settings
  # shellcheck source=/dev/null
  [ -n "${MODEL_PYTHON:-}" ] || [ ! -r "$settings" ] || . "$settings"
  export PYTHONDONTWRITEBYTECODE=1
  mkfifo "$folder/in" "$folder/out"
  : >"$folder/take.raw"
  : >"$folder/ended"
  python=$(printenv "MODEL_PYTHON_$3" || echo "${MODEL_PYTHON:-python3}")
  (
    # Kept open, so a folder made again for another play is never told that this model ended.
    exec 3>>"$folder/ended"
    # Opened read-write, so neither end sees the other close between requests.
    "$python" -u "$here/$3.py" 0<>"$folder/in" 1<>"$folder/out" 2>"$folder/log.txt" 3>&- &
    model=$! asked=0
    while kill -0 "$model" 2>/dev/null; do
      if [ -e "$folder/stop" ] || { [ "${CALLER_PID:-0}" -gt 1 ] && ! kill -0 "$CALLER_PID" 2>/dev/null; }; then
        # Two seconds to end by itself.
        if [ "$asked" -lt 10 ]; then kill "$model" 2>/dev/null || true; else kill -9 "$model" 2>/dev/null || true; fi
        asked=$((asked + 1))
      fi
      sleep 0.2
    done
    echo ended >&3
  ) </dev/null >/dev/null 2>&1 &
  ;;
ask)
  {
    if [ -f "$folder/events.jsonl" ]; then
      cat "$folder/events.jsonl" >"$folder/in"
      rm "$folder/events.jsonl"
    fi
    printf '{"event":"render","frames":%d}\n' "$3" >"$folder/in"
    exec head -c $(($3 * 8)) "$folder/out" >"$folder/part.raw"
  } &
  reader=$!
  while kill -0 "$reader" 2>/dev/null; do
    # A model that has stopped never answers.
    [ ! -s "$folder/ended" ] || { kill "$reader" 2>/dev/null || true; exit 3; }
    sleep 0.02
  done
  [ "$(wc -c <"$folder/part.raw")" -eq $(($3 * 8)) ] || exit 4
  cat "$folder/part.raw" >>"$folder/take.raw"
  ;;
stop)
  # A take read back whole has no model.
  [ -e "$folder/in" ] || exit 0
  : >"$folder/stop"
  waited=0
  while [ ! -s "$folder/ended" ] && [ "$waited" -lt 25 ]; do
    sleep 0.2
    waited=$((waited + 1))
  done
  rm -f "$folder/in" "$folder/out" "$folder/part.raw" "$folder/stop"
  ;;
esac
