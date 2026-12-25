import Observation
import ServiceManagement

@MainActor @Observable
final class LaunchAtLogin {
  private(set) var status = SMAppService.Status.notRegistered
  private(set) var changeFailed = false

  var isOn: Bool { status == .enabled || needsApproval }
  var needsApproval: Bool { status == .requiresApproval }

  func refresh() {
    status = SMAppService.mainApp.status
    changeFailed = false
  }

  func set(_ enabled: Bool) {
    // Registering can throw while macOS waits for approval, so the status decides the result.
    if enabled {
      try? SMAppService.mainApp.register()
    } else {
      try? SMAppService.mainApp.unregister()
    }
    refresh()
    changeFailed = isOn != enabled
  }
}
