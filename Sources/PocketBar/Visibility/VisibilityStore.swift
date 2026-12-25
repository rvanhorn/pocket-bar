import Foundation

actor VisibilityStore {
  static let file = URL.homeDirectory.appending(
    path:
      "Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist"
  )

  func read(selection: URL?, bookmark: Data?) throws -> (
    entries: [String: MenuBarVisibility.Entry], renewedBookmark: Data?
  ) {
    var stale = false
    let selected: URL
    if let selection {
      selected = selection
    } else if let bookmark {
      selected = try URL(
        resolvingBookmarkData: bookmark, options: [.withoutUI], relativeTo: nil,
        bookmarkDataIsStale: &stale)
    } else {
      throw MenuBarVisibility.Failure.access
    }
    guard selected.standardizedFileURL == Self.file.standardizedFileURL else {
      throw MenuBarVisibility.Failure.access
    }
    let scoped = selected.startAccessingSecurityScopedResource()
    defer { if scoped { selected.stopAccessingSecurityScopedResource() } }
    let data = try Data(contentsOf: selected)
    guard
      let preferences = try PropertyListSerialization.propertyList(from: data, format: nil)
        as? [String: Any],
      let records = preferences["trackedApplications"] as? Data
    else { throw MenuBarVisibility.Failure.format }
    let entries = try MenuBarVisibility(records).entries
    let renewed =
      selection != nil || stale ? try selected.bookmarkData(options: .minimalBookmark) : nil
    return (entries, renewed)
  }
}
