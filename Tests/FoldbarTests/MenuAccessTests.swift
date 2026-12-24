// An unscoped Accessibility prompt can grant control of every app.
// Both checks and prompts must target exactly one valid bundle identifier.
import ApplicationServices
import Foundation
import Testing

@testable import Foldbar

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
}
