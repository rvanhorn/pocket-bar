// A misplaced edit can hide another app or erase system settings. Change only the
// chosen app's isAllowed flag and refuse ambiguous, malformed, or protected entries.
import Foundation
import Testing

@testable import Foldbar

struct VisibilityTests {
  private let target = "org.example.app"

  private func key(_ id: String) -> [String: [String: String]] {
    ["bundle": ["_0": id]]
  }

  private func plist(_ entries: [Any]) throws -> Data {
    try PropertyListSerialization.data(fromPropertyList: entries, format: .binary, options: 0)
  }

  @Test func hideAndShowPreserveOtherSettings() throws {
    func entries(allowed: Bool) -> [Any] {
      [
        key("org.example.app.helper"), ["isAllowed": true, "version": 3] as [String: Any],
        key(target), ["isAllowed": allowed, "metadata": ["name": "Example"]] as [String: Any],
      ]
    }
    var data = try plist(entries(allowed: true))
    for allowed in [false, true] {
      data = try Visibility.updating(data, bundleID: target, allowed: allowed)
      var format = PropertyListSerialization.PropertyListFormat.xml
      let result = try PropertyListSerialization.propertyList(from: data, format: &format)
      #expect(format == .binary)
      #expect((result as? NSArray) == (entries(allowed: allowed) as NSArray))
    }
  }

  @Test func rejectMalformedOrAmbiguousList() throws {
    let settings = ["isAllowed": true]
    let entry: [Any] = [key(target), settings]
    let invalid: [[Any]] = [
      entry + [key("org.example.other")],
      [key(target), ["isAllowed": 1]],
      entry + entry,
      [key("org.example.other"), settings],
    ]
    for list in invalid {
      let data = try plist(list)
      #expect(throws: (any Error).self) {
        try Visibility.updating(data, bundleID: target, allowed: false)
      }
    }
  }

  @Test func rejectSystemAppsAndFoldbar() throws {
    for id in ["com.apple.controlcenter", "local.foldbar.Foldbar"] {
      let data = try plist([key(id), ["isAllowed": true]])
      #expect(throws: (any Error).self) {
        try Visibility.updating(data, bundleID: id, allowed: false)
      }
    }
  }
}
