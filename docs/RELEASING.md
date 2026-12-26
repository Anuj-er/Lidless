# Releasing Lidless

The app and Homebrew tap have separate repositories. Publish a new app tag
before updating the tap. The source archive checksum and the DMG checksum
serve different purposes.

## 1. Prepare the app

1. Work in [Anuj-er/Lidless](https://github.com/Anuj-er/Lidless). Update
   the changelog, bundle versions in `scripts/build.sh`, and the default version
   in `scripts/make-dmg.sh`. Review any release-specific README links.
2. Run `./scripts/build.sh --check` on macOS. If you changed the UI, refresh the
   light and dark panel previews with representative data.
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

Before publishing, protect a GitHub environment named `distribution` with
reviewers and restrict deployment to trusted release tags. Configure these
values in that environment.

| Type | Names |
| --- | --- |
| Variables | `DEVELOPER_ID_APPLICATION`, `SPARKLE_PUBLIC_KEY` |
| Certificate secrets | `DEVELOPER_ID_P12_BASE64`, `DEVELOPER_ID_PASSWORD` |
| App Store Connect secrets | `NOTARY_KEY_BASE64` (P8), `NOTARY_KEY_ID`, `NOTARY_ISSUER` |
| Update secret | `SPARKLE_PRIVATE_KEY` (the exported text, without extra encoding) |

Tag the reviewed commit as `vX.Y.Z` and publish the matching latest stable
release. The [workflow](../.github/workflows/release.yml) verifies the tag,
uses a temporary Keychain, then uploads the verified DMG followed by the
signed `appcast.xml`. For manual execution, select the same **tag** as both
the workflow ref and input. The workflow refuses v2.0.0 and never replaces
existing assets. If an upload is interrupted, inspect the published files
before retrying. The feed signature must match the exact uploaded DMG.
Verify both release downloads before updating the tap.

### Packaging notes

For artwork changes, keep the 640 × 400 point background aligned with
the two 112 point icons at (163, 211) and (477, 211). The TIFF contains
both 1× and 2× images. `assets/dmg/FinderLayout` is a Finder settings
template. The script uses Python 3's standard library to bind the background
to each new volume. A saved Finder window from another disk will lack
the template markers.

Both workflows use archive downloads because the app repository uses
SHA-256 Git objects. Avoid introducing `actions/checkout` without testing
object-format compatibility. The [build workflow](../.github/workflows/build.yml)
tests the exact commit on pushes to `main` and `v2.1` and pull requests targeting
`main`. It mounts and tests both images without uploading them. Only the release workflow publishes a DMG.

## 3. Refresh Homebrew

From the app source folder, supply the new tag and a writable checkout of
[Anuj-er/homebrew-tap](https://github.com/Anuj-er/homebrew-tap). Replace the
example version with the new one.

```bash
./scripts/update-tap.sh v2.1.0 ../homebrew-tap
git -C ../homebrew-tap diff -- Formula/lidless.rb
```

The [helper](../scripts/update-tap.sh) downloads
`https://github.com/Anuj-er/Lidless/archive/refs/tags/vX.Y.Z.tar.gz`,
checks for the tagged Swift source, and updates the URL, version, and SHA-256.
It does not commit, push, create a release, or change your installed tap.

Keep one working formula in the tap. Run `ruby -c ../homebrew-tap/Formula/lidless.rb`
and review the diff before committing it in the tap repository.

In this workspace, the tap copy is in `./homebrew-tap` and excluded from
the app's Git tracking. To check it against the current release, run
`./scripts/update-tap.sh v2.0.0 ./homebrew-tap` from the project root.
The original v2.0.0 archive contains only the SVG. Include
`homebrew-tap/assets/AppIcon.icns` with the formula in the separate tap
repository for that release. Subsequent tags supply the icon from the app
archive. The update helper resets the formula revision on a version change.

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
