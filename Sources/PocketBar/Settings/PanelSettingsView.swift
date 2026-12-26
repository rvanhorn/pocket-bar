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
        HStack(spacing: 8) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Arrangement")
            Text(arrangementHint).font(.callout).foregroundStyle(.secondary)
          }.accessibilityElement(children: .combine)
          Spacer(minLength: 0)
          ForEach(Arrangement.allCases, id: \.self) { arrangement in
            let chosen = model.arrangement == arrangement
            Button {
              model.arrangement = arrangement
            } label: {
              drawing(of: arrangement).frame(width: 56, height: 56).settingsTile(chosen: chosen)
            }.buttonStyle(.plain)
              .help(Text(arrangement.title))
              .accessibilityLabel(Text(arrangement.title))
              .accessibilityAddTraits(chosen ? .isSelected : [])
          }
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

  private var arrangementHint: LocalizedStringKey {
    switch model.arrangement {
    case .horizontalSingle: "Horizontal Single: one row"
    case .verticalSingle: "Vertical Single: one column"
    case .horizontalGrid: "Horizontal Grid: rows of four"
    case .verticalGrid: "Vertical Grid: columns of four"
    }
  }

  /// Six icons, placed by the same math as the tray.
  private func drawing(of arrangement: Arrangement) -> some View {
    let line =
      switch arrangement {
      case .horizontalSingle: 6
      case .verticalSingle: 1
      case .horizontalGrid, .verticalGrid: 4
      }
    let grid = TrayGrid(
      line: line, count: 6, pitch: 7, fillsColumns: arrangement == .verticalGrid)
    let end = grid.center(of: 5)
    let corner = grid.center(of: line - 1)
    return ZStack {
      ForEach(0..<6, id: \.self) { slot in
        RoundedRectangle(cornerRadius: 1.5).frame(width: 4, height: 4)
          .position(grid.center(of: slot))
      }
    }.frame(
      width: max(end.x, corner.x) + grid.pitch / 2, height: max(end.y, corner.y) + grid.pitch / 2)
  }
}
