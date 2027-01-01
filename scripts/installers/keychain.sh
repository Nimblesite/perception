#!/usr/bin/env bash
# [RELEASE-SIGNING] Gives a release's runner Nimblesite's two Developer ID certificates and the notary's key, for macos.sh and vst3-macos.sh to use, and takes
# them away again. They live in a keychain and a folder of their own. Without the secrets the installer is built unsigned.
# Usage: scripts/installers/keychain.sh set-up | remove
set -euo pipefail
# shellcheck source=scripts/installers/apple-secrets.sh
source "$(dirname "$0")/apple-secrets.sh"
if [[ $1 == remove ]]; then
    own=$RUNNER_TEMP/apple
    security delete-keychain "$own/signing.keychain-db" 2> /dev/null || true
    rm -rf "${own:?}"
    exit 0
fi
apple_secrets "The Mac installers are NOT signed or notarized" APPLE_SIGNING_CERTIFICATES_P12 APPLE_SIGNING_CERTIFICATES_PASSWORD \
    APP_STORE_CONNECT_PRIVATE_KEY APP_STORE_CONNECT_KEY_ID APP_STORE_CONNECT_ISSUER_ID || exit 0
own=$RUNNER_TEMP/apple
umask 077
mkdir -p "$own"
keychain=$own/signing.keychain-db
password=$(openssl rand -hex 24)
base64 --decode <<< "$APPLE_SIGNING_CERTIFICATES_P12" > "$own/signing.p12"
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 7200 "$keychain"
security unlock-keychain -p "$password" "$keychain"
security import "$own/signing.p12" -k "$keychain" -f pkcs12 -P "$APPLE_SIGNING_CERTIFICATES_PASSWORD" -T /usr/bin/codesign -T /usr/bin/pkgbuild
rm "$own/signing.p12"
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" > /dev/null
security list-keychains -d user -s "$keychain" login.keychain-db
# An app and a plug-in are signed with the first, a .pkg with the second.
held=$(security find-identity -v "$keychain")
for kind in Application Installer; do
    [[ $held == *"Developer ID $kind: "*"(M8F8L5N745)"* ]] ||
        { echo "keychain.sh: APPLE_SIGNING_CERTIFICATES_P12 holds no Developer ID $kind certificate of team M8F8L5N745" >&2; exit 1; }
done
printf '%s\n' "$APP_STORE_CONNECT_PRIVATE_KEY" > "$own/notary.p8"
xcrun notarytool store-credentials perception-notary --keychain "$keychain" --key "$own/notary.p8" \
    --key-id "$APP_STORE_CONNECT_KEY_ID" --issuer "$APP_STORE_CONNECT_ISSUER_ID"
rm "$own/notary.p8"
echo "NOTARY_KEYCHAIN=$keychain" >> "$GITHUB_ENV"
