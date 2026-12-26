# Changelog

## 2.1.0 — unreleased

- Set up sleep access from the menu bar. The new rule covers only the two
  sleep commands and leaves existing permissions alone.
- Retry sleep recovery after a crash and again at the next launch.
- End active sessions and block new ones when macOS reports serious or
  critical thermal pressure.
- Keep the countdown running with Reduce Motion enabled, show the selected
  duration until the timer ends, and reset awake time at the start of each week.
- Show shortcut, login, battery monitoring, and notification errors in Settings.
- Use the README cup icon for the app and installer. The DMG now opens
  with a Retina background and a shortcut to Applications.
- Support opt-in Sparkle updates for distribution builds. Homebrew and
  local builds continue to use manual updates.

## [2.0.0](https://github.com/Anuj-er/Lidless/releases/tag/v2.0.0) — 2026-12-23

First public release under the Lidless name, previously SleepToggle.

- Native menu-bar cup with animated awake and sleeping states.
- Timed sessions from 30 minutes to eight hours, indefinite mode, and
  an optional reminder with a one-hour extension.
- Custom global shortcut, battery guard below 20% while unplugged,
  app watching, and display dimming on supported Macs.
- Launch at login, optional toggle sound, and a local awake-time counter.
- Sleep-state verification after changes and before normal termination.

### Distribution follow-up — 2026-12-24

- Published the Homebrew formula and removed its full Xcode requirement.
- Verified installation and all 22 self-tests on Apple silicon with
  macOS 27.2.1, Homebrew 7.0.22, and Command Line Tools 27.2.
- Documented tap trust and installation in the project README.
