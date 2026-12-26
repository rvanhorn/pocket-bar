# Changelog

## [Unreleased]

## [1.2.2] - 2026-12-25

You can now choose your tray’s layout from four small drawings, including a new single column.

### Added

- Choose **Vertical Single** to stack your apps in one column anywhere on the screen. Earlier versions did this only at the left or right edge.

### Changed

- **Arrangement** in **Settings › Panel** shows a small drawing of each of its four layouts. **Strip** is now called **Horizontal Single** and stays in a row at the left or right edge. If your strip was already at an edge, it becomes **Vertical Single** and looks the same.

## [1.2.1] - 2026-12-25

You can now arrange your tray in a vertical grid. Pocket Bar also explains how to finish setting up a direct menu and what to do when an app’s menu won’t open.

### Added

- Choose **Vertical Grid** beside **Arrangement** in **Settings › Panel** to fill columns of four from top to bottom. The earlier grid is now called **Horizontal Grid**.

### Changed

- If an app still needs access after you request a direct menu, Pocket Bar shows the remaining steps and a button to open System Settings.
- If Pocket Bar can’t press an app’s menu bar icon, choose **Menu Bar Settings…** to show the original icon. This replaces the **Open App** button in that message.
- The [guide](https://github.com/rvanhorn/pocket-bar/blob/v1.2.1/docs/guide.md) now covers dragging icons, the tray shortcut and **Launch at Login**.
- Buttons, switches and labels in Settings line up, and the bottom bar keeps its height on every page.

## [1.2.0] - 2026-12-25

You can now arrange your tray by dragging, open it with a keyboard shortcut and start Pocket Bar when you log in.

### Added

- Drag an icon in the tray to change the order of your apps, or right-click it and choose **Move Left** or **Move Right**. In a vertical strip, choose **Move Up** or **Move Down**.
- Record a **Tray Shortcut** in **Settings › General** to open the tray from any app. Move with the arrow keys, press Return to open an app or press Escape to close the tray. No shortcut is set until you record one.
- Turn on **Launch at Login** in **Settings › General** to start Pocket Bar when you log in. If macOS asks for approval, click **Open Login Items…** and allow Pocket Bar.

## [1.1.1] - 2026-12-25

You can now check for updates and choose how Pocket Bar installs them in **Settings › About**.

**Upgrading from 1.0.0?** [Install this update manually](https://github.com/rvanhorn/pocket-bar/blob/v1.1.1/README.md#update-an-installed-copy). Your pins and settings carry over.

### Added

- Choose **Check for Updates…** in About to check now, even when **Automatic Updates** is off.
- Turn on **Automatic Updates** for notifications. Turn on **Download and Install Automatically** to install updates when you quit.

### Changed

- Pocket Bar has a new pocket and chevron icon in Applications and **Settings › About**.
- About shows the version and build date beside a tray illustration. The build number is hidden.

## [1.1.0] - 2026-12-24

Pocket Bar can now check for updates and install them when you quit.

**Upgrading from 1.0.0?** [Install this update manually](https://github.com/rvanhorn/pocket-bar/blob/v1.1.0/README.md#update-an-installed-copy). Your pins and settings carry over.

### Added

- To check now, right-click the pocket icon and choose **Check for Updates…**.
- Under **Automatic Updates**, choose **Check Only** for notifications, **Download and Install** for automatic updates, or **Off** to check manually.
- Pocket Bar verifies the signatures on the update list and ZIP before unpacking the app.

## [1.0.0] - 2026-12-24

### Added

- Pin apps in order and open them from one menu bar icon on macOS 26 or later.
- Preview a strip or grid as you adjust its placement, icons, background and dismissal timing.
- On macOS 27.3 or later, open a supported app’s menu directly with permission for that app.
- Connect to Control Center to see hidden icons and keep their shortcuts pinned until you restore the icons.
- Import Foldbar settings on first launch if you have no existing Pocket Bar settings.

[Unreleased]: https://github.com/rvanhorn/pocket-bar/compare/v1.2.2...HEAD
[1.2.2]: https://github.com/rvanhorn/pocket-bar/compare/v1.2.1...v1.2.2
[1.2.1]: https://github.com/rvanhorn/pocket-bar/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/rvanhorn/pocket-bar/compare/v1.1.1...v1.2.0
[1.1.1]: https://github.com/rvanhorn/pocket-bar/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/rvanhorn/pocket-bar/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/rvanhorn/pocket-bar/releases/tag/v1.0.0
