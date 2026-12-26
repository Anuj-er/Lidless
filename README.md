<p align="center">
  <img src="assets/logo.svg" width="104" alt="Lidless coffee cup">
</p>

<h1 align="center">Lidless</h1>

<p align="center">
  <strong>Close the lid. Let the job finish.</strong><br>
  Keep your Mac awake for a download, a build, or as long as an app is running.
</p>

<p align="center">
  <a href="https://github.com/Anuj-er/Lidless/releases/latest"><strong>Download for macOS</strong></a>
  · <a href="#homebrew">Install with Homebrew</a>
  · <a href="#one-time-setup">First launch</a>
  · <a href="#troubleshooting">Troubleshooting</a>
</p>

<p align="center">
  <img src="assets/screenshots/lidless-normal.png" width="260" alt="Lidless in light mode with normal sleep and battery guard enabled">
  &nbsp;
  <img src="assets/screenshots/lidless-timer.png" width="260" alt="Lidless in dark mode with a two-hour timer counting down">
</p>

Lidless lives in the macOS menu bar. Click the cup, choose a duration, and
leave your Mac on a hard, ventilated surface. When the timer ends, Lidless
restores normal sleep and checks that macOS accepted the change.

**macOS 13 or later** · Apple silicon and Intel · Native Swift and SwiftUI ·
No account or analytics · [MIT license](LICENSE)

> [!WARNING]
> An awake Mac can get hot with the lid closed. Select **Off** and confirm
> **Normal sleep** before putting it in a bag. Battery guard cannot prevent overheating.

## Install

**v2.1 is in review.** Homebrew and the public DMG still install v2.0.0.
[Build this branch](#build-from-source) to try guided setup, crash recovery,
and thermal protection. The preview uses the new cup icon and installer layout.

Choose one method. If you already have Lidless, quit the running copy first.
Running two copies can cause one to undo the other's sleep settings.

### Homebrew

Homebrew builds Lidless from source with Apple's Command Line Tools.
Full Xcode is optional. If the tools are missing, run `xcode-select --install`
and finish the installation before continuing.

```bash
brew tap anuj-er/tap
brew trust anuj-er/tap
brew install lidless
```

The trust command covers the entire [third-party tap](https://github.com/Anuj-er/homebrew-tap).
To trust only this formula, replace the second line with
`brew trust --formula anuj-er/tap/lidless`.

Complete the [one-time setup](#one-time-setup), then launch the Homebrew copy.

```bash
open "$(brew --prefix lidless)/Lidless.app"
```

### Download the DMG

1. Download **Lidless-2.0.0.dmg** from the [v2.0.0 release](https://github.com/Anuj-er/Lidless/releases/tag/v2.0.0) or get the [latest release](https://github.com/Anuj-er/Lidless/releases/latest).
2. Open the disk image, drag **Lidless** to **Applications**, and eject the image.
3. Complete the [one-time setup](#one-time-setup), then open **Lidless** from Applications.

The v2.0.0 DMG contains a universal, ad-hoc signed app. It is not notarized.
If macOS blocks the first launch, verify the download came from this project.
Use **Control-click → Open** where available, or follow
[Apple's guidance for opening a trusted app](https://support.apple.com/en-us/102445).
Leave Gatekeeper enabled.

### Build from source

To try the v2.1 preview, download and unpack the
[branch ZIP](https://github.com/Anuj-er/Lidless/archive/refs/heads/v2.1.zip)
or clone it with a recent Git that supports SHA-256 repositories.

```bash
git clone --branch v2.1 https://github.com/Anuj-er/Lidless.git
cd Lidless
```

From the project folder, use Apple's Command Line Tools as your normal account.

```bash
./scripts/install.sh
open "$HOME/Applications/Lidless.app"
```

The [installer](scripts/install.sh) builds and tests the app, backs up an
existing copy in `~/Applications`, and installs the new bundle there. It leaves
permissions unchanged. For a temporary build, run `./scripts/build.sh --check`.

## One-time setup

Lidless changes a **system-wide** setting. The two permissions below let
any program running as your account switch sleep on or off without asking
again. On a managed Mac, ask your administrator to review the rule.

**v2.1 preview** — Open the menu-bar cup and choose **Set Up Sleep Access…**
if prompted. Read the explanation, then choose **Continue** to authorize
the two commands through macOS. Lidless leaves existing rules untouched.
If you previously gave Lidless unrestricted access to `pmset`, review
[existing permissions](docs/SECURITY.md#existing-permissions).

**v2.0.0 or manual setup** — Use the following steps if access is missing.

1. Run `id -un` in Terminal to find your macOS account name.
2. Use `sudo visudo -f /etc/sudoers.d/lidless` to edit the dedicated rule.
3. Replace `YOUR_USERNAME` below with your account name. Save the following as **one line**.

```sudoers
YOUR_USERNAME ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

Check the file with `sudo visudo -cf /etc/sudoers.d/lidless`. Resolve any errors
before using the app. [Review the permission boundary](docs/SECURITY.md#permission-boundary)
before changing an existing rule.

## Using Lidless

Click the **cup** in the menu bar. For a first run, choose **30m**, check
that the countdown starts, then choose **Off** and confirm **Normal sleep**.
A steaming cup means awake mode is active. Right-click the cup for quick timers.

| What you want | What to do |
| --- | --- |
| Finish a long download | Choose **30m**, **1h**, **2h**, **4h**, or **8h**. With notifications enabled, use **+1 hour** on the five-minute warning to extend the deadline. |
| Stay awake until you decide | Turn on **Keep awake**, select **∞**, or press **Control + Option + S**. Toggle again to restore sleep. |
| Stay awake until an app quits | Open **Settings → Watch an app** and pick a running app. Closing its last window may leave the app running. **Stop watching** clears the watch. Choose **Off** to end awake mode immediately. |
| Save power while working | Choose **Sleep display now** to turn off the screen. **Dim on lid close** lowers brightness on supported displays and restores it on reopening while awake mode is active. |
| Protect the battery | Leave **Battery guard** on. Below 20% on battery power, it attempts to restore normal sleep and blocks new sessions. |
| Change the shortcut | Click **Settings → Shortcut** and press a key with a modifier. Press **Escape** to cancel. |

Settings also include **Launch at login**, **Toggle sound**, and a local
awake-time counter. Notifications are optional. Timers still work without them.

### Safety in the v2.1 preview

When macOS reports serious or critical thermal pressure, Lidless tries to end
its session even on AC power. Start a new session after your Mac cools down.
A helper also tries to restore sleep if the app crashes. The next launch
retries unfinished recovery. Neither safeguard guarantees that your Mac will
sleep. Check the status before packing it away.

## Troubleshooting

**The app opened but there is no window.** Look for the cup in the menu bar.
Lidless runs without a Dock icon.

**The switch will not stay on.** Check the battery level and any temperature
warning in the panel. Verify the [permission rule](#one-time-setup).
You can read the current setting without changing it.

```bash
/usr/bin/pmset -g | grep SleepDisabled
```

`0` means macOS can sleep normally. `1` means sleep is disabled.
If the line is missing, the state is unknown.

**Sleep stayed disabled after a crash or force quit.** First select **Off**
in Lidless. If the app is unavailable, restore normal sleep in Terminal
and verify that the result is `0`.

```bash
sudo /usr/bin/pmset -a disablesleep 0
/usr/bin/pmset -g | grep SleepDisabled
```

**Homebrew asks for full Xcode.** Run `brew update` and check
`brew info anuj-er/tap/lidless`. The current formula builds with the Command Line
Tools. If Git reports mismatched hash algorithms while cloning the app source,
download the [source archive](https://github.com/Anuj-er/Lidless/archive/refs/heads/v2.1.zip) instead.

## Update or uninstall

Turn off **Launch at login** before uninstalling. Choose **Off**, confirm
**Normal sleep**, then choose **Quit Lidless** before replacing or removing the app.

| Installation | Update | Uninstall |
| --- | --- | --- |
| Homebrew | `brew update && brew upgrade lidless` | `brew uninstall lidless` |
| DMG | Replace the app with the latest download | Move `/Applications/Lidless.app` to the Trash |
| Source | Run `./scripts/install.sh` from updated source | Run `./scripts/uninstall.sh` from this folder |

Future Developer ID builds with Sparkle include **Settings → Check for Updates…**.
Turn on **Automatic updates** to check for and download signed updates from
GitHub. This is off by default. Homebrew, local builds, and the public v2.0.0
DMG use the manual update methods above.

All three methods share one permission file. After removing the **last**
copy, [review and remove the rule](docs/SECURITY.md#remove-access) if it belongs
only to Lidless.

## Project

[Source code](main.swift) · [Contributing](docs/CONTRIBUTING.md) ·
[Changelog](docs/CHANGELOG.md) · [Security](docs/SECURITY.md) ·
[Release guide](docs/RELEASING.md) · [Report a bug](https://github.com/Anuj-er/Lidless/issues)
