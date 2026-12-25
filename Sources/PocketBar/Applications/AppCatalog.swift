import AppKit

@MainActor
final class AppCatalog {
  private var helperIDs: [String: Set<String>] = [:]
  private var cache: [String: AppItem] = [:]

  func updateHelpers(_ entries: [String: MenuBarVisibility.Entry]) {
    let helperIDs = entries.mapValues(\.helpers)
    self.helperIDs.removeAll()
    for (id, candidates) in helperIDs {
      let unique = candidates.filter { helper in
        guard entries[helper] == nil, !helper.hasPrefix("com.apple.") else { return false }
        return !helperIDs.contains { $0.key != id && $0.value.contains(helper) }
      }
      self.helperIDs[id] = Set(unique)
    }
  }

  func discover(pinned: [String], known: Dictionary<String, Bool>.Keys) -> [AppItem] {
    let workspace = NSWorkspace.shared
    let running = workspace.runningApplications
    let groups = Dictionary(grouping: running, by: \.bundleIdentifier)
    let runningIDs = Set(groups.keys.compactMap { $0 })
    let ids = Set(pinned).union(known).union(
      running.compactMap { app -> String? in
        guard let id = app.bundleIdentifier, !id.hasPrefix("com.apple."),
          id != Bundle.main.bundleIdentifier, app.activationPolicy != .prohibited,
          let path = app.bundleURL?.path, !path.contains(".app/Contents/")
        else { return nil }
        return id
      })
    var next: [String: AppItem] = [:]
    for id in ids {
      let app = groups[id]?.first
      let primary = app != nil
      let isRunning = primary || helperIDs[id]?.isDisjoint(with: runningIDs) == false
      if let saved = cache[id], saved.isPrimaryRunning == primary, saved.isRunning == isRunning,
        let url = saved.url, !primary || url == app?.bundleURL
      {
        next[id] = saved
        continue
      }
      let url = app?.bundleURL ?? workspace.urlForApplication(withBundleIdentifier: id)
      let name = app?.localizedName ?? url?.deletingPathExtension().lastPathComponent ?? id
      let icon =
        app?.icon ?? url.map { workspace.icon(forFile: $0.path) }
        ?? workspace.icon(for: .application)
      next[id] = AppItem(
        id: id, name: name, icons: AppIcons(icon), url: url,
        isRunning: isRunning, isPrimaryRunning: primary)
    }
    cache = next
    return next.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }
}
