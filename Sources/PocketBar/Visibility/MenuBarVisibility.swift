import Foundation

struct MenuBarVisibility {
  struct Entry: Sendable {
    let allowed: Bool
    let helpers: [String]
  }

  enum Failure: LocalizedError {
    case format, access

    var errorDescription: String? {
      switch self {
      case .format: "Cannot read these menu bar switches. Check System Settings › Menu Bar."
      case .access: "Reconnect to Control Center to check the original icons."
      }
    }
  }

  private(set) var entries: [String: Entry] = [:]

  init(_ data: Data) throws {
    var format = PropertyListSerialization.PropertyListFormat.binary
    guard
      let raw = try PropertyListSerialization.propertyList(from: data, format: &format) as? [Any],
      format == .binary, raw.count.isMultiple(of: 2)
    else { throw Failure.format }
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
      if id.hasPrefix("com.apple.") || id == "local.pocketbar.PocketBar" { continue }
      let locations = fields["menuItemLocations"] as? [[String: Any]] ?? []
      entries[id] = Entry(
        allowed: flag.boolValue, helpers: locations.compactMap(Self.identifier))
    }
  }

  private static func identifier(_ key: [String: Any]) -> String? {
    guard let fields = key["bundle"] as? [String: String], fields.count == 1 else { return nil }
    return fields["_0"]
  }
}
