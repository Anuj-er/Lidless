#!/bin/bash
# Package a universal Lidless.app without touching the installed app.
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:-2.0.0}
if [[ $# -gt 1 || ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo 'Usage: ./scripts/make-dmg.sh [X.Y.Z]' >&2
    exit 2
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app="$work/stage/Lidless.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macos13.0" main.swift -o "$work/$arch"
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
plutil -lint "$contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --verbose "$app"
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

def catalog_record(parent, name, kind):
    # HFS+ catalog key (parent ID, UTF-16 name) followed by the record type.
    key = pack(">IH", parent, len(name)) + name.encode("utf-16be") + pack(">H", kind)
    if data.count(key) != 1:
        sys.exit(f"Cannot identify HFS+ record for {name}")
    start = data.index(key) + len(key) - 2
    return memoryview(data)[start:start + 64]

root = catalog_record(1, "Lidless", 1)
background = catalog_record(2, ".background.tiff", 2)
if not root[56] & 4:
    sys.exit("Missing custom volume icon flag")
# makehybrid assigns (-1, -1) icon positions to every file and folder.
# Inside a signed bundle this creates FinderInfo attributes that fail
# codesign --strict. Clear only the generated positions within Lidless.app.
def clear_positions(path, parent):
    directory = path.is_dir()
    record = catalog_record(parent, path.name, 1 if directory else 2)
    if record[58:62] == b"\xff" * 4:
        record[58:62] = bytes(4)
    if any(record[48:64]):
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
hdiutil verify "$work/$image"
mkdir -p build
mv "$work/$image" "build/$image"
shasum -a 256 "build/$image"
