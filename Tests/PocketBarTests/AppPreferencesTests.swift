// A rename can lose a tray or overwrite newer choices. Migrate ordered pins and settings
// once, only into an empty preferences domain.
import Foundation
import Testing

@testable import PocketBar

@MainActor
struct AppPreferencesTests {
  private let legacy: [String: Any] = [
    "pinned": ["org.example.zulu", "org.example.alpha"],
    "directMenus": ["org.example.alpha"],
    "grid": true,
    "slide": false,
    "dismissal": "Keep open",
  ]

  @Test func migrationSurvivesRelaunchWithoutLegacySettings() throws {
    let suite = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    _ = AppPreferences(defaults: defaults, legacy: legacy)
    let restored = AppPreferences(defaults: defaults, legacy: [:])
    #expect(restored.pinned == ["org.example.zulu", "org.example.alpha"])
    #expect(restored.menuAccess.enabled == ["org.example.alpha"])
    #expect(restored.usesGridLayout)
    #expect(!restored.slidesIntoPlace)
    #expect(restored.dismissal == .manual)
  }

  @Test func migrationRespectsNewerSettingsAndAnIntentionallyEmptyTray() throws {
    let suite = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set([String](), forKey: "pinned")
    defaults.set(false, forKey: "grid")
    let preferences = AppPreferences(defaults: defaults, legacy: legacy)
    #expect(preferences.pinned.isEmpty)
    #expect(!preferences.usesGridLayout)
    #expect(defaults.object(forKey: "slide") == nil)
  }
}
