#!/usr/bin/env bash
# [BUILD-UNCHANGED] Runs a build only when something it reads has changed: the compiler keeps nothing between builds, so
# building Perception Studio again costs minutes (Nimblesite/osprey#1011).
# Usage: scripts/unless-unchanged.sh NAME OUTPUT KEY FILE_OR_FOLDER... -- COMMAND...
# A project's osprey.toml stands for itself and every source root it lists.
# KEY is whatever else decides the result: the compiler, the memory mode, window settings. The digest is taken before
# the build and kept only when it succeeds, so a file edited during a build is built again the next time.
# One build of a NAME runs at a time: anyone else who asks for it waits, then uses the finished one.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
name=$1
stamp=${UNCHANGED_STAMPS:-$repo/target/unchanged}/$name
mkdir -p "${stamp%/*}"
if [ "${UNCHANGED_LOCKED:-}" != "$name" ]; then
    export UNCHANGED_LOCKED=$name
    # macOS has lockf, Linux flock, and Windows neither.
    if command -v lockf >/dev/null; then exec lockf -k "$stamp.lock" bash "$0" "$@"; fi
    if command -v flock >/dev/null; then exec flock "$stamp.lock" bash "$0" "$@"; fi
fi
output=$2 key=$3
shift 3
inputs=()
while [ "$1" != -- ]; do
    inputs+=("$1")
    if [ "${1##*/}" = osprey.toml ]; then
        while IFS= read -r root; do inputs+=("${1%/*}/$root"); done < <(awk '/^source_roots/ { on = 1 } on { print } on && /]/ { exit }' "$1" | grep -o '"[^"]*"' | tr -d '"')
    fi
    shift
done
shift
if command -v sha256sum >/dev/null; then sum=(sha256sum); else sum=(shasum -a 256); fi
digest=$({
    printf '%s\n' "$key" "$*"
    find -L "${inputs[@]}" -type f \( -name '*.osp*' -o -name '*.lean' -o -name '*.toml' -o -name '*.lock' -o -name '*.json' -o -name '*.plist' -o -name '*.png' -o -name '*.sh' \) \
        -not -path '*/build/*' -not -path '*/node_modules/*' -not -path '*/tracks/*' -print0 |
        LC_ALL=C sort -z | xargs -0 "${sum[@]}"
} | "${sum[@]}" | cut -d' ' -f1)
if [ -e "$output" ] && [ "$(cat "$stamp" 2>/dev/null)" = "$digest" ]; then
    echo "$name is unchanged, not built again" >&2
    exit 0
fi
: > "$stamp"
"$@"
printf '%s\n' "$digest" > "$stamp"
