# shellcheck shell=bash
# [RELEASE-SIGNING] Sourced. Finds Nimblesite's certificates and sends a signed installer to Apple's notary.

# `certificate <name, a sed pattern>` prints the first certificate so named, or nothing. Sorted, so a keychain with several always gives
# the same one.
certificate() { security find-identity -v | sed -n "s/.*\"\($1\)\".*/\1/p" | sort -u | head -1; }

# `notarize <installer> <spctl option>...` staples the notary's ticket to it and asks Gatekeeper, as a user's Mac will. A release that was given the login (NOTARY_KEYCHAIN) must notarize or fail;
# only a laptop may have none.
notarize() {
    local file=$1 notary=(--keychain-profile perception-notary ${NOTARY_KEYCHAIN:+--keychain "$NOTARY_KEYCHAIN"})
    shift
    if [[ -z ${NOTARY_KEYCHAIN:-} ]] && ! xcrun notarytool history "${notary[@]}" > /dev/null 2>&1; then
        echo "${0##*/}: signed, NOT notarized: no notary login named perception-notary"
        return 0
    fi
    xcrun notarytool submit "$file" "${notary[@]}" --wait --timeout 30m || return 1
    xcrun stapler staple "$file" || return 1
    spctl --assess "$@" "$file"
}
