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
# [SYNTH-GUARANTEES] `every_input`, the tactic that proves an answer for every input, shared by every suite.
cp "$root/src/proofs/ir/EveryInput.lean" "$out/"
lean_path="$out:$lean_path"
lean() { LEAN_PATH="$1:$lean_path" "$lean_bin" --root="$1" -DwarningAsError=true -o "$1/$2.olean" "$1/$2.lean"; }
lean "$out" EveryInput

# Extract one compiled function (module and name hex-mangled) into its own standalone LLVM module.
extract_ir() {
    local pattern=$1 symbol=$2 dest=$3
    { echo 'target triple = "arm64-apple-macosx15.0.0"'
      awk -v pat="$pattern" '/^define / && index($0, pat) > 0 && index($0, "double") == 0 {on=1} on {print} on && /^}/ {exit}' "$out/program.ll" |
        sed -E "1s/^define internal /define /; 1s/@[^(]+\\(/@${symbol}(/; 1s/ #[0-9]+ \\{/ {/"; } > "$dest"
    grep -q "define .* @${symbol}(" "$dest" || { echo "ir-lean: $symbol not found in the emitted IR" >&2; exit 1; }
}

# Translate one emitted LLVM IR function through MLIR and ir_lean to checked Lean modules in <dir>.
translated() {
    local ir=$1 symbol=$2 proof_mod=$3 dir=$4
    mkdir -p "$dir"
    clang -Wno-override-module -c -x ir "$ir" -o /dev/null
    "$mlir/mlir-translate" --import-llvm "$ir" | "$mlir/mlir-opt" --mlir-print-op-generic > "$dir/emitted.mlir"
    "$out/ir_lean" "$dir/emitted.mlir" Emitted "$symbol" > "$dir/Emitted.lean"
    if grep -q 'IR-LEAN-FAILED\|REFUSED' "$dir/Emitted.lean"; then grep 'IR-LEAN-FAILED\|REFUSED' "$dir/Emitted.lean" >&2; return 1; fi
    cp "$root/src/proofs/ir/$proof_mod.lean" "$dir/"
    lean "$dir" Emitted
}

verify_ir_function() {
    local pattern=$1 symbol=$2 proof_mod=$3 mutant_sed=$4 mutant_theorem=$5
    shift 5
    local work="$out/$symbol"
    mkdir -p "$work"
    extract_ir "$pattern" "$symbol" "$work/$symbol.ll"
    translated "$work/$symbol.ll" "$symbol" "$proof_mod" "$work/emitted"
    lean "$work/emitted" "$proof_mod"
    for theorem in "$@"; do
        local name="$proof_mod.$theorem"
        LEAN_PATH="$work/emitted:$lean_path" "$exporter" "$proof_mod" -- "$name" > "$work/emitted/$theorem.ndjson"
        for backend in gc arc wasm; do
            local result
            if [ "$backend" = wasm ]; then
                result=$(printf '%s\t%s\n' "$theorem.ndjson" "$name" | node --stack-size=4096 "$checker" "$out/kernel/check-batch.wasm" "$work/emitted")
            else
                result=$(printf '%s\t%s\n' "$work/emitted/$theorem.ndjson" "$name" | "$out/kernel/check-batch.$backend")
            fi
            echo "$backend $result"
            test "$result" = "PASS $name | axioms: none"
        done
    done
    sed "$mutant_sed" "$work/$symbol.ll" > "$work/mutant.ll"
    if cmp -s "$work/$symbol.ll" "$work/mutant.ll"; then echo "ir-lean: mutation did not change $symbol" >&2; exit 1; fi
    translated "$work/mutant.ll" "$symbol" "$proof_mod" "$work/mutant"
    if lean "$work/mutant" "$proof_mod" > "$work/mutant/proof.log" 2>&1; then echo "ir-lean: accepted broken $symbol" >&2; exit 1; fi
    grep -q "$mutant_theorem" "$work/mutant/proof.log" && echo "REJECT $proof_mod.$mutant_theorem on $mutant_sed"
}

verify_ir_function "_8x52656e6465726572_6x736f6f6e6572\$mono" sooner EmittedSooner \
    's/icmp sgt i64/icmp sge i64/' every \
    every inside atPosition atSoonest beforePosition afterSoonest nextFrame lastFrame negative extremes emptyWindow

verify_ir_function '_6x477261706873_12x6368616e6e656c436f756e74' channelCount EmittedChannelCount \
    's/icmp sle i64/icmp slt i64/' every \
    every minChannel stereoChannel maxChannel zeroRejected negativeRejected overMaxRejected minInt64Rejected maxInt64Rejected

verify_ir_function '_6x52616e676573_9x76616c696453656564' validSeed EmittedValidSeed \
    's/icmp sge i64/icmp sgt i64/' every \
    every minSeed typicalSeed maxSeed zeroSeedRejected negativeSeedRejected modulusRejected minInt64SeedRejected maxInt64SeedRejected

verify_ir_function '_6x52616e676573_10x736d616c6c6572496e74' smallerInt EmittedSmallerInt \
    's/icmp slt i64/icmp sgt i64/' firstSmaller \
    firstSmaller secondSmaller equalValues negativeFirst bothNegative extremeMin extremeMax

verify_ir_function '_12x477261696e43617074757265_6x636f6e666967' grainCaptureConfig EmittedGrainCaptureConfig \
    's/1048576/1048575/' validBounds \
    validBounds rejectedBounds

verify_ir_function '_9x4f7363496e70757473_13x69735061747465726e42797465' isPatternByte EmittedOscPatternByte \
    's/, 42$/, 43/' patternBytesRejected \
    patternBytesRejected ordinaryBytesAllowed

verify_ir_function '_14x4c696e6561725068617365457173_10x64657369676e53697a65' designSize EmittedLinearPhaseSize \
    's/icmp sgt i64/icmp sge i64/' designBoundaries \
    designBoundaries

verify_ir_function '_14x4c696e6561725068617365457173_12x636f6e766f6c766553697a65' convolveSize EmittedLinearPhaseConvolve \
    's/, 511$/, 510/' tierBoundaries \
    tierBoundaries extremes

verify_ir_function '_13x486f7374526573706f6e736573_5x636f756e74' hostChunkCount EmittedHostChunkCount \
    's/icmp slt i64/icmp sgt i64/' belowCap \
    belowCap atAndAboveCap

verify_ir_function '_13x486f7374526573706f6e736573_9x73616d654e6f746573' sameNotes EmittedHostSameNotes \
    's/, 1$/, 2/' matchingFlags \
    matchingFlags mismatchedFlags

verify_ir_function '_8x466f726d756c6173_5x6469676974' formulaDigit EmittedFormulaDigit \
    's/, 57$/, 56/' every \
    every validDigits rejectedBytes

verify_ir_function '_8x466f726d756c6173_6x6c6574746572' formulaLetter EmittedFormulaLetter \
    's/, 122$/, 121/' validLetters \
    validLetters rejectedBytes

verify_ir_function '_3x4f7363_5x7374616d70' oscStamp EmittedOscStamp \
    's/4294967295/4294967294/' validStamps \
    validStamps rejectedStamps

verify_ir_function "_6x52616e676573_6x77697468696e\$mono" rangesWithin EmittedRangesWithin \
    's/icmp sle i64/icmp slt i64/' inBounds \
    inBounds outOfBounds

verify_ir_function "_11x42656174536c6963657273_10x636c616d705570706572\$mono" beatClampUpper EmittedBeatClampUpper \
    's/icmp sle i64/icmp sgt i64/' belowAndAtUpper \
    belowAndAtUpper aboveUpper

verify_ir_function "_6x486f73746564_5x6c61746572\$mono" hostedLater EmittedHostedLater \
    's/icmp sgt i64/icmp slt i64/' firstLater \
    firstLater secondOrEqual

verify_ir_function "_12x477261696e43617074757265_14x72657461696e65644672616d6573\$mono" grainRetained EmittedGrainRetained \
    's/icmp slt i64/icmp sgt i64/' underCapacity \
    underCapacity atAndOverCapacity

verify_ir_function "_13x537065637472616c5065616b73_6x61744d6f7374\$mono" spectralAtMost EmittedSpectralAtMost \
    's/icmp sgt i64/icmp slt i64/' withinLimit \
    withinLimit clampedToLimit
