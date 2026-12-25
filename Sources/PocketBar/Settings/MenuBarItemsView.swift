import SwiftUI

struct MenuBarItemsView: View {
  let model: AppPreferences
  @Bindable var selection: SettingsSelection

  var body: some View {
    let matches = model.apps.filter {
      (!model.showsRunningAppsOnly || $0.isRunning)
        && (selection.query.isEmpty || $0.name.localizedCaseInsensitiveContains(selection.query)
          || $0.id.localizedCaseInsensitiveContains(selection.query))
    }
    return VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 12) {
        HStack {
          Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
          TextField("Search apps", text: $selection.query).textFieldStyle(.plain)
          if !selection.query.isEmpty {
            Button {
              selection.query = ""
            } label: {
              Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
            }.buttonStyle(.plain).help("Clear search").accessibilityLabel("Clear search")
          }
        }
        .padding(.horizontal, 12).frame(height: 32)
        .background(.background, in: RoundedRectangle(cornerRadius: 10))
        .overlay(
          RoundedRectangle(cornerRadius: 10).strokeBorder(.separator).allowsHitTesting(false))
        Toggle(
          "Show Inactive Apps",
          isOn: Binding(
            get: { !model.showsRunningAppsOnly }, set: { model.showsRunningAppsOnly = !$0 }
          )
        ).toggleStyle(SettingsSwitchStyle()).controlSize(.small)
          .help("Include stopped pins and apps known to Control Center.")
      }
      HStack(spacing: 8) {
        Text("Apps").fontWeight(.semibold)
        Spacer()
        Text("In Tray").frame(width: 68)
        if model.isConnected { Text("In Menu Bar").frame(width: 96) }
      }.font(.callout.weight(.medium)).padding(.horizontal, 12)
      ScrollView {
        LazyVStack(spacing: 0) {
          ForEach(matches) { app in
            if app.id != matches.first?.id { Divider().padding(.leading, 52) }
            appRow(app)
          }
        }
      }
      .background(.background, in: RoundedRectangle(cornerRadius: 12))
      .clipShape(RoundedRectangle(cornerRadius: 12))
      .overlay(alignment: .bottom) { Divider() }
      .overlay {
        if matches.isEmpty {
          if !selection.query.isEmpty {
            ContentUnavailableView.search(text: selection.query)
          } else if model.apps.isEmpty {
            ContentUnavailableView(
              "No Apps Yet", systemImage: "square.grid.2x2",
              description: Text("Open an app to add it to your tray."))
          } else {
            ContentUnavailableView(
              "No Running Apps", systemImage: "square.grid.2x2",
              description: Text("Turn on Show Inactive Apps to see saved apps."))
          }
        }
      }
      HStack(spacing: 12) {
        let issue = selection.menuBarIssue
        Image(systemName: issue == nil ? "menubar.rectangle" : "exclamationmark.triangle.fill")
          .font(.title2)
          .foregroundStyle(issue == nil ? AnyShapeStyle(.tint) : AnyShapeStyle(.orange))
          .frame(width: 24).accessibilityHidden(true)
        Text(issue ?? connectionHint)
          .font(.callout).foregroundStyle(issue == nil ? .secondary : .primary)
          .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
        if !model.isConnected {
          Button(model.visibilityUnavailable ? "Reconnect…" : "Connect…", action: connect)
            .disabled(model.isRefreshingVisibility)
        }
        Button("Menu Bar…") {
          if AppActions.openMenuBarSettings() {
            selection.menuBarIssue = nil
          } else {
            selection.menuBarIssue = "That didn’t open. Open System Settings and choose Menu Bar."
          }
        }.help("Open System Settings › Menu Bar")
      }
    }.padding(20)
  }

  private var connectionHint: String {
    if model.visibilityUnavailable {
      return "Reconnect or check the original icon in System Settings before unpinning."
    }
    return model.isConnected
      ? "Show a hidden icon in System Settings before unpinning it."
      : "Connect to check original icons. Change them in System Settings."
  }

  private func connect() {
    selection.menuBarIssue = nil
    let panel = NSOpenPanel()
    let file = VisibilityStore.file
    panel.directoryURL = file.deletingLastPathComponent()
    panel.message =
      "Select \(file.lastPathComponent) to read original icon visibility. Only System Settings changes it."
    panel.prompt = "Connect"
    panel.allowedContentTypes = [.propertyList]
    guard panel.runModal() == .OK, let url = panel.url else { return }
    guard url.standardizedFileURL == file.standardizedFileURL else {
      selection.menuBarIssue = "That’s not the right file. Choose \(file.lastPathComponent)."
      return
    }
    model.refreshVisibility(from: url)
  }

  private func changePin(_ app: AppItem, to pinned: Bool) {
    if !pinned && model.needsVisibilityConfirmation(for: app.id) {
      let alert = NSAlert()
      alert.messageText = "Have you checked \(app.name) in System Settings › Menu Bar?"
      alert.informativeText =
        "Pocket Bar cannot check the original icon. Restore it first if it is hidden."
      alert.addButton(withTitle: "Cancel")
      alert.addButton(withTitle: "I Checked — Unpin")
      guard alert.runModal() == .alertSecondButtonReturn else { return }
      model.setPinned(false, for: app.id, confirmedVisible: true)
      return
    }
    model.setPinned(pinned, for: app.id)
  }

  private func appRow(_ app: AppItem) -> some View {
    let pinned = model.pinned.contains(app.id)
    let mustStayPinned = pinned && model.allowed[app.id] == false
    return HStack(spacing: 8) {
      Image(nsImage: app.icon).resizable().frame(width: 32, height: 32).accessibilityHidden(true)
        .opacity(
          app.isRunning ? 1 : 0.55)
      VStack(alignment: .leading, spacing: 2) {
        Text(app.name).font(.body.weight(.medium)).lineLimit(1)
        Text(status(for: app)).font(.callout).foregroundStyle(.secondary).lineLimit(1)
      }
      Spacer()
      Toggle("\(app.name) in tray", isOn: Binding(get: { pinned }, set: { changePin(app, to: $0) }))
        .toggleStyle(SettingsSwitchStyle(locked: mustStayPinned))
        .frame(width: 68).disabled(model.isRefreshingVisibility)
        .help(
          mustStayPinned
            ? "Restore this icon in System Settings › Menu Bar before unpinning."
            : pinned ? "Remove from tray" : "Pin to tray")
      if model.isConnected {
        let visibility = model.allowed[app.id].map { $0 ? "Shown" : "Hidden" } ?? "—"
        Text(visibility).foregroundStyle(.secondary).frame(width: 96)
          .accessibilityLabel(
            "\(app.name) in menu bar: \(visibility == "—" ? "Unknown" : visibility)")
      }
    }.controlSize(.small).labelsHidden().padding(.vertical, 8).padding(
      .horizontal, 12)
  }

  private func status(for app: AppItem) -> String {
    guard app.isRunning else { return "Not running" }
    guard model.pinned.contains(app.id) else { return "Running" }
    guard model.isConnected, let allowed = model.allowed[app.id] else { return "Pinned" }
    return allowed ? "Pinned · Menu bar on" : "Pinned · Menu bar off"
  }
}
