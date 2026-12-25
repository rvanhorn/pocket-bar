import AppKit
import Carbon.HIToolbox

struct TrayShortcut: Equatable {
  let keyCode: Int
  let modifiers: NSEvent.ModifierFlags
  let key: String

  init?(_ event: NSEvent) {
    let modifiers = event.modifierFlags.intersection([.control, .option, .shift, .command])
    let code = Int(event.keyCode)
    // Command alone belongs to the shortcuts of the app in front, such as Command-C.
    guard
      Self.functionKeys[code] != nil || !modifiers.isDisjoint(with: [.control, .option])
        || modifiers.isSuperset(of: [.command, .shift]),
      let key = Self.functionKeys[code] ?? Self.namedKeys[code]
        ?? event.characters(byApplyingModifiers: [])?.uppercased(), !key.isEmpty
    else { return nil }
    self.keyCode = code
    self.modifiers = modifiers
    self.key = key
  }

  init?(saved: [String: Any]?) {
    guard let saved, let keyCode = saved["keyCode"] as? Int, UInt16(exactly: keyCode) != nil,
      let modifiers = saved["modifiers"] as? Int, modifiers >= 0,
      let key = saved["key"] as? String
    else { return nil }
    self.keyCode = keyCode
    self.modifiers = NSEvent.ModifierFlags(rawValue: UInt(modifiers))
      .intersection([.control, .option, .shift, .command])
    self.key = key
  }

  var saved: [String: Any] {
    ["keyCode": keyCode, "modifiers": Int(modifiers.rawValue), "key": key]
  }

  var title: String {
    let symbols: [(NSEvent.ModifierFlags, String)] = [
      (.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘"),
    ]
    return symbols.filter { modifiers.contains($0.0) }.map(\.1).joined() + key
  }

  var carbonModifiers: UInt32 {
    let flags: [(NSEvent.ModifierFlags, Int)] = [
      (.control, controlKey), (.option, optionKey), (.shift, shiftKey), (.command, cmdKey),
    ]
    return UInt32(flags.filter { modifiers.contains($0.0) }.reduce(0) { $0 | $1.1 })
  }

  private static let functionKeys = [
    kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
    kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15", kVK_F16: "F16", kVK_F17: "F17",
    kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
  ]
  private static let namedKeys = [
    kVK_Space: "Space", kVK_Return: "↩", kVK_ANSI_KeypadEnter: "⌤", kVK_Tab: "⇥",
    kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Escape: "⎋", kVK_Home: "↖", kVK_End: "↘",
    kVK_PageUp: "⇞", kVK_PageDown: "⇟", kVK_LeftArrow: "←", kVK_RightArrow: "→",
    kVK_UpArrow: "↑", kVK_DownArrow: "↓",
  ]
}
