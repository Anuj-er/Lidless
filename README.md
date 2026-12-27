<p align="center">
  <img src="assets/logo.svg" width="152" alt="Lidless coffee cup">
</p>

<h1 align="center">Lidless</h1>

<p align="center">
  <strong>Keep your Mac awake with the lid closed. A ~1 MB app — free, open source, zero terminal setup.</strong><br>
  Set a timer or keep your Mac awake until a specific app quits.
</p>

<p align="center">
  <a href="#installation"><strong>Install with Homebrew</strong></a> ·
  <a href="https://github.com/Anuj-er/Lidless/releases/latest">Download for macOS</a> ·
  <a href="#first-launch">First launch</a> ·
  <a href="docs/PRIVACY.md">Privacy</a> ·
  <a href="docs/SUPPORT.md">Support</a>
</p>

<p align="center">
  <img src="assets/demo.gif" width="680" alt="In the menu bar, choose 2h to start a two-hour countdown. Choose Off to return to normal sleep.">
</p>

## Installation

**macOS 13 or later · Apple silicon and Intel** · [Latest release](https://github.com/Anuj-er/Lidless/releases/latest)

Choose the DMG to install without Terminal, or use Homebrew. Both include
the same in-app setup. Lidless v2.1.1 works offline without an account.
Read the [privacy policy](docs/PRIVACY.md) and [terms of use](docs/TERMS.md).

### Homebrew

Run these commands in Terminal. If you need Apple’s Command Line Tools, run `xcode-select --install` first.

```bash
brew tap anuj-er/tap
brew trust anuj-er/tap
brew install lidless
open "$(brew --prefix lidless)/Lidless.app"
```

To trust only Lidless, replace the second line with `brew trust --formula anuj-er/tap/lidless`.
Already installed? Quit Lidless, then run `brew update && brew upgrade lidless`.

### Download the DMG

1. Download [Lidless-2.1.1.dmg](https://github.com/Anuj-er/Lidless/releases/download/v2.1.1/Lidless-2.1.1.dmg).
2. Open the DMG, drag **Lidless** to **Applications**, then eject the disk.
3. Open **Lidless** from Applications.

## First launch

If Lidless opens normally, skip to [sleep access setup](#one-time-setup).

The app in the DMG is ad-hoc signed and hasn’t been notarized by Apple. If macOS can’t
verify the developer, first [check the download](docs/SECURITY.md). Only
continue if you trust the copy. **Stop if macOS reports malware or damage.**

After trying to open Lidless, go to **System Settings → Privacy & Security**.
Scroll down to **Security**, find **Lidless** and click **Open Anyway**.
Confirm when prompted. The **Known Developers** menu affects all apps and
is separate from the exception for Lidless.

<p align="center">
  <img src="assets/first-launch.gif" width="680" alt="Lidless first launch. Dismiss the verification alert, find Lidless in Privacy &amp; Security, choose Open Anyway and confirm.">
</p>

<p align="center">
  <a href="https://raw.githubusercontent.com/Anuj-er/Lidless/main/assets/Lidless-First-Launch.mp4"><strong>Download the walkthrough</strong> (MP4, 32 seconds, 2.9 MB)</a> ·
  <a href="https://support.apple.com/en-us/102445">Apple’s safety guidance</a>
</p>

### One-time setup

**Lidless handles setup inside the app.** No Terminal commands or configuration files are needed for this step.

1. On first launch, choose **Set Up Sleep Access**.
2. Approve the macOS administrator prompt. You’re ready to use the menu-bar cup.

Already have access? Lidless skips setup. If you choose **Not Now**, click the cup
and select **Set Up Sleep Access…** whenever you’re ready.

The [permission](docs/SECURITY.md#permission-boundary) lets apps running under
your account turn system sleep on and off. Lidless leaves existing rules unchanged.

## Using Lidless

Click the **cup in the menu bar**. Choose **30m** to try a timer, then select
**Off** and check that the panel says **Normal sleep**.

| To keep your Mac awake | Choose |
| --- | --- |
| For a set time | **30m**, **1h**, **2h**, **4h** or **8h** |
| Until you stop it | **∞** or press **⌃⌥S** (Control + Option + S) |
| Until an app quits | **Settings → Watch an app** and pick the app |

When unplugged, **Battery guard** tries to restore normal sleep below 20%.
Lidless also tries to restore sleep if it crashes or macOS reports serious heat.
Keep your Mac on a hard, ventilated surface. **Confirm normal sleep before putting it in a bag.**

## Troubleshooting

- **No window?** Look for the cup in the menu bar. Lidless has no Dock icon.
- **Can’t start a timer?** Check the cup for a battery, temperature or [sleep access](#one-time-setup) warning.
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

After removing the last copy, [remove its permission rule](docs/SECURITY.md#remove-access)
and optionally [clear local data](docs/SUPPORT.md#remove-lidless-and-local-data).

</details>

<details>
<summary><strong>Preview builds and source installation</strong></summary>

Quit any running copy before switching installations.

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

Follow the same [in-app setup](#one-time-setup) when Lidless opens.

</details>

---

[Support](docs/SUPPORT.md) · [Privacy policy](docs/PRIVACY.md) ·
[Terms of use](docs/TERMS.md) · [Security](docs/SECURITY.md) · [MIT license](LICENSE)

[Changelog](docs/CHANGELOG.md) · [Contributing](docs/CONTRIBUTING.md) ·
[Community guidelines](docs/CODE_OF_CONDUCT.md) · [Release guide](docs/RELEASING.md)
