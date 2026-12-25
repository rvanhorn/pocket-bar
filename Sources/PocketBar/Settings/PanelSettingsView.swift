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
        Picker("Arrangement", selection: $model.usesGridLayout) {
          Text("Strip").tag(false)
          Text("Grid").tag(true)
        }.pickerStyle(.segmented)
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
        ColorPicker(
          model.material == .color ? "Color" : "Tint", selection: $model.tint,
          supportsOpacity: false)
        HStack(spacing: 12) {
          Text("Transparency")
          Spacer()
          Slider(value: $model.transparency, in: 0...1, step: 0.01).frame(maxWidth: 216)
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
