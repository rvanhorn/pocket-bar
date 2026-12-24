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
        for pid in processes {
          guard NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == bundleID else {
            continue
          }
          let app = AXUIElementCreateApplication(pid)
          AXUIElementSetMessagingTimeout(app, 0.4)
          guard let extras = attribute(app, "AXExtrasMenuBar"),
            CFGetTypeID(extras) == AXUIElementGetTypeID()
          else { continue }
          let bar = extras as! AXUIElement
          AXUIElementSetMessagingTimeout(bar, 0.4)
          guard let items = attribute(bar, "AXChildren") as? [AXUIElement],
            let item = items.first
          else { continue }
          AXUIElementSetMessagingTimeout(item, 0.6)
          let result = AXUIElementPerformAction(item, kAXPressAction as CFString)
          switch result {
          case .success: continuation.resume(returning: .pressed)
          case .cannotComplete: continuation.resume(returning: .uncertain)
          case .apiDisabled: continuation.resume(returning: .needsAccess)
          default: continuation.resume(returning: .unavailable)
          }
          return
        }
        continuation.resume(returning: .unavailable)
      }
    }
  }

  private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else {
      return nil
    }
    return value
  }
}
