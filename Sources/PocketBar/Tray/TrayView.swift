import SwiftUI

struct TrayView: View {
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  let model: AppPreferences
  let interaction: TrayInteraction
  let layout: TrayLayout
  let press: (AppItem) -> Void
  let open: (AppItem) -> Void
  let enableMenu: (AppItem) -> Void
  let add: () -> Void
  let hover: (Bool) -> Void
  let dragEnded: () -> Void
  let resize: () -> Void

  var body: some View {
    let apps = model.tray
    let grid = layout.grid(count: apps.count, pitch: model.pitch)
    let size = layout.size(of: grid)
    let highlighted = interaction.highlighted.map { min($0, apps.count) }
    let icons = icons(for: apps, in: grid, highlighted: highlighted)
    Group {
      if grid.lines > layout.maxLines {
        ScrollViewReader { proxy in
          ScrollView(layout.fillsColumns ? .horizontal : .vertical) { icons }
            .onChange(of: highlighted) { _, slot in
              if let slot { proxy.scrollTo(slot < apps.count ? apps[slot].id : "add") }
            }
        }
      } else {
        icons
      }
    }
    .frame(width: size.width, height: size.height)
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

  @ViewBuilder private func highlight(_ shown: Bool) -> some View {
    if shown {
      RoundedRectangle(cornerRadius: 12).fill(Color.accentColor.opacity(0.24))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.accentColor, lineWidth: 2))
        .padding(1)
    }
  }

  private func icons(for apps: [AppItem], in grid: TrayGrid, highlighted: Int?) -> some View {
    let line = Array(repeating: GridItem(.fixed(grid.pitch), spacing: 0), count: grid.line)
    let slots = slots(for: apps, in: grid, highlighted: highlighted)
    return Group {
      if grid.fillsColumns {
        LazyHGrid(rows: line, spacing: 0) { slots }
      } else {
        LazyVGrid(columns: line, spacing: 0) { slots }
      }
    }
    .coordinateSpace(.named("tray"))
  }

  private func slots(for apps: [AppItem], in grid: TrayGrid, highlighted: Int?) -> some View {
    let pitch = grid.pitch
    let movesVertically = grid.fillsColumns || grid.line == 1
    return Group {
      ForEach(Array(apps.enumerated()), id: \.element.id) { slot, app in
        let dragging = interaction.draggedID == app.id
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
            .frame(width: pitch, height: pitch).background { highlight(slot == highlighted) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(actionName)
        .help(actionName)
        .highPriorityGesture(
          DragGesture(minimumDistance: 6, coordinateSpace: .named("tray"))
            .onChanged { value in
              let target = interaction.drag(
                app.id, from: value.startLocation, to: value.location, in: grid)
              let order = model.tray
              if order.indices.contains(target) { model.movePin(app.id, onto: order[target].id) }
            }
            .onEnded { _ in
              interaction.endDrag()
              dragEnded()
            }
        )
        .offset(interaction.offset(of: app.id, in: slot, grid: grid))
        .animation(dragging || reduceMotion ? nil : .snappy(duration: 0.18), value: slot)
        .zIndex(dragging ? 1 : 0)
        .contextMenu {
          Button("Open \(app.name)") { open(app) }
          Button(movesVertically ? "Move Up" : "Move Left") {
            model.movePin(app.id, onto: apps[slot - 1].id)
          }.disabled(slot == 0)
          Button(movesVertically ? "Move Down" : "Move Right") {
            model.movePin(app.id, onto: apps[slot + 1].id)
          }.disabled(slot == apps.count - 1)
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
          .frame(width: pitch, height: pitch).background { highlight(highlighted == apps.count) }
          .contentShape(Rectangle())
      }.buttonStyle(.plain).help("Choose apps").accessibilityLabel("Choose apps").id("add")
    }
  }
}

final class TrayPanel: NSPanel {
  var handleKey: (NSEvent) -> Bool = { _ in false }
  override var canBecomeKey: Bool { true }
  override func sendEvent(_ event: NSEvent) {
    if event.type == .keyDown, handleKey(event) { return }
    super.sendEvent(event)
  }
  override func cancelOperation(_ sender: Any?) { close() }
}
