# Preparing a release

Pocket Bar uses the [latest release on GitHub](https://github.com/rvanhorn/pocket-bar/releases/latest) to serve Sparkle’s signed update list, called an appcast. Each entry points to a ZIP on a specific tag. People running 1.0.0 must install their first update manually.

## Prepare the version and notes

1. Set `CFBundleShortVersionString` in `Info.plist` to the release version and increase the integer `CFBundleVersion`. Sparkle compares the build numbers. Keep the bundle identifier and public key unchanged.
2. Move the changes under `## [Unreleased]` in the [changelog](../CHANGELOG.md) to a new heading such as `## [1.1.0] - 2026-12-24`. Update the comparison links at the bottom. Group user-visible changes under Added, Changed, Deprecated, Removed, Fixed or Security. Omit empty groups.
3. Run `make github-notes` to preview the GitHub release. It appends the [first-launch instructions](../README.md#open-pocket-bar-for-the-first-time) from the README to the changelog entry. Run `make notes` to preview just the changelog entry that Sparkle shows. Run `make check`, review the changes, then commit and push them.
4. To rehearse on GitHub, choose **Actions › Release › Run workflow** on the reviewed branch. The [workflow](../.github/workflows/release.yml) runs the checks on Apple silicon and saves the ZIP and notes as the `pocket-bar` artifact. It skips signing updates and publishing.

## Push a tag to publish

Create an annotated tag on the reviewed commit with `v` followed by the exact version in `Info.plist`. **Pushing the tag publishes a stable release automatically.** GitHub builds the app from that tag, checks it and packages it. The publish job requires a higher build number than the live feed. It signs the ZIP and feed, embeds the changelog entry in the feed and publishes both assets with the GitHub release notes.

Only the signing step uses `SPARKLE_PRIVATE_KEY` in the GitHub `release` environment. Keep that environment restricted to tags matching `v*.*.*`. Keep a separate backup of the key from the login Keychain account `local.pocketbar.PocketBar`. Losing it can force users to reinstall manually. Sparkle signatures verify updates. The app itself is ad hoc signed and has no Apple notarization.

## Verify the release

1. Check the notes and both downloads on GitHub. Confirm that the [public feed](https://github.com/rvanhorn/pocket-bar/releases/latest/download/appcast.xml) names the right bundle, build, version and tagged ZIP URL.
2. From an older build with Sparkle, choose **Check for Updates…**. Confirm the offered version and that the app reopens with the same pins after installation.
