import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  private let model = AppPreferences(
    defaults: .standard,
    legacy: UserDefaults.standard.persistentDomain(forName: "local.foldbar.Foldbar") ?? [:])
  private let selection = SettingsSelection()
  private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private let settings = NSWindow(
    contentRect: .zero, styleMask: [.titled, .closable, .miniaturizable, .resizable],
    backing: .buffered,
    defer: true)
  private lazy var actions = AppActions(model: model)
  private lazy var tray = TrayPanelController(
    model: model, selection: selection, actions: actions, item: item
  ) { [weak self] in
    self?.chooseApps()
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    guard let button = item.button else { return }
    button.target = self
    button.action = #selector(clicked)
    button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    button.toolTip = "Pocket Bar · Right-click for settings"
    tray.updateButton()
    model.refreshApps()
    model.refreshVisibility()
    settings.isReleasedWhenClosed = false
    settings.delegate = self
    settings.animationBehavior = .none
    settings.title = "Pocket Bar"
    settings.titlebarAppearsTransparent = true
    installMenus()
    for name in [
      NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
    ] {
      NSWorkspace.shared.notificationCenter.addObserver(
        self, selector: #selector(appsChanged), name: name, object: nil)
    }
    if model.pinned.isEmpty { showSettings(.items) }
  }

  private func installMenus() {
    let main = NSMenu()
    let appMenu = NSMenu()
    appMenu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
      .target = self
    appMenu.addItem(
      withTitle: "Quit Pocket Bar", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    main.addItem(withTitle: "Pocket Bar", action: nil, keyEquivalent: "").submenu = appMenu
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
  }

  func applicationWillTerminate(_ notification: Notification) {
    NSWorkspace.shared.notificationCenter.removeObserver(self)
    actions.cancelAll()
    model.stopRefreshing()
    tray.close()
  }

  func applicationDidBecomeActive(_ notification: Notification) {
    model.menuAccess.resolveRequests { MenuAction.hasAccess(to: $0, prompt: false) }
    if settings.isVisible {
      model.refreshApps()
      model.refreshVisibility()
    }
  }

  @objc private func appsChanged() {
    if tray.isVisible || settings.isVisible { model.refreshApps() }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    openSettings()
    return true
  }

  func applicationDidChangeScreenParameters(_ notification: Notification) { tray.close() }

  @objc private func clicked() {
    if NSApp.currentEvent?.type == .rightMouseUp
      || NSApp.currentEvent?.modifierFlags.contains(.control) == true
    {
      tray.close()
      let menu = NSMenu()
      menu.addItem(withTitle: "Menu Bar Items…", action: #selector(chooseApps), keyEquivalent: "")
        .target = self
      menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        .target = self
      menu.addItem(.separator())
      menu.addItem(
        withTitle: "Quit Pocket Bar", action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q")
      item.menu = menu
      defer { item.menu = nil }
      item.button?.performClick(nil)
    } else if tray.isVisible {
      tray.close()
    } else {
      tray.show()
    }
  }

  @objc private func chooseApps() { showSettings(.items) }
  @objc private func openSettings() { showSettings(.general) }

  private func showSettings(_ page: SettingsPage) {
    if !selection.previewing { tray.close() }
    actions.invalidatePresentation()
    model.refreshApps()
    model.refreshVisibility()
    selection.query = ""
    selection.page = page
    if !(settings.contentView is NSHostingView<SettingsView>) {
      installSettingsView()
    }
    settings.contentView?.layoutSubtreeIfNeeded()
    NSApp.activate()
    settings.makeKeyAndOrderFront(nil)
  }

  private func installSettingsView() {
    let view = SettingsView(
      model: model, selection: selection,
      enableMenu: { [weak self] app in self?.actions.requestMenu(app) },
      preview: { [weak self] in
        guard let self else { return }
        if selection.previewing {
          tray.close()
        } else {
          selection.previewing = true
          tray.show()
        }
      },
      refreshPreview: { [weak self] in self?.tray.refresh(replaySlide: $0) },
      refreshDismissal: { [weak self] in self?.tray.refreshDismissal() })
    let hosting = NSHostingView(rootView: view)
    settings.contentView = hosting
    settings.contentMinSize = NSSize(width: 500, height: 432)
    settings.setContentSize(NSSize(width: 600, height: 572))
    if !settings.setFrameUsingName("PocketBarSettings") { settings.center() }
    settings.setFrameAutosaveName("PocketBarSettings")
  }

  func windowDidMiniaturize(_ notification: Notification) {
    if selection.previewing { tray.close() }
  }

  func windowWillClose(_ notification: Notification) {
    if selection.previewing { tray.close() }
  }
}
