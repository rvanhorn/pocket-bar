// A rename can lose a tray or overwrite newer choices. Migrate ordered pins and settings
// once, only into an empty preferences domain.
//
// Reordering can drop or misplace a saved pin, above all one the tray hides because its app is
// not running. A move keeps every pin and direct menu choice, and the new order is saved.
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

  @Test func movedPinTakesTheTargetPositionAndSurvivesRelaunch() throws {
    let suite = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    // The caller never names "hidden", as if its app were not running.
    defaults.set(["alpha", "hidden", "bravo", "charlie", "delta"], forKey: "pinned")
    defaults.set(["alpha", "bravo"], forKey: "directMenus")

    AppPreferences(defaults: defaults).movePin("alpha", onto: "charlie")
    let movedTowardEnd = AppPreferences(defaults: defaults)
    #expect(movedTowardEnd.pinned == ["hidden", "bravo", "charlie", "alpha", "delta"])
    #expect(movedTowardEnd.menuAccess.enabled == ["alpha", "bravo"])

    movedTowardEnd.movePin("delta", onto: "bravo")
    let movedTowardStart = AppPreferences(defaults: defaults)
    #expect(movedTowardStart.pinned == ["hidden", "delta", "bravo", "charlie", "alpha"])
    #expect(movedTowardStart.menuAccess.enabled == ["alpha", "bravo"])
  }

  @Test func moveOntoItselfOrNamingAnUnpinnedAppChangesNothing() throws {
    let suite = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set(["alpha", "bravo", "charlie"], forKey: "pinned")
    defaults.set(["alpha"], forKey: "directMenus")
    let preferences = AppPreferences(defaults: defaults)

    preferences.movePin("unpinned", onto: "bravo")
    #expect(preferences.pinned == ["alpha", "bravo", "charlie"])
    preferences.movePin("alpha", onto: "unpinned")
    #expect(preferences.pinned == ["alpha", "bravo", "charlie"])
    preferences.movePin("alpha", onto: "alpha")
    #expect(preferences.pinned == ["alpha", "bravo", "charlie"])
    #expect(preferences.menuAccess.enabled == ["alpha"])
  }
}
