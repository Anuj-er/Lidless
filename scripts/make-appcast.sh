#!/bin/bash
# Sign the exact final DMG, check the embedded public key and sign the feed.
set -euo pipefail
version=${1:?Expected X.Y.Z}
image=${2:?Expected the final DMG}
signer=${3:?Expected Sparkle sign_update}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && -f "$image" && -x "$signer" ]] || exit 2
: "${LIDLESS_UPDATE_PUBLIC_KEY:?Missing Sparkle public key}"
: "${LIDLESS_UPDATE_KEY_FILE:?Missing path to Sparkle signing key}"
feed="$(dirname "$image")/appcast.xml"
sign=("$signer" --ed-key-file "$LIDLESS_UPDATE_KEY_FILE")
signature=$("${sign[@]}" -p "$image")
# Reject a mismatched signing key even if both keys are individually valid.
swift - "$image" "$signature" <<'SWIFT'
import Foundation
import CryptoKit
let data = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]), options: .mappedIfSafe)
guard let pub = Data(base64Encoded: ProcessInfo.processInfo.environment["LIDLESS_UPDATE_PUBLIC_KEY"] ?? ""),
      let key = try? Curve25519.Signing.PublicKey(rawRepresentation: pub),
      let sig = Data(base64Encoded: CommandLine.arguments[2]),
      key.isValidSignature(sig, for: data) else {
    fputs("Update signature does not match the app public key.\n", stderr)
    exit(1)
}
SWIFT
cat > "$feed" <<XML
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Lidless</title>
    <item>
      <title>Lidless $version</title>
      <pubDate>$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S +0000')</pubDate>
      <sparkle:version>$version</sparkle:version>
      <sparkle:shortVersionString>$version</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <enclosure url="https://github.com/Anuj-er/Lidless/releases/download/v$version/Lidless-$version.dmg"
        length="$(stat -f %z "$image")" type="application/octet-stream" sparkle:edSignature="$signature"/>
    </item>
  </channel>
</rss>
XML
"${sign[@]}" "$feed"
"${sign[@]}" --verify "$feed"
