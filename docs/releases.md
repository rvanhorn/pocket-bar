# Preparing a release

Pocket Bar uses the [latest release on GitHub](https://github.com/rvanhorn/pocket-bar/releases/latest) to serve Sparkle’s signed update list, called an appcast. Each entry points to a ZIP on a specific tag. People running 1.0.0 must install their first update manually.

## Draft the changelog from commits

Run `make draft-notes` in a checkout with the full history and tags. It reads commits since the highest stable version tag on the current branch. It prints `feat` subjects under Added, `perf` under Changed and `fix` under Fixed. Other commits go to standard error with their short IDs for separate review. The command leaves `CHANGELOG.md` alone.

Review both lists and add missing user-visible changes to [Unreleased](../CHANGELOG.md#unreleased). Combine related commits and describe what people can do now. Put the main benefit first, then any action an upgrade requires. Use Added, Changed, Deprecated, Removed, Fixed or Security for the details. Omit empty groups.

## Prepare the version and preview both notes

1. Set `CFBundleShortVersionString` in `Info.plist` to the release version and increase the integer `CFBundleVersion`. Sparkle compares the build numbers. Keep the bundle identifier and public key unchanged.
2. Move the reviewed changes under `## [Unreleased]` to a dated heading such as `## [1.1.0] - 2026-12-24`. Update the comparison links at the bottom of the changelog.
3. Run `make notes` to preview the dated entry Sparkle shows. Run `make github-notes` to see the same entry with the version comparison and expandable [first-launch instructions](../README.md#open-pocket-bar-for-the-first-time). Run `make check`, review the changes, then commit and push them.
4. To rehearse on GitHub, choose **Actions › Release › Run workflow** on the reviewed branch and leave **Tag this version and publish it** unchecked. The [workflow](../.github/workflows/release.yml) runs the same build on Apple silicon and saves the ZIP and notes as the `pocket-bar` artifact. A rehearsal skips tagging, signing updates and publishing.

## Publish from GitHub Actions

Choose **Actions › Release › Run workflow** on the reviewed branch, check **Tag this version and publish it**, and run it. **This publishes a stable release automatically.** The first run checks the build number against the live feed, then builds and tests the app. If that passes, it creates the annotated tag, `v` followed by the version in `Info.plist`, and starts a second run on the tag. The second run builds and tests again, signs the ZIP and feed, and publishes both assets with the release notes.

Pushing the same tag by hand also publishes. If a tag exists but its release does not, run the workflow again and select the tag instead of a branch.

If GitHub cannot assign a Mac, [Retry an Unassigned Release](../.github/workflows/retry-release.yml) retries the unstarted job once. It covers the first run and tags pushed by hand. GitHub does not let it watch the second run, which another workflow started. For that run, or if capacity is still unavailable, rerun the failed job in GitHub Actions when capacity returns. Keep signing on GitHub. Do not use the local Keychain as a fallback.

Only the signing step uses `SPARKLE_PRIVATE_KEY` in the GitHub `release` environment. Keep that environment restricted to tags matching `v*.*.*`. Keep a separate backup of the key from the login Keychain account `local.pocketbar.PocketBar`. Losing it can force users to reinstall manually. Sparkle signatures verify updates. The app itself is ad hoc signed and has no Apple notarization.

## Verify the release

1. Check the notes and both downloads on GitHub. Confirm that the [public feed](https://github.com/rvanhorn/pocket-bar/releases/latest/download/appcast.xml) names the right bundle, build, version and tagged ZIP URL.
2. From an older build with Sparkle, choose **Check for Updates…**. Confirm the offered version and that the app reopens with the same pins after installation.
