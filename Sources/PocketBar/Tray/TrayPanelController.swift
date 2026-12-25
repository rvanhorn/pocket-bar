import AppKit
import Carbon.HIToolbox
import SwiftUI

@MainActor
final class TrayPanelController: NSObject, NSWindowDelegate {
  private let model: AppPreferences
  private let selection: SettingsSelection
  private let actions: AppActions
  private let item: NSStatusItem
  private let chooseApps: () -> Void
  private let interaction = TrayInteraction()
  private let panel = TrayPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: true)
  private var globalClickMonitor: Any?
  private var localClickMonitor: Any?
  private var countdown: Task<Void, Never>?
  private var isPointerInsideTray = false
  var isVisible: Bool { panel.isVisible }

  init(
    model: AppPreferences, selection: SettingsSelection, actions: AppActions, item: NSStatusItem,
    chooseApps: @escaping () -> Void
  ) {
    self.model = model
    self.selection = selection
    self.actions = actions
    self.item = item
    self.chooseApps = chooseApps
    super.init()
    panel.animationBehavior = .none
    panel.delegate = self
    panel.handleKey = { [weak self] event in self?.handleKey(event) ?? false }
    panel.isReleasedWhenClosed = false
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.level = .popUpMenu
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
  }

  func close() { panel.close() }

  func updateButton() {
    item.button?.image = model.symbol.image(open: isVisible)
    item.button?.setAccessibilityLabel(isVisible ? "Close Pocket Bar" : "Open Pocket Bar")
  }

  func refresh(replaySlide: Bool = false) {
    updateButton()
    if isVisible { show(replaySlide: replaySlide) }
  }

  func show(replaySlide: Bool = false, highlightsFirst: Bool = false) {
    guard let button = item.button, let window = button.window, let screen = window.screen else {
      selection.previewing = false
      return
    }
    let refreshing = panel.isVisible
    if !refreshing {
      actions.invalidatePresentation()
      model.menuAccess.resolveRequests { MenuAction.hasAccess(to: $0, prompt: false) }
      model.refreshApps()
    }
    var anchor = window.convertToScreen(button.convert(button.bounds, to: nil))
    if !screen.frame.intersects(anchor) {
      anchor.origin = NSPoint(
        x: screen.visibleFrame.midX - anchor.width / 2, y: screen.visibleFrame.maxY)
    }
    let frame = screen.visibleFrame.insetBy(dx: 8, dy: 8)
    let edge = model.placement == .left || model.placement == .right
    let maxRows = max(1, Int((frame.height - 20) / model.pitch))
    let limit =
      model.usesGridLayout ? 4 : (edge ? 1 : max(1, Int((frame.width - 20) / model.pitch)))
    let count = model.tray.count
    let columns = min(count + 1, limit)
    let rows = min(count / columns + 1, maxRows)
    let size = NSSize(
      width: CGFloat(columns) * model.pitch + 20, height: CGFloat(rows) * model.pitch + 20)
    let view = TrayView(
      model: model, interaction: interaction, columnLimit: limit, maxRows: maxRows,
      press: { [weak self] app in self?.press(app) },
      open: { [weak self] app in
        guard let self else { return }
        if !selection.previewing && model.dismissal == .outside { close() }
        actions.open(app)
      },
      enableMenu: { [weak self] app in
        guard let self else { return }
        if !selection.previewing { close() }
        actions.requestMenu(app)
      },
      add: chooseApps,
      hover: { [weak self] inside in
        self?.isPointerInsideTray = inside
        self?.scheduleClose()
      },
      dragEnded: { [weak self] in self?.scheduleClose() },
      resize: { [weak self] in self?.refresh() })
    if let host = panel.contentView as? NSHostingView<TrayView> {
      if host.rootView.columnLimit != limit || host.rootView.maxRows != maxRows {
        host.rootView = view
      }
    } else {
      let host = NSHostingView(rootView: view)
      host.sizingOptions = []
      panel.contentView = host
    }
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
    let animate =
      (!refreshing || (selection.previewing && replaySlide)) && model.slidesIntoPlace
      && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    panel.setFrame(animate ? target.offsetBy(dx: slide.x, dy: slide.y) : target, display: true)
    if !refreshing {
      if selection.previewing { panel.orderFront(nil) } else { panel.makeKeyAndOrderFront(nil) }
    }
    updateButton()
    if highlightsFirst && !selection.previewing { highlight(0) }
    if animate {
      NSAnimationContext.runAnimationGroup { context in
        context.duration = 0.14
        panel.animator().setFrame(target, display: true)
      }
    }
    guard !refreshing else { return }
    watchTray(anchor: anchor)
  }

  private func press(_ app: AppItem) {
    if !selection.previewing && model.dismissal == .outside { close() }
    actions.performClick(app)
  }

  private func highlight(_ slot: Int) {
    interaction.highlighted = slot
    let apps = model.tray
    AccessibilityNotification.Announcement(
      slot < apps.count ? apps[slot].name : "Choose apps"
    ).post()
  }

  private func handleKey(_ event: NSEvent) -> Bool {
    guard event.modifierFlags.isDisjoint(with: [.command, .control, .option]),
      let host = panel.contentView as? NSHostingView<TrayView>
    else { return false }
    let apps = model.tray
    let current = interaction.highlighted.map { min($0, apps.count) }
    let direction: MoveCommandDirection
    switch Int(event.keyCode) {
    case kVK_LeftArrow: direction = .left
    case kVK_RightArrow: direction = .right
    case kVK_UpArrow: direction = .up
    case kVK_DownArrow: direction = .down
    case kVK_Return, kVK_ANSI_KeypadEnter, kVK_Space:
      guard let current else { return false }
      if event.isARepeat { return true }
      if current < apps.count { press(apps[current]) } else { chooseApps() }
      return true
    case kVK_Escape:
      close()
      return true
    case kVK_Tab:
      interaction.highlighted = nil
      return false
    default: return false
    }
    let grid = TrayGrid(
      columns: min(apps.count + 1, host.rootView.columnLimit), count: apps.count,
      pitch: model.pitch)
    highlight(current.map { grid.slot(from: $0, moving: direction) } ?? 0)
    scheduleClose()
    return true
  }

  func refreshDismissal() {
    guard isVisible, let button = item.button, let window = button.window else { return }
    stopWatchingTray()
    watchTray(anchor: window.convertToScreen(button.convert(button.bounds, to: nil)))
  }

  private func watchTray(anchor: NSRect) {
    guard !selection.previewing else { return }
    if model.dismissal == .outside {
      let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
      // MenuBarAgent can deliver the down event through another window before the button's up action.
      globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: clicks) {
        [weak self] event in
        if !anchor.contains(event.locationInWindow) && !anchor.contains(NSEvent.mouseLocation) {
          self?.panel.close()
        }
      }
      localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: clicks) { [weak self] event in
        let point =
          event.window?.convertPoint(toScreen: event.locationInWindow) ?? event.locationInWindow
        if let self, event.window !== self.panel, event.window !== self.item.button?.window,
          !anchor.contains(point)
        {
          self.panel.close()
        }
        return event
      }
    }
    scheduleClose()
  }

  private func scheduleClose() {
    countdown?.cancel()
    guard !selection.previewing, !isPointerInsideTray, interaction.draggedID == nil,
      panel.isVisible, model.dismissal == .delay
    else { return }
    let delay = model.dismissalDelaySeconds
    countdown = Task { [weak self] in
      do { try await Task.sleep(for: .seconds(delay)) } catch { return }
      self?.panel.close()
    }
  }

  func windowWillClose(_ notification: Notification) {
    actions.invalidatePresentation()
    selection.previewing = false
    stopWatchingTray()
    isPointerInsideTray = false
    interaction.endDrag()
    interaction.highlighted = nil
    item.button?.image = model.symbol.image(open: false)
    item.button?.setAccessibilityLabel("Open Pocket Bar")
  }

  private func stopWatchingTray() {
    countdown?.cancel()
    countdown = nil
    if let globalClickMonitor { NSEvent.removeMonitor(globalClickMonitor) }
    if let localClickMonitor { NSEvent.removeMonitor(localClickMonitor) }
    globalClickMonitor = nil
    localClickMonitor = nil
  }
}
