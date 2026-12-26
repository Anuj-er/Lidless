#!/bin/bash
# Produce signed distribution artifacts locally. Never publish from this script.
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:?Expected X.Y.Z}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
: "${LIDLESS_DEVELOPER_ID:?Set your Developer ID Application identity}"
: "${LIDLESS_NOTARY_PROFILE:?Set a notarytool Keychain profile}"
: "${LIDLESS_UPDATE_PUBLIC_KEY:?Set the Sparkle public key}"
: "${LIDLESS_UPDATE_KEY_FILE:?Set the Sparkle private key file path}"
[[ -r "$LIDLESS_UPDATE_KEY_FILE" ]] || { echo "Cannot read the update key." >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export LIDLESS_OUTPUT_DIR="$work/out" LIDLESS_SIGN_TOOL_DIR="$work/tools"
bash scripts/make-dmg.sh "$version"
image="$work/out/Lidless-$version.dmg"
notary=(--keychain-profile "$LIDLESS_NOTARY_PROFILE")
if [[ -n "${LIDLESS_NOTARY_KEYCHAIN:-}" ]]; then
    notary+=(--keychain "$LIDLESS_NOTARY_KEYCHAIN")
fi
xcrun notarytool submit "$image" "${notary[@]}" \
    --wait --output-format json > "$work/notary.json"
if [[ $(plutil -extract status raw "$work/notary.json") != Accepted ]]; then
    echo "Notarization failed. Review submission $(plutil -extract id raw "$work/notary.json")." >&2
    exit 1
fi
xcrun stapler staple "$image"
xcrun stapler validate "$image"
hdiutil verify "$image"
codesign --verify --strict "$image"
bash scripts/make-appcast.sh "$version" "$image" "$work/tools/sign_update"
mkdir -p build/release
mv "$image" "$work/out/appcast.xml" build/release/
shasum -a 256 "build/release/Lidless-$version.dmg"
