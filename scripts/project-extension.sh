#!/usr/bin/env bash
# [SYNTH-ARRANGEMENT-FILE] Prints a song project's file extension, without its dot, from the one place it is
# written: `extension` in src/studio/src/song_files.ospml.
set -euo pipefail
extension=$(sed -nE 's/^ *export extension = "([a-z0-9]+)".*$/\1/p' "$(dirname "$0")/../src/studio/src/song_files.ospml")
[ -n "$extension" ] || { echo "project-extension: song_files.ospml names no extension" >&2; exit 1; }
echo "$extension"
