# Lidless security and recovery

Use the [latest stable release](https://github.com/Anuj-er/Lidless/releases/latest).
The app in the v2.1.1 DMG is ad-hoc signed. It does not have a verified Apple developer
identity or a notarization ticket. Compare the file’s SHA-256 with the
digest on the release page before granting administrator access.

## What Lidless changes

The menu-bar app runs as your macOS user. To change sleep behavior, it runs
`sudo -n -k /usr/bin/pmset -a disablesleep` with either `0` or `1`. The setting
applies across power sources. Lidless reads `pmset -g` after each change
and reports errors when the requested state cannot be verified.

## Recovery in v2.1

Before enabling awake mode, Lidless writes a marker at
`~/Library/Application Support/com.anuj.lidless/awake`. A helper watches a
pipe to the app and shares a per-user lock. If the app exits unexpectedly,
the helper retries restoration up to three times. Lidless removes the marker
once it confirms normal sleep. If recovery is incomplete, the next launch
tries again. Timers and app watches are never resumed after a crash.

Automatic recovery requires the marker. Without it, launching or quitting
Lidless leaves an externally disabled sleep setting alone. A shared power
setting cannot distinguish changes made by other accounts or power tools
during a session. Revoked access or termination of both processes can leave
sleep disabled.

## Restore normal sleep

Choose **Off** in Lidless. To check the current setting without changing it, run
`/usr/bin/pmset -g | grep SleepDisabled`. A value of `0` allows normal sleep.
A value of `1` means sleep is disabled. A missing value means the state is unknown.

If Lidless is unavailable and you want to restore sleep for the whole Mac,
run the following commands and confirm the result is `0`.

```bash
sudo /usr/bin/pmset -a disablesleep 0
/usr/bin/pmset -g | grep SleepDisabled
```

## Permission boundary

Use the [one-time setup](../README.md#one-time-setup) to allow just the two
sleep commands. Any process running as that user can invoke those commands
as root without a password. The permission applies to the account, including
other programs running under it.

On first launch, Lidless offers to set up sleep access if it is missing.
Choosing **Set Up Sleep Access** opens the macOS administrator prompt.
**Not Now** leaves permissions unchanged. You can retry from the menu bar.

The setup script uses the calling
account's numeric user ID, checks the proposed rule with `visudo`, then installs
`/private/etc/sudoers.d/lidless` as `root:wheel` with mode `0440`. It refuses
to overwrite an existing file and validates the full configuration afterward.
Building or installing the app from this branch requires no administrator access.

## Existing permissions

Some older installers and setup instructions allowed
`/usr/bin/pmset` with unrestricted arguments. That grants access to other
power settings as well. Inspect the dedicated file before changing anything.

```bash
sudo cat /etc/sudoers.d/lidless
```

If the file contains only your Lidless entry, use `sudo visudo -f /etc/sudoers.d/lidless`
to **replace** the broad entry with the following rule. Substitute the account
name from `id -un` for `YOUR_USERNAME` and keep the rule on one line.

```sudoers
YOUR_USERNAME ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

Validate the result with `sudo visudo -cf /etc/sudoers.d/lidless` before use.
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

See the [privacy policy](PRIVACY.md) for data handling, notifications and
third-party services. The [removal guide](SUPPORT.md#remove-lidless-and-local-data)
explains how to clear preferences and recovery files safely.

## Update checks

Homebrew and ordinary local builds omit Sparkle. Updater-enabled builds
contact GitHub when you check for updates or enable automatic checks and
downloads. The feed and disk image must both pass signature verification
against the embedded public key. The private signing key stays outside the
app and repository.

## Reporting a vulnerability

Use [GitHub’s private vulnerability report form](https://github.com/Anuj-er/Lidless/security/advisories/new).
If you cannot use GitHub, see the contact details on
[Anuj Kumar’s profile](https://github.com/Anuj-er). Include the affected version, macOS version,
installation method, impact and minimal steps to reproduce. Omit passwords,
keys and unrelated personal information. Please keep the report private
while the maintainer investigates and coordinates a fix.
