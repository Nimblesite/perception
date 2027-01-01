#!/usr/bin/env bash
# Perception Studio in the released FerroUI host [DAW-HOST-FERROUI] [REPO-SPLIT]: osprey-native (brew install
# nimblesite/tap/osprey-native, or scoop install osprey-native) builds the app and starts the FerroUI kit it fetches
# from its own release ([NATIVE-KIT]). Every argument goes to the app. Nothing is built from host source.
set -euo pipefail
command -v osprey-native >/dev/null || { echo "osprey-native is missing: brew trust --formula nimblesite/tap/osprey nimblesite/tap/osprey-pkg nimblesite/tap/osprey-native && brew install nimblesite/tap/osprey-native (Windows: scoop install osprey-native) [DAW-HOST-FERROUI]" >&2; exit 1; }
cd "$(dirname "$0")"
# A kit serves one compiler version, and scripts/osprey-version is that one [REPO-SPLIT-HOSTS].
compiler=$(bash ../../scripts/osprey-compiler.sh)
repo="$(cd ../.. && pwd)"
export OSPREY_REAL="$compiler" OSPREY_BIN="$repo/scripts/osprey-once.sh" PATH="${compiler%/*}:$PATH"
# [SYNTH-GPU-RULES] Enable GPU synthesis/analysis by default while preserving explicit OSPREY_GPU overrides.
export OSPREY_GPU="${OSPREY_GPU:-auto}"
exec osprey-native run --host ferroui -- "$@"
