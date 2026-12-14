#!/usr/bin/env bash
# The deslop duplication gate scripts/lint.sh runs, at the release it pins, SHA-256 verified, into <dir> (on PATH in CI).
# Usage: scripts/install-deslop.sh <dir>
set -euo pipefail
version=0.41.0
dest=${1:?usage: install-deslop.sh <dir>}
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) target=linux-x64 ;;
    Linux-aarch64) target=linux-arm64 ;;
    Darwin-arm64) target=macos-arm64 ;;
    Darwin-x86_64) target=macos-x64 ;;
    MINGW*-x86_64 | MSYS*-x86_64 | CYGWIN*-x86_64) target=windows-x64 packed=zip binary=deslop.exe ;;
    *) echo "install-deslop: no deslop release for $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac
asset="deslop-$version-$target.${packed:-tar.gz}"
binary=${binary:-deslop}
url="https://github.com/Nimblesite/Deslop/releases/download/v$version/$asset"
sum() { if command -v sha256sum >/dev/null; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
curl -sSfL --retry 3 -o "$tmp/$asset" "$url"
curl -sSfL --retry 3 -o "$tmp/$asset.sha256" "$url.sha256"
(cd "$tmp" && echo "$(awk '{print $1}' "$asset.sha256")  $asset" | sum -c - >/dev/null)
case "$asset" in *.zip) unzip -q "$tmp/$asset" -d "$tmp" ;; *) tar -xzf "$tmp/$asset" -C "$tmp" ;; esac
mkdir -p "$dest"
install -m 0755 "$(find "$tmp" -type f -name "$binary" | head -n 1)" "$dest/$binary"
[ -z "${GITHUB_PATH:-}" ] || echo "$dest" >> "$GITHUB_PATH"
"$dest/$binary" --version
