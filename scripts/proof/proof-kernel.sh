#!/usr/bin/env bash
# [SYNTH-DSP-PROOFS] The Osprey proof kernel's batch checker, built by the released compiler for gc, arc and wasm32.
# ospreylang ships no released checker yet, so scripts/osprey-source.sh fetches the kernel's own files [REPO-SPLIT-DISTRIBUTION].
# Usage: scripts/proof/proof-kernel.sh <osprey> <out>. Writes <out>/check-batch.{gc,arc,wasm} and <out>/proof-batch-wasm.mjs.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
osprey=${1:?usage: proof-kernel.sh <osprey> <out>}
out=${2:?usage: proof-kernel.sh <osprey> <out>}
source=$(bash "$root/scripts/osprey-source.sh" proof-kernel /src/osprey/examples/proof/batch/ /src/osprey/examples/proof/kernel/src/ /scripts/proof/proof-batch-wasm.mjs /scripts/wasm/wasm-smoke-support.mjs)
mkdir -p "$out"
batch="$source/src/osprey/examples/proof/batch"
"$osprey" "$batch" --compile --quiet --no-warnings --memory=gc -o "$out/check-batch.gc"
"$osprey" "$batch" --compile --quiet --no-warnings --memory=arc -o "$out/check-batch.arc"
"$osprey" "$batch" --compile --quiet --no-warnings --target=wasm32 -o "$out/check-batch.wasm"
echo "$source/scripts/proof/proof-batch-wasm.mjs"
