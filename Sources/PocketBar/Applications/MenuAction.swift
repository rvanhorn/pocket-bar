import AppKit
import ApplicationServices

enum MenuAction {
  enum Outcome: Sendable {
    case pressed, unavailable, uncertain, needsAccess
  }

  static func accessOptions(for bundleID: String, prompt: Bool) -> [String: Any]? {
    guard #available(macOS 27.3, *),
      bundleID != (kAXTrustedCheckTargetAllApplications as String),
      bundleID.wholeMatch(of: /[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+/) != nil
    else { return nil }
    // Swift imports kAXTrustedCheckOptionPrompt as a mutable C global.
    return [
      kAXTrustedCheckOptionTargetBundleIdentifier as String: bundleID,
      "AXTrustedCheckOptionPrompt": prompt,
    ]
  }

  static func hasAccess(to bundleID: String, prompt: Bool) -> Bool {
    guard let options = accessOptions(for: bundleID, prompt: prompt) else { return false }
    return AXIsProcessTrustedWithOptions(options as CFDictionary)
  }

  static func press(_ bundleID: String) async -> Outcome {
    guard hasAccess(to: bundleID, prompt: false) else { return .needsAccess }
    let processes = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
      .map(\.processIdentifier)
    return await withCheckedContinuation { continuation in
      DispatchQueue.global(qos: .userInitiated).async {
        let result = pressFirst(in: processes) { pid in
          guard NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == bundleID else {
            return nil
          }
          let app = AXUIElementCreateApplication(pid)
          AXUIElementSetMessagingTimeout(app, 0.4)
          guard let extras = attribute(app, "AXExtrasMenuBar"),
            CFGetTypeID(extras) == AXUIElementGetTypeID()
          else { return nil }
          let bar = extras as! AXUIElement
          AXUIElementSetMessagingTimeout(bar, 0.4)
          guard let items = attribute(bar, "AXChildren") as? [AXUIElement],
            let item = items.first
          else { return nil }
          AXUIElementSetMessagingTimeout(item, 0.6)
          let result = AXUIElementPerformAction(item, kAXPressAction as CFString)
          switch result {
          case .success: return .pressed
          case .cannotComplete: return .uncertain
          case .apiDisabled: return .needsAccess
          default: return .unavailable
          }
        }
        if result == .unavailable && !hasAccess(to: bundleID, prompt: false) {
          continuation.resume(returning: .needsAccess)
        } else {
          continuation.resume(returning: result)
        }
      }
    }
  }

  static func pressFirst(in processes: [pid_t], attempt: (pid_t) -> Outcome?) -> Outcome {
    for pid in processes {
      if let result = attempt(pid) { return result }
    }
    return .unavailable
  }

  private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else {
      return nil
    }
    return value
  }
}
