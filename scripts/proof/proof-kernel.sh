#!/usr/bin/env bash
# [SYNTH-DSP-PROOFS] The Osprey proof kernel's batch checker, built by the released compiler for gc, arc and wasm32.
# ospreylang ships no released checker yet, so scripts/osprey-source.sh fetches the kernel's own files [REPO-SPLIT-DISTRIBUTION].
# Usage: scripts/proof/proof-kernel.sh <osprey> [out]. Writes <out>/check-batch.{gc,arc,wasm} and prints the wasm runner path.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
osprey=${1:?usage: proof-kernel.sh <osprey> [out]}
out=${2:-$root/target/proof/kernel}
source=$(bash "$root/scripts/osprey-source.sh" proof-kernel /src/osprey/examples/proof/batch/ /src/osprey/examples/proof/kernel/src/ /scripts/proof/proof-batch-wasm.mjs /scripts/wasm/wasm-smoke-support.mjs)
mkdir -p "$out"
batch="$source/src/osprey/examples/proof/batch"
if command -v sha256sum >/dev/null; then sum=(sha256sum); else sum=(shasum -a 256); fi
digest=$({
    "$osprey" --version
    cat "$root/scripts/osprey-version"
    find "$source/src/osprey/examples/proof" -type f -print0 | LC_ALL=C sort -z | xargs -0 "${sum[@]}"
} | "${sum[@]}" | cut -d' ' -f1)
if [ ! -x "$out/check-batch.gc" ] || [ ! -x "$out/check-batch.arc" ] || [ ! -f "$out/check-batch.wasm" ] || [ "$(cat "$out/.digest" 2>/dev/null)" != "$digest" ]; then
    : > "$out/.digest"
    "$osprey" "$batch" --compile --quiet --no-warnings --memory=gc -o "$out/check-batch.gc" & p_gc=$!
    "$osprey" "$batch" --compile --quiet --no-warnings --memory=arc -o "$out/check-batch.arc" & p_arc=$!
    "$osprey" "$batch" --compile --quiet --no-warnings --target=wasm32 -o "$out/check-batch.wasm" & p_wasm=$!
    wait "$p_gc" && wait "$p_arc" && wait "$p_wasm"
    printf '%s\n' "$digest" > "$out/.digest"
fi
echo "$source/scripts/proof/proof-batch-wasm.mjs"
