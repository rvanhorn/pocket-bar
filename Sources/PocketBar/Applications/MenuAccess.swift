import Foundation
import Observation

@MainActor @Observable
final class MenuAccess {
  private(set) var enabled: Set<String> {
    didSet { if enabled != oldValue { defaults?.set(enabled.sorted(), forKey: "directMenus") } }
  }
  private(set) var pending: Set<String> = []
  private(set) var needsAccess: Set<String> = []
  private var opening: Set<String> = []
  private let defaults: UserDefaults?

  init(enabled: Set<String>, defaults: UserDefaults? = nil) {
    self.enabled = enabled
    self.defaults = defaults
  }

  func request(for id: String, check: (String) -> Bool) {
    useOpenApp(for: id)
    if check(id) { enabled.insert(id) } else { pending.insert(id) }
  }

  func resolveRequests(check: (String) -> Bool) {
    for id in pending {
      if check(id) { enabled.insert(id) } else { needsAccess.insert(id) }
    }
    pending.removeAll()
  }

  func markRevoked(_ id: String) {
    enabled.remove(id)
    needsAccess.insert(id)
  }

  func useOpenApp(for id: String) {
    pending.remove(id)
    needsAccess.remove(id)
    enabled.remove(id)
  }

  func beginPress(for id: String) -> Bool { opening.insert(id).inserted }
  func endPress(for id: String) { opening.remove(id) }
}
