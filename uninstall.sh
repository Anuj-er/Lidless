#!/bin/bash
# Lidless uninstaller — restores normal sleep and removes everything.
set -euo pipefail

echo "💤 Restoring normal sleep..."
sudo /usr/bin/pmset -a disablesleep 0 || true

echo "🗑  Removing app and sudoers rule..."
rm -rf "$HOME/Applications/Lidless.app"
sudo rm -f /etc/sudoers.d/lidless

echo "✅ Lidless removed. Your Mac may nap in peace."
