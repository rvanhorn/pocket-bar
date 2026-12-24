import SwiftUI

enum SettingsPage: String, CaseIterable {
  case general = "General"
  case items = "Menu Bar Items"
  case panel = "Panel"

  var symbol: String {
    switch self {
    case .general: "gearshape"
    case .items: "menubar.rectangle"
    case .panel: "square.grid.2x2"
    }
  }
}

@MainActor @Observable
final class SettingsSelection {
  var page: SettingsPage
  var query = ""
  init(_ page: SettingsPage) { self.page = page }
}

struct SettingsView: View {
  @Bindable var model: Preferences
  @Bindable var selection: SettingsSelection
  private var page: SettingsPage { selection.page }
  private var query: String { selection.query }
  let preview: () -> Void
  var refreshPreview: () -> Void = {}

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 6) {
        ForEach(SettingsPage.allCases, id: \.self) { tab in
          Button {
            selection.query = ""
            selection.page = tab
          } label: {
            VStack(spacing: 5) {
              Image(systemName: tab.symbol).font(.system(size: 20)).frame(height: 23)
              Text(tab.rawValue).font(.callout)
            }
            .padding(.horizontal, 13).padding(.vertical, 7)
            .background(
              .quaternary.opacity(tab == page ? 0.6 : 0), in: RoundedRectangle(cornerRadius: 10))
          }
          .buttonStyle(.plain)
          .foregroundStyle(tab == page ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
          .accessibilityAddTraits(tab == page ? .isSelected : [])
        }
      }
      .padding(.bottom, 12)
      Divider()
      switch page {
      case .items: itemList.padding(20)
      case .general: general
      case .panel: panel
      }
    }
    .frame(width: 540, height: 519)
    .background(Color(nsColor: .windowBackgroundColor))
    .onChange(of: model.pinned) { refreshPreview() }
    .onChange(of: model.placement) { refreshPreview() }
    .onChange(of: model.grid) { refreshPreview() }
    .onChange(of: model.dismissal) { refreshPreview() }
    .onChange(of: model.seconds) { refreshPreview() }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification))
    { _ in
      model.refreshApps()
      model.loadVisibility()
    }
  }

  private var general: some View {
    Form {
      Section {
        Picker("Close tray", selection: $model.dismissal) {
          ForEach(Dismissal.allCases, id: \.self) { Text($0.rawValue) }
        }
        if model.dismissal == .delay {
          Stepper(
            "Close after \(model.seconds) \(model.seconds == 1 ? "second" : "seconds")",
            value: $model.seconds, in: 1...60)
        }
      } footer: {
        Text(
          model.dismissal == .delay
            ? "The countdown restarts when the pointer leaves the tray."
            : model.dismissal == .manual
              ? "Click the chevron again to close the tray."
              : "Clicking an app or anywhere outside closes the tray.")
      }
      Section {
        LabeledContent("Default click", value: "Open app")
        if #available(macOS 27.3, *) {
          LabeledContent(
            "Direct menus",
            value: model.directMenus.isEmpty ? "Off" : model.directMenus.count.formatted())
        }
      } header: {
        Text("Tray icons")
      } footer: {
        if #available(macOS 27.3, *) {
          Text(
            "Opening an app needs no control permission. To open its menu instead, right-click its tray icon and choose Enable Direct Menu. This requires control of that app."
          )
        } else {
          Text(
            "Tray icons open apps without requesting control. Direct menus require macOS 27.3 or later."
          )
        }
      }
      Section {
        HStack {
          Button("Preview Tray", action: preview)
          Spacer()
          Button("Quit Foldbar") { NSApp.terminate(nil) }
        }
      }
    }.formStyle(.grouped)
  }

  private var panel: some View {
    Form {
      Section {
        Picker("Open tray", selection: $model.placement) {
          ForEach(Placement.allCases, id: \.self) { Text($0.rawValue) }
        }
        Toggle("Slide into place", isOn: $model.slide)
          .toggleStyle(.switch)
          .tint(.accentColor)
      } header: {
        Text("Placement")
      } footer: {
        Text("The tray follows the display you click. Reduce Motion turns off sliding.")
      }
      Section {
        Picker("Arrangement", selection: $model.grid) {
          Text("Strip").tag(false)
          Text("Grid").tag(true)
        }.pickerStyle(.segmented)
        Button("Preview Tray", action: preview)
      } header: {
        Text("Layout")
      } footer: {
        Text(
          "A strip runs vertically along the left or right edge. A grid fits up to four icons across."
        )
      }
    }.formStyle(.grouped)
  }

  private var filtered: [AppItem] {
    model.apps.filter {
      query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)
        || $0.id.localizedCaseInsensitiveContains(query)
    }
  }

  private var itemList: some View {
    let matches = filtered
    return VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 12) {
        Image(systemName: "menubar.rectangle").font(.title).foregroundStyle(.tint)
        Text(
          model.connected
            ? "For tray only, turn on In tray and turn off In menu bar. Menu bar changes stay in effect after Foldbar quits."
            : "Pinning adds a shortcut. To hide the original icon, connect Control Center or use System Settings › Menu Bar."
        )
        .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
        if !model.connected {
          Button("Connect…", action: model.connect).disabled(model.working)
        }
      }
      .padding(12).background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
      if let issue = model.issue { Text(issue).foregroundStyle(.secondary).font(.callout) }
      HStack {
        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
        TextField("Search apps", text: $selection.query).textFieldStyle(.plain)
        if !query.isEmpty {
          Button {
            selection.query = ""
          } label: {
            Image(systemName: "xmark.circle.fill")
          }.buttonStyle(.plain).accessibilityLabel("Clear search")
        }
      }.padding(7).background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
          RoundedRectangle(cornerRadius: 8).strokeBorder(.separator, lineWidth: 1).allowsHitTesting(
            false))
      HStack {
        Text("Apps")
        Spacer()
        Text("In tray").frame(width: 64)
        if model.connected { Text("In menu bar").frame(width: 96) }
      }.font(.callout.weight(.medium)).padding(.horizontal, 12)
      ScrollView {
        LazyVStack(spacing: 0) {
          ForEach(matches) { app in
            if app.id != matches.first?.id { Divider().padding(.leading, 50) }
            HStack(spacing: 8) {
              Image(nsImage: app.icon).resizable().frame(width: 32, height: 32)
              VStack(alignment: .leading, spacing: 2) {
                Text(app.name).lineLimit(1)
                Text(status(for: app)).font(.caption).foregroundStyle(
                  .secondary
                ).lineLimit(1).truncationMode(.middle)
              }
              Spacer()
              let pinned = model.pinned.contains(app.id)
              Toggle(
                "\(app.name) in tray",
                isOn: Binding(get: { pinned }, set: { model.pin(app.id, $0) })
              )
              .frame(width: 64)
              .disabled(model.working || (pinned && model.allowed[app.id] == false))
              .help(
                pinned && model.allowed[app.id] == false
                  ? "Show this app in the menu bar before removing it from the tray."
                  : "Pin to tray")
              if model.connected {
                if let show = model.allowed[app.id] {
                  Toggle(
                    "\(app.name) in menu bar",
                    isOn: Binding(
                      get: { show }, set: { model.loadVisibility(change: (app.id, $0)) })
                  )
                  .disabled(model.working || (show && !pinned))
                  .frame(width: 96)
                } else {
                  Text("—").foregroundStyle(.secondary).frame(width: 96)
                }
              }
            }.toggleStyle(.switch).tint(.accentColor).controlSize(.small).labelsHidden().padding(
              .vertical, 7
            ).padding(
              .horizontal, 12)
          }
        }
        if matches.isEmpty { ContentUnavailableView.search(text: query) }
      }.background(.background, in: RoundedRectangle(cornerRadius: 12)).clipShape(
        RoundedRectangle(cornerRadius: 12))
      HStack {
        Text("\(model.pinned.count) in tray").foregroundStyle(.secondary)
        Spacer()
        Button("Preview Tray", action: preview)
      }
    }
  }

  private func status(for app: AppItem) -> String {
    guard !app.processes.isEmpty else { return "Not running" }
    guard model.pinned.contains(app.id) else { return "Running" }
    guard model.connected, let allowed = model.allowed[app.id] else { return "Pinned" }
    return allowed ? "Pinned · Menu bar on" : "Pinned · Menu bar off"
  }
}
