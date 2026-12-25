#!/bin/sh
# [DAW-RENDER-CLOCK] The song's clock waits here: `ask` returns only when the model has made its frames.
#   clock.sh start <take folder> <adapter>    run src/toolchain/models/<adapter>.py on the folder's events.jsonl
#   clock.sh ask <take folder> <frames>       append that many stereo float32 frames to the folder's take.raw
#   clock.sh stop <take folder>
# MODEL_PYTHON is the interpreter that has the model's runtime.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
folder=$2
case $1 in
start)
  mkfifo "$folder/in" "$folder/out"
  # Opened read-write, so neither end sees the other close between requests.
  nohup "${MODEL_PYTHON:-python3}" -u "$here/$3.py" 0<>"$folder/in" 1<>"$folder/out" 2>"$folder/log.txt" &
  echo $! >"$folder/pid"
  : >"$folder/take.raw"
  ;;
ask)
  adapter=$(cat "$folder/pid")
  if [ -f "$folder/events.jsonl" ]; then
    cat "$folder/events.jsonl" >"$folder/in"
    rm "$folder/events.jsonl"
  fi
  printf '{"event":"render","frames":%d}\n' "$3" >"$folder/in"
  head -c $(($3 * 8)) "$folder/out" >"$folder/part.raw" &
  reader=$!
  while kill -0 "$reader" 2>/dev/null; do
    kill -0 "$adapter" 2>/dev/null || { kill "$reader"; exit 3; }
    sleep 0.02
  done
  [ "$(wc -c <"$folder/part.raw")" -eq $(($3 * 8)) ] || exit 4
  cat "$folder/part.raw" >>"$folder/take.raw"
  ;;
stop)
  if [ -p "$folder/in" ]; then
    kill -0 "$(cat "$folder/pid")" 2>/dev/null && echo '{"event":"stop"}' >"$folder/in" || true
    rm -f "$folder/in" "$folder/out" "$folder/part.raw"
  fi
  ;;
esac
