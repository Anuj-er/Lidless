#!/bin/bash
# ./scripts/build.sh --check verifies a temporary bundle without replacing the installed app.
set -euo pipefail
cd "$(dirname "$0")/.."
apps="$HOME/Applications"
dest="$apps/Lidless.app"
case "${1:-}" in
    --check) stage=$(mktemp -d) ;;
    '') mkdir -p "$apps"; stage=$(mktemp -d "$apps/.Lidless.XXXXXXXX") ;;
    *) echo 'Usage: ./scripts/build.sh [--check]' >&2; exit 2 ;;
esac
trap 'rm -rf "$stage"' EXIT
app="$stage/Lidless.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"

swiftc -Osize -target "$(uname -m)-apple-macos13.0" -Xlinker -dead_strip main.swift -o "$contents/MacOS/Lidless"
icon="$contents/Resources/AppIcon.icns"
cp assets/AppIcon.icns "$icon"
cp LICENSE "$contents/Resources/LICENSE.txt"
python3 scripts/make-guide.py "$contents/Resources/Lidless.html"
iconutil -c iconset "$icon" -o "$stage/verified.iconset"
cat > "$contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.anuj.lidless</string>
  <key>CFBundleExecutable</key><string>Lidless</string>
  <key>CFBundleName</key><string>Lidless</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleShortVersionString</key><string>2.1.1</string>
  <key>CFBundleVersion</key><string>2.1.1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
plutil -lint "$contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --verbose "$app"
"$contents/MacOS/Lidless" --self-test
du -sh "$app"
if [[ ${1:-} == --check ]]; then exit 0; fi

if pgrep -x -u "$(id -u)" Lidless >/dev/null; then
    echo 'Quit the running Lidless before installing.' >&2
    exit 1
fi
if [[ -e "$dest" ]]; then
    backup="$apps/Lidless-$(date +%Y%m%d-%H%M%S).zip"
    ditto -c -k --keepParent "$dest" "$backup"
    echo "Backup: $backup"
    mv "$dest" "$stage/previous.app"
fi
if ! mv "$app" "$dest"; then
    if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$dest"; fi
    exit 1
fi
echo "Installed: $dest"
