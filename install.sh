#!/bin/bash
# Lidless installer — builds the app and installs one narrow sudoers
# rule so the app can run /usr/bin/pmset without a password prompt.
set -euo pipefail
cd "$(dirname "$0")"

APP_DIR="$HOME/Applications/Lidless.app"
echo "☕ Building Lidless..."
mkdir -p "$APP_DIR/Contents/MacOS"
swiftc -O -o "$APP_DIR/Contents/MacOS/Lidless" main.swift

cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Lidless</string>
  <key>CFBundleIdentifier</key><string>com.anuj.lidless</string>
  <key>CFBundleVersion</key><string>2.0</string>
  <key>CFBundleShortVersionString</key><string>2.0</string>
  <key>CFBundleExecutable</key><string>Lidless</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1 || true

SUDOERS_FILE="/etc/sudoers.d/lidless"
if [ ! -f "$SUDOERS_FILE" ]; then
  echo "🔐 One-time setup: allowing Lidless to run pmset without a password."
  echo "   This adds exactly one rule: $USER may run /usr/bin/pmset as root."
  echo "$USER ALL=(root) NOPASSWD: /usr/bin/pmset" | sudo tee "$SUDOERS_FILE" >/dev/null
  sudo chmod 440 "$SUDOERS_FILE"
fi

echo "✅ Installed to $APP_DIR"
echo "   Launch it with: open ~/Applications/Lidless.app"
echo "   Look for the coffee cup in your menu bar."
