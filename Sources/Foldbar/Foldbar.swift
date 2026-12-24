import AppKit
import SwiftUI

@main
enum Foldbar {
  @MainActor static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = Controller()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }
}

@MainActor
final class Controller: NSObject, NSApplicationDelegate, NSWindowDelegate {
  private let model = Preferences()
  private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private let panel = TrayPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: true)
  private let settings = NSWindow(
    contentRect: .zero, styleMask: [.titled, .closable, .miniaturizable], backing: .buffered,
    defer: true)
  private var outside: Any?
  private var local: Any?
  private var countdown: Task<Void, Never>?
  private var hover = false
  private var pressing = false

  func applicationDidFinishLaunching(_ notification: Notification) {
    guard let button = item.button else { return }
    button.target = self
    button.action = #selector(clicked)
    button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    button.toolTip = "Foldbar · Right-click for settings"
    updateButton(false)
    panel.delegate = self
    panel.isReleasedWhenClosed = false
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.level = .popUpMenu
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    settings.isReleasedWhenClosed = false
    settings.title = "Foldbar"
    settings.titlebarAppearsTransparent = true
    let main = NSMenu()
    let appMenu = NSMenu()
    appMenu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
      .target = self
    appMenu.addItem(
      withTitle: "Quit Foldbar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    main.addItem(withTitle: "Foldbar", action: nil, keyEquivalent: "").submenu = appMenu
    let file = NSMenu(title: "File")
    file.addItem(
      withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    main.addItem(withTitle: "File", action: nil, keyEquivalent: "").submenu = file
    let edit = NSMenu(title: "Edit")
    for (title, action, key) in [
      ("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"),
      ("Select All", "selectAll:", "a"),
    ] {
      edit.addItem(withTitle: title, action: Selector(action), keyEquivalent: key)
    }
    main.addItem(withTitle: "Edit", action: nil, keyEquivalent: "").submenu = edit
    NSApp.mainMenu = main
    if model.pinned.isEmpty { showSettings(.items) }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    openSettings()
    return true
  }

  func applicationDidChangeScreenParameters(_ notification: Notification) { panel.close() }

  private func updateButton(_ open: Bool) {
    item.button?.image = NSImage(
      systemSymbolName: open ? "chevron.up" : "chevron.down",
      accessibilityDescription: open ? "Close Foldbar" : "Open Foldbar")
  }

  @objc private func clicked() {
    if NSApp.currentEvent?.type == .rightMouseUp
      || NSApp.currentEvent?.modifierFlags.contains(.control) == true
    {
      panel.close()
      let menu = NSMenu()
      menu.addItem(withTitle: "Menu Bar Items…", action: #selector(chooseApps), keyEquivalent: "")
        .target = self
      menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        .target = self
      menu.addItem(.separator())
      menu.addItem(
        withTitle: "Quit Foldbar", action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q")
      item.menu = menu
      defer { item.menu = nil }
      item.button?.performClick(nil)
    } else if panel.isVisible {
      panel.close()
    } else {
      showTray()
    }
  }

  @objc private func chooseApps() { showSettings(.items) }
  @objc private func openSettings() { showSettings(.general) }

  private func showSettings(_ page: SettingsPage) {
    panel.close()
    model.refreshApps()
    model.loadVisibility()
    let view = SettingsView(
      model: model, selection: SettingsSelection(page),
      preview: { [weak self] in self?.showTray() },
      refreshPreview: { [weak self] in
        guard let self, self.panel.isVisible else { return }
        self.showTray()
      })
    let hosting = NSHostingView(rootView: view)
    settings.contentView = hosting
    settings.setContentSize(hosting.fittingSize)
    if !settings.isVisible { settings.center() }
    NSApp.activate(ignoringOtherApps: true)
    settings.makeKeyAndOrderFront(nil)
  }

  private func showTray() {
    guard let button = item.button, let window = button.window, let screen = window.screen else {
      return
    }
    if panel.isVisible { panel.close() }
    model.refreshApps()
    var anchor = window.convertToScreen(button.convert(button.bounds, to: nil))
    if !screen.frame.intersects(anchor) {
      anchor.origin = NSPoint(
        x: screen.visibleFrame.midX - anchor.width / 2, y: screen.visibleFrame.maxY)
    }
    let frame = screen.visibleFrame.insetBy(dx: 8, dy: 8)
    let edge = model.placement == .left || model.placement == .right
    let maxRows = max(1, Int(frame.height - 18) / 48)
    let limit = model.grid ? 4 : (edge ? 1 : max(1, Int(frame.width - 18) / 48))
    let apps = model.tray
    let tray = Tray(
      model: model, apps: apps, columns: min(apps.count + 1, limit), maxRows: maxRows,
      press: { [weak self] in self?.press($0) },
      enableMenu: { [weak self] in self?.enableMenu($0) },
      add: { [weak self] in self?.chooseApps() },
      hover: { [weak self] inside in
        self?.hover = inside
        self?.scheduleClose()
      })
    let host = NSHostingView(rootView: tray)
    panel.contentView = host
    let size = host.fittingSize
    var x = anchor.midX - size.width / 2
    var y = min(frame.maxY, anchor.minY - 6) - size.height
    var slide = NSPoint(x: 0, y: 12)
    switch model.placement {
    case .below: break
    case .inline:
      let left = anchor.minX - frame.minX >= size.width
      x = left ? anchor.minX - size.width : anchor.maxX
      slide = NSPoint(x: left ? 24 : -24, y: 0)
    case .left, .right:
      let left = model.placement == .left
      x = left ? frame.minX : frame.maxX - size.width
      y = frame.midY - size.height / 2
      slide = NSPoint(x: left ? -24 : 24, y: 0)
    }
    x = max(frame.minX, min(x, frame.maxX - size.width))
    let target = NSRect(
      origin: NSPoint(x: x.rounded(), y: max(y, frame.minY).rounded()), size: size)
    let animate = model.slide && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    panel.setFrame(animate ? target.offsetBy(dx: slide.x, dy: slide.y) : target, display: true)
    panel.makeKeyAndOrderFront(nil)
    updateButton(true)
    if animate {
      NSAnimationContext.runAnimationGroup { context in
        context.duration = 0.14
        panel.animator().setFrame(target, display: true)
      }
    }
    if model.dismissal == .outside {
      let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
      outside = NSEvent.addGlobalMonitorForEvents(matching: clicks) { [weak self] _ in
        self?.panel.close()
      }
      local = NSEvent.addLocalMonitorForEvents(matching: clicks) { [weak self] event in
        if let self, event.window !== self.panel, event.window !== self.item.button?.window {
          self.panel.close()
        }
        return event
      }
    }
    scheduleClose()
  }

  private func scheduleClose() {
    countdown?.cancel()
    guard !hover, panel.isVisible, model.dismissal == .delay else { return }
    let delay = model.seconds
    countdown = Task { [weak self] in
      do { try await Task.sleep(for: .seconds(delay)) } catch { return }
      self?.panel.close()
    }
  }

  func windowWillClose(_ notification: Notification) {
    countdown?.cancel()
    hover = false
    if let outside { NSEvent.removeMonitor(outside) }
    if let local { NSEvent.removeMonitor(local) }
    outside = nil
    local = nil
    updateButton(false)
  }

  private func enableMenu(_ app: AppItem) {
    panel.close()
    let alert = NSAlert()
    alert.messageText = "Open the menu for \(app.name)?"
    alert.informativeText = """
      macOS grants control over the whole app, including more than its menu button. Foldbar will request access only to \(app.name) (\(app.id)).

      If asked, use Choose Apps and Ask First. Leave Bypass System Protections off. Cancel to keep opening the app normally.
      """
    alert.addButton(withTitle: "Cancel")
    alert.addButton(withTitle: "Request App Access…")
    NSApp.activate(ignoringOtherApps: true)
    guard alert.runModal() == .alertSecondButtonReturn, model.pinned.contains(app.id) else {
      return
    }
    model.requestDirectMenu(for: app.id)
  }

  private func press(_ app: AppItem) {
    guard !pressing else { return }
    if model.dismissal == .outside { panel.close() }
    guard model.directMenus.contains(app.id) else {
      if let url = app.url, NSWorkspace.shared.open(url) { return }
      let alert = NSAlert()
      alert.messageText = "Couldn’t open \(app.name)"
      alert.informativeText =
        "Remove this shortcut in Menu Bar Items and pin the running app again."
      alert.runModal()
      return
    }
    pressing = true
    Task {
      defer { pressing = false }
      let result = await MenuAction.press(app.id)
      let alert = NSAlert()
      switch result {
      case .pressed: return
      case .uncertain:
        alert.messageText = "\(app.name) didn’t confirm the click"
        alert.informativeText = "The menu may still open. Foldbar won’t send another click."
      case .needsAccess, .unavailable:
        if result == .needsAccess {
          model.directMenus.remove(app.id)
          if let url = app.url, NSWorkspace.shared.open(url) { return }
        }
        alert.messageText = "No accessible menu for \(app.name)"
        alert.informativeText =
          "Foldbar left the menu bar unchanged. You can open the app directly."
        if app.url != nil { alert.addButton(withTitle: "Open App") }
      }
      panel.close()
      alert.addButton(withTitle: "Dismiss")
      NSApp.activate(ignoringOtherApps: true)
      if alert.runModal() == .alertFirstButtonReturn {
        if result != .uncertain, let url = app.url { NSWorkspace.shared.open(url) }
      }
    }
  }
}
