#!/usr/bin/env bash
# Lays the Osprey packages Perception's osprey.toml source roots name into <root>/src/osprey/packages/<name>
# (gitignored), exactly the releases scripts/packages/osprey.lock pins, fetched from the package registry by the
# released osprey-pkg and verified against the lock [REPO-SPLIT-DISTRIBUTION]. Nothing comes from an ospreylang checkout.
# @osprey/uitest comes from a lock of its own, scripts/packages/uitest, which says why.
# Usage: scripts/osprey-packages.sh [root]   (root defaults to this checkout)
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
root=$(cd "${1:-$here}" && pwd)
dest=$root/src/osprey/packages
pins=$here/scripts/packages
stamp=$(cat "$pins/osprey.lock" "$pins/uitest/osprey.lock" | cksum)
[ "$(cat "$dest/.lock" 2>/dev/null)" = "$stamp" ] && exit 0
cache=$HOME/.cache/perception/packages
# Quiet when it works; a failing fetch or verify prints osprey-pkg's report and fails the lay. One that stalls is
# stopped after PKG_SECONDS: a fetch takes seconds, and a silent stall once held CI's job until its 10-minute limit.
bounded() { perl -e 'alarm shift; exec @ARGV or die "cannot run $ARGV[0]: $!\n"' "${PKG_SECONDS:-120}" "$@"; }
quiet() { local out; out=$(cd "$store" && bounded "$pkg" "$@" 2>&1) || { echo "osprey-pkg $*: $out" >&2; probe >&2; return 1; }; }
# What packages-api answered this host, per request (osprey-pkg gives each 10 s), so a failed fetch names its cause.
probe() {
    local api=https://packages-api.ospreylang.dev digest
    curl -sS -m 10 -o /dev/null -w "%{http_code} %{size_download}B %{time_total}s /v1/packages\n" "$api/v1/packages" || true
    for digest in $(python3 -c 'import json,sys; [print(p["release"]["digest"]) for p in json.load(open(sys.argv[1]))["packages"]]' "$lock" | tr -d '\r'); do
        curl -sS -m 10 -o /dev/null -w "%{http_code} %{size_download}B %{time_total}s $digest\n" "$api/v1/releases/$digest/source" || true
    done
}
# Windows: released osprey-pkg.exe cannot run fetch/verify yet (osprey-packages#127 POSIX shell host,
# osprey#492 HTTPS CA store, osprey#493 filesystem builtins). Fetch each locked release from packages-api
# and verify its exact canonical [PACKAGE-SOURCE-CANONICAL] SourceDigest SHA-256 against the lock.
fetch_windows() {
    python3 - "$lock" "$store" <<'PY'
import base64, hashlib, json, os, pathlib, shutil, struct, subprocess, sys, tempfile

API = "https://packages-api.ospreylang.dev"

def valid_rel(rel: str) -> None:
    bad_ctrl = any(ord(c) < 32 or ord(c) == 127 for c in rel)
    if not rel or rel.startswith("/") or "\\" in rel or bad_ctrl or any(p in ("", ".", "..") for p in rel.split("/")):
        raise SystemExit(f"unsafe package path: {rel!r}")

def source_digest(entries: list[tuple[bytes, bytes]]) -> str:
    entries.sort(key=lambda item: item[0])
    h = hashlib.sha256(b"osprey.source.v1\x00" + struct.pack(">I", len(entries)))
    for path_b, raw in entries:
        h.update(struct.pack(">I", len(path_b)) + path_b + b"\x00" + struct.pack(">Q", len(raw)) + hashlib.sha256(raw).digest())
    return "sha256:" + h.hexdigest()

def verify_dir(tree: pathlib.Path, want: str) -> bool:
    if not tree.is_dir():
        return False
    entries: list[tuple[bytes, bytes]] = []
    for p in tree.rglob("*"):
        if p.is_symlink():
            return False
        if p.is_file():
            rel = p.relative_to(tree).as_posix()
            valid_rel(rel)
            entries.append((rel.encode("utf-8"), p.read_bytes()))
    return source_digest(entries) == want

def decode_entries(served: dict) -> list[tuple[bytes, bytes]]:
    entries, seen = [], set()
    for item in served["files"]:
        rel = item["path"]
        valid_rel(rel)
        if rel in seen:
            raise SystemExit(f"duplicate package path: {rel!r}")
        seen.add(rel)
        raw = base64.b64decode(item["base64"]) if "base64" in item else item["text"].encode("utf-8")
        entries.append((rel.encode("utf-8"), raw))
    return entries

def write_verified(target: pathlib.Path, entries: list[tuple[bytes, bytes]], want: str, name: str) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    stage = pathlib.Path(tempfile.mkdtemp(dir=target.parent))
    try:
        for path_b, raw in entries:
            out = stage / path_b.decode("utf-8")
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_bytes(raw)
        if not verify_dir(stage, want):
            raise SystemExit(f"{name}: staged tree failed SourceDigest verification")
        if target.exists():
            shutil.rmtree(target)
        os.replace(stage, target)
    except Exception:
        shutil.rmtree(stage, ignore_errors=True)
        raise

def install_pkg(store_root: pathlib.Path, pkg: dict) -> None:
    name, want = pkg["release"]["package"]["name"], pkg["release"]["digest"]
    algo, hex_digest = want.split(":", 1)
    if algo != "sha256":
        raise SystemExit(f"unsupported digest algorithm: {want}")
    target = store_root / ".osprey" / "packages" / "@osprey" / name / hex_digest
    if verify_dir(target, want):
        return
    served = json.loads(subprocess.check_output(["curl", "-fsSL", "--retry", "3", f"{API}/v1/releases/{want}/source"]))
    entries = decode_entries(served)
    got = source_digest(entries)
    if got != want:
        raise SystemExit(f"{name}: SourceDigest {got} != locked {want}")
    write_verified(target, entries, want, name)

lock = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
store_root = pathlib.Path(sys.argv[2])
for pkg in lock["packages"]:
    install_pkg(store_root, pkg)
PY
}
# Fetches and verifies what the lock in <pins> names, in <store>.
fetch() {
    lock=$1/osprey.lock store=$2
    mkdir -p "$store"
    cp "$1/osprey.toml" "$lock" "$store/"
    case "$(uname -s)" in
        MINGW* | MSYS* | CYGWIN*) fetch_windows ;;
        *)
            pkg=$(bash "$here/scripts/osprey-pkg.sh")
            quiet fetch || quiet fetch
            quiet verify --offline
            ;;
    esac
}
# Lays the packages that the last fetch's lock names, or only the one given.
lay() {
    python3 -c 'import json,sys; [print(p["release"]["package"]["name"], p["release"]["digest"].split(":")[1]) for p in json.load(open(sys.argv[1]))["packages"] if p["release"]["package"]["name"] in (sys.argv[2:] or [p["release"]["package"]["name"]])]' "$lock" "$@" | tr -d '\r' |
        while read -r name digest; do cp -R "$store/.osprey/packages/@osprey/$name/$digest" "$dest/${name//-/_}"; done
}
fetch "$pins" "$cache"
rm -rf "${root:?}/src/osprey/packages"
mkdir -p "$dest"
lay
fetch "$pins/uitest" "$cache/uitest"
lay uitest
echo "$stamp" > "$dest/.lock"
