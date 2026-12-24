#!/bin/bash
# Install from a source checkout. For a build-only test use ./scripts/build.sh --check.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# != 0 || $EUID == 0 ]]; then
    echo 'Run ./scripts/install.sh as your normal macOS account.' >&2
    exit 2
fi
./scripts/build.sh

rule=/etc/sudoers.d/lidless
if sudo test -e "$rule"; then
    echo "Existing $rule left unchanged. See docs/SECURITY.md to check its permissions."
else
    account=$(id -un)
    if [[ ! $account =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]]; then
        echo 'Set up your account manually using the instructions in docs/SECURITY.md.' >&2
        exit 1
    fi
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    printf '%s ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1\n' "$account" > "$work/lidless"
    echo "Allowing $account to turn sleep on and off without a password."
    sudo /usr/sbin/visudo -cf "$work/lidless"
    sudo /usr/bin/install -o root -g wheel -m 0440 "$work/lidless" "$rule"
fi
echo 'Launch with: open ~/Applications/Lidless.app'
