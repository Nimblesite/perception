#!/usr/bin/env bash
# [SYNTH-DSP-PROOFS-MUTANTS] Mutant Kit breaks the formulas that ship, and the theorems have to notice.
# Lean prints each formula as Python; Mutant Kit's own generator changes it; the change goes back into Lean, and Lean
# checks that the unchanged round trip is the formula itself. A mutant is killed only by an input that makes a
# theorem's statement false. Before that, `mutantkit fake-check` puts useless code in each formula's place and refuses
# every theorem that stays true, and a planted fake must be refused. Run by `make _proof-mutants`.
#   mutants.sh [stem...]                     every formula file, or these
#   mutants.sh build|prove|refute|judge <stem>     one step on one mutant, run by Mutant Kit in its own copy
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
out="$root/target/proof/exact"
self="$root/scripts/proof/mutants.sh"
lean() { LEAN_PATH="$PWD/lean:$out:$(cat "$out/lean-path")" "$(cat "$out/lean-bin")" --root="$PWD/lean" "$@"; }
module() { python3 -I -c 'import sys; print("".join(w.capitalize() for w in sys.argv[1].split("_")))' "$1"; }
case "${1:-}" in
build)
    mkdir -p lean
    python3 -I "$root/scripts/proof/unpython.py" "$2.py" "$(cat space)" > "lean/Formula_$2.lean"
    lean -o "$PWD/lean/Formula_$2.olean" "lean/Formula_$2.lean"
    exit ;;
prove)
    cp "$out/$(module "$2").lean" "lean/$(module "$2").lean"
    lean -o "$PWD/lean/$(module "$2").olean" "lean/$(module "$2").lean"
    exit ;;
refute)
    lean lean/refute.lean > refuted.log 2>&1 || true
    grep "FALSE" refuted.log
    exit ;;
judge)
    lean "lean/$2.lean"
    exit ;;
esac
bash "$root/scripts/proof/generated.sh" --lean
stems=("$@")
[[ ${#stems[@]} -gt 0 ]] || for proofs in "$out"/Formula_*.lean; do name=$(basename "$proofs" .lean); stems+=("${name#Formula_}"); done
score=0
planted="$root/target/proof/mutants/planted/$(date +%s)"
mkdir -p "$planted/lean"
cp "$root/src/proofs/synth/exact/planted/Planted.lean" "$planted/lean/planted.lean"
for fake in constant argument copied; do
    said=$(mutantkit fake-check "$planted" "Exact.synth.Planted.$fake" --judge bash "$self" judge planted || true)
    echo "$said"
    [[ "$said" == FAKE* ]] || { echo "the judge let the planted fake $fake through"; exit 1; }
done
for stem in "${stems[@]}"; do
    name=$(module "$stem")
    work="$root/target/proof/mutants/$stem/$(date +%s)"
    mkdir -p "$work/project/lean"
    cd "$work/project"
    sed -n 's/^namespace \(.*\)$/\1/p' "$out/Shipped_$stem.lean" > space
    names=$(sed -n 's/^def \([A-Za-z0-9]*\).*/\1/p' "$out/Formula_$stem.lean" | sed "s/^/Exact.$(cat space)./" | tr '\n' ' ')
    printf 'import Attack\nimport Formula_%s\n#python %s\n' "$stem" "$names" > lean/print.lean
    lean lean/print.lean > "$stem.py"
    # A comparison whose two branches agree at a tie has a mutant that changes nothing. It is skipped only where Lean has
    # just checked `private theorem <formula>Tie`, which says so.
    while read -r formula; do
        awk -v def="def $formula(" -v why="    # mutantkit: ignore core/relational.boundary -- both branches agree at a tie: ${formula}Tie" \
            'index($0, def) == 1 { inside = 1 } inside && / if \(/ { print why; inside = 0 } { print }' "$stem.py" > marked.py
        mv marked.py "$stem.py"
    done < <(sed -n 's/^private theorem \([A-Za-z0-9]*\)Tie .*/\1/p' "$out/$name.lean")
    { printf 'import Attack\n'; cat "$out/$name.lean"; sed -n 's/^theorem \([A-Za-z0-9]*\).*/\1/p' "$out/$name.lean" | sed "s/^/#refute Exact.$(cat space)./"; } > lean/refute.lean
    bash "$self" build "$stem"
    sed 's/^#refute/#judge/' lean/refute.lean > lean/judge.lean
    # The round trip through Python changes nothing.
    { printf 'import Formula_%s\nnamespace Printed\n' "$stem"; sed '1d' "lean/Formula_$stem.lean"; printf 'end Printed\n'
      for each in $names; do printf 'example : @Printed.%s = @%s := rfl\n' "$each" "$each"; done; } > lean/same.lean
    LEAN_PATH="$out:$(cat "$out/lean-path")" "$(cat "$out/lean-bin")" lean/same.lean
    # On the code as it is, every theorem is judged and none is refuted.
    lean lean/refute.lean | tee holds.log
    [[ $(grep -c "HOLDS" holds.log) == $(grep -c "^#refute" lean/refute.lean) ]]
    while read -r _ theorem; do
        mutantkit fake-check "$work/project" "$theorem" --judge bash "$self" judge judge || score=1
    done < <(grep "^#judge" lean/judge.lean)
    mutantkit run "$work/project" "$work/run" python .py --jobs "${MUTANT_JOBS:-2}" --generator mutantkit-python \
        --build bash "$self" build "$stem" --prove bash "$self" prove "$stem" --refute bash "$self" refute "$stem" --test true || score=1
done
exit "$score"
