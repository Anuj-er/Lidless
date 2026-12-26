# Releasing Lidless

The app and Homebrew tap have separate repositories. Publish a new app tag
before updating the tap. The source archive checksum and the DMG checksum
serve different purposes.

## Automatic builds

| Event | Workflow | Result |
| --- | --- | --- |
| Push to `main` | [Build DMG](../.github/workflows/build.yml) | A preview DMG tested on Apple silicon and Intel runners, available for 14 days |
| Pull request into `main` | Build DMG | Tests and mounted DMG checks, without publishing a download |
| Publish a new stable GitHub release | [Publish release DMG](../.github/workflows/release.yml) | A verified DMG attached to the release. See [signing options](#github-releases). |

For a preview, open the latest successful [main build](https://github.com/Anuj-er/Lidless/actions/workflows/build.yml?query=branch%3Amain+event%3Apush)
while signed in to GitHub. The summary links to the DMG and lists its SHA-256.
The filename includes the commit prefix. You can verify it with
`shasum -a 256 path/to/preview.dmg`. No manual workflow run is required.

## 1. Prepare the app

1. Work in [Anuj-er/Lidless](https://github.com/Anuj-er/Lidless). Update
   the changelog, bundle versions in `scripts/build.sh`, and the default version
   in `scripts/make-dmg.sh`. Review any release-specific README links.
2. Run `./scripts/build.sh --check` on macOS. If the timer controls change,
   update the [animated demo](../assets/demo.gif) to match.
3. Run `./scripts/make-dmg.sh X.Y.Z` with the real version, without the leading
   `v`. This checks both binary architectures, verifies the ad-hoc signature,
   runs the self-tests on the build host, and creates `build/Lidless-X.Y.Z.dmg`.
4. Eject any previous Lidless image and open the new DMG in Finder. Check
   that the cup appears on the left and the arrow points to Applications
   on the right. Drag the app across and eject the image.
5. Test the copied app on a Mac, including first launch, the permission setup,
   a short timer, and restoring normal sleep. Test on Intel hardware when
   available. A universal binary alone does not establish Intel runtime behavior.

## 2. Sign and publish

The review DMG is ad-hoc signed and has no updater. Run
`./scripts/verify-dmg.sh build/Lidless-X.Y.Z.dmg` to mount it read-only,
check its artwork, Applications link, signature and both architectures,
and run the packaged self-tests. Run `./scripts/test-updates.sh --mount`
to repeat those checks with Sparkle and a disposable key. The test rejects
modified feeds and images. Never distribute a test build as a release.

### Local distribution build

Use a Mac with the Developer ID Application certificate and its private key
in Keychain. Set these environment variables before running
`./scripts/release.sh X.Y.Z`.

| Variable | Value |
| --- | --- |
| `LIDLESS_DEVELOPER_ID` | Full signing identity beginning with `Developer ID Application: ` |
| `LIDLESS_NOTARY_PROFILE` | Authenticated `notarytool` Keychain profile |
| `LIDLESS_UPDATE_PUBLIC_KEY` | Sparkle public key |
| `LIDLESS_UPDATE_KEY_FILE` | Absolute path to the private key exported by Sparkle's `generate_keys -x` |

Keep the private key outside the checkout, back it up securely, and retain
the same key pair across releases. The script verifies the pinned Sparkle
download, signs the nested code, app and image, waits for notarization, staples
the ticket, then signs the final image and feed for Sparkle. It writes to
`build/release/` without uploading anything. Verify the final image with
`./scripts/verify-dmg.sh` and test an upgrade on a separate Mac before rollout.

### GitHub releases

Tag a reviewed commit as `vX.Y.Z` and publish the matching latest stable release
on GitHub. **Publish release DMG** runs automatically. A push to a branch or a
tag alone does not create a public release. Prereleases and v2.0.0 are excluded.

- **No signing credentials** — The workflow builds and verifies an ad-hoc signed
  DMG. The download label notes that Apple has not notarized it. Users may see a
  macOS warning. This build omits Sparkle and publishes no update feed.
- **All credentials configured** — The workflow signs with Developer ID, waits
  for notarization, staples the ticket, and publishes the DMG and signed feed.
- **Incomplete configuration or signing failure** — The run stops before upload.
  Check the error in Actions and correct the signing setup.

For notarized distribution, protect the GitHub environment named `distribution`
with reviewers and restrict deployment to trusted release tags. Configure all
of the following values together.

| Type | Names |
| --- | --- |
| Variables | `DEVELOPER_ID_APPLICATION`, `SPARKLE_PUBLIC_KEY` |
| Certificate secrets | `DEVELOPER_ID_P12_BASE64`, `DEVELOPER_ID_PASSWORD` |
| App Store Connect secrets | `NOTARY_KEY_BASE64` (P8), `NOTARY_KEY_ID`, `NOTARY_ISSUER` |
| Update secret | `SPARKLE_PRIVATE_KEY` (the exported text, without extra encoding) |

If a job fails before uploading, fix the cause and re-run that release’s job.
The workflow never replaces existing assets. If an upload was interrupted,
inspect the published files first. The signed feed must match the exact
uploaded DMG. Verify downloads before updating the tap.

### Packaging notes

For artwork changes, keep the 640 × 400 point background aligned with
the two 112 point icons at (163, 211) and (477, 211). The TIFF contains
both 1× and 2× images. `assets/dmg/FinderLayout` is a Finder settings
template. The script uses Python 3's standard library to bind the background
to each new volume. A saved Finder window from another disk will lack
the template markers.

Both workflows download tarballs by commit because this repository uses
SHA-256 Git objects. Keep this pattern when editing the workflows.

## 3. Refresh Homebrew

From the app source folder, supply the new tag and a writable checkout of
[Anuj-er/homebrew-tap](https://github.com/Anuj-er/homebrew-tap). Replace the
example version with the new one.

```bash
./scripts/update-tap.sh v2.1.1 ../homebrew-tap
git -C ../homebrew-tap diff -- Formula/lidless.rb
```

The [helper](../scripts/update-tap.sh) downloads
`https://github.com/Anuj-er/Lidless/archive/refs/tags/vX.Y.Z.tar.gz`,
checks for the tagged Swift source, and updates the URL, version, and SHA-256.
It does not commit, push, create a release, or change your installed tap.

Keep one working formula in the tap. Run `ruby -c ../homebrew-tap/Formula/lidless.rb`
and review the diff before committing it in the tap repository.

Keep `assets/AppIcon.icns` in the tap while it supports v2.0.0. That
source archive contains only the SVG. Later releases include the compiled
icon. The update helper resets the formula revision when the version changes.

## 4. Verify distribution

After the reviewed tap update is available, test on a Mac with only
Command Line Tools and no existing Homebrew installation of Lidless.

```bash
brew config
brew tap anuj-er/tap
brew trust anuj-er/tap
brew update && brew install lidless && brew test lidless
brew list --versions lidless
lidless --self-test
```

Check the version, verify that `brew config` reports Command Line Tools
and no Xcode, and confirm the tests pass. On an existing installation,
use `brew upgrade lidless` to test the upgrade path separately.

## Product documentation checks

Before publishing a release, compare the app and both installation paths
against the statements users see.

- Review the [privacy policy](PRIVACY.md) for new preferences, files,
  system permissions, notifications, dependencies or network requests.
  Check the updater defaults for the actual build. Revise the policy date
  when practices change.
- Check the [terms](TERMS.md), [support](SUPPORT.md) and
  [security](SECURITY.md) against first launch, declining access, a prior
  permission rule, recovery, uninstall and data removal. Verify that a
  private contact is still available from the maintainer profile.
- Open **Settings → Help & Privacy** offline in a new build. Check navigation,
  readability, the MIT notice and any bundled third-party licenses.
  To preview the guide separately, run
  `python3 scripts/make-guide.py build/Lidless.html`.
- Verify the current DMG signing status, checksums, tag, Homebrew URL and
  instructions on both repositories. A change on main does not update a
  previously shipped binary or tagged source archive.

For a new store, paid service, telemetry provider or target market, review
the distribution and privacy requirements before rollout. In particular,
the current administrator setup requests root privileges. The
[Mac App Store rules in section 2.4.5](https://developer.apple.com/app-store/review/guidelines/#hardware-compatibility)
prohibit that approach for store apps. A store submission would require
a different permission design and a separate privacy review.
