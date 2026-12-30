#!/usr/bin/env bash
# [SYNTH-GUARANTEES] [DAW-OSC-SAFETY] Every `// @bound p in lo..hi` promise in src/synth/src and src/osc/src holds for every call the checker can
# bound: inside a module an unbounded argument is refused, and a call between modules may not leave the range. A call
# between modules whose range the checker cannot work out is printed as `open`: it is not proved, and `ceiling` caps them. The
# judge is ospreylang's `bounded` discipline, whose interval arithmetic is proved in Lean; it is not in the registry
# yet, so its files alone are fetched at a pinned tag, like the proof kernel. The promises, those
# with a real upper limit and the proved calls only ever rise (src/proofs/guarantees/floor); open calls only ever fall. Planted bad calls must be refused.
# The judge and its syntax trees track the pinned Osprey release in scripts/osprey-version.
# Usage: scripts/proof/guarantees.sh [--lay | module.ospml ...]. --lay: only lay the checker's modules, so lint and an
# editor can check src/proofs/guarantees. Modules given: judge those, with no floor.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
tag=$(tr -d '[:space:]' < "$root/scripts/osprey-version")
OSPREY_BIN=$("$root/scripts/osprey-compiler.sh")
kit="$HOME/.cache/perception/bounded/$tag"
out="$root/target/proof/guarantees"
laid="$root/src/osprey/packages/bounded"
if [ ! -f "$kit/.fetched" ]; then
    mkdir -p "$kit"
    git -C "$kit" init --quiet
    git -C "$kit" sparse-checkout set --no-cone /src/osprey/examples/disciplines/bounded/src/
    git -C "$kit" fetch --quiet --depth 1 --filter=blob:none https://github.com/Nimblesite/osprey.git "refs/tags/$tag"
    GIT_LFS_SKIP_SMUDGE=1 git -C "$kit" -c advice.detachedHead=false checkout --quiet --force FETCH_HEAD
    touch "$kit/.fetched"
fi
stock="$kit/src/osprey/examples/disciplines/bounded/src"
# [SYNTH-GUARANTEES-UPSTREAM] Tripwire: the release that ships #603 moves `bounded` into the registry. This fork must die with it.
[ -f "$stock/intervals.ospml" ] || { echo "guarantees: Osprey $tag ships @osprey/bounded (#603). DELETE src/proofs/guarantees, this script, make _guarantees and its CI step; mark src/synth and src/osc modules types=bounded (docs/plans/synth/guarantees-upstream.md)" >&2; exit 1; }
# Laid beside the registry packages (gitignored), where src/proofs/guarantees/osprey.toml finds them [CI-LINT].
# Its entry is ours, and its interval judge, which knows literals, bounded names and + - *, learns the saturating builtins.
rm -rf "$laid"
mkdir -p "$laid"
for module in "$stock"/*.ospml; do
    [ "${module##*/}" = main.ospml ] || cp "$module" "$laid/"
done
sed 's/^        "Block" => operand (Scopes::kept/        "Call" => Builtins::of (bounds, node)\n&/' "$stock/intervals.ospml" > "$laid/intervals.ospml"
grep -q 'Builtins::of' "$laid/intervals.ospml"
[ "${1:-}" != --lay ] || exit 0
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
checker="$out/checker"
digest=$(cat "$root"/src/proofs/guarantees/*.ospml "$kit"/src/osprey/examples/disciplines/bounded/src/*.ospml | cat - <("$OSPREY_BIN" --version) | shasum | cut -c1-40)
if [ ! -x "$checker" ] || [ "$(cat "$checker.digest" 2>/dev/null)" != "$digest" ]; then
    mkdir -p "$out"
    "$OSPREY_BIN" --check --warnings-as-errors "$root/src/proofs/guarantees"
    "$OSPREY_BIN" "$root/src/proofs/guarantees" --compile --quiet -o "$checker"
    echo "$digest" > "$checker.digest"
fi

# One JSON line per module: its path, its source and the syntax tree the compiler parses from it.
request() {
    "$OSPREY_BIN" "$1" --ast-json > "$work/ast.json"
    jq -cn --arg path "${1#"$root"/}" --rawfile source "$1" --slurpfile ast "$work/ast.json" '{path: $path, source: $source, ast: $ast[0]}'
}

modules=("$@")
[ $# -gt 0 ] || modules=("$root"/src/synth/src/*.ospml "$root"/src/osc/src/*.ospml)
for module in "${modules[@]}"; do request "$module"; done > "$work/modules.jsonl"
"$checker" < "$work/modules.jsonl" | tee "$work/verdict"
grep -q '^GUARANTEES .* broken=0$' "$work/verdict" || { echo "guarantees: a promise is broken" >&2; exit 1; }
[ $# -eq 0 ] || exit 0

figure() { sed -n "s/^GUARANTEES.* $1=\([0-9]*\).*/\1/p" "$work/verdict"; }
while read -r name floor; do
    [ "$(figure "$name")" -ge "$floor" ] || { echo "guarantees: $name fell below $floor" >&2; exit 1; }
done < "$root/src/proofs/guarantees/floor"
while read -r name ceiling; do
    [ "$(figure "$name")" -le "$ceiling" ] || { echo "guarantees: $name rose above $ceiling" >&2; exit 1; }
done < "$root/src/proofs/guarantees/ceiling"

# The gate must be able to fail: its verdict on the planted calls is pinned, and undecodable ASTs are refused.
request "$root/src/proofs/guarantees/planted/planted.ospml" | "$checker" | diff "$root/src/proofs/guarantees/planted/verdict" - || { echo "guarantees: the judge changed its mind on the planted calls" >&2; exit 1; }
[[ "$(printf '%s\n' '{"path":"bad.ospml","ast":null}' | "$checker")" == *bounded/parse* ]] || { echo "guarantees: accepted undecodable AST" >&2; exit 1; }
