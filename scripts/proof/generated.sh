#!/usr/bin/env bash
# [SYNTH-DSP-PROOFS-GENERATED] Theorems about the formula files (src/synth/src/*.lean) that the compiler turns into
# the Osprey that ships. Lean checks that each formula, read at Float, is the shipped definition; every theorem then
# replays in the Osprey kernel built for gc, arc and wasm32 with no axioms. Run by `make _generated-proofs`.
#   generated.sh          prove everything
#   generated.sh --lean   Lean's own check alone, which is what a mutant is judged by
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
tools="$root/src/proofs/synth"
out="${PROOF_OUT:-$root/target/proof/exact}"
sources="${FORMULAS:-$root/src/synth/src}"
mkdir -p "$out"
cd "$tools"
[[ "${1:-}" == --lean ]] || lake build lean4export
lean_path=$(lake env printenv LEAN_PATH)
lean_bin=$(lake env which lean)
echo "$lean_path" > "$out/lean-path"
echo "$lean_bin" > "$out/lean-bin"
lean() { (cd "$out" && LEAN_PATH="$out:$lean_path" "$lean_bin" --root="$out" -DwarningAsError=true -o "$out/${1%.lean}.olean" "$1"); }
fresh=
for step in Exact Model Ring Order Attack; do
    [[ -z "$fresh" ]] && cmp -s "exact/$step.lean" "$out/$step.lean" && [[ -f "$out/$step.olean" ]] && continue
    fresh=no
    cp "exact/$step.lean" "$out/$step.lean"
    lean "$step.lean"
done
for formula in "$sources"/*.lean; do
    stem=$(basename "$formula" .lean)
    cp "$formula" "$out/Shipped_$stem.lean"
    python3 -I "$root/scripts/proof/formula.py" "$formula" exact > "$out/Formula_$stem.lean"
    python3 -I "$root/scripts/proof/formula.py" "$formula" shipped > "$out/Same_$stem.lean"
    for reading in Shipped Formula Same; do lean "${reading}_$stem.lean"; done
    echo "SHIPPED $stem: every definition is the code"
done
modules=()
for proofs in exact/*.lean; do
    module=$(basename "$proofs" .lean)
    case $module in Exact | Model | Ring | Order | Attack) continue ;; esac
    cp "$proofs" "$out/$module.lean"
    lean "$module.lean"
    modules+=("$module")
done
[[ "${1:-}" != --lean ]] || exit 0
: "${OSPREY_BIN:?the released compiler, set by _generated-proofs in scripts/make/perception.mk}"
exporter=$(lake env which lean4export)
wasm_runner=$(bash "$root/scripts/proof/proof-kernel.sh" "$OSPREY_BIN" "$out/kernel")
checker="$out/kernel/check-batch"
judged() {
    echo "$2"
    [[ "$2" == "PASS $1 | axioms: none" ]]
}
for module in "${modules[@]}"; do
    space=$(sed -n 's/^namespace \(.*\)$/\1/p' "$out/$module.lean")
    while IFS= read -r theorem; do
        name="$space.$theorem"
        LEAN_PATH="$out:$lean_path" "$exporter" "$module" -- "$name" > "$out/theorem.ndjson"
        for backend in gc arc; do judged "$name" "$(printf '%s\t%s\n' "$out/theorem.ndjson" "$name" | "$checker.$backend")"; done
        judged "$name" "$(printf 'theorem.ndjson\t%s\n' "$name" | node --stack-size=4096 "$wasm_runner" "$checker.wasm" "$out")"
    done < <(sed -n 's/^theorem \([A-Za-z0-9]*\).*/\1/p' "$out/$module.lean")
done
