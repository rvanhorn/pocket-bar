import SwiftUI

struct TrayView: View {
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  let model: AppPreferences
  let columnLimit: Int
  let maxRows: Int
  let press: (AppItem) -> Void
  let open: (AppItem) -> Void
  let enableMenu: (AppItem) -> Void
  let add: () -> Void
  let hover: (Bool) -> Void
  let resize: () -> Void

  var body: some View {
    let apps = model.tray
    let columns = min(apps.count + 1, columnLimit)
    let rows = apps.count / columns + 1
    let pitch = model.pitch
    let icons = icons(for: apps, columns: columns)
    Group {
      if rows > maxRows { ScrollView { icons } } else { icons }
    }
    .frame(width: CGFloat(columns) * pitch, height: CGFloat(min(rows, maxRows)) * pitch)
    .padding(10)
    .background {
      let shape = RoundedRectangle(cornerRadius: 21)
      if reduceTransparency {
        shape.fill(Color(nsColor: .windowBackgroundColor))
      } else {
        ZStack {
          switch model.material {
          case .glass:
            shape.fill(model.tint.opacity(0.16)).glassEffect(.regular, in: shape)
          case .frosted:
            shape.fill(.regularMaterial).overlay(shape.fill(model.tint.opacity(0.32)))
          case .color:
            shape.fill(model.tint)
          }
          shape.strokeBorder(.white.opacity(0.28), lineWidth: 0.7)
        }
        .opacity(1 - model.transparency)
        .allowsHitTesting(false)
      }
    }
    .onHover(perform: hover)
    .onChange(of: apps.count) { resize() }
  }

  private func icons(for apps: [AppItem], columns: Int) -> some View {
    let pitch = model.pitch
    return LazyVGrid(
      columns: Array(repeating: GridItem(.fixed(pitch), spacing: 0), count: columns), spacing: 0
    ) {
      ForEach(apps) { app in
        let direct = model.menuAccess.enabled.contains(app.id)
        let needsAccess =
          model.menuAccess.pending.contains(app.id) || model.menuAccess.needsAccess.contains(app.id)
        let actionName =
          app.opensMenu(using: model.menuAccess.enabled)
          ? "Open \(app.name) menu" : "Open \(app.name)"
        Button {
          press(app)
        } label: {
          Image(nsImage: model.usesMonochromeIcons ? app.icons.monochrome : app.icon)
            .resizable().frame(width: model.iconSize, height: model.iconSize)
            .opacity(app.isRunning ? 1 : 0.55)
            .frame(width: pitch, height: pitch).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(actionName)
        .help(actionName)
        .contextMenu {
          Button("Open \(app.name)") { open(app) }
          if !direct && MenuAction.accessOptions(for: app.id, prompt: false) != nil {
            Button(needsAccess ? "Retry Direct Menu…" : "Enable Direct Menu…") { enableMenu(app) }
          }
          if direct || needsAccess {
            Button(direct ? "Disable Direct Menu" : "Cancel Request") {
              model.menuAccess.useOpenApp(for: app.id)
            }
          }
          Button("Menu Bar Items…", action: add)
        }
      }
      Button(action: add) {
        Image(systemName: "plus").font(.system(size: 15, weight: .medium))
          .foregroundStyle(.primary)
          .frame(width: max(22, model.iconSize * 0.84), height: max(22, model.iconSize * 0.84))
          .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
          .overlay(
            RoundedRectangle(cornerRadius: 8).stroke(
              .secondary.opacity(0.6), style: StrokeStyle(lineWidth: 1.4, dash: [3, 3]))
          )
          .frame(width: pitch, height: pitch)
          .contentShape(Rectangle())
      }.buttonStyle(.plain).help("Choose apps").accessibilityLabel("Choose apps")
    }
  }
}

final class TrayPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override func cancelOperation(_ sender: Any?) { close() }
}
