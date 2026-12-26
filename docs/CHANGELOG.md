# Changelog

## 2.1.0 — in review

- Added guided sleep access for exactly two commands. Existing rules stay in place.
- Added a helper that restores normal sleep after an unexpected exit and
  retries on the next launch if necessary.
- Stop Lidless sessions under serious or critical thermal pressure and
  block new sessions until the Mac cools.
- Added opt-in Sparkle updates to distribution builds, signed feed and image
  tests, and a Developer ID signing and notarization workflow.
- Kept Homebrew and ordinary local builds independent of the updater.

### Packaging and documentation

- Added a drag-and-drop DMG layout with a Retina background. The app,
  mounted disk, and Homebrew package use the orange cup from the README.
- Reworked installation, setup, troubleshooting, and removal instructions.
  Added current light and dark previews and a release guide.
- Added a local bundle check and a backup on replacement. Source builds
  and the DMG now use the same packaged app icon.
- Limited new setup permissions to the two sleep commands.
  Existing permission files are left untouched. Source removal verifies
  normal sleep and leaves shared permissions for manual review.
- Updated the local build workflow to test the submitted revision and the
  DMG workflow to package tagged source. Both continue to use tarballs.
- Added a helper to update the Homebrew version, URL, and source checksum.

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
