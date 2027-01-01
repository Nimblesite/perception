#!/usr/bin/env bash
# [DAW-LINUX-INSTALL] Installs the .deb as a user does, then proves the installed app on a clean PATH: it opens a
# drawn FerroUI window, copies the example song on first launch and keeps edits after, renders the whole example song
# with the bundled daw, and uninstalls cleanly without touching the user's songs.
# Usage: scripts/installers/linux-check.sh <package.deb> <picture.png>
set -euo pipefail
deb=${1:?usage: linux-check.sh <package.deb> <picture.png>}
picture=${2:?usage: linux-check.sh <package.deb> <picture.png>}
repo=$(cd "$(dirname "$0")/../.." && pwd)
extension=$(bash "$repo/scripts/project-extension.sh")
project="codex-version.$extension"
work=$(mktemp -d)
installed=0
cleanup() {
    if [[ $installed -eq 1 ]]; then
        sudo dpkg -r perception-studio >/dev/null 2>&1 || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT
fail() { echo "linux-check: $*" >&2; exit 1; }

pkg_name=$(dpkg-deb -f "$deb" Package)
pkg_ver=$(dpkg-deb -f "$deb" Version)
pkg_arch=$(dpkg-deb -f "$deb" Architecture)
[[ $pkg_name == perception-studio ]] || fail "Package is '$pkg_name', expected perception-studio"
[[ $pkg_ver =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Version '$pkg_ver' is not a release version"
[[ $pkg_arch == amd64 ]] || fail "Architecture is '$pkg_arch', expected amd64"

sudo apt-get install -y "$(realpath "$deb")"
installed=1

app=/opt/perception-studio
desktop=/usr/share/applications/perception-studio.desktop
icon=/usr/share/icons/hicolor/512x512/apps/perception-studio.png
[[ -x /usr/bin/perception-studio ]] || fail "/usr/bin/perception-studio is missing or not executable"
[[ -s $icon ]] || fail "application icon $icon is missing"
desktop-file-validate "$desktop" || fail "$desktop failed desktop-file-validate"

# Every skin image the machine draws ({{assets}}/skins/...) is installed beside it, and not empty.
missing=$(grep -o '{{assets}}/[^"]*' "$app/share/signal_flow.machine.json" | sort -u |
    while IFS= read -r asset; do [[ -s "$app/share/${asset#'{{assets}}/'}" ]] || echo "$asset"; done)
[[ -z $missing ]] || fail "the package lacks the machine's skin images: ${missing//$'\n'/ }"

# A user's machine has no Homebrew, Git or Osprey compiler on PATH.
clean_path=/usr/bin:/bin
home="$work/home"
shots="$work/shots"
mkdir -p "$home" "$shots"
cat > "$work/self-test.json" <<'JSON'
{
  "steps": [
    { "wait": "Play" },
    { "shot": "studio" }
  ]
}
JSON

(cd / && env -i HOME="$home" PATH="$clean_path" /usr/bin/perception-studio --headless --self-test "$work/self-test.json" "$shots") \
    || fail "installed perception-studio failed headless self-test"

song="$home/.local/share/Perception Studio/$project"
cmp -s "$repo/src/studio/tracks/$project" "$song" || fail "first launch did not copy the example song to $song"
[[ -s "$shots/studio.access.txt" ]] || fail "headless self-test wrote no accessibility tree"
grep -q 'button "Timeline"' "$shots/studio.access.txt" || fail "Timeline button missing in accessibility tree"
grep -q 'button "Play"' "$shots/studio.access.txt" || fail "Play button missing in accessibility tree"
[[ -s "$shots/studio.png" ]] || fail "headless self-test wrote no screenshot PNG"
cp "$shots/studio.png" "$picture"

# Verify the drawn FerroUI window is not blank (> 40 distinct colours in studio.png).
colours=$(python3 - "$shots/studio.png" <<'PY'
import struct
import sys
import zlib

data = open(sys.argv[1], "rb").read()
assert data[:8] == b"\x89PNG\r\n\x1a\n", "not a PNG"
pos = 8
ihdr = None
idat = bytearray()
while pos < len(data):
    length, ctype = struct.unpack_from(">I4s", data, pos)
    chunk = data[pos + 8 : pos + 8 + length]
    pos += 12 + length
    if ctype == b"IHDR":
        ihdr = struct.unpack(">IIBBBBB", chunk)
    elif ctype == b"IDAT":
        idat.extend(chunk)
    elif ctype == b"IEND":
        break
w, h, depth, ctype, comp, filt, interlace = ihdr
assert depth == 8 and ctype in (2, 6) and interlace == 0, f"unsupported PNG {ihdr}"
bpp = 3 if ctype == 2 else 4
raw = zlib.decompress(bytes(idat))
stride = w * bpp
prev = bytearray(stride)
seen = set()
idx = 0
for y in range(h):
    f = raw[idx]
    idx += 1
    row = bytearray(raw[idx : idx + stride])
    idx += stride
    if f == 1:
        for i in range(bpp, stride):
            row[i] = (row[i] + row[i - bpp]) & 0xFF
    elif f == 2:
        for i in range(stride):
            row[i] = (row[i] + prev[i]) & 0xFF
    elif f == 3:
        for i in range(stride):
            a = row[i - bpp] if i >= bpp else 0
            row[i] = (row[i] + ((a + prev[i]) >> 1)) & 0xFF
    elif f == 4:
        for i in range(stride):
            a = row[i - bpp] if i >= bpp else 0
            b = prev[i]
            c = prev[i - bpp] if i >= bpp else 0
            p = a + b - c
            pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
            pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
            row[i] = (row[i] + pr) & 0xFF
    if y % 9 == 0:
        for x in range(0, w, 9):
            o = x * bpp
            seen.add((row[o], row[o + 1], row[o + 2]))
    prev = row
print(len(seen))
PY
)
[[ $colours -gt 40 ]] || fail "the window is blank: $colours colours"

# Render the whole example song on the clean PATH with the installed renderer.
render_out="$work/render"
mkdir -p "$render_out"
(cd / && env -i HOME="$home" PATH="$clean_path" "$app/bin/daw" "$song" "$render_out") \
    || fail "the installed daw failed to render $song"
wav="$render_out/song.wav"
[[ -f $wav ]] || fail "daw wrote no song.wav"
wav_bytes=$(stat -c%s "$wav")
# Ten seconds of 48 kHz stereo floats is 3.84 MB: a longer file was joined from parts.
[[ $wav_bytes -gt 4194304 ]] || fail "the rendered song is only $wav_bytes bytes"

# Later launches keep the user's edits to the example song, and --song opens another project.
other="$work/other.$extension"
cp "$song" "$other"
printf 'kept\n' > "$song"
shots2="$work/shots2"
mkdir -p "$shots2"
(cd / && env -i HOME="$home" PATH="$clean_path" /usr/bin/perception-studio --song "$other" --headless --self-test "$work/self-test.json" "$shots2") \
    || fail "perception-studio --song failed"
[[ $(cat "$song") == kept ]] || fail "a second launch replaced the user's edited song"

# Uninstall cleanly without touching the user's songs.
sudo dpkg -r perception-studio
installed=0
[[ ! -e $app ]] || fail "uninstalling left $app behind"
[[ ! -e /usr/bin/perception-studio ]] || fail "uninstalling left /usr/bin/perception-studio behind"
[[ ! -e $desktop ]] || fail "uninstalling left $desktop behind"
[[ ! -e $icon ]] || fail "uninstalling left $icon behind"
[[ $(cat "$song") == kept ]] || fail "uninstalling removed or changed the user's song"

echo "linux-check: $deb ok ($pkg_ver), $colours colours, $wav_bytes byte song"
