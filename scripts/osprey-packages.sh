#!/usr/bin/env bash
# Lays the Osprey packages Perception's osprey.toml source roots name into <root>/src/osprey/packages/<name>
# (gitignored), exactly the releases scripts/packages/osprey.lock pins, fetched from the package registry by the
# released osprey-pkg and verified against the lock [REPO-SPLIT-DISTRIBUTION]. Nothing comes from an ospreylang checkout.
# Usage: scripts/osprey-packages.sh [root]   (root defaults to this checkout; scripts/workspace.sh passes the workspace)
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
root=$(cd "${1:-$here}" && pwd)
dest=$root/src/osprey/packages
lock=$here/scripts/packages/osprey.lock
stamp=$(cksum < "$lock")
[ "$(cat "$dest/.lock" 2>/dev/null)" = "$stamp" ] && exit 0
pkg=$(bash "$here/scripts/osprey-pkg.sh")
store=$HOME/.cache/perception/packages
mkdir -p "$store"
cp "$here/scripts/packages/osprey.toml" "$lock" "$store/"
# Quiet when it works; a failing fetch or verify prints osprey-pkg's report and fails the lay.
quiet() { local out; out=$(cd "$store" && "$pkg" "$@" 2>&1) || { echo "osprey-pkg $*: $out" >&2; probe >&2; return 1; }; }
# What packages-api answered this host, per request (osprey-pkg gives each 10 s), so a failed fetch names its cause.
probe() {
    local api=https://packages-api.ospreylang.dev digest
    curl -sS -o /dev/null -w "%{http_code} %{size_download}B %{time_total}s /v1/packages\n" "$api/v1/packages" || true
    for digest in $(python3 -c 'import json,sys; [print(p["release"]["digest"]) for p in json.load(open(sys.argv[1]))["packages"]]' "$lock"); do
        curl -sS -o /dev/null -w "%{http_code} %{size_download}B %{time_total}s $digest\n" "$api/v1/releases/$digest/source" || true
    done
}
quiet fetch
quiet verify --offline
rm -rf "${root:?}/src/osprey/packages"
mkdir -p "$dest"
python3 -c 'import json,sys; [print(p["release"]["package"]["name"], p["release"]["digest"].split(":")[1]) for p in json.load(open(sys.argv[1]))["packages"]]' "$lock" |
    while read -r name digest; do cp -R "$store/.osprey/packages/@osprey/$name/$digest" "$dest/${name//-/_}"; done
echo "$stamp" > "$dest/.lock"
