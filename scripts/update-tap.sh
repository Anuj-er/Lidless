#!/bin/bash
# Run after publishing a tag. Pass a checkout of Anuj-er/homebrew-tap.
# Review and commit the resulting Formula/lidless.rb diff in that checkout.
set -euo pipefail

if [[ $# != 2 || ! $1 =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Usage: $0 vX.Y.Z /path/to/homebrew-tap" >&2
    exit 2
fi

version=${1#v}
formula="$2/Formula/lidless.rb"
url="https://github.com/Anuj-er/Lidless/archive/refs/tags/v$version.tar.gz"
[[ -f "$formula" && ! -L "$formula" ]] || { echo "Missing regular file: $formula" >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 3 "$url" -o "$work/source.tar.gz"
tar -tzf "$work/source.tar.gz" "Lidless-$version/main.swift" >/dev/null
sha=$(shasum -a 256 "$work/source.tar.gz" | awk '{print $1}')
[[ $sha =~ ^[0-9a-f]{64}$ ]]

awk -v url="$url" -v version="$version" -v sha="$sha" '
    /^  url "https:\/\/github\.com\/Anuj-er\/Lidless\/archive\/refs\/tags\/v[0-9.]+\.tar\.gz"$/ {
        $0 = "  url \"" url "\""; urls++
    }
    /^  version "[0-9.]+"/ {
        new_version = "  version \"" version "\""
        changed = ($0 != new_version)
        $0 = new_version
        versions++
    }
    /^  revision [0-9]+$/ && changed { next }
    /^  sha256 "[a-f0-9]+"/ { $0 = "  sha256 \"" sha "\""; hashes++ }
    { print }
    END { if (urls != 1 || versions != 1 || hashes != 1) exit 1 }
' "$formula" > "$work/lidless.rb" || {
    echo "Unexpected formula format. No changes made." >&2
    exit 1
}

if cmp -s "$formula" "$work/lidless.rb"; then
    echo "Lidless $version already matches $sha"
else
    cat "$work/lidless.rb" > "$formula"
    echo "Updated $formula to $version ($sha). Review the diff before committing."
fi
