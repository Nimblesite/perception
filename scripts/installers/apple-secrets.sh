# shellcheck shell=bash
# [RELEASE-SIGNING] Sourced. `apple_secrets <what goes missing> <name>...`: true when every named secret is set. With none of them it
# warns and is false; with only some it stops the script, naming the rest, because half a login is a mistake.
apple_secrets() {
    local without=$1 name missing=()
    shift
    for name in "$@"; do [[ -n ${!name:-} ]] || missing+=("$name"); done
    [[ ${#missing[@]} -gt 0 ]] || return 0
    [[ ${#missing[@]} -eq $# ]] || { echo "${0##*/}: these secrets are missing: ${missing[*]}" >&2; exit 1; }
    echo "::warning::$without: this repository has no $*"
    return 1
}
