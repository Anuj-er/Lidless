#!/bin/bash
# Package a universal Lidless.app without touching the installed app.
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:-2.1.1}
if [[ $# -gt 1 || ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo 'Usage: ./scripts/make-dmg.sh [X.Y.Z]' >&2
    exit 2
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app="$work/stage/Lidless.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
# Local builds are offline by default. Only a distribution build (or
# an explicit updater test) embeds Sparkle and its pinned public key.
identity=${LIDLESS_DEVELOPER_ID:-}
public_key=${LIDLESS_UPDATE_PUBLIC_KEY:-}
sign=(/usr/bin/codesign --force --sign - --timestamp=none)
flags=(-O)
if [[ -n "$identity" ]]; then
    [[ "$identity" == "Developer ID Application: "* && -n "$public_key" ]] || {
        echo "A Developer ID Application identity and update public key are required." >&2
        exit 1
    }
    sign=(/usr/bin/codesign --force --sign "$identity" --options runtime --timestamp)
fi
if [[ -n "$public_key" ]]; then
    [[ "$public_key" =~ ^[a-zA-Z0-9+/]{43}=$ ]] || { echo "Invalid Sparkle public key." >&2; exit 1; }
    tools="$work/sparkle"
    mkdir -p "$tools" "$contents/Frameworks"
    archive="${LIDLESS_SPARKLE_ARCHIVE:-$work/Sparkle.tar.xz}"
    if [[ ! -f "$archive" ]]; then
        curl -fsSL --retry 3 https://github.com/sparkle-project/Sparkle/releases/download/2.11.1/Sparkle-2.11.1.tar.xz -o "$archive"
    fi
    expected=d1ab0b72bb04127d1bc3c530a65521a69399149c772d18937e4b5a18a73ade98
    [[ $(shasum -a 256 "$archive" | awk '{print $1}') == "$expected" ]] || {
        echo "Unexpected Sparkle archive checksum." >&2
        exit 1
    }
    tar xJf "$archive" -C "$tools"
    flags+=(-D LIDLESS_UPDATES -F "$tools" -Xlinker -rpath -Xlinker @executable_path/../Frameworks)
    framework="$contents/Frameworks/Sparkle.framework"
    cp -R "$tools/Sparkle.framework" "$framework"
    cp "$tools/LICENSE" "$contents/Resources/Sparkle-LICENSE.txt"
    nested="$framework/Versions/B"
    "${sign[@]}" "$nested/XPCServices/Installer.xpc"
    "${sign[@]}" --preserve-metadata=entitlements "$nested/XPCServices/Downloader.xpc"
    "${sign[@]}" "$nested/Autoupdate"
    "${sign[@]}" "$nested/Updater.app"
    "${sign[@]}" "$framework"
fi
for arch in arm64 x86_64; do
    swiftc "${flags[@]}" -target "$arch-apple-macos13.0" main.swift -o "$work/$arch"
done
binary="$contents/MacOS/Lidless"
lipo -create "$work/arm64" "$work/x86_64" -output "$binary"
lipo "$binary" -verify_arch arm64
lipo "$binary" -verify_arch x86_64

cat > "$contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.anuj.lidless</string>
  <key>CFBundleExecutable</key><string>Lidless</string>
  <key>CFBundleName</key><string>Lidless</string>
  <key>CFBundleIconFile</key><string>AppIcon.icns</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
# Require the actual artwork for both the signed app and the mounted volume.
iconutil -c iconset assets/AppIcon.icns -o "$work/check.iconset"
cp assets/AppIcon.icns "$contents/Resources/"
cp LICENSE "$contents/Resources/LICENSE.txt"
python3 scripts/make-guide.py "$contents/Resources/Lidless.html"
plist="$contents/Info.plist"
if [[ -n "$public_key" ]]; then
    plutil -insert SUPublicEDKey -string "$public_key" "$plist"
    plutil -insert SUFeedURL -string "https://github.com/Anuj-er/Lidless/releases/latest/download/appcast.xml" "$plist"
    plutil -insert SUEnableAutomaticChecks -bool NO "$plist"
    plutil -insert SUAllowsAutomaticUpdates -bool YES "$plist"
    plutil -insert SURequireSignedFeed -bool YES "$plist"
    plutil -insert SUVerifyUpdateBeforeExtraction -bool YES "$plist"
fi
plutil -lint "$plist"
"${sign[@]}" "$app"
codesign --verify --strict --deep --verbose "$app"
"$binary" --self-test

stage="$work/stage"
ln -s /Applications "$stage/Applications"
cp assets/AppIcon.icns "$stage/.VolumeIcon.icns"
SetFile -a C "$stage"
cp assets/dmg/background.tiff "$stage/.background.tiff"
cp assets/dmg/FinderLayout "$stage/.DS_Store"

# Build without a writable mount, Finder, or Automation permissions.
TZ=UTC hdiutil makehybrid -hfs -hfs-volume-name Lidless -hfs-openfolder "$stage" \
    -o "$work/raw.dmg" "$stage"

# Finder's background alias includes volume and file creation dates and a
# catalog ID. Bind the template to this HFS+ image before compression.
python3 - "$work/raw.dmg" "$app" <<'PY'
from pathlib import Path
from struct import pack
import sys

image = Path(sys.argv[1])
data = bytearray(image.read_bytes())
layout = Path("assets/dmg/FinderLayout").read_bytes()
if data.count(layout) != 1:
    sys.exit("Cannot locate a unique Finder layout in the disk image")
offset = data.index(layout)

# Read only leaf records in the HFS+ catalog. A raw byte search can
# also match a directory thread, index key or file contents.
def number(at, n=4):
    return int.from_bytes(data[at:at + n], "big")

header = data.index(b"H+\x00\x04", 1024)
block = number(header + 40)
catalog = header - 1024 + block * number(header + 288)
node_size = number(catalog + 32, 2)
leaf = number(catalog + 24)
catalog_blocks = number(header + 292)
if not leaf or node_size < 512 or node_size & (node_size - 1):
    sys.exit("Invalid HFS+ catalog")
records, visited = {}, set()
while leaf:
    node = catalog + leaf * node_size
    if leaf in visited or (leaf + 1) * node_size > block * catalog_blocks or data[node + 8] != 255:
        sys.exit("Unsupported HFS+ catalog layout")
    visited.add(leaf)
    for i in range(number(node + 10, 2)):
        key = node + number(node + node_size - 2 * (i + 1), 2)
        record = key + 2 + number(key, 2)
        kind = number(record, 2)
        if kind not in (1, 2):
            continue
        name = data[key + 8:record].decode("utf-16be")
        records[number(key + 2), name, kind] = memoryview(data)[record:record + 64]
    leaf = number(node)

def catalog_record(parent, name, kind):
    if (parent, name, kind) not in records:
        sys.exit(f"Missing HFS+ record for {name} in {parent}")
    return records[parent, name, kind]

root = catalog_record(1, "Lidless", 1)
background = catalog_record(2, ".background.tiff", 2)
if not root[56] & 4:
    sys.exit("Missing custom volume icon flag")
# makehybrid assigns (-1, -1) icon positions to every file and folder.
# Inside a signed bundle this creates FinderInfo attributes that fail
# codesign --strict. Clear only the generated positions within Lidless.app.
def clear_positions(path, parent):
    directory = not path.is_symlink() and path.is_dir()
    record = catalog_record(parent, path.name, 1 if directory else 2)
    if record[58:62] == b"\xff" * 4:
        record[58:62] = bytes(4)
    # HFS+ needs its symlink type, creator and alias flag for framework links.
    expected = b"slnkrhap\x80\x00" if path.is_symlink() else b""
    if record[48:64] != expected.ljust(16, b"\0"):
        sys.exit(f"Unexpected Finder metadata for {path.name}")
    if directory:
        for child in path.iterdir():
            clear_positions(child, int.from_bytes(record[8:12], "big"))

clear_positions(Path(sys.argv[2]), 2)

# Each timestamp occurs in both the standard and high-resolution alias fields.
for marker, value, count in [
    (0xC0FFEE01, root[12:16], 2),
    (0xC0FFEE02, background[12:16], 2),
    (0xC0FFEE03, background[8:12], 1),
]:
    token = pack(">I", marker)
    if layout.count(token) != count:
        sys.exit("Unexpected Finder background alias template")
    layout = layout.replace(token, value)

data[offset:offset + len(layout)] = layout
image.write_bytes(data)
PY

image="Lidless-$version.dmg"
hdiutil convert "$work/raw.dmg" -format UDZO -o "$work/$image"
if [[ -n "$identity" ]]; then
    codesign --force --timestamp --sign "$identity" "$work/$image"
    codesign --verify --strict "$work/$image"
fi
hdiutil verify "$work/$image"
output=${LIDLESS_OUTPUT_DIR:-build}
mkdir -p "$output"
mv "$work/$image" "$output/$image"
shasum -a 256 "$output/$image"
if [[ -n "$public_key" && -n "${LIDLESS_SIGN_TOOL_DIR:-}" ]]; then
    mkdir -p "$LIDLESS_SIGN_TOOL_DIR"
    cp "$tools/bin/sign_update" "$LIDLESS_SIGN_TOOL_DIR/"
fi
