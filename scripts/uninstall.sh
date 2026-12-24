#!/bin/bash
# Remove only the source installation. Homebrew and DMG installs share the rule.
set -euo pipefail
app="$HOME/Applications/Lidless.app"
if [[ $# != 0 || $EUID == 0 || ! -d "$app" || -L "$app" ]] ||
   [[ $(/usr/bin/plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") != com.anuj.lidless ]]; then
    echo 'Expected a Lidless installation in ~/Applications. See README.md for other installs.' >&2
    exit 1
fi
if pgrep -x -u "$(id -u)" Lidless >/dev/null; then
    echo 'Choose Quit Lidless in the menu bar before uninstalling.' >&2
    exit 1
fi
sudo /usr/bin/pmset -a disablesleep 0
if ! /usr/bin/pmset -g | grep -Eq '^[[:space:]]*SleepDisabled[[:space:]]+0[[:space:]]*$'; then
    echo 'Could not verify normal sleep. No files removed.' >&2
    exit 1
fi
rm -rf "$app"
echo 'Removed ~/Applications/Lidless.app and confirmed normal sleep.'
echo 'If this was your last copy, follow README.md to remove the shared sudoers rule.'
