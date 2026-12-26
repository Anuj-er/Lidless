#!/bin/bash
# Exercise packaging and both signature checks without distribution credentials.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset LIDLESS_DEVELOPER_ID
export LIDLESS_OUTPUT_DIR="$work/out" LIDLESS_SIGN_TOOL_DIR="$work/tools"
export LIDLESS_UPDATE_KEY_FILE="$work/test.key"
swift - "$LIDLESS_UPDATE_KEY_FILE" > "$work/public" <<'SWIFT'
import Foundation
import CryptoKit
let key = Curve25519.Signing.PrivateKey()
try key.rawRepresentation.base64EncodedData().write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print(key.publicKey.rawRepresentation.base64EncodedString())
SWIFT
export LIDLESS_UPDATE_PUBLIC_KEY="$(cat "$work/public")"
bash scripts/make-dmg.sh
images=("$work"/out/Lidless-*.dmg)
image="${images[0]}"
version="${image##*/Lidless-}"
signer="$work/tools/sign_update"
bash scripts/make-appcast.sh "${version%.dmg}" "$image" "$signer"
feed="$work/out/appcast.xml"
signature=$(xmllint --xpath 'string(//*[local-name()="enclosure"]/@*[local-name()="edSignature"])' "$feed")
verify=("$signer" --ed-key-file "$LIDLESS_UPDATE_KEY_FILE" --verify)
"${verify[@]}" "$image" "$signature"
if [[ "${1:-}" == --mount ]]; then
    bash scripts/verify-dmg.sh "$image"
fi
sed 's/<title>Lidless</<title>Modified</' "$feed" > "$work/modified.xml"
printf 'tamper' >> "$image"
if "${verify[@]}" "$work/modified.xml" >/dev/null 2>&1 ||
   "${verify[@]}" "$image" "$signature" >/dev/null 2>&1; then
    echo "Accepted a modified update!" >&2
    exit 1
fi
echo "Verified the update and rejected both modified files."
