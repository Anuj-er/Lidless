<p align="center">
  <img src="assets/logo.svg" width="150" alt="Lidless logo — a very awake coffee cup">
</p>

<h1 align="center">Lidless</h1>

<p align="center">
  <b>Your Mac, but it refuses to nap.</b><br>
  A tiny native menu-bar app that keeps your Mac awake with the lid closed —<br>
  so downloads, renders, builds and agents finish while you walk away.
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/platform-macOS%2013%2B-black">
  <img alt="Swift" src="https://img.shields.io/badge/Swift-single%20file-orange">
  <img alt="Size" src="https://img.shields.io/badge/size-under%201%20MB-brightgreen">
  <img alt="Dependencies" src="https://img.shields.io/badge/dependencies-zero-blue">
  <img alt="License" src="https://img.shields.io/badge/license-MIT-lightgrey">
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#features">Features</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#honest-warnings">Warnings</a> ·
  <a href="#uninstall">Uninstall</a>
</p>

---

## Why

You close the lid. macOS sleeps. Your 40 GB download dies, your render dies,
your long-running agent dies. The fixes are remembering terminal commands
like it's 2009, or installing a heavy app to flip one switch.

Lidless is that switch — one light Swift file, no Electron, no account,
no tracking, no "Pro" tier. It flips the switch and minds its business.

## Features

- **Animated menu-bar cup** — steam rising in your macOS accent colour when
  awake, quiet `Zzz` when normal sleep is on. Right-click for quick timers.
- **Compact native popover** — follows your system appearance and accent
  colour, settings tucked away until you want them, hover any control for
  an explanation.
- **Timer slider** — Off, 30m, 1h, 2h, 4h, 8h or ∞. Drag, click a label,
  or use arrow keys. Sleep restores itself when time runs out, with a
  heads-up notification before it does.
- **Fully custom shortcut** — click the shortcut button, press any key
  combination. Default `⌃⌥S`. Works from any app.
- **Battery guard** — below 20% and unplugged, normal sleep is restored
  automatically. Live battery percentage shown in the panel.
- **Dim on lid close** — close the lid in awake mode and brightness drops
  to fully black for maximum energy saving; open it and your exact
  previous brightness returns.
- **Watch an app** — keep awake while a chosen app runs; sleep restores
  when that app quits.
- **Sleep display now** — screen off instantly, Mac stays awake.
- **Launch at login**, optional toggle sound, and a quiet weekly stat:
  "Awake 6.2h this week".
- **Honest state** — the app verifies the real power setting after every
  change and tells you if macOS disagrees. Quitting always restores
  normal sleep.

## Install

Requires macOS 13+ and Xcode Command Line Tools (`xcode-select --install`).

### Homebrew

```bash
brew tap anuj-er/tap
brew trust anuj-er/tap
brew install lidless
```

`brew trust` allows Homebrew to load everything in this third-party tap.
After installation, run `brew info lidless` for the one-time `pmset` setup
and launch command.

### Build from source

```bash
git clone https://github.com/Anuj-er/Lidless.git
cd Lidless
./install.sh
open ~/Applications/Lidless.app
```

The installer builds the app into `~/Applications` and asks for your
password **once** to add a narrowly-scoped sudoers rule (details below).
Look for the coffee cup in your menu bar. Click it. That's the manual.

## How it works

macOS already has the switch; Apple hid it in the basement:

```bash
sudo pmset -a disablesleep 1   # stays awake, lid closed or not
sudo pmset -a disablesleep 0   # back to normal
```

Lidless is a cup-shaped button for exactly that. Changing power
settings needs admin rights, so the installer adds one rule:

```
your-username ALL=(root) NOPASSWD: /usr/bin/pmset
```

That allows **only** `pmset` — not general sudo, not anything else.
Don't trust it? Read `install.sh` before running it. It's short.
Reading install scripts is a love language.

Everything else is plain system APIs: IOKit for battery, lid state and
brightness, Carbon hotkeys for the shortcut, SwiftUI for the panel.
No network calls. No analytics. No dependencies.

## Honest warnings

- **Heat is real.** A Mac working hard with the lid closed gets warm.
  Don't run renders in a backpack.
- **Battery is real.** Awake mode + unplugged + forgotten = dead Mac.
  The battery guard and timers exist so this doesn't happen.
- The app is ad-hoc signed, not notarized (that needs a paid Apple
  Developer account), so build-from-source is the recommended install.

## Uninstall

```bash
./uninstall.sh
```

Restores normal sleep, removes the app and the sudoers rule.

## Contributing

Found a bug? Open an issue. Want a feature? Keep it light — if a change
adds a dependency or a second file, it needs a very good reason.
The whole app is `main.swift`; read it in one sitting.

## License

MIT. Do whatever you want with it. If it saves your download at 3 a.m.,
payment is accepted in the form of you going to sleep yourself.

---

<p align="center">
  Made with coffee and spite toward premature sleep.<br>
  <i>Lidless: because your Mac can rest when the job is done.</i>
</p>
