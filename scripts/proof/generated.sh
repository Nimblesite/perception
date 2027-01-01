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
kernel_dir="$root/target/proof/kernel"
sources="${FORMULAS:-$root/src/synth/src}"
jobs="${PROOF_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}"
mkdir -p "$out"
cd "$tools"
[[ "${1:-}" == --lean ]] || lake build lean4export
lean_path=$(lake env printenv LEAN_PATH)
lean_bin=$(lake env which lean)
echo "$lean_path" > "$out/lean-path"
echo "$lean_bin" > "$out/lean-bin"
lean() { (cd "$out" && LEAN_PATH="$out:$lean_path" "$lean_bin" --root="$out" -DwarningAsError=true -o "$out/${1%.lean}.olean" "$1"); }
build_step() {
    local step=$1
    cp "exact/$step.lean" "$out/$step.lean"
    lean "$step.lean"
}
# Exact -> (Model || Ring) -> Order -> Attack; skip unchanged prefix.
fresh=
for step in Exact Model Ring Order Attack; do
    if [[ -z "$fresh" ]] && cmp -s "exact/$step.lean" "$out/$step.lean" && [[ -f "$out/$step.olean" ]]; then
        continue
    fi
    fresh=no
    build_step "$step"
done

export root out tools lean_path lean_bin
# All formula triples (Shipped, Formula, Same) depend only on Exact and run in parallel.
check_formula() {
    local formula=$1 stem reading
    stem=$(basename "$formula" .lean)
    cp "$formula" "$out/Shipped_$stem.lean"
    python3 -I "$root/scripts/proof/formula.py" "$formula" exact > "$out/Formula_$stem.lean"
    python3 -I "$root/scripts/proof/formula.py" "$formula" shipped > "$out/Same_$stem.lean"
    for reading in Shipped Formula Same; do
        (cd "$out" && LEAN_PATH="$out:$lean_path" "$lean_bin" --root="$out" -DwarningAsError=true -o "$out/${reading}_$stem.olean" "${reading}_$stem.lean")
    done
    echo "SHIPPED $stem: every definition is the code"
}
export -f check_formula
printf '%s\0' "$sources"/*.lean | xargs -0 -P "$jobs" -n 1 bash -c 'set -euo pipefail; check_formula "$1"' _

modules=()
for proofs in exact/*.lean; do
    module=$(basename "$proofs" .lean)
    case $module in Exact | Model | Ring | Order | Attack) continue ;; esac
    modules+=("$module")
done
# All proof modules depend only on Order + their Formula_* and run in parallel.
check_module() {
    local module=$1
    cp "$tools/exact/$module.lean" "$out/$module.lean"
    (cd "$out" && LEAN_PATH="$out:$lean_path" "$lean_bin" --root="$out" -DwarningAsError=true -o "$out/$module.olean" "$module.lean")
}
export -f check_module
printf '%s\0' "${modules[@]}" | xargs -0 -P "$jobs" -n 1 bash -c 'set -euo pipefail; check_module "$1"' _

[[ "${1:-}" != --lean ]] || exit 0
: "${OSPREY_BIN:?the released compiler, set by _generated-proofs in scripts/make/perception.mk}"
exporter=$(lake env which lean4export)
wasm_runner=$(bash "$root/scripts/proof/proof-kernel.sh" "$OSPREY_BIN" "$kernel_dir")
checker="$kernel_dir/check-batch"

# Combine all generated proof modules into one umbrella import so Exact/Model/Ring/Order
# are exported and typechecked once in a shared kernel environment across gc, arc and wasm32.
printf 'import %s\n' "${modules[@]}" > "$out/GeneratedAll.lean"
lean GeneratedAll.lean
names=()
for module in "${modules[@]}"; do
    space=$(sed -n 's/^namespace \(.*\)$/\1/p' "$out/$module.lean")
    while IFS= read -r theorem; do
        [ -z "$theorem" ] || names+=("$space.$theorem")
    done < <(sed -n 's/^theorem \([A-Za-z0-9]*\).*/\1/p' "$out/$module.lean")
done
LEAN_PATH="$out:$lean_path" "$exporter" GeneratedAll -- "${names[@]}" > "$out/GeneratedAll.ndjson"
joined=$(IFS=,; printf '%s' "${names[*]}")
expected_file="$out/GeneratedAll.expected"
printf 'PASS %s | axioms: none\n' "${names[@]}" > "$expected_file"
printf 'batch\t%s\t%s\n' "$out/GeneratedAll.ndjson" "$joined" | "$checker.gc" > "$out/GeneratedAll.gc.out" & p_gc=$!
printf 'batch\t%s\t%s\n' "$out/GeneratedAll.ndjson" "$joined" | "$checker.arc" > "$out/GeneratedAll.arc.out" & p_arc=$!
printf 'batch\t%s\t%s\n' "GeneratedAll.ndjson" "$joined" | node --stack-size=4096 "$wasm_runner" "$checker.wasm" "$out" > "$out/GeneratedAll.wasm.out" & p_wasm=$!
wait "$p_gc" && wait "$p_arc" && wait "$p_wasm"
for backend in gc arc wasm; do
    diff -u "$expected_file" "$out/GeneratedAll.$backend.out"
    cat "$out/GeneratedAll.$backend.out"
done
