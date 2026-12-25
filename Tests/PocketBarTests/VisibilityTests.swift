// An ambiguous switch could let someone remove their only shortcut to a hidden app.
// Read only unambiguous app flags. System Settings owns the original menu bar items.
// When visibility is unknown, manual confirmation allows only the current removal.
import Foundation
import Testing

@testable import PocketBar

struct VisibilityTests {
  private let target = "org.example.app"

  private func key(_ id: String) -> [String: [String: String]] {
    ["bundle": ["_0": id]]
  }

  private func plist(_ entries: [Any]) throws -> Data {
    try PropertyListSerialization.data(fromPropertyList: entries, format: .binary, options: 0)
  }

  @Test func readingVisibilityPreservesOtherSettings() throws {
    func entries(allowed: Bool) -> [Any] {
      [
        key("org.example.app.helper"), ["isAllowed": true, "version": 3] as [String: Any],
        key(target), ["isAllowed": allowed, "metadata": ["name": "Example"]] as [String: Any],
      ]
    }
    for allowed in [false, true] {
      let data = try plist(entries(allowed: allowed))
      let switches = try MenuBarVisibility(data).entries
      #expect(switches[target]?.allowed == allowed)
      #expect(switches["org.example.app.helper"]?.allowed == true)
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
      [["bundle": ["_0": target, "_1": "org.example.other"]], settings],
    ]
    for list in invalid {
      let data = try plist(list)
      #expect(throws: (any Error).self) {
        try MenuBarVisibility(data)
      }
    }
  }

  @Test func rejectSystemAppsAndPocketBar() throws {
    for id in ["com.apple.controlcenter", "local.pocketbar.PocketBar"] {
      let data = try plist([
        key(id), ["isAllowed": true], key("org.example.other"), ["isAllowed": false],
      ])
      let switches = try MenuBarVisibility(data).entries
      #expect(switches[id] == nil)
      #expect(switches[target] == nil)
      #expect(switches["org.example.other"]?.allowed == false)
    }
  }

  @Test @MainActor func keepPinUntilOriginalIconIsKnownToBeVisibleAgain() throws {
    let suite = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let preferences = AppPreferences(defaults: defaults, legacy: [:])
    preferences.setPinned(true, for: target)
    preferences.setPinned(false, for: target)
    #expect(preferences.pinned == [target])
    preferences.setPinned(false, for: target, confirmedVisible: true)
    #expect(preferences.pinned.isEmpty)

    preferences.setPinned(true, for: target)
    preferences.applyVisibility([target: false])
    preferences.setPinned(false, for: target)
    #expect(preferences.pinned == [target])

    preferences.applyVisibility([target: true])
    preferences.applyVisibility(nil)
    preferences.setPinned(false, for: target)
    #expect(defaults.stringArray(forKey: "pinned") == [target])

    preferences.setPinned(false, for: target, confirmedVisible: true)
    #expect(preferences.pinned.isEmpty)
    #expect(preferences.allowed[target] == nil)

    preferences.setPinned(true, for: target)
    preferences.setPinned(false, for: target)
    #expect(preferences.pinned == [target])

    preferences.applyVisibility([target: true])
    preferences.setPinned(false, for: target)
    #expect(preferences.pinned.isEmpty)
  }
}
