# Changelog

## [2.1.1](https://github.com/Anuj-er/Lidless/releases/tag/v2.1.1) — 2026-12-26

- Add a privacy policy, terms of use, support and removal instructions.
- Include the MIT license and an offline guide in the DMG, Homebrew and source builds.
  Open the guide from **Settings → Help & Privacy**.
- Add a [first-launch walkthrough](../README.md#first-launch) for macOS
  verification alerts and a [private security reporting channel](SECURITY.md#reporting-a-vulnerability).

## [2.1.0](https://github.com/Anuj-er/Lidless/releases/tag/v2.1.0) — 2026-12-26

- Offer sleep access automatically on first launch. Approve it in macOS
  or choose **Not Now** and finish setup from the menu bar.
- Ask for notification permission when the first timer starts.
- Retry sleep recovery after a crash and again at the next launch.
- End active sessions and block new ones when macOS reports serious or
  critical thermal pressure.
- Keep the countdown running with Reduce Motion enabled, show the selected
  duration until the timer ends, and reset awake time at the start of each week.
- Show shortcut, login, battery monitoring, and notification errors in Settings.
- Use the README cup icon for the app and installer. The DMG now opens
  with a Retina background and a shortcut to Applications.
- The v2.1.0 DMG is ad-hoc signed. Update it manually or use Homebrew.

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
