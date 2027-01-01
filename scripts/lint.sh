#!/usr/bin/env bash
# [CI-LINT] Every check of this checkout that is not the Osprey compiler's: any finding fails. Tools run
# at pinned versions through uvx, so a laptop and CI agree byte for byte. Needs uv and node.
# Usage: scripts/lint.sh (from anywhere).
set -euo pipefail
cd "$(dirname "$0")/.."
tool() { uvx --quiet --from "$1" "${@:2}"; }
tracked() { git ls-files -- "$@"; }
mapfile -t shell < <(tracked '*.sh')
mapfile -t python < <(tracked '*.py')
mapfile -t native < <(tracked '*.c' '*.cpp' '*.h' '*.mm')
mapfile -t scripts < <(tracked '*.mjs' ':!src/studio/website')

# Two manifests are not projects of their own: scripts/packages only pins the registry lock, and src/studio is checked as
# the project osprey-pkg writes from it, src/studio/.osprey/build.
echo "==> Every Osprey project is checked with warnings as errors (LINT_PROJECTS in scripts/make/perception.mk)"
listed=" $(printf "include scripts/make/perception.mk\nlisted:\n\t@echo \$(LINT_PROJECTS)\n" | make -s -f - BIN=: listed) "
unchecked=$(tracked '*osprey.toml' ':!scripts/packages' ':!src/studio/osprey.toml' | xargs -n1 dirname | while read -r project; do
  [[ "$listed" == *" $project "* ]] || echo "$project"
done)
[ -z "$unchecked" ] || { echo "never checked by perception-lint:"; echo "$unchecked"; exit 1; }
echo "==> No build reads an ospreylang checkout: packages from the registry, hosts from brew and scoop [REPO-SPLIT-DISTRIBUTION]"
coupled=$(git grep -n -E 'cache/perception/workspace|src/toolchain/compiler/|packages/ferroui|target/(debug|release)/osprey|github\.com/Nimblesite/osprey(\.git)?["[:space:]]' -- . ':!scripts/lint.sh' ':!docs' ':!*.md' ':!scripts/osprey-source.sh' ':!src/proofs/synth/reflect/Cargo.toml' || [ $? = 1 ])
[ -z "$coupled" ] || { echo "reads ospreylang's tree:"; echo "$coupled"; exit 1; }

echo "==> FerroUI is the only UI host: GPUI appears only where it is banned [DAW-HOST-FERROUI]"
gpui=$(git grep -n -i gpui -- . ':!scripts/lint.sh' || [ $? = 1 ])
gpui=$(grep -v -i banned <<<"$gpui" || [ $? = 1 ])
# gpuIota is Osprey's own GPU builtin; its name alone is no GPUI.
gpui=$(grep -i gpui <<<"${gpui//gpuIota/}" || [ $? = 1 ])
[ -z "$gpui" ] || { echo "GPUI is banned; use FerroUI:"; echo "$gpui"; exit 1; }

echo "==> Steinberg's VST3 SDK never enters the repository, not even gitignored [STUDIO-VST]"
vst_dirs=$(find . -maxdepth 4 \( -iname '*vst3sdk*' -o -iname '*vstgui*' \) -not -path './.git/*' || true)
[ -z "$vst_dirs" ] || { echo "VST3 SDK files must not live inside the repository (even gitignored):"; echo "$vst_dirs"; exit 1; }
vst_refs=$(git grep -n 'target/vst3sdk' -- . ':!scripts/lint.sh' || [ $? = 1 ])
[ -z "$vst_refs" ] || { echo "drags Steinberg's VST3 SDK into the repository:"; echo "$vst_refs"; exit 1; }

echo "==> Every action a workflow uses resolves to a published tag or branch"
grep -rhoE 'uses: [^./][^ ]*@[^ ]+' .github | sort -u | while read -r _ ref; do
  repo=$(cut -d/ -f1,2 <<<"${ref%@*}")
  ver=${ref#*@}
  if [[ "$ver" =~ ^[0-9a-f]{40}$ ]]; then
    # Read every ref first: `grep -q` stops at its match, and under pipefail the SIGPIPE it leaves ls-remote fails the check.
    refs=$(git ls-remote "https://github.com/$repo") || { echo "unreachable: $repo"; exit 1; }
    grep -q "^${ver}[[:space:]]" <<<"$refs" || { echo "unresolvable: $ref"; exit 1; }
  else
    git ls-remote --exit-code "https://github.com/$repo" "refs/tags/$ver" "refs/heads/$ver" >/dev/null || { echo "unresolvable: $ref"; exit 1; }
  fi
done

echo "==> Shell"
# `wait "$a" && wait "$b"` goes on when the first job failed: `set -e` looks only at the last command of an && list.
hidden=$(git grep -n -E 'wait [^&;]*[$][^&;]* && ' -- '*.sh' '*.mk' '*.yml' Makefile ':!scripts/lint.sh' || [ $? = 1 ])
[ -z "$hidden" ] || { echo "a failed background job goes unnoticed; give each wait its own command:"; echo "$hidden"; exit 1; }
# `< <(checker)` hides the checker's failure from `set -e`: take its output with `$(...)` first.
hidden=$(git grep -n -E '< <[(](python3|node|bash) ' -- '*.sh' '*.mk' '*.yml' Makefile ':!scripts/lint.sh' || [ $? = 1 ])
[ -z "$hidden" ] || { echo "a failed check goes unnoticed; take its output with \$(...) first:"; echo "$hidden"; exit 1; }
tool shellcheck-py==0.12.0.1 shellcheck "${shell[@]}"

echo "==> Python"
tool ruff==0.17.7 ruff check "${python[@]}"
tool ruff==0.17.7 ruff format --check "${python[@]}"

echo "==> The singing adapter puts words on notes [SINGING-ADAPTER]"
(cd src/toolchain/models/singing && uvx --quiet --with numpy==2.4.0 python -m unittest --quiet test_score)

echo "==> C, C++ and Objective-C++"
tool clang-format==23.1.5 clang-format --dry-run --Werror "${native[@]}"

echo "==> JavaScript"
for file in "${scripts[@]}"; do node --check "$file"; done
node --test scripts/ci-changes.test.mjs scripts/devcontainer.test.mjs scripts/release.test.mjs scripts/plan-index.test.mjs scripts/unless-unchanged.test.mjs scripts/module-specs.test.mjs

echo "==> Every synth module has its papers, proof and test [SYNTH-MODULES]"
node scripts/module-specs.mjs

echo "==> Duplication gate (.deslop.toml + CI Nimblesite/Deslop action at latest release)"
deslop_ver=$(sed -n 's/^version=//p' scripts/install-deslop.sh)
grep -qE '^max_duplication_percent[[:space:]]*=' .deslop.toml || { echo ".deslop.toml missing max_duplication_percent"; exit 1; }
grep -qF "uses: Nimblesite/Deslop@v$deslop_ver" .github/workflows/ci.yml || { echo "ci.yml must run uses: Nimblesite/Deslop@v$deslop_ver matching scripts/install-deslop.sh"; exit 1; }
! grep -qE 'no-fail-over:[[:space:]]*"?true"?' .github/workflows/ci.yml || { echo "ci.yml must not disable the Deslop fail-over gate"; exit 1; }
scripts/install-deslop.sh --check-latest
mkdir -p target
if [ "${SKIP_DESLOP:-0}" != 1 ]; then
  [ "$(target/bin/deslop --version 2>/dev/null)" = "deslop $deslop_ver" ] || scripts/install-deslop.sh target/bin
  target/bin/deslop . --nohtml --nojson --output target/deslop-report --log-to-console --log-level error --no-color
  sed -n '1,4p' target/deslop-report.txt
fi
