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

## 2. Publish the release

Tag the reviewed revision as `vX.Y.Z` and publish the matching GitHub
release. The [release workflow](../.github/workflows/release.yml) downloads
the tagged tarball and uploads the DMG. For a manual rerun, choose
**Actions → Release DMG → Run workflow** on the main branch and enter the
published tag. The upload replaces a same-named asset. Verify the tag first.

The original v2.0.0 archive predates the DMG script. Its manual rebuild uses
the packaging script, `assets/AppIcon.icns` and `assets/dmg/` from the
workflow revision and app source from the tag. It applies the two optional
Boolean patterns from commit `495dbdb` for Swift compiler compatibility.
Do not move existing tags to change published source.

For artwork changes, keep the 640 × 400 point background aligned with
the two 112 point icons at (163, 211) and (477, 211). The TIFF contains
both 1× and 2× images. `assets/dmg/FinderLayout` is a Finder settings
template. The script uses Python 3's standard library to bind the background
to each new volume. A saved Finder window from another disk will lack
the template markers.

Both workflows use archive downloads because the app repository uses
SHA-256 Git objects. Avoid introducing `actions/checkout` without testing
object-format compatibility. The [build workflow](../.github/workflows/build.yml)
tests the exact commit on pushes to `main` and pull requests targeting
`main`. It checks the local app build and creates a universal DMG without
uploading it. Only the release workflow publishes a DMG.

## 3. Refresh Homebrew

From the app source folder, supply the new tag and a writable checkout of
[Anuj-er/homebrew-tap](https://github.com/Anuj-er/homebrew-tap). Replace the
example version with the new one.

```bash
./scripts/update-tap.sh v2.0.1 ../homebrew-tap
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
