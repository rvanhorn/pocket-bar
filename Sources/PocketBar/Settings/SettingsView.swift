import SwiftUI

enum SettingsPage: String, CaseIterable {
  case general = "General"
  case items = "Menu Bar Items"
  case panel = "Panel"
  case about = "About"

  var symbol: String {
    switch self {
    case .general: "gearshape"
    case .items: "menubar.rectangle"
    case .panel: "square.grid.2x2"
    case .about: "info.circle"
    }
  }
}

@MainActor @Observable
final class SettingsSelection {
  var page: SettingsPage = .general
  var query = ""
  var menuBarIssue: String?
  var previewing = false
}

struct SettingsView: View {
  let model: AppPreferences
  @Bindable var selection: SettingsSelection
  let updates: UpdateSettings
  let login: LaunchAtLogin
  let hotKey: TrayHotKey
  let enableMenu: (AppItem) -> Void
  let preview: () -> Void
  let refreshPreview: (Bool) -> Void
  let refreshDismissal: () -> Void

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 4) {
        ForEach(SettingsPage.allCases, id: \.self) { tab in
          let selected = tab == selection.page
          Button {
            selection.query = ""
            selection.menuBarIssue = nil
            selection.page = tab
          } label: {
            Label(tab.rawValue, systemImage: tab.symbol)
              .font(.system(size: 13, weight: .medium))
              .frame(width: tab == .items ? 150 : 100, height: 36)
              .background(
                selected ? Color(nsColor: .controlBackgroundColor) : .clear, in: Capsule()
              )
              .shadow(color: .black.opacity(selected ? 0.08 : 0), radius: 2, y: 1)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .foregroundStyle(selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
          .accessibilityAddTraits(selected ? .isSelected : [])
        }
      }
      .padding(4)
      .background(.quaternary.opacity(0.55), in: Capsule())
      .padding(.vertical, 14)
      Divider()
      ZStack {
        PanelSettingsView(model: model)
          .opacity(selection.page == .panel ? 1 : 0)
          .allowsHitTesting(selection.page == .panel)
          .disabled(selection.page != .panel)
          .accessibilityHidden(selection.page != .panel)
        switch selection.page {
        case .items: MenuBarItemsView(model: model, selection: selection)
        case .general:
          GeneralSettingsView(
            model: model, selection: selection, login: login, hotKey: hotKey,
            enableMenu: enableMenu)
        case .panel: EmptyView()
        case .about: AboutView(updates: updates)
        }
      }
      .transaction(value: selection.page) { transaction in
        transaction.animation = nil
        transaction.disablesAnimations = true
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .clipped()
      Divider()
      HStack(spacing: 12) {
        if selection.page == .about {
          Button("Quit Pocket Bar") { NSApp.terminate(nil) }
            .buttonStyle(.plain).foregroundStyle(.tint)
        } else if selection.page != .general {
          Text(
            "\(model.tray.count) of \(model.pinned.count) \(model.pinned.count == 1 ? "pin" : "pins") shown"
          )
          .foregroundStyle(.secondary)
        }
        Spacer()
        if selection.previewing {
          Button(action: preview) { Label("Stop Preview", systemImage: "stop.fill") }
            .buttonStyle(.bordered).controlSize(.large).keyboardShortcut(.cancelAction)
        }
        if selection.page == .about {
          Link(destination: URL(string: "https://github.com/rvanhorn/pocket-bar")!) {
            HStack(spacing: 6) {
              Text("rvanhorn/pocket-bar")
              Image(systemName: "arrow.up.right")
            }.foregroundStyle(.tint)
          }
        } else if !selection.previewing {
          Button(action: preview) { Label("Preview Tray", systemImage: "eye") }
            .buttonStyle(.borderedProminent).controlSize(.large)
        }
      }
      .frame(minHeight: 28)
      .padding(.horizontal, 20).padding(.vertical, 12)
    }
    .frame(minWidth: 500, idealWidth: 600, minHeight: 432, idealHeight: 664)
    .background(Color(nsColor: .windowBackgroundColor))
    .onChange(of: model.placement) { refreshPreview(true) }
    .onChange(of: model.slidesIntoPlace) { refreshPreview(true) }
    .onChange(of: model.arrangement) { refreshPreview(false) }
    .onChange(of: model.dismissal) { refreshDismissal() }
    .onChange(of: model.dismissalDelaySeconds) { refreshDismissal() }
    .onChange(of: model.symbol) { refreshPreview(false) }
    .onChange(of: model.iconSize) { refreshPreview(false) }
  }
}
