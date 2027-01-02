#!/usr/bin/env bash
# [SYNTH-DSP-PROOFS-OSPREY] Theorems about Osprey functions that hold no formula: chaining, searching, editing a patch. The compiler's own
# syntax tree of each function becomes Lean (scripts/proof/osprey.py), and every theorem replays in the Osprey kernel
# built for gc, arc and wasm32 with no axioms.
#   osprey.sh                       prove everything; run by `make _generated-proofs`
#   osprey.sh --lean                Lean's own check alone
#   osprey.sh --mutants [Module...] every wrong version of each function must lose a theorem; run by `make _proof-mutants`
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
: "${OSPREY_BIN:?the released compiler}"
tools="$root/src/proofs/synth"
proofs="$root/src/proofs/osprey"
out="${OSPREY_PROOF_OUT:-$root/target/proof/osprey}"
kernel_dir="$root/target/proof/kernel"
mode=${1:-}
[[ $# -eq 0 ]] || shift
mkdir -p "$out"
cd "$tools"
[[ -n "$mode" ]] || lake build lean4export
lean_path=$(lake env printenv LEAN_PATH)
lean_bin=$(lake env which lean)
export root out proofs lean_path lean_bin OSPREY_BIN
written() { python3 -I "$root/scripts/proof/osprey.py" "$OSPREY_BIN" "$proofs/$1.lean" "${@:2}"; }
checked() { (cd "$out" && LEAN_PATH="$out:$lean_path" "$lean_bin" --root="$out" -DwarningAsError=true -o "$out/$1.olean" "$1.lean"); }
# One wrong version, in its own folder. Lean has to refuse it in a proof: a version that does not translate, or whose function does not
# compile, shows nothing about the theorems.
mutated() {
    local module=$1 at=$2 dir="$out/mutants/$1-$2" what
    mkdir -p "$dir"
    what=$( { written "$module" --mutant "$at" > "$dir/$module.lean"; } 2>&1 ) || { echo "UNDECIDED $module $what"; return; }
    if LEAN_PATH="$out:$lean_path" "$lean_bin" --root="$dir" "$dir/$module.lean" > "$dir/log" 2>&1; then echo "SURVIVED $module $what"; return; fi
    awk -v log_="$dir/log" '
        /^(private )?theorem /{inside = 1} /^(def|class|structure|inductive|variable|instance|abbrev|opaque) /{inside = 0} {proof[NR] = inside}
        END {while ((getline line < log_) > 0) if (match(line, /\.lean:[0-9]+:[0-9]+: error/)) {split(substr(line, RSTART), part, ":"); if (!proof[part[2]]) bad = 1; else good = 1} exit !(good && !bad)}' "$dir/$module.lean" \
        && echo "KILLED $module $what" || echo "UNDECIDED $module $what"
}
export -f written mutated
order=(Osprey)
ordered=$(python3 -I -c '
import pathlib, re, sys
left = {p.stem: set(re.findall(r"^import (\w+)$", p.read_text(), re.MULTILINE)) - {"Osprey"} for p in sorted(pathlib.Path(sys.argv[1]).glob("*.lean")) if p.stem != "Osprey"}
while left:
    ready = [name for name, needs in left.items() if not needs & set(left)]
    print("\n".join(ready))
    left = {name: needs for name, needs in left.items() if name not in ready}' "$proofs")
while IFS= read -r each; do [[ -z "$each" ]] || order+=("$each"); done <<< "$ordered"
for module in "${order[@]}"; do
    if [[ "$module" == Osprey ]]; then cp "$proofs/Osprey.lean" "$out/Osprey.lean"; else written "$module" > "$out/$module.lean"; fi
    checked "$module"
done
theorems() { sed -n 's/^theorem \([A-Za-z0-9]*\).*/\1/p' "$proofs/$1.lean"; }
if [[ "$mode" == --lean ]]; then
    { printf 'import %s\n' "${order[@]:1}"; for module in "${order[@]:1}"; do theorems "$module" | sed 's/^/#print axioms synth./'; done; } > "$out/Axioms.lean"
    LEAN_PATH="$out:$lean_path" "$lean_bin" --root="$out" "$out/Axioms.lean" | tee "$out/axioms"
    if grep -v 'does not depend on any axioms$' "$out/axioms"; then exit 1; fi
    exit
fi
if [[ "$mode" == --mutants ]]; then
    modules=("$@")
    [[ $# -gt 0 ]] || modules=("${order[@]:1}")
    for module in "${modules[@]}"; do
        count=$(written "$module" --mutants)
        for ((at = 0; at < count; at++)); do printf '%s\0%s\0' "$module" "$at"; done
    done | xargs -0 -P "${MUTANT_JOBS:-4}" -n 2 bash -c 'mutated "$1" "$2"' _ | tee "$out/mutants.log"
    if grep -E '^(SURVIVED|UNDECIDED)' "$out/mutants.log"; then exit 1; fi
    exit
fi
names=()
for module in "${order[@]:1}"; do while IFS= read -r each; do names+=("synth.$each"); done < <(theorems "$module"); done
printf 'import %s\n' "${order[@]:1}" > "$out/OspreyAll.lean"
checked OspreyAll
LEAN_PATH="$out:$lean_path" "$(lake env which lean4export)" OspreyAll -- "${names[@]}" > "$out/OspreyAll.ndjson"
wasm_runner=$(bash "$root/scripts/proof/proof-kernel.sh" "$OSPREY_BIN" "$kernel_dir")
joined=$(IFS=,; printf '%s' "${names[*]}")
printf 'PASS %s | axioms: none\n' "${names[@]}" > "$out/expected"
for backend in gc arc; do printf 'batch\t%s\t%s\n' "$out/OspreyAll.ndjson" "$joined" | "$kernel_dir/check-batch.$backend" > "$out/$backend.out"; done
printf 'batch\t%s\t%s\n' OspreyAll.ndjson "$joined" | node --stack-size=4096 "$wasm_runner" "$kernel_dir/check-batch.wasm" "$out" > "$out/wasm.out"
for backend in gc arc wasm; do
    diff -u "$out/expected" "$out/$backend.out"
    sed "s/^/$backend /" "$out/$backend.out"
done
