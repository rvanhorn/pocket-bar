import AppKit
import Carbon.HIToolbox
import Observation

@MainActor @Observable
final class TrayHotKey {
  enum Recording { case off, listening, needsModifier }

  private(set) var shortcut: TrayShortcut?
  private(set) var recording = Recording.off
  private(set) var wasRefused = false
  @ObservationIgnored var pressed: () -> Void = {}
  @ObservationIgnored private let defaults: UserDefaults
  @ObservationIgnored private var hotKey: EventHotKeyRef?
  @ObservationIgnored private var handler: EventHandlerRef?
  @ObservationIgnored private var keyMonitor: Any?

  init(defaults: UserDefaults) {
    self.defaults = defaults
    shortcut = TrayShortcut(saved: defaults.dictionary(forKey: "trayShortcut"))
  }

  func start() { wasRefused = !register() }

  func toggleRecording() {
    if recording == .off { startRecording() } else { stopRecording() }
  }

  private func startRecording() {
    unregister()
    wasRefused = false
    recording = .listening
    keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
      self?.record(event)
      return nil
    }
  }

  func stopRecording() {
    guard recording != .off else { return }
    endRecording()
    wasRefused = !register()
  }

  func clear() {
    unregister()
    shortcut = nil
    wasRefused = false
    defaults.removeObject(forKey: "trayShortcut")
  }

  private func record(_ event: NSEvent) {
    guard !event.isARepeat else { return }
    if Int(event.keyCode) == kVK_Escape { return stopRecording() }
    guard let next = TrayShortcut(event) else {
      recording = .needsModifier
      return
    }
    endRecording()
    let previous = shortcut
    shortcut = next
    if register() {
      defaults.set(next.saved, forKey: "trayShortcut")
    } else {
      shortcut = previous
      _ = register()
      wasRefused = true
    }
  }

  private func endRecording() {
    recording = .off
    if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
    keyMonitor = nil
  }

  private func register() -> Bool {
    guard let shortcut else { return true }
    guard installHandler() else { return false }
    let id = EventHotKeyID(signature: OSType(0x504B_4254), id: 1)
    return RegisterEventHotKey(
      UInt32(shortcut.keyCode), shortcut.carbonModifiers, id, GetApplicationEventTarget(), 0,
      &hotKey) == noErr
  }

  private func unregister() {
    if let hotKey { UnregisterEventHotKey(hotKey) }
    hotKey = nil
  }

  private func installHandler() -> Bool {
    guard handler == nil else { return true }
    var type = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    return InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, context in
        guard let context else { return OSStatus(eventNotHandledErr) }
        // Carbon delivers application events on the main thread. The app keeps this object alive.
        MainActor.assumeIsolated {
          Unmanaged<TrayHotKey>.fromOpaque(context).takeUnretainedValue().pressed()
        }
        return noErr
      }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler) == noErr
  }
}
