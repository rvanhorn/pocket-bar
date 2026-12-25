# Pocket Bar

Pocket Bar puts your favorite apps behind one icon in the macOS menu bar. Click it to see your tray, then click an app to open it. On macOS 27.3 or later, you can open an app’s menu directly, even when its original icon is hidden, if the app makes that menu available to Accessibility.

<p align="center">
  <img src="docs/screenshots/tray.png" width="402" alt="Pocket Bar strip with seven app shortcuts and a plus button">
</p>

Pinning an app leaves its original icon alone. Opening apps needs no control permission, and Pocket Bar doesn’t use Screen Recording.

## Install Pocket Bar

Pocket Bar requires **macOS 26 or later**. Direct menus require **macOS 27.3 or later**. See the [changelog](CHANGELOG.md) for release notes.

On an Apple silicon Mac, download the ZIP from the [latest Pocket Bar release](https://github.com/rvanhorn/pocket-bar/releases/latest). You can also [build from source](#build-from-source).

### Open Pocket Bar for the first time

Apple hasn’t notarized Pocket Bar. Only continue if you trust your download from [Pocket Bar’s GitHub releases](https://github.com/rvanhorn/pocket-bar/releases). If macOS says the app is damaged or will harm your Mac, stop.

Unzip the download, move **Pocket Bar.app** to Applications and open it. Look for the pocket icon in the menu bar. There is no Dock icon.

If macOS says **Apple could not verify “Pocket Bar” is free of malware**, follow these steps.

1. Click **Done** in the warning.
2. Open **System Settings › Privacy & Security** and scroll down to **Security**.
3. Click **Open Anyway** next to Pocket Bar. If the button is missing, try opening Pocket Bar again, then return to **Privacy & Security**.
4. Confirm that you want to open Pocket Bar and authenticate if prompted.

macOS remembers [this exception](https://support.apple.com/en-us/102445) for that copy of Pocket Bar.

## Build from source

Building requires **Swift 6.2 or later** and the **macOS 27.3 SDK or later**. Pocket Bar uses SwiftUI and AppKit, with [Sparkle](https://sparkle-project.org/) for updates. Swift Package Manager downloads the pinned framework on the first build.

```sh
git clone https://github.com/rvanhorn/pocket-bar.git
cd pocket-bar
make app
open ".build/Pocket Bar.app"
```

To keep the app outside the build folder, quit Pocket Bar and copy `.build/Pocket Bar.app` to Applications. Open that copy before granting any permissions.

## Update an installed copy

**Upgrading from 1.0.0 requires one manual update.** Download the ZIP from the [latest release](https://github.com/rvanhorn/pocket-bar/releases/latest) and unzip it. Quit Pocket Bar and replace the app in the same folder. Reopen it and confirm **Settings › About** shows the version you downloaded.

**Starting with 1.1.0**, right-click the pocket icon and choose **Check for Updates…**. Pocket Bar reads the signed update list from the latest stable GitHub release and verifies the download before unpacking it. Sparkle asks about automatic checks on the second launch unless you already chose a setting.

In 1.1.1 or later, you can also choose **Check for Updates…** in **Settings › About**. Turn on **Automatic Updates** for notifications, then enable **Download and Install Automatically** if you want Pocket Bar to install updates when you quit. Turn off **Automatic Updates** to check manually.

The same choices appear when you right-click the icon and open **Automatic Updates**.

- **Off** leaves checks to you.
- **Check Only** tells you when a new version is available. Right-click the pocket icon and choose **Update to** followed by the version to bring the update window forward.
- **Download and Install** lets Sparkle download updates in the background and install them when you quit.

If an update fails, follow the manual steps above using the [latest release](https://github.com/rvanhorn/pocket-bar/releases/latest). After an upgrade, check Accessibility access again if you use direct menus.

Pocket Bar keeps your ordered pins, direct-menu choices, appearance, timing and Control Center bookmark under the bundle identifier `local.pocketbar.PocketBar`.

On the first launch after a Foldbar upgrade, Pocket Bar imports the previous settings only if there are no existing Pocket Bar choices. An intentionally empty tray stays empty. The old preferences stay in place. A saved direct-menu choice still requires access to that specific app.

## Set up your tray

1. Start the apps you want to pin. Pocket Bar opens **Menu Bar Items** when you have no pins.
2. Search for an app and turn on **In Tray**. Apps appear in the order you pin them.
3. Click **Preview Tray** to try a shortcut. Use **+** to return to the app list.
4. Right-click Pocket Bar’s menu bar icon to open **Settings** or quit.

<p align="center">
  <img src="docs/screenshots/menu-bar-visibility.png" width="48%" alt="Menu Bar Items showing tray switches and original icon visibility for sample apps">
  <img src="docs/screenshots/panel.png" width="48%" alt="Panel settings for tray placement, animation and layout">
</p>

Turn on **Show inactive apps** to include stopped pins and apps known to Control Center. Pocket Bar discovers running third-party apps and leaves out Apple apps and nested helpers. A known helper can keep its parent app visible in the tray. Click **Preview Tray** to keep the tray visible as you adjust the settings. Click **Stop Preview** to finish.

In **Panel**, choose a strip or a grid of up to four columns. Place the tray below or beside the menu bar icon, or along either edge of the display. A strip runs vertically at the left or right edge. Choose original or monochrome icons, adjust their size, then set the background material, tint and transparency. Reduce Motion turns off the slide animation. Reduce Transparency uses an opaque system background and preserves your background choices for later.

<p align="center">
  <img src="docs/screenshots/grid.png" width="210" alt="The same shortcuts arranged in two rows of four, including the plus button">
</p>

In **General**, choose the menu bar icon and when the tray closes. On macOS 27.3 or later, **Tray Clicks** lists all pins, including stopped apps. Direct menus require a valid app identifier, a running primary app and access to its menu. Otherwise the shortcut can open the app. Click outside, keep it open, or set a delay of 1 to 60 seconds. The timer restarts when the pointer leaves the tray. Click Pocket Bar’s icon again or press Escape while the tray has focus to close it.

## Open an app’s menu directly

On macOS 27.3 or later, right-click the app in the tray and choose **Enable Direct Menu**. Review the app name before choosing **Request App Access**. This grants control over the whole app, including more than its menu button.

If macOS offers **Choose Apps** and **Ask First**, use them. Leave **Bypass System Protections** off. Cancel if the request includes any other app. See [Apple’s guide to app control](https://support.apple.com/en-us/149699).

Pocket Bar checks access on each click and presses the first menu bar item the app exposes. It never turns the original icon back on to open a menu. If a helper process owns the menu or macOS hides it from Accessibility, right-click the shortcut and choose **Open** followed by the app’s name.

If permission is missing when you return, **Access Needed** lets you retry or choose **Open App**. The shortcut menu also offers **Cancel Request**. Choose **Disable Direct Menu** to go back to opening the app. To revoke access, open **System Settings › Privacy & Security** and remove Pocket Bar’s grant under **Accessibility** or **System & App Protection Override**, wherever macOS lists it. If access is missing, Pocket Bar falls back to opening the app.

## Hide or restore original icons

1. Pin the application in **Menu Bar Items**.
2. Click **Menu Bar…** to open [System Settings › Menu Bar](https://support.apple.com/guide/mac-help/mchlad96d366/mac). Change the original icon under **Allow in the Menu Bar**.
3. To restore the icon, turn it back on there before unpinning the shortcut.

**Hidden icons stay hidden after Pocket Bar quits or is removed.** Only System Settings changes original icons. Pocket Bar never writes the Control Center preferences file.

To see **Shown** and **Hidden** in Pocket Bar, click **Connect** and select `group.com.apple.controlcenter.plist` in the folder that opens. Pocket Bar remembers that file, reads the status at startup and refreshes it when you return to Settings. A dash means there is no matching record.

If you haven’t connected, the connection fails, or an app has no matching record, check the icon in System Settings before confirming removal. Your confirmation applies to that removal only. A confirmed hidden icon stays pinned until you restore it.

## Check a local build

Run `make check` to build and sign the release app locally, lint the Swift sources, run the tests, and verify the app bundle. The tests use sample preferences.

GitHub Actions builds, checks, signs and publishes each [tagged release](docs/releases.md). The release notes come from the matching version in the [changelog](CHANGELOG.md).

To check a direct menu, try it first with the original icon visible. Hide the icon and try again. Confirm that one click opens the expected menu and the icon stays hidden after dismissal. Relaunch Pocket Bar, repeat the check, then restore the original switch. Quit other menu bar managers during this check.
