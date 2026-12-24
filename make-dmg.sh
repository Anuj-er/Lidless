#!/bin/bash
# Build Lidless.app (universal) and package it as a DMG.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:-2.0.0}"
BUILD="$(mktemp -d)"
APP="$BUILD/Lidless.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "☕ Building universal binary..."
swiftc -O -target arm64-apple-macos13.0 main.swift -o "$BUILD/Lidless-arm64"
swiftc -O -target x86_64-apple-macos13.0 main.swift -o "$BUILD/Lidless-x86_64"
lipo -create "$BUILD/Lidless-arm64" "$BUILD/Lidless-x86_64" -output "$APP/Contents/MacOS/Lidless"
"$APP/Contents/MacOS/Lidless" --self-test

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Lidless</string>
  <key>CFBundleIdentifier</key><string>com.anuj.lidless</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleExecutable</key><string>Lidless</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
</dict>
</plist>
PLIST
codesign --force --deep --sign - "$APP"

echo "💿 Packaging DMG..."
STAGE="$BUILD/stage"; mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
for i in 1 2 3 4 5; do
  hdiutil create -volname "Lidless" -srcfolder "$STAGE" -ov -format UDZO "Lidless-$VERSION.dmg" && break
  echo "hdiutil busy, retry $i..."; sleep 5
done
test -f "Lidless-$VERSION.dmg"
shasum -a 256 "Lidless-$VERSION.dmg"
echo "✅ Lidless-$VERSION.dmg ready"
echo "Note: first launch needs right-click > Open (ad-hoc signed, not notarized),"
echo "and the one-time pmset sudoers rule from install.sh."
