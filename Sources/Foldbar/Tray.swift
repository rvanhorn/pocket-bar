import SwiftUI

struct Tray: View {
  let model: Preferences
  let apps: [AppItem]
  let columns: Int
  let maxRows: Int
  let press: (AppItem) -> Void
  let enableMenu: (AppItem) -> Void
  let add: () -> Void
  let hover: (Bool) -> Void

  private var rows: Int { apps.count / columns + 1 }

  var body: some View {
    Group {
      if rows > maxRows {
        ScrollView { icons }
      } else {
        icons
      }
    }
    .frame(width: CGFloat(columns * 48), height: CGFloat(min(rows, maxRows) * 48))
    .padding(9)
    .background(.white.opacity(0.1), in: .rect(cornerRadius: 21))
    .glassEffect(.regular, in: .rect(cornerRadius: 21))
    .overlay(
      RoundedRectangle(cornerRadius: 21).strokeBorder(.white.opacity(0.28), lineWidth: 0.7)
        .allowsHitTesting(false)
    )
    .onHover(perform: hover)
  }

  private var icons: some View {
    LazyVGrid(
      columns: Array(repeating: GridItem(.fixed(48), spacing: 0), count: columns), spacing: 0
    ) {
      ForEach(apps) { app in
        let direct = model.directMenus.contains(app.id)
        Button {
          press(app)
        } label: {
          Image(nsImage: app.icon).resizable().frame(width: 34, height: 34)
            .frame(width: 46, height: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(direct ? "Open \(app.name) menu" : "Open \(app.name)")
        .help(app.name)
        .contextMenu {
          if let url = app.url { Button("Open \(app.name)") { NSWorkspace.shared.open(url) } }
          if direct {
            Button("Disable Direct Menu") { model.directMenus.remove(app.id) }
          } else if MenuAction.accessOptions(for: app.id, prompt: false) != nil {
            Button("Enable Direct Menu…") { enableMenu(app) }
          }
          Button("Menu Bar Items…", action: add)
        }
      }
      Button(action: add) {
        Image(systemName: "plus").font(.system(size: 15, weight: .medium))
          .foregroundStyle(.secondary)
          .frame(width: 28, height: 28)
          .overlay(
            RoundedRectangle(cornerRadius: 8).stroke(
              .secondary.opacity(0.6), style: StrokeStyle(lineWidth: 1.4, dash: [3, 3]))
          )
          .frame(width: 46, height: 48)
          .contentShape(Rectangle())
      }.buttonStyle(.plain).help("Choose apps").accessibilityLabel("Choose apps")
    }
  }
}

final class TrayPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override func cancelOperation(_ sender: Any?) { close() }
}
