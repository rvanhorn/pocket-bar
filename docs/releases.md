# Preparing a release

Pocket Bar uses the [latest release on GitHub](https://github.com/rvanhorn/pocket-bar/releases/latest) to serve Sparkle’s signed update list, called an appcast. Each entry points to a ZIP on a specific tag. People running 1.0.0 must install their first update manually.

## Build and sign the two assets

1. Set `CFBundleShortVersionString` in `Info.plist` to the release version and increase the integer `CFBundleVersion`. Sparkle compares the build numbers. Keep the bundle identifier and public key unchanged.
2. Move the unreleased notes in `CHANGELOG.md` under the version heading. Update the download in the README.
3. On an Apple silicon Mac with the Pocket Bar signing key, run `make release`. It runs `make check`, archives the app and uses Sparkle’s `generate_appcast` to sign the archive and feed. macOS may ask for Keychain access during signing. Ordinary builds and update checks need no signing key.
4. In `.build/PocketBar-<version>/`, check that `appcast.xml` names the right bundle, build, version and tagged ZIP URL. Keep the signed files together. Move an earlier output directory aside before rebuilding the same version.

The private update key lives in the login Keychain under the account `local.pocketbar.PocketBar`. Keep a secure backup separate from the repository. Losing the key can force users to reinstall manually. Sparkle signatures verify updates. The app itself is ad hoc signed and has no Apple notarization.

## Publish the reviewed build

1. Review and commit the checked changes. Tag that commit with `v` followed by the release version.
2. Push the reviewed commit and tag. Create a draft GitHub release at that tag with the changelog entry, the ZIP and `appcast.xml`. Keep both filenames and contents unchanged.
3. Publish it as the latest stable release. Download [the public feed](https://github.com/rvanhorn/pocket-bar/releases/latest/download/appcast.xml) and the ZIP it names. Compare each with its local file using `cmp`.
4. From an older build with Sparkle, choose **Check for Updates…**. Confirm the offered version and that the app reopens with the same pins after installation.
