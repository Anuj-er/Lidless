# Contributing to Lidless

Lidless is a small AppKit and SwiftUI menu-bar app. The application and its
self-tests live in [main.swift](../main.swift). Use macOS 13 or later and a
recent Swift toolchain. Apple's Command Line Tools are sufficient.

## Run the checks

From the project root, run the following command before submitting a change.

```bash
./scripts/build.sh --check
```

This builds for the current Mac, packages the icon, checks the property list,
ad-hoc signs the temporary app, verifies its signature, and runs the self-tests.
It leaves installed copies, sleep settings, and sudoers untouched.

The [README logo](../assets/logo.svg) is the source for the app and disk
icons. After editing it, run `swift scripts/make-icon.swift` from the project
root to refresh [AppIcon.icns](../assets/AppIcon.icns). Commit both files.
Open the DMG in Finder to check the app and volume icons at actual size.

For a faster test of the Swift logic alone, run the following commands.

```bash
mkdir -p build
swiftc -O main.swift -o build/Lidless
./build/Lidless --self-test
```

Use `./scripts/build.sh` without arguments to install a tested app in
`~/Applications` without configuring sudoers. It backs up an existing bundle.
The [source installer](../scripts/install.sh) also prints first-launch instructions.
Permission setup happens inside the app.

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

## Project files

| Path | Purpose |
| --- | --- |
| [main.swift](../main.swift) | App lifecycle, power state, timers, UI, and tests |
| [build.sh](../scripts/build.sh) | Local build, bundle validation, backup, and installation |
| [install.sh](../scripts/install.sh) and [uninstall.sh](../scripts/uninstall.sh) | Source installation and removal |
| [Homebrew tap](https://github.com/Anuj-er/homebrew-tap) | Formula and installation notes, maintained separately |
| [make-dmg.sh](../scripts/make-dmg.sh) | Universal macOS release image |
| [update-tap.sh](../scripts/update-tap.sh) | Update a formula from a published source archive |
| [RELEASING.md](RELEASING.md) | Release, verification, and tap maintenance |

The repository uses SHA-256 Git objects. Keep the tarball download pattern
in GitHub Actions. A checkout initialized with a different object format
can fail before Swift runs.
