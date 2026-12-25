import AppKit

@MainActor
final class AppActions {
  private let model: AppPreferences
  private var tasks: [String: Task<Void, Never>] = [:]
  private var currentRequest = UUID()

  init(model: AppPreferences) { self.model = model }

  func invalidatePresentation() { currentRequest = UUID() }

  func cancelAll() {
    invalidatePresentation()
    for task in tasks.values { task.cancel() }
  }

  func requestMenu(_ app: AppItem) {
    let alert = NSAlert()
    alert.messageText = "Open the menu for \(app.name)?"
    alert.informativeText = """
      macOS grants control over the whole app, including more than its menu button. Pocket Bar will request access only to \(app.name) (\(app.id)).

      If asked, use Choose Apps and Ask First. Leave Bypass System Protections off. Cancel to keep opening the app normally.
      """
    alert.addButton(withTitle: "Cancel")
    alert.addButton(withTitle: "Request App Access…")
    NSApp.activate()
    guard alert.runModal() == .alertSecondButtonReturn, model.pinned.contains(app.id) else {
      return
    }
    model.menuAccess.request(for: app.id) { MenuAction.hasAccess(to: $0, prompt: true) }
  }

  func open(_ app: AppItem) {
    invalidatePresentation()
    if let url = app.url, NSWorkspace.shared.open(url) { return }
    let alert = NSAlert()
    alert.messageText = "Couldn’t open \(app.name)"
    alert.informativeText = "Check that the app is installed and can open from Finder."
    alert.runModal()
  }

  func performClick(_ app: AppItem) {
    let access = model.menuAccess
    guard app.opensMenu(using: access.enabled) else { return open(app) }
    guard access.beginPress(for: app.id) else { return }
    let request = UUID()
    currentRequest = request
    tasks[app.id] = Task { [weak self] in
      defer {
        access.endPress(for: app.id)
        self?.tasks[app.id] = nil
      }
      guard !Task.isCancelled else { return }
      let result = await MenuAction.press(app.id)
      guard let self, !Task.isCancelled, access.enabled.contains(app.id),
        self.currentRequest == request
      else { return }
      switch result {
      case .pressed: return
      case .needsAccess:
        access.markRevoked(app.id)
        open(app)
      case .uncertain:
        let alert = NSAlert()
        alert.messageText = "\(app.name) didn’t confirm the click"
        alert.informativeText = "The menu may still open. Pocket Bar won’t send another click."
        alert.addButton(withTitle: "Dismiss")
        alert.runModal()
      case .unavailable:
        let alert = NSAlert()
        alert.messageText = "No accessible menu for \(app.name)"
        alert.informativeText = "You can open the app directly."
        alert.addButton(withTitle: "Open App")
        alert.addButton(withTitle: "Dismiss")
        if alert.runModal() == .alertFirstButtonReturn { open(app) }
      }
    }
  }
}
