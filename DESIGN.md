---
version: alpha
name: Foldbar
description: A native macOS tray for opening app menus from one chevron.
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

The first click shows familiar app icons. The next sends one press to the chosen app. The owner liked [Drop Down](https://getdropdown.app/) on 2026-12-24 and wanted to avoid Thaw’s wait and reappearing icons.

## Colors

Use the system accent for the selected tab. Use native label, secondary label and window colors in both appearances. The palette above describes the light appearance. Let the desktop show through the glass.

## Typography

Use macOS text styles. Keep names in the settings list. Give each tray button a tooltip and VoiceOver action.

## Layout

Anchor the tray to the chevron or the chosen edge of its screen. Give each icon 48 points. Wrap a grid after four columns. Scroll long lists within the screen.

## Components

Use the system app icon, a dashed add button and one glass surface. Keep the placement and timing controls in Settings. Use a switch per app and label both columns when Control Center is connected.

## Motion

Start commands on click. Slide the tray for 140 milliseconds on open. Honor Reduce Motion and the slide preference.

## Do’s and don’ts

Show the selected app’s menu through Accessibility. Never move its icon as feedback. Keep permission requests out of the tray until a feature needs access.
