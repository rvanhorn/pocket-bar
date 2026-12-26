---
version: alpha
name: Pocket Bar
description: A native macOS tray for opening apps and their menus from one menu bar icon.
colors:
  primary: "#007AFF"
  surface: "#F5F5F7"
  ink: "#1D1D1F"
  muted: "#66666B"
  good: "#248A3D"
  bad: "#D70015"
typography:
  display: { fontFamily: SF Pro, fontSize: 20, fontWeight: 600 }
  heading: { fontFamily: SF Pro, fontSize: 16, fontWeight: 600 }
  body: { fontFamily: SF Pro, fontSize: 13, fontWeight: 400 }
  note: { fontFamily: SF Pro, fontSize: 11, fontWeight: 400 }
spacing: { small: 6, medium: 12, large: 20 }
rounded: { control: 8, group: 12, tray: 21 }
components:
  tray: { rounded: "{rounded.tray}" }
  settings: { rounded: "{rounded.group}" }
---

## Overview

The first click shows familiar app icons. The next opens the chosen app or its menu. The owner liked [Drop Down](https://getdropdown.app/) on 2026-12-24 and wanted to avoid Thaw’s wait and reappearing icons.

## Colors

Use the system accent for the selected tab. Use native label, secondary label and window colors in both appearances. The palette above describes the light appearance. Let the desktop show through the glass.

## Typography

Use macOS text styles. Keep names in the settings list. Give each tray button a tooltip and VoiceOver action.

## Layout

On 2026-12-25 the owner chose Open Tray for the Pocket Bar link preview. Show the selected menu bar icon above the open tray, with the app name and caption below.

Anchor the tray to the menu bar icon or the chosen edge of its screen. Let people size tray icons from 20 to 48 points with 14 points between icons. Scroll long lists within the screen.

On 2026-12-25 the owner asked for a vertical grid beside the horizontal one. The horizontal grid fills rows of four and grows down. The vertical grid fills columns of four and grows sideways.

On 2026-12-25 the owner picked the one-row Arrangement control from four designs and asked for four choices: horizontal single, vertical single, horizontal grid and vertical grid. Draw each choice as six dots in a 56-point tile, and name the chosen one under the label. The screen edge no longer turns a single row into a column.

## Components

On 2026-12-24 the owner chose the Deep pocket for Pocket Bar. Keep its flat opening and curved base. Fill the pocket and reverse the chevron when the tray opens.

On 2026-12-24 the owner chose rounded tabs with inline icons and labels for General, Menu Bar Items, Panel and About. Keep 14 points above and below the tab bar. Make each tab’s whole rectangle clickable.

On 2026-12-24 the owner asked for one switch for inactive apps and a live tray that stays open during edits. Show editable click actions in General and put app details in About. Label the packaging date Built.

On 2026-12-25 the owner chose B for About to fill the empty space and make updates easy to control. Put a tray illustration beside the app details, then a manual check button and separate switches for automatic checks and installation.

On 2026-12-24 the owner asked to change the tray icon style, glass, transparency and color. Keep the system icons and glass as defaults. Apply transparency to the background alone. When Reduce Transparency is enabled, use an opaque system background.

Keep the dashed add button and the placement and timing controls in Settings. Use a switch per app for tray membership. When Control Center is connected, show the original icon’s visibility as read-only text. Open System Settings › Menu Bar to change it.

## Motion

Start commands on click. Slide the tray for 140 milliseconds on open. Honor Reduce Motion and the slide preference.

## Do’s and don’ts

Open the app by default. Use Accessibility for direct menus only when the user opts in for that app. Never move its icon as feedback. Keep permission requests out of the tray until a feature needs access.
