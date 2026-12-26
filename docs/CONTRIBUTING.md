# Contributing to Lidless

Lidless is a small AppKit and SwiftUI menu-bar app. The application and its
self-tests live in [main.swift](../main.swift). Use macOS 13 or later and a
recent Swift toolchain. Apple's Command Line Tools are sufficient.
Follow the [community guidelines](CODE_OF_CONDUCT.md). For a security
concern, use the [private reporting instructions](SECURITY.md#reporting-a-vulnerability).

## Run the checks

From the project root, run `./scripts/build.sh --check`. This builds a
temporary app, checks the icon and property list, verifies the ad-hoc
signature, and runs the self-tests. Your installed app, sleep settings and
permissions stay unchanged.

For an installed copy, run `./scripts/install.sh`. It backs up any existing
bundle in `~/Applications`. Set up sleep access in the app on first launch.

The [README logo](../assets/logo.svg) is the source for the app and disk
icons. After editing it, run `swift scripts/make-icon.swift` from the project
root to refresh [AppIcon.icns](../assets/AppIcon.icns). Commit both files.
Open the DMG in Finder to check the app and volume icons at actual size.

Run `./scripts/test-updates.sh --mount` to test the updater with a temporary
key, including the app on the mounted image. Omit `--mount` if disk attachment
is unavailable. The test downloads a checksum-pinned Sparkle release.

## Review checklist

- Keep the menu bar responsive. Test both appearances and Reduce Motion.
- Preserve the unknown sleep state if macOS cannot report it. For optional
  Boolean switches, use `nil`, `.some(false)`, and `.some(true)` explicitly.
- Verify power changes by reading back the result. Cover failures with
  self-tests that use simulated reads and writes.
- Check the 20% battery boundary, timer expiry, and the five-minute warning.
  Verify that denying notifications leaves timers usable.
- On a test Mac with permissions configured, check **Off**, the global
  shortcut, quitting a watched app, and **Quit Lidless**. Finish with
  `SleepDisabled` at `0`.
- Include the macOS version, CPU architecture, steps, and expected result in
  [bug reports](https://github.com/Anuj-er/Lidless/issues). Report
  [security concerns](SECURITY.md#reporting-a-vulnerability) privately.
- Update the [privacy policy](PRIVACY.md) and [support guide](SUPPORT.md)
  when changing storage, permissions, notifications or network requests.

## Project layout

- [main.swift](../main.swift) contains the app and self-tests. Homebrew
  compiles this one file directly.
- [assets](../assets/) holds the logo, compiled icon, animated demo and DMG layout.
- [scripts](../scripts/) contains the build, installer, test and release tools.
  See the [release guide](RELEASING.md) for packaging and signing.
- The [Homebrew formula](https://github.com/Anuj-er/homebrew-tap/blob/main/Formula/lidless.rb)
  lives in a separate repository.

The repository uses SHA-256 Git objects. Keep the tarball download pattern
in GitHub Actions. A checkout initialized with a different object format
can fail before Swift runs.
