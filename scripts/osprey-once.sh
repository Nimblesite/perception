#!/usr/bin/env bash
# [BUILD-INCREMENTAL] The compiler OSPREY_REAL, without the program nobody runs: `osprey-pkg build` lays the project out
# and then builds all of it into .osprey/build, and osprey-native, or lint, compiles or checks that same project next.
# So `build` does nothing here, and every error is still reported by the step that follows.
set -euo pipefail
[ "${1:-}" != build ] || exit 0
exec "${OSPREY_REAL:?names the released compiler}" "$@"
