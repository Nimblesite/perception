#!/bin/sh
# [LIVE-NOTES-CONDUCTOR] Keep every note module of a playing project supplied: a model and its conductor for each track,
# started when a track gets its module, even while the song plays, and again when it asks for another model.
#   note-player.sh <daw> <project> <folder> <from-beat> <beats> <controls>
# NOTE_PYTHON names the Python that has the models' runtimes; what the environment leaves out comes from setup.sh's settings. Each model is one adapter beside this file, by its id.
daw=$1 project=$2 folder=$3 from=$4 beats=$5 controls=$6
here=$(cd "$(dirname "$0")" && pwd)
settings=$HOME/.perception/notes/settings
# shellcheck source=/dev/null
[ -n "${NOTE_PYTHON:-}" ] || [ ! -r "$settings" ] || . "$settings"
# The models end with this process, however it ends.
NOTE_PLAYER=$$
export NOTE_PLAYER NOTES_OSC_PORT NOTES_OSC_TO NOTE_PYTHON MIDI_LLM_GGUF NOTES_CHAT_URL NOTES_CHAT_MODEL NOTES_CHAT_KEY NOTE_ABANDONED_MS
poll_seconds=${NOTE_POLL_SECONDS:-0.5}
stall_ticks=${NOTE_STALL_TICKS:-40}

adapter() {
  case $1 in
    midi-llm) echo midi_llm.py ;;
    chat) echo chat_notes.py ;;
    *) return 1 ;;
  esac
}

refused() {
  printf '{"state":"fault","model":"%s","fault":"%s","ahead":0,"made":0,"late":0,"speed":0}' "$2" "$3" > "$controls.notes.$1.state"
}

# A stopped play may have been cut off before it could end what it started: end it here, and drop what it wrote.
started=$controls.started
if [ -s "$started" ]; then
  while read -r pid; do
    case "$(ps -o args= -p "$pid" 2>/dev/null)" in *"$controls"* | *"$here"*) kill "$pid" ;; esac
  done < "$started"
  for plan in "$controls".notes.*; do : > "$plan"; done
fi
rm -rf "$folder"/notes.??????/
: > "$started"

# Stop these processes for sure: one that is only just starting can lose a signal, so each is told until it has gone.
end() {
  for pid in "$@"; do
    told_times=0
    while kill "$pid" 2>/dev/null; do
      [ "$told_times" -lt 50 ] || { kill -9 "$pid"; break; }
      told_times=$((told_times + 1))
      sleep 0.02
    done
  done
}

# One model for one track, until its conductor ends it. A model that stopped by itself says why on the card.
conduct() {
  track=$1 id=$2
  file=$(adapter "$id") || { refused "$track" "$id" "No model is called $id."; return; }
  pipe=$(mktemp -d "$folder/notes.XXXXXX") || return
  writer='' conductor=''
  # `$!` too: a stop may come before the one just started has its name.
  trap 'end $! $writer $conductor; rm -rf "$pipe"; exit' TERM
  mkfifo "$pipe/events" "$pipe/orders"
  # Every end is opened here, where nothing waits: opening one end waits for the other, for good when its owner has died.
  # Both ways first (3, 4), which never waits, then each end alone (5 to 8), so a side still hears the other close.
  exec 3<>"$pipe/events" 4<>"$pipe/orders"
  exec 5<"$pipe/events" 7<"$pipe/orders"
  exec 6>"$pipe/events" 8>"$pipe/orders" 3>&- 4>&-
  # The sound and the screen come before the model.
  nice -n 10 "${NOTE_PYTHON:-python3}" "$here/$file" <&7 >&6 2> "$pipe/errors" 5<&- 6>&- 7<&- 8>&- &
  writer=$!
  "$daw" "$project" "$folder" "$from" "$beats" notes "$track" "$controls" <&5 >&8 5<&- 6>&- 7<&- 8>&- &
  conductor=$!
  exec 5<&- 6>&- 7<&- 8>&-
  printf '%s\n%s\n' "$writer" "$conductor" >> "$started"
  wait "$conductor"
  conducted=$?
  wait "$writer"
  wrote=$?
  # The one that failed first says why: 141 is a conductor whose model had gone.
  if [ "$conducted" != 0 ] && [ "$conducted" != 141 ]; then refused "$track" "$id" "The notes' conductor stopped with status $conducted."
  elif [ "$wrote" != 0 ]; then refused "$track" "$id" "$(tail -n 1 "$pipe/errors" | tr -d '\042\134')"
  elif [ "$conducted" != 0 ]; then refused "$track" "$id" "The note model stopped."; fi
  rm -rf "$pipe"
}

# Before anything starts, so a stop at any moment ends all of it.
bridge='' running=" " told=
trap 'end $bridge $!; for one in $running; do end "${one#*:}"; done; exit' TERM INT
# [DAW-OSC-PEERS] Other apps talk to the play for as long as it lasts.
"${NOTE_PYTHON:-python3}" "$here/osc_bridge.py" "$controls" &
bridge=$!
echo "$bridge" >> "$started"
still=0 clock="" parent=$(ps -o ppid= -p $$)
# The play is over when its clock says so, or has stood still for twenty seconds. It reads 0 until the song starts, which
# may take minutes when an instrument is made first: until then the play lasts as long as whoever started it.
while [ "$still" -lt "$stall_ticks" ]; do
  now=$(cat "$controls.at" 2>/dev/null)
  [ "$now" = -1 ] && break
  if [ "$now" = 0 ]; then
    [ "$(ps -o ppid= -p $$)" = "$parent" ] || break
  elif [ "$now" = "$clock" ]; then still=$((still + 1)); else still=0 clock=$now; fi
  revision=$(cat "$controls" 2>/dev/null)
  left=" "
  for one in $running; do kill -0 "${one#*:}" 2>/dev/null && left="$left$one "; done
  if [ "$revision" != "$told" ] || [ "$left" != "$running" ]; then
    [ "$revision" = "$told" ] && changed=no || changed=yes
    running=$left
    if wanted=$("$daw" "$project" "$folder" "$from" "$beats" modules "$controls"); then told=$revision; else wanted=; fi
    while read -r track id; do
      case "$running" in *" $track:"*) continue ;; esac
      [ -n "$id" ] || continue
      # One that failed is tried again once something was changed, not over and over.
      [ "$changed" = no ] && grep -q '"state":"fault"' "$controls.notes.$track.state" 2>/dev/null && continue
      conduct "$track" "$id" &
      running="$running$track:$! "
    done <<EOF
$wanted
EOF
  fi
  sleep "$poll_seconds"
done
kill "$bridge" 2>/dev/null
# A model that never answers would hold its conductor for good: what has not ended five seconds after the play is ended here.
patience=10
while [ "$patience" -gt 0 ]; do
  left=
  for one in $running; do kill -0 "${one#*:}" 2>/dev/null && left=yes; done
  [ -n "$left" ] || break
  patience=$((patience - 1))
  sleep "$poll_seconds"
done
for one in $running; do kill "${one#*:}" 2>/dev/null; done
wait
rm -f "$started"
