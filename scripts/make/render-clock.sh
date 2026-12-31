#!/usr/bin/env bash
# [DAW-RENDER-CLOCK] A song with a prompt-driven track renders to the same bytes however slow its model is, reads a
# finished take back, turns a setting on the frame of its beat [SYNTH-ADVANCED-NEURAL-SETTINGS], and refuses a model that
# stops, a name that is a path or a setting the model does not have. render-clock.sh <daw>
set -euo pipefail
extension=$(bash scripts/project-extension.sh)
daw=$1 song=src/studio/test/render-clock.$extension out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
fail() { echo "render-clock: $1 [DAW-RENDER-CLOCK]" >&2; exit 1; }
# [DAW-PROJECT] Finder starts outside the checkout. Open Song still has to find the eight recordings Phosphor Drift plays.
renderer="$(cd "$(dirname "$daw")" && pwd)/$(basename "$daw")"
project="$PWD/src/studio/tracks/phosphor-drift.$extension"
(cd / && "$renderer" "$project" "$out/finder" 92 4) || fail "bar 24 could not play outside the checkout"
test -s "$out/finder/piece.wav" || fail "bar 24 produced no audio"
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
# The song turns the level down on beat 2, which is frame 60,000 and byte 480,000 of the take; without that move the take is the same up to there.
sed 's|{"beat": 2.0, "key": "level", "value": 0.05}||' "$song" >"$out/still.$extension"
render 0 "$out/still.$extension" still
turned=$(cmp "$out"/still/models/*/take.raw "$out"/fast/models/*/take.raw | sed -E 's/.*(byte|char) ([0-9]+),.*/\2/') || true
[ "${turned:-0}" -gt 480000 ] && [ "$turned" -le 480016 ] || fail "a setting was turned at byte ${turned:-none}, not on its beat"
refused() {
  sed "s|\"$3\": \"$4\"|\"$3\": \"$1\"|" "$song" >"$out/bad.$extension"
  ! "$daw" "$out/bad.$extension" "$out/bad" >"$out/bad.log" || fail "\"$1\" was played"
  grep -q "$2" "$out/bad.log" || { cat "$out/bad.log"; fail "\"$1\" was refused without its reason"; }
}
refused "../../../evil" "is not the name of a model" maker tone
refused "missing_model" "The AI instrument stopped" maker tone
refused "warmth" "this model has no setting 'warmth'" key level
echo "render-clock: same bytes fast and slow, takes kept, settings turned on their beat, bad models and settings refused"
