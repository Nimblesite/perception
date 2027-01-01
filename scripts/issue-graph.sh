#!/usr/bin/env bash
# [PLAN-INDEX-GRAPH] Draws Perception's open issues with Osprey's own generator (@osprey/issue-graph,
# https://github.com/Nimblesite/osprey/blob/main/docs/specs/ecosystem/IssueGraph.md), run from its source at the pinned tag
# and never copied here, then says where docs/plans/README.md disagrees with GitHub.
# Usage: scripts/issue-graph.sh [out]   Writes graph.json and graph.svg into out (target/issue-graph), with the hover card and
# side panel (issue-graph.js, panel.css) from Osprey's own website. Needs gh and node.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "${1:-$root/target/issue-graph}"
out=$(cd "${1:-$root/target/issue-graph}" && pwd)
osprey=$("$root/scripts/osprey-compiler.sh")
packages=/src/osprey/packages
site=/src/toolchain/website
kit=$("$root/scripts/osprey-source.sh" issue-graph "$packages/issue_graph/" "$packages/jinja2/" "$packages/json/" \
    "$site/issue-graph/panel.css" "$site/src/js/issue-graph.js")
cp "$kit$site/issue-graph/panel.css" "$kit$site/src/js/issue-graph.js" "$out/"
cd "$kit$packages/issue_graph"
"$osprey" . --run --quiet --no-warnings -- build --repo Nimblesite/perception --width 960 --out "$out" \
    --priority-labels showstopper,critical,high
node "$root/scripts/plan-index.mjs" "$out/graph.json" "$root/docs/plans/README.md"
