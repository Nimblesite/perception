#!/usr/bin/env bash
# [IR-LEAN] [SYNTH-RENDER-BLOCK] Theorems about the code the released compiler EMITS for Perception, through
# Osprey's IR to Lean framework (https://www.ospreylang.dev/spec/irtolean/): the compiler's LLVM IR, LLVM's MLIR
# importer, @osprey/ir-lean, and its LlvmSubset semantics. Every theorem replays in Osprey's own proof kernel for
# gc, arc and wasm with no axioms, and a broken copy of the emitted code must lose its theorem.
# ospreylang ships no released IR to Lean kit yet, so its files alone are fetched at the pinned tag, like the kernel.
# Usage: OSPREY_BIN=<osprey> scripts/proof/ir-lean.sh. Needs Lean (elan), LLVM's mlir-translate/mlir-opt, clang, node.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
: "${OSPREY_BIN:?the released compiler}"
out="$root/target/proof/ir-lean"
tag=$(tr -d '[:space:]' < "$root/scripts/osprey-version")
kit="$HOME/.cache/perception/ir-lean/$tag"
mlir=${MLIR_BIN:-$(dirname "$(command -v mlir-translate || echo /opt/homebrew/opt/llvm/bin/mlir-translate)")}
if [ ! -f "$kit/.fetched" ]; then
    mkdir -p "$kit"
    git -C "$kit" init --quiet
    git -C "$kit" sparse-checkout set --no-cone /src/osprey/packages/ir_lean/ /src/osprey/packages/xdsl/ /src/osprey/examples/proof/ir_lean/ /src/toolchain/benchmarks/proof/tools/
    git -C "$kit" fetch --quiet --depth 1 --filter=blob:none https://github.com/Nimblesite/osprey.git "refs/tags/$tag"
    GIT_LFS_SKIP_SMUDGE=1 git -C "$kit" -c advice.detachedHead=false checkout --quiet --force FETCH_HEAD
    touch "$kit/.fetched"
fi
mkdir -p "$out"
"$OSPREY_BIN" "$kit/src/osprey/examples/proof/ir_lean" --compile --quiet --no-warnings -o "$out/ir_lean"
"$OSPREY_BIN" "$root/src/proofs/ir/drive" --llvm > "$out/program.ll"
checker=$(bash "$root/scripts/proof/proof-kernel.sh" "$OSPREY_BIN" "$out/kernel")
tools="$kit/src/toolchain/benchmarks/proof/tools"
(cd "$tools" && lake build --quiet LlvmSubset lean4export)
lean_path=$(cd "$tools" && lake env printenv LEAN_PATH)
lean_bin=$(cd "$tools" && lake env which lean)
exporter=$(cd "$tools" && lake env which lean4export)
lean() { LEAN_PATH="$1:$lean_path" "$lean_bin" --root="$1" -DwarningAsError=true -o "$1/$2.olean" "$1/$2.lean"; }
# Renderer::sooner as compiled (module and name hex-mangled), renamed @sooner, in its own LLVM module.
function_ir() {
    { echo 'target triple = "arm64-apple-macosx15.0.0"'
      awk '/^define .*_8x52656e6465726572_6x736f6f6e6572\$mono/ {on=1} on {print} on && /^}/ {exit}' "$out/program.ll" |
        sed -E '1s/^define internal /define /; 1s/@[^(]+\(/@sooner(/; 1s/ #[0-9]+ \{/ {/'; } > "$1"
}
# One version of the emitted code, through MLIR and ir_lean, to checked Lean modules in <dir>.
translated() {
    local ir=$1 dir=$2
    mkdir -p "$dir"
    clang -Wno-override-module -c -x ir "$ir" -o /dev/null
    "$mlir/mlir-translate" --import-llvm "$ir" | "$mlir/mlir-opt" --mlir-print-op-generic > "$dir/emitted.mlir"
    "$out/ir_lean" "$dir/emitted.mlir" Emitted sooner > "$dir/Emitted.lean"
    if grep -q 'IR-LEAN-FAILED\|REFUSED' "$dir/Emitted.lean"; then grep 'IR-LEAN-FAILED\|REFUSED' "$dir/Emitted.lean" >&2; return 1; fi
    cp "$root/src/proofs/ir/EmittedSooner.lean" "$dir/"
    lean "$dir" Emitted
}
function_ir "$out/sooner.ll"
grep -q 'define i64 @sooner' "$out/sooner.ll" || { echo "ir-lean: Renderer::sooner not found in the emitted IR" >&2; exit 1; }
translated "$out/sooner.ll" "$out/emitted"
lean "$out/emitted" EmittedSooner
for theorem in inside atPosition atSoonest beforePosition afterSoonest nextFrame lastFrame negative extremes emptyWindow; do
    name="EmittedSooner.$theorem"
    LEAN_PATH="$out/emitted:$lean_path" "$exporter" EmittedSooner -- "$name" > "$out/emitted/$theorem.ndjson"
    for backend in gc arc wasm; do
        if [ "$backend" = wasm ]; then
            result=$(printf '%s\t%s\n' "$theorem.ndjson" "$name" | node --stack-size=4096 "$checker" "$out/kernel/check-batch.wasm" "$out/emitted")
        else
            result=$(printf '%s\t%s\n' "$out/emitted/$theorem.ndjson" "$name" | "$out/kernel/check-batch.$backend")
        fi
        echo "$backend $result"
        test "$result" = "PASS $name | axioms: none"
    done
done
# A compiled `frame >= position` instead of `frame > position` must lose atPosition.
sed 's/icmp sgt i64/icmp sge i64/' "$out/sooner.ll" > "$out/mutant.ll"
translated "$out/mutant.ll" "$out/mutant"
if lean "$out/mutant" EmittedSooner > "$out/mutant/proof.log" 2>&1; then echo "ir-lean: accepted a broken sooner" >&2; exit 1; fi
grep -q 'atPosition' "$out/mutant/proof.log" && echo "REJECT atPosition on sgt -> sge"
