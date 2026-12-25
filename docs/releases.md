# Preparing a release

Pocket Bar uses the [latest release on GitHub](https://github.com/rvanhorn/pocket-bar/releases/latest) to serve Sparkle’s signed update list, called an appcast. Each entry points to a ZIP on a specific tag. People running 1.0.0 must install their first update manually.

## Build and upload a draft

1. Set `CFBundleShortVersionString` in `Info.plist` to the release version and increase the integer `CFBundleVersion`. Sparkle compares the build numbers. Keep the bundle identifier and public key unchanged.
2. Move the unreleased notes in `CHANGELOG.md` under the version heading. Update the download in the README.
3. Run `make check`, review the changes and commit them. Create an annotated tag named `v` followed by the version. Use the changelog entry as the tag message. Push the reviewed commit and tag.
4. On an Apple silicon Mac with the signing key and an authenticated GitHub CLI, run `make draft`. It checks the working tree and GitHub tag, runs `make release`, and attaches the signed ZIP and `appcast.xml` to a draft with the tag message as its notes. The current public release stays live.

For local packaging alone, run `make release`. It runs `make check`, archives the app and signs both files with Sparkle’s `generate_appcast`. Move any earlier `.build/PocketBar-<version>/` aside before rebuilding the same version. macOS may ask for Keychain access during release signing. Ordinary builds and update checks need no signing key.

The private update key lives in the login Keychain under the account `local.pocketbar.PocketBar`. Keep a secure backup separate from the repository. Losing the key can force users to reinstall manually. Sparkle signatures verify updates. The app itself is ad hoc signed and has no Apple notarization.

## Publish the reviewed build

1. Review the draft notes and both attachments. Check that `appcast.xml` names the right bundle, build, version and tagged ZIP URL.
2. Publish the draft as the latest stable release. Download [the public feed](https://github.com/rvanhorn/pocket-bar/releases/latest/download/appcast.xml) and the ZIP it names. Compare each with its local file using `cmp`.
3. From an older build with Sparkle, choose **Check for Updates…**. Confirm the offered version and that the app reopens with the same pins after installation.
