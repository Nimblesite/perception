#!/usr/bin/env bash
# The one door to ospreylang's source [REPO-SPLIT-DISTRIBUTION]: the named folders alone, sparse and blobless, at the tag
# scripts/osprey-version pins, for tools no Osprey release ships yet. Prints where they are.
# Usage: [OSPREY_TAG=vX.Y.Z] scripts/osprey-source.sh <name> <path>...   Kept in ~/.cache/perception/<name>/<tag>.
set -euo pipefail
name=${1:?usage: osprey-source.sh <name> <path>...}
shift
tag=${OSPREY_TAG:-$(tr -d '[:space:]' < "$(dirname "$0")/osprey-version")}
kit="$HOME/.cache/perception/$name/$tag"
if [ "$(cat "$kit/.fetched" 2>/dev/null)" != "$*" ]; then
    mkdir -p "$kit"
    git -C "$kit" init --quiet
    git -C "$kit" sparse-checkout set --no-cone "$@"
    git -C "$kit" fetch --quiet --depth 1 --filter=blob:none https://github.com/Nimblesite/osprey.git "refs/tags/$tag"
    GIT_LFS_SKIP_SMUDGE=1 git -C "$kit" -c advice.detachedHead=false checkout --quiet --force FETCH_HEAD
    echo "$*" > "$kit/.fetched"
fi
echo "$kit"
