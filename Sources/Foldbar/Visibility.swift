import Foundation

struct Visibility {
  struct Entry: Sendable {
    let allowed: Bool
    let helpers: [String]
    let index: Int
  }

  enum Failure: LocalizedError {
    case format, changed, access
    var errorDescription: String? {
      switch self {
      case .format:
        "Foldbar can’t identify these menu bar switches. Use System Settings › Menu Bar."
      case .changed:
        "The menu bar list changed. Check the switch in System Settings › Menu Bar before trying again."
      case .access:
        "Reconnect to Control Center or change visibility in System Settings › Menu Bar."
      }
    }
  }

  private var records: [Any]
  private(set) var entries: [String: Entry] = [:]

  init(_ data: Data) throws {
    var format = PropertyListSerialization.PropertyListFormat.binary
    guard
      let raw = try PropertyListSerialization.propertyList(from: data, format: &format) as? [Any],
      format == .binary, raw.count.isMultiple(of: 2)
    else { throw Failure.format }
    records = raw
    for i in stride(from: 0, to: raw.count, by: 2) {
      guard let key = raw[i] as? [String: Any],
        let fields = raw[i + 1] as? [String: Any],
        let flag = fields["isAllowed"] as? NSNumber,
        CFGetTypeID(flag) == CFBooleanGetTypeID()
      else { throw Failure.format }
      guard key["bundle"] != nil else { continue }
      guard key.count == 1, let id = Self.identifier(key), !id.isEmpty,
        entries[id] == nil
      else { throw Failure.format }
      if id.hasPrefix("com.apple.") || id == "local.foldbar.Foldbar" { continue }
      let locations = fields["menuItemLocations"] as? [[String: Any]] ?? []
      entries[id] = Entry(
        allowed: flag.boolValue, helpers: locations.compactMap(Self.identifier), index: i + 1)
    }
  }

  private static func identifier(_ key: [String: Any]) -> String? {
    (key["bundle"] as? [String: String])?["_0"]
  }

  static func updating(_ data: Data, bundleID: String, allowed: Bool) throws -> Data {
    var list = try Visibility(data)
    guard let entry = list.entries[bundleID],
      var fields = list.records[entry.index] as? [String: Any]
    else { throw Failure.format }
    fields["isAllowed"] = allowed
    list.records[entry.index] = fields
    return try PropertyListSerialization.data(
      fromPropertyList: list.records, format: .binary, options: 0)
  }
}

actor VisibilityStore {
  static let file = URL.homeDirectory.appending(
    path:
      "Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist"
  )

  func readOrChange(url: URL?, change: (id: String, show: Bool)?) throws -> [String: Visibility
    .Entry]?
  {
    let defaults = UserDefaults.standard
    var stale = false
    let selected: URL
    if let url {
      selected = url
    } else if let bookmark = defaults.data(forKey: "menuBarFile") {
      selected = try URL(
        resolvingBookmarkData: bookmark, options: [.withoutUI], relativeTo: nil,
        bookmarkDataIsStale: &stale)
    } else {
      return nil
    }
    guard selected.standardizedFileURL == Self.file.standardizedFileURL else {
      throw Visibility.Failure.access
    }
    let scoped = selected.startAccessingSecurityScopedResource()
    defer { if scoped { selected.stopAccessingSecurityScopedResource() } }
    let domain = selected.deletingPathExtension().path as CFString
    let key = "trackedApplications" as CFString
    let user = kCFPreferencesCurrentUser
    let host = kCFPreferencesAnyHost
    func read() throws -> Data {
      guard CFPreferencesSynchronize(domain, user, host),
        let value = CFPreferencesCopyValue(key, domain, user, host) as? Data
      else { throw Visibility.Failure.access }
      return value
    }
    let snapshot = try read()
    if let change {
      let replacement = try Visibility.updating(snapshot, bundleID: change.id, allowed: change.show)
      guard try read() == snapshot else { throw Visibility.Failure.changed }
      CFPreferencesSetValue(key, replacement as CFData, domain, user, host)
      let current = try Visibility(read())
      guard current.entries[change.id]?.allowed == change.show else {
        throw Visibility.Failure.changed
      }
      return current.entries
    }
    let entries = try Visibility(snapshot).entries
    if url != nil || stale {
      let bookmark = try selected.bookmarkData(options: .minimalBookmark)
      defaults.set(bookmark, forKey: "menuBarFile")
    }
    return entries
  }
}
