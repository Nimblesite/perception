#!/bin/sh
# [LIVE-NOTES-CONDUCTOR] Keep every note module of a playing project supplied: a model and its conductor for each track.
#   note-player.sh <daw> <project.json> <folder> <from-beat> <beats> <controls> <track>...
# NOTE_PYTHON names the Python that has the models' runtimes. Each model is one adapter beside this file, by its id.
daw=$1 project=$2 folder=$3 from=$4 beats=$5 controls=$6
shift 6
here=$(cd "$(dirname "$0")" && pwd)

adapter() {
  case $1 in
    midi-llm) echo midi_llm.py ;;
    chat) echo chat_notes.py ;;
    *) return 1 ;;
  esac
}

# The model the track asks for now: the newest published settings, or the project's own.
model() {
  revision=$(cat "$controls" 2>/dev/null || echo 1)
  { tail -n +3 "$controls.$((revision % 2))" 2>/dev/null; cat "$project"; } | jq -rn --argjson at "$1" 'first(inputs | .tracks[$at].players) | .[0].model // empty'
}

refused() {
  printf '{"state":"fault","model":"%s","fault":"%s","ahead":0,"made":0,"late":0,"speed":0}' "$2" "$3" > "$controls.notes.$1.state"
}

conduct() {
  track=$1
  while [ -f "$controls" ]; do
    id=$(model "$track")
    if [ -z "$id" ]; then sleep 0.5; continue; fi
    file=$(adapter "$id") || { refused "$track" "$id" "No model is called $id."; sleep 1; continue; }
    pipe=$(mktemp -d "$folder/notes.XXXXXX") || return 1
    mkfifo "$pipe/events" "$pipe/orders"
    "${NOTE_PYTHON:-python3}" "$here/$file" < "$pipe/orders" > "$pipe/events" 2> "$pipe/errors" &
    writer=$!
    # Each side opens the orders first: a pipe opens only once both its ends do.
    "$daw" "$project" "$folder" "$from" "$beats" notes "$track" "$controls" > "$pipe/orders" < "$pipe/events"
    kill "$writer" 2>/dev/null
    wait "$writer" 2>/dev/null
    why=$(tail -n 1 "$pipe/errors" | tr -d '\042\134')
    rm -rf "$pipe"
    # A model that stopped by itself says why on the card, and is tried again soon.
    if [ -f "$controls" ] && [ "$(model "$track")" = "$id" ]; then refused "$track" "$id" "${why:-The note model stopped.}"; sleep 2; fi
  done
}

trap 'trap - TERM; kill 0' TERM INT
for track; do conduct "$track" & done
wait
