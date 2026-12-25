import SwiftUI

struct SettingsSwitchStyle: ToggleStyle {
  var locked = false

  func makeBody(configuration: Configuration) -> some View {
    LabeledContent {
      Toggle(configuration)
        .toggleStyle(.switch)
        .labelsHidden()
        // AppKit draws an inactive track until the settings window becomes key.
        .background(configuration.isOn ? Color.accentColor : .clear, in: Capsule())
        .opacity(locked ? 0.65 : 1)
        .disabled(locked)
    } label: {
      configuration.label
    }
  }
}
