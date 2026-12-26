#!/bin/bash
# Install from a source checkout. For a build-only test use ./scripts/build.sh --check.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# != 0 || $EUID == 0 ]]; then
    echo 'Run ./scripts/install.sh as your normal macOS account.' >&2
    exit 2
fi
./scripts/build.sh

echo 'Launch with: open ~/Applications/Lidless.app'
echo 'Lidless offers sleep access on first launch. Choose Set Up Sleep Access and approve in macOS.'
