# Foldbar

Foldbar puts a tray of app icons behind one macOS menu bar chevron. A click opens the app without requesting control. On macOS 27.3 and later you can opt into direct menus for individual apps. Foldbar never switches an icon on to open its menu.

## Run a local build

Build with the macOS 27.3 SDK or later and Swift 6.2 or later. The app runs on macOS 26 or later. No third-party packages are required.

```sh
make check
open .build/Foldbar.app
```

The check builds the release app, signs it locally, lints the Swift files, runs the tests against synthetic preferences and verifies the bundle. The local signature can change on rebuild. Keep the app in one location and check Accessibility access again after replacing it.

## Choose apps and open their menus

1. Open Foldbar. On first launch, pin a running app in **Menu Bar Items**. The list includes running apps that may not expose menu bar buttons.
2. Click **Preview Tray** or the chevron. The plus button takes you back to the app list. Right-click the chevron for Settings and Quit.
3. To use a direct menu, right-click the tray icon and select **Enable Direct Menu**. This asks macOS about control of the chosen app, which covers more than its menu button. If offered, use **Choose Apps** and **Ask First**. Leave **Bypass System Protections** off. Cancel if the named app is not the only target. See [Apple’s explanation of the choices](https://support.apple.com/en-us/149699).
4. In **General**, choose click outside, a delay of 1 to 60 seconds, or keep open. Hovering pauses the timer. Press Escape while the tray has focus or click the chevron again to close it.
5. In **Panel**, choose a strip or grid, below or beside the chevron or along either screen edge. Beside opens an offset panel just below the bar. Slide respects Reduce Motion.

Foldbar checks permission for the chosen app again on click. Without permission, it returns to opening the app. With permission, it presses the first exposed menu bar item once. A menu owned by a separate helper or hidden by macOS may be unavailable. **Disable Direct Menu** stops using the feature. To revoke system access, remove the grant in Privacy & Security.

## Hide or restore the original icons

Pinning changes only Foldbar. To hide an icon, use **System Settings › Menu Bar** or choose **Connect** in Foldbar and select the Control Center preferences file named in the dialog. Foldbar remembers this file selection. In **Menu Bar Items**, turn off **In menu bar** for a pinned app. All items sharing that switch change together.

These switches persist after quitting or removing Foldbar. Turn **In menu bar** back on to restore an icon, or use **System Settings › Menu Bar** at any time. Foldbar does not need Screen Recording.

The optional connection uses an undocumented Control Center format, described in [CapyBar’s implementation notes](https://github.com/stepn1k/CapyBar/blob/main/docs/HOW_IT_WORKS.md#the-list). Foldbar edits only an existing app’s Boolean flag in the tracked list. It rereads the snapshot before saving and checks the result. The system offers no atomic compare-and-swap here. Avoid editing the same settings concurrently. If the format changes or access fails, use System Settings.

## Check changes against a real app

Verify a visible item first, then hide it and repeat. Confirm the original icon stays hidden, a single press opens the expected menu and dismissing it leaves the original bar unchanged. Check relaunch and restore the original switch. Run with other menu bar managers out of the way so they cannot move the same icons.

The [Swift profile](.agents/skills/df-swift/SKILL.md) is available in checkouts configured by the dotfiles installer. Check [Swift language revisions](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/revisionhistory/), [Xcode release notes](https://developer.apple.com/documentation/xcode-release-notes), [macOS release notes](https://developer.apple.com/documentation/macos-release-notes) and [Apple’s design guidance](https://developer.apple.com/design/human-interface-guidelines/) when updating the deployment target.
