# Pocket Bar

Pocket Bar puts your favorite apps behind one icon in the macOS menu bar. Click it to see your tray, then click an app to open it. On macOS 27.3 or later, you can open an app’s menu directly, even when its original icon is hidden, if the app makes that menu available to Accessibility.

<p align="center">
  <img src="docs/screenshots/tray.png" width="402" alt="Pocket Bar strip with seven app shortcuts and a plus button">
</p>

Pinning an app leaves its original icon alone. Opening apps needs no control permission, and Pocket Bar doesn’t use Screen Recording.

## Build and launch Pocket Bar

Pocket Bar runs on **macOS 26 or later**. Building from source requires **Swift 6.2 or later** and the **macOS 27.3 SDK or later**. The project uses SwiftUI and AppKit with no third-party packages.

```sh
git clone https://github.com/rvanhorn/pocket-bar.git
cd pocket-bar
make app
open ".build/Pocket Bar.app"
```

Look for Pocket Bar in the menu bar. It has no Dock icon. To keep the app outside the build folder, quit Pocket Bar and copy `.build/Pocket Bar.app` to Applications. Open that copy before granting any permissions. Local builds can change signature, so check Accessibility access again after replacing the app.

## Update an installed copy

Quit Pocket Bar and replace the app in the same folder. Keep the bundle identifier `local.pocketbar.PocketBar` to retain the ordered pins, direct-menu choices, appearance, timing and Control Center bookmark. Check macOS permissions after replacing a local build.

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

If the connection fails, reconnect or check the icon in System Settings before confirming removal. If an app has no matching record, check it manually too. Your confirmation applies to that removal only. A confirmed hidden icon stays pinned until you restore it.

## Check a local build

Run `make check` to build and sign the release app locally, lint the Swift sources, run the tests, and verify the app bundle. The tests use sample preferences.

To check a direct menu, try it first with the original icon visible. Hide the icon and try again. Confirm that one click opens the expected menu and the icon stays hidden after dismissal. Relaunch Pocket Bar, repeat the check, then restore the original switch. Quit other menu bar managers during this check.
