<p align="center">
  <img src="assets/logo.svg" width="80" alt="Lidless coffee cup">
</p>

<h1 align="center">Lidless</h1>

<p align="center">
  <strong>Keep your Mac awake with the lid closed.</strong><br>
  Set a timer or keep your Mac awake until a specific app quits.
</p>

<p align="center">
  <a href="#installation"><strong>Install with Homebrew</strong></a> ·
  <a href="#download-the-dmg">Download the DMG</a> ·
  <a href="#one-time-setup">First launch</a>
</p>

<p align="center">
  <img src="assets/demo.gif" width="680" alt="In the menu bar, choose 2h to start a two-hour countdown. Choose Off to return to normal sleep.">
</p>

## Installation

**macOS 13 or later · Apple silicon or Intel.** Choose one way to install v2.0.0.

### Homebrew

Run these commands in Terminal. If you need Apple’s Command Line Tools, run `xcode-select --install` first.

```bash
brew tap anuj-er/tap
brew trust anuj-er/tap
brew install lidless
```

To trust only Lidless, replace the second line with `brew trust --formula anuj-er/tap/lidless`.
Then complete the [one-time setup](#one-time-setup).

### Download the DMG

1. Download [Lidless-2.0.0.dmg](https://github.com/Anuj-er/Lidless/releases/download/v2.0.0/Lidless-2.0.0.dmg).
2. Open the DMG, drag **Lidless** to **Applications**, then eject the disk.
3. Complete the [one-time setup](#one-time-setup) below.

The app is ad-hoc signed and hasn’t been notarized by Apple. If macOS blocks it,
verify the download and follow [Apple’s instructions](https://support.apple.com/en-us/102445).

## One-time setup

Lidless needs permission to turn system sleep on and off. This rule lets **any
app running as your account** use those two commands without a password.
On a managed Mac, ask your administrator first.
If you already have a rule, [review it before editing](docs/SECURITY.md#existing-permissions).

1. Run `id -un` in Terminal to find your username.
2. Run `sudo visudo -f /etc/sudoers.d/lidless`.
3. Add the line below, replacing `YOUR_USERNAME` with your username. Save and exit.

```sudoers
YOUR_USERNAME ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

Check the rule with `sudo visudo -cf /etc/sudoers.d/lidless` before opening Lidless.

Open **Lidless** from Applications. If you used Homebrew, launch it from Terminal.

```bash
open "$(brew --prefix lidless)/Lidless.app"
```

## Using Lidless

Click the **cup in the menu bar**. Choose **30m** to try a timer, then select
**Off** and check that the panel says **Normal sleep**.

| To keep your Mac awake | Choose |
| --- | --- |
| For a set time | **30m**, **1h**, **2h**, **4h** or **8h** |
| Until you stop it | **∞** or press **⌃⌥S** (Control + Option + S) |
| Until an app quits | **Settings → Watch an app** and pick the app |

When unplugged, **Battery guard** tries to restore normal sleep below 20%.
Keep your Mac on a hard, ventilated surface. **Confirm normal sleep before putting it in a bag.**

## Troubleshooting

- **No window?** Look for the cup in the menu bar. Lidless has no Dock icon.
- **Can’t start a timer?** Check your battery level and the [permission rule](#one-time-setup).
- **Sleep still disabled after a crash?** Choose **Off** or follow the [manual recovery steps](docs/SECURITY.md#restore-normal-sleep).

<details>
<summary><strong>Update or uninstall</strong></summary>

If you’re uninstalling, turn off **Launch at login** first. Choose **Off**,
confirm **Normal sleep**, then quit Lidless.

| Install method | Update | Uninstall |
| --- | --- | --- |
| Homebrew | `brew update && brew upgrade lidless` | `brew uninstall lidless` |
| DMG | Replace the app with the [latest download](https://github.com/Anuj-er/Lidless/releases/latest) | Move Lidless to the Trash |
| Source | Run `./scripts/install.sh` from updated source | Run `./scripts/uninstall.sh` |

After removing the last copy, [remove its permission rule](docs/SECURITY.md#remove-access).

</details>

<details>
<summary><strong>Try the v2.1 preview</strong></summary>

The main branch includes guided setup, crash recovery and thermal protection.
Quit any running copy before testing the preview.

**Download the preview.** Sign in to GitHub, open the latest successful
[Build DMG run on main](https://github.com/Anuj-er/Lidless/actions/workflows/build.yml?query=branch%3Amain+event%3Apush)
and download the DMG under **Artifacts**. Previews are available for 14 days.
They are ad-hoc signed, aren’t notarized, and have no automatic updates.

**Build it yourself.** Unpack the
[source ZIP](https://github.com/Anuj-er/Lidless/archive/refs/heads/main.zip)
and run the following from the project folder.

```bash
./scripts/install.sh
open "$HOME/Applications/Lidless.app"
```

Click the cup and choose **Set Up Sleep Access…** if prompted. The app
asks for administrator approval and leaves existing rules untouched.

</details>

---

[Contributing](docs/CONTRIBUTING.md) · [Changelog](docs/CHANGELOG.md) ·
[Security](docs/SECURITY.md) · [Release guide](docs/RELEASING.md) ·
[Report a bug](https://github.com/Anuj-er/Lidless/issues) · [MIT license](LICENSE)
