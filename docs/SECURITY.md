# Security and privacy

## What Lidless changes

The menu-bar app runs as your macOS user. To change sleep behavior, it runs
`sudo -A /usr/bin/pmset -a disablesleep` with either `0` or `1`. The setting
applies across power sources. Lidless reads `pmset -g` after each change
and reports errors when the requested state cannot be verified.

These settings can outlive the process. Timers and app watches are held in
memory. After a crash or force quit, follow the
[recovery steps](../README.md#troubleshooting) to check that sleep is enabled.

## Permission boundary

Use the [one-time setup](../README.md#one-time-setup) to allow just the two
sleep commands. Any process running as that user can invoke those commands
as root without a password. The permission applies to the account, including
other programs running under it.

The local [source installer](../scripts/install.sh) validates the proposed rule with
`visudo`, installs it with owner `root:wheel` and mode `0440`, and leaves
an existing rule in place. The [build check](../scripts/build.sh) needs no administrator
access. Read both scripts before installing.

## Existing permissions

The original v2.0.0 installer and Homebrew instructions allow
`/usr/bin/pmset` with unrestricted arguments. That grants access to other
power settings as well. Inspect the dedicated file before changing anything.

```bash
sudo cat /etc/sudoers.d/lidless
```

If the file contains only your Lidless entry, use `sudo visudo -f /etc/sudoers.d/lidless`
to **replace** the broad entry with the two-command rule in the README.
Adding a narrow rule while leaving the old grant in place preserves the
broader permission. Ask the administrator about shared or managed entries.

## Remove access

Quit all copies of Lidless and confirm `SleepDisabled` is `0`. Verify that
`/etc/sudoers.d/lidless` contains only the Lidless rule and that no remaining
installation needs it. Then remove just that file and validate the configuration.

```bash
sudo rm /etc/sudoers.d/lidless
sudo visudo -c
```

If the file also contains unrelated permissions, edit only the Lidless
entry with `visudo` instead. Removing an app bundle does not revoke a sudoers rule.

## Local data

Lidless saves settings, shortcut preferences, and an awake-time counter in
macOS user defaults. It reads battery and display state, lists running apps
for **Watch an app**, and uses local notifications for timers. The app has
no account, analytics service, or network client. Homebrew, GitHub downloads,
and the release helper use the network separately.

## Reporting a vulnerability

Use [GitHub Security](https://github.com/Anuj-er/Lidless/security) if private
reporting is available, or contact [the maintainer](https://github.com/Anuj-er)
privately. Include the app version, macOS version, installation method, and
steps to reproduce. Keep passwords, private logs, and sudoers files out of
public issues.
