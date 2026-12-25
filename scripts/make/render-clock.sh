#!/usr/bin/env bash
# [DAW-RENDER-CLOCK] A song with a prompt-driven track renders to the same bytes however slow its model is, reads a
# finished take back, and refuses a model that stops or a name that is a path. render-clock.sh <daw>
set -euo pipefail
daw=$1 song=src/studio/test/render-clock.json out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
fail() { echo "render-clock: $1 [DAW-RENDER-CLOCK]" >&2; exit 1; }
render() { TONE_DELAY_MS=$1 "$daw" "$2" "$out/$3" >"$out/$3.log" || { cat "$out/$3.log"; fail "the $3 render failed"; }; }
render 0 "$song" fast & fast=$!
render 400 "$song" slow & slow=$!
wait "$fast" && wait "$slow"
cmp "$out/fast/song.wav" "$out/slow/song.wav" || fail "a slower model changed the song"
[ "$(wc -c <"$out/fast/song.wav")" -gt 1000000 ] || fail "the song is too short"
grep -q "at 0\.[0-9][0-9]x real time" "$out/slow.log" || fail "the slow render did not say its speed"
touch "$out/before"
render 5000 "$song" slow
[ -z "$(find "$out/slow/models" -name take.raw -newer "$out/before")" ] || fail "a finished take was made again"
cmp "$out/fast/song.wav" "$out/slow/song.wav" || fail "a take read back changed the song"
refused() {
  sed "s|\"maker\": \"tone\"|\"maker\": \"$1\"|" "$song" >"$out/bad.json"
  ! "$daw" "$out/bad.json" "$out/bad" >"$out/bad.log" || fail "\"$1\" was played"
  grep -q "$2" "$out/bad.log" || { cat "$out/bad.log"; fail "\"$1\" was refused without its reason"; }
}
refused "../../../evil" "is not the name of a model"
refused "missing_model" "The AI instrument stopped"
echo "render-clock: same bytes fast and slow, takes kept, bad models refused"
