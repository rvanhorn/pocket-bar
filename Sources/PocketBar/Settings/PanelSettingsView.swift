import SwiftUI

struct PanelSettingsView: View {
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Bindable var model: AppPreferences

  var body: some View {
    Form {
      Section("Layout") {
        Picker("Open Tray", selection: $model.placement) {
          ForEach(Placement.allCases, id: \.self) { Text($0.title) }
        }
        Picker("Arrangement", selection: $model.arrangement) {
          ForEach(Arrangement.allCases, id: \.self) { Text($0.title) }
        }
        Toggle("Slide Into Place", isOn: $model.slidesIntoPlace).toggleStyle(SettingsSwitchStyle())
        Picker("Icon Style", selection: $model.usesMonochromeIcons) {
          Text("Original").tag(false)
          Text("Monochrome").tag(true)
        }.pickerStyle(.segmented)
        HStack(spacing: 12) {
          Text("Icon Size")
          Spacer()
          Slider(value: $model.iconSize, in: 20...48, step: 2).frame(maxWidth: 216)
            .accessibilityLabel("Tray icon size")
          Text("\(Int(model.iconSize)) pt").monospacedDigit().frame(width: 48, alignment: .trailing)
        }
      }
      Section {
        Picker("Material", selection: $model.material) {
          ForEach(TrayMaterial.allCases, id: \.self) { Text($0.title) }
        }.pickerStyle(.segmented)
        HStack(spacing: 12) {
          let title = model.material == .color ? "Color" : "Tint"
          Text(title)
          Spacer()
          ColorPicker(title, selection: $model.tint, supportsOpacity: false).labelsHidden()
        }
        HStack(spacing: 12) {
          Text("Transparency")
          Spacer()
          // A slider with a step draws a tick for each one, and 100 ticks merge into a line.
          Slider(
            value: Binding(
              get: { model.transparency },
              set: { model.transparency = ($0 * 100).rounded() / 100 }), in: 0...1
          ).frame(maxWidth: 216)
            .accessibilityLabel("Background transparency")
          Text(model.transparency, format: .percent.precision(.fractionLength(0)))
            .monospacedDigit().frame(width: 48, alignment: .trailing)
        }
      } header: {
        Text("Background")
      } footer: {
        if reduceTransparency {
          Text("Reduce Transparency is on. The tray uses an opaque system background.")
        }
      }.disabled(reduceTransparency)
    }.formStyle(.grouped)
  }
}
