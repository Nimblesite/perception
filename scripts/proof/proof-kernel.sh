#!/usr/bin/env bash
# [SYNTH-DSP-PROOFS] The Osprey proof kernel's batch checker, built by the released compiler for gc, arc and wasm32.
# Its source is the only Osprey source the build reads [REPO-SPLIT-DISTRIBUTION]: ospreylang ships no released
# checker yet, so the kernel's own files alone are fetched, sparse and blobless, at the tag scripts/osprey-version pins.
# Usage: scripts/proof/proof-kernel.sh <osprey> <out>. Writes <out>/check-batch.{gc,arc}$exe, <out>/check-batch.wasm and <out>/proof-batch-wasm.mjs.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
. "$root/scripts/platform.sh"
osprey=${1:?usage: proof-kernel.sh <osprey> <out>}
out=${2:?usage: proof-kernel.sh <osprey> <out>}
tag=$(tr -d '[:space:]' < "$root/scripts/osprey-version")
source="$HOME/.cache/perception/proof-kernel/$tag"
if [ ! -f "$source/.fetched" ]; then
    mkdir -p "$source"
    git -C "$source" init --quiet
    git -C "$source" sparse-checkout set --no-cone /src/osprey/examples/proof/batch/ /src/osprey/examples/proof/kernel/src/ /scripts/proof/proof-batch-wasm.mjs /scripts/wasm/wasm-smoke-support.mjs
    git -C "$source" fetch --quiet --depth 1 --filter=blob:none https://github.com/Nimblesite/osprey.git "refs/tags/$tag"
    GIT_LFS_SKIP_SMUDGE=1 git -C "$source" -c advice.detachedHead=false checkout --quiet --force FETCH_HEAD
    touch "$source/.fetched"
fi
mkdir -p "$out"
batch="$source/src/osprey/examples/proof/batch"
"$osprey" "$batch" --compile --quiet --no-warnings --memory=gc -o "$out/check-batch.gc$exe"
"$osprey" "$batch" --compile --quiet --no-warnings --memory=arc -o "$out/check-batch.arc$exe"
"$osprey" "$batch" --compile --quiet --no-warnings --target=wasm32 -o "$out/check-batch.wasm"
echo "$source/scripts/proof/proof-batch-wasm.mjs"
