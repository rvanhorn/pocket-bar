// An unscoped Accessibility prompt can grant control of every app.
// Both checks and prompts must target exactly one valid bundle identifier.
// A canceled request must not enable future presses. A timeout must not cause a second click.
import ApplicationServices
import Foundation
import Testing

@testable import PocketBar

struct MenuAccessTests {
  @Test func accessTargetsOnlyTheChosenApp() throws {
    let id = "org.example.Menu-App"
    for prompt in [false, true] {
      let options = MenuAction.accessOptions(for: id, prompt: prompt)
      if #available(macOS 27.3, *) {
        let request = try #require(options)
        #expect(request[kAXTrustedCheckOptionTargetBundleIdentifier as String] as? String == id)
        #expect((request["AXTrustedCheckOptionPrompt"] as? Bool ?? false) == prompt)
      } else {
        #expect(options == nil)
      }
    }
  }

  @Test func rejectMissingMalformedAndAllAppTargets() {
    var invalid = ["", "*", "org.example.*", "org..example", "org.example app"]
    if #available(macOS 27.3, *) {
      invalid.append(kAXTrustedCheckTargetAllApplications as String)
    }
    for id in invalid {
      #expect(MenuAction.accessOptions(for: id, prompt: false) == nil)
      #expect(MenuAction.accessOptions(for: id, prompt: true) == nil)
    }
  }

  @Test @MainActor func deniedRequestExpiresOnReturn() {
    let id = "org.example.app"
    let access = MenuAccess(enabled: [])
    access.request(for: id) { _ in false }
    #expect(access.pending.contains(id))
    access.resolveRequests { _ in false }
    #expect(access.pending.isEmpty)
    access.resolveRequests { _ in true }
    #expect(!access.enabled.contains(id))
  }

  @Test @MainActor func waitingForOneAppDoesNotBlockAnother() {
    let first = "org.example.first"
    let second = "org.example.second"
    let access = MenuAccess(enabled: [first, second])
    #expect(access.beginPress(for: first))
    #expect(!access.beginPress(for: first))
    #expect(access.beginPress(for: second))
    access.endPress(for: first)
    #expect(access.beginPress(for: first))
  }

  @Test func uncertainPressDoesNotRetryAnotherProcess() {
    var attempts: [pid_t] = []
    let result = MenuAction.pressFirst(in: [125, 126]) { process in
      attempts.append(process)
      return .uncertain
    }
    #expect(result == .uncertain)
    #expect(attempts == [125])
  }
}
