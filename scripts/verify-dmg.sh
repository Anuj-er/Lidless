#!/bin/bash
# Verify the app exactly as it appears on a read-only mounted DMG.
set -euo pipefail
image=${1:?Expected path to DMG}
volume=$(mktemp -d)
hdiutil attach -readonly -nobrowse -mountpoint "$volume" "$image"
trap 'hdiutil detach "$volume"' EXIT
test "$(readlink "$volume/Applications")" = /Applications
test -s "$volume/.DS_Store"
cmp assets/dmg/background.tiff "$volume/.background.tiff"
cmp assets/AppIcon.icns "$volume/.VolumeIcon.icns"
app="$volume/Lidless.app"
cmp assets/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cmp LICENSE "$app/Contents/Resources/LICENSE.txt"
guide="$app/Contents/Resources/Lidless.html"
for section in support privacy terms security license; do
    grep -q "<article id=\"$section\">" "$guide"
done
if [[ -d "$app/Contents/Frameworks/Sparkle.framework" ]]; then
    test -s "$app/Contents/Resources/Sparkle-LICENSE.txt"
fi
codesign --verify --deep --strict --verbose "$app"
binary="$app/Contents/MacOS/Lidless"
lipo "$binary" -verify_arch arm64
lipo "$binary" -verify_arch x86_64
"$binary" --self-test
