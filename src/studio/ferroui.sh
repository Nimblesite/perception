#!/usr/bin/env bash
# Perception Studio in the released FerroUI host [DAW-HOST-FERROUI] [REPO-SPLIT]: osprey-native (brew install
# nimblesite/tap/osprey-native, or scoop install osprey-native) builds the app and starts the FerroUI kit it fetches
# from its own release ([NATIVE-KIT]). Every argument goes to the app. Nothing is built from host source.
set -euo pipefail
command -v osprey-native >/dev/null || { echo "osprey-native is missing: brew trust --formula nimblesite/tap/osprey nimblesite/tap/osprey-pkg nimblesite/tap/osprey-native && brew install nimblesite/tap/osprey-native (Windows: scoop install osprey-native) [DAW-HOST-FERROUI]" >&2; exit 1; }
cd "$(dirname "$0")"
# A kit serves one compiler version [REPO-SPLIT-HOSTS]: osprey-native 0.14.1's FerroUI kit targets
# osprey 0.46.3 (Nimblesite/osprey-native#124), while the rest of Perception builds with scripts/osprey-version.
kit_tag=""
[ "$(osprey-native --version | awk '{print $2}')" = "0.14.1" ] && kit_tag="v0.46.3"
compiler=$(OSPREY_TAG="$kit_tag" bash ../../scripts/osprey-compiler.sh)
repo="$(cd ../.. && pwd)"
export OSPREY_REAL="$compiler" OSPREY_BIN="$repo/scripts/osprey-once.sh" PATH="${compiler%/*}:$PATH"
exec osprey-native run --host ferroui -- "$@"
