#!/bin/sh
# [DAW-RENDER-CLOCK] The song's clock waits here: `ask` returns only when the model has made its frames.
#   clock.sh start <take folder> <adapter>    run src/toolchain/models/<adapter>.py on the folder's events.jsonl
#   clock.sh ask <take folder> <frames>       append that many stereo float32 frames to the folder's take.raw
#   clock.sh stop <take folder>
# MODEL_PYTHON_<adapter>, or else MODEL_PYTHON, is the interpreter that has the model's runtime.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
folder=$2
case $1 in
start)
  mkfifo "$folder/in" "$folder/out"
  # Opened read-write, so neither end sees the other close between requests.
  : >"$folder/take.raw"
  python=$(printenv "MODEL_PYTHON_$3" || echo "${MODEL_PYTHON:-python3}")
  (
    "$python" -u "$here/$3.py" 0<>"$folder/in" 1<>"$folder/out" 2>"$folder/log.txt" &
    echo $! >"$folder/pid"
    wait $! || true
    : >"$folder/ended"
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
    [ ! -e "$folder/ended" ] || { kill "$reader" 2>/dev/null || true; exit 3; }
    sleep 0.02
  done
  [ "$(wc -c <"$folder/part.raw")" -eq $(($3 * 8)) ] || exit 4
  cat "$folder/part.raw" >>"$folder/take.raw"
  ;;
stop)
  [ -e "$folder/ended" ] || kill "$(cat "$folder/pid")" 2>/dev/null || true
  rm -f "$folder/in" "$folder/out" "$folder/part.raw"
  ;;
esac
