import AppKit
import Observation

enum Placement: String, CaseIterable {
  case below = "Below the icon"
  case inline = "Beside the icon"
  case left = "Left edge"
  case right = "Right edge"
}

enum Dismissal: String, CaseIterable {
  case outside = "Click outside"
  case delay = "After a delay"
  case manual = "Keep open"
}

struct AppItem: Identifiable {
  let id: String
  let name: String
  let icon: NSImage
  let url: URL?
  let processes: [pid_t]
}

@MainActor @Observable
final class Preferences {
  private let defaults = UserDefaults.standard
  var placement: Placement { didSet { defaults.set(placement.rawValue, forKey: "placement") } }
  var dismissal: Dismissal { didSet { defaults.set(dismissal.rawValue, forKey: "dismissal") } }
  var seconds: Int { didSet { defaults.set(seconds, forKey: "seconds") } }
  var slide: Bool { didSet { defaults.set(slide, forKey: "slide") } }
  var grid: Bool { didSet { defaults.set(grid, forKey: "grid") } }
  var pinned: [String] { didSet { defaults.set(pinned, forKey: "pinned") } }
  var apps: [AppItem] = []
  var directMenus: Set<String> {
    didSet { defaults.set(Array(directMenus), forKey: "directMenus") }
  }
  private var pendingMenus: Set<String> = []
  var allowed: [String: Bool] = [:]
  var working = false
  var issue: String?
  var connected = false
  private let visibility = VisibilityStore()
  private var helperIDs: [String: [String]] = [:]

  init() {
    let settings = UserDefaults.standard
    placement = Placement(rawValue: settings.string(forKey: "placement") ?? "") ?? .below
    dismissal = Dismissal(rawValue: settings.string(forKey: "dismissal") ?? "") ?? .outside
    seconds = min(60, max(1, settings.object(forKey: "seconds") as? Int ?? 3))
    slide = settings.object(forKey: "slide") as? Bool ?? true
    grid = settings.bool(forKey: "grid")
    let savedPins = settings.stringArray(forKey: "pinned") ?? []
    pinned = savedPins
    directMenus = Set(settings.stringArray(forKey: "directMenus") ?? []).intersection(savedPins)
    refreshApps()
  }

  var tray: [AppItem] {
    pinned.compactMap { id in apps.first { $0.id == id } }
  }

  func requestDirectMenu(for id: String) {
    if MenuAction.hasAccess(to: id, prompt: true) {
      directMenus.insert(id)
    } else {
      pendingMenus.insert(id)
    }
  }

  func refreshApps() {
    for id in pendingMenus where MenuAction.hasAccess(to: id, prompt: false) {
      pendingMenus.remove(id)
      directMenus.insert(id)
    }
    let workspace = NSWorkspace.shared
    let running = workspace.runningApplications
    let ids = Set(pinned).union(allowed.keys).union(
      running.compactMap { app -> String? in
        guard let id = app.bundleIdentifier, !id.hasPrefix("com.apple."),
          id != Bundle.main.bundleIdentifier, app.activationPolicy != .prohibited,
          let path = app.bundleURL?.path, !path.contains(".app/Contents/")
        else { return nil }
        return id
      })
    apps = ids.map { id in
      let app = running.first { $0.bundleIdentifier == id }
      let url = app?.bundleURL ?? workspace.urlForApplication(withBundleIdentifier: id)
      let pids = processes(for: id, running: running)
      let name = app?.localizedName ?? url?.deletingPathExtension().lastPathComponent ?? id
      let icon =
        app?.icon ?? url.map { workspace.icon(forFile: $0.path) }
        ?? workspace.icon(for: .application)
      return AppItem(id: id, name: name, icon: icon, url: url, processes: pids)
    }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }

  func processes(for id: String, running: [NSRunningApplication]) -> [pid_t] {
    let primary = running.filter { $0.bundleIdentifier == id }
    let helpers = running.filter { candidate in
      guard let helper = candidate.bundleIdentifier, helper != id,
        allowed[helper] == nil, !helper.hasPrefix("com.apple."),
        helperIDs[id]?.contains(helper) == true
      else { return false }
      return !helperIDs.contains { $0.key != id && $0.value.contains(helper) }
    }
    return (primary + helpers).map(\.processIdentifier)
  }

  func pin(_ id: String, _ value: Bool) {
    if value && !pinned.contains(id) { pinned.append(id) }
    if !value && allowed[id] != false && !working {
      pinned.removeAll { $0 == id }
      directMenus.remove(id)
      pendingMenus.remove(id)
    }
  }

  func connect() {
    let panel = NSOpenPanel()
    let file = VisibilityStore.file
    panel.directoryURL = file.deletingLastPathComponent()
    panel.message =
      "Select \(file.lastPathComponent) to manage the same switches as System Settings → Menu Bar."
    panel.prompt = "Connect"
    panel.allowedContentTypes = [.propertyList]
    guard panel.runModal() == .OK, let url = panel.url else { return }
    guard url.standardizedFileURL == file.standardizedFileURL else {
      issue = "Choose only \(file.lastPathComponent)."
      return
    }
    loadVisibility(from: url)
  }

  func loadVisibility(from url: URL? = nil, change: (id: String, show: Bool)? = nil) {
    guard !working else { return }
    working = true
    issue = nil
    Task {
      defer { working = false }
      do {
        guard let entries = try await visibility.readOrChange(url: url, change: change) else {
          return
        }
        allowed = entries.mapValues(\.allowed)
        helperIDs = entries.mapValues(\.helpers)
        connected = true
        refreshApps()
      } catch {
        connected = false
        helperIDs = [:]
        issue = error.localizedDescription
      }
    }
  }
}
