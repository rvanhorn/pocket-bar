import ServiceManagement
import SwiftUI

struct GeneralSettingsView: View {
  @Bindable var model: AppPreferences
  let selection: SettingsSelection
  let login: LaunchAtLogin
  let enableMenu: (AppItem) -> Void

  var body: some View {
    Form {
      Section("Menu Bar Icon") {
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8
        ) {
          ForEach(BarSymbol.allCases, id: \.self) { symbol in
            let chosen = model.symbol == symbol
            Button {
              model.symbol = symbol
            } label: {
              HStack(spacing: 8) {
                Image(nsImage: symbol.image(open: false)).renderingMode(.template)
                  .frame(height: 24).accessibilityHidden(true)
                Text(symbol.title).font(.body.weight(.medium))
              }
              .frame(maxWidth: .infinity).padding(.vertical, 8)
              .foregroundStyle(chosen ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
              .background(
                chosen ? Color.accentColor.opacity(0.08) : .clear,
                in: RoundedRectangle(cornerRadius: 12)
              )
              .overlay(
                RoundedRectangle(cornerRadius: 12)
                  .strokeBorder(
                    chosen ? Color.accentColor : Color.secondary.opacity(0.25),
                    lineWidth: chosen ? 2 : 1)
              )
              .contentShape(Rectangle())
            }.buttonStyle(.plain)
              .accessibilityLabel(Text(symbol.title))
              .accessibilityAddTraits(chosen ? .isSelected : [])
          }
        }
      }
      Section {
        Toggle(isOn: Binding(get: { login.isOn }, set: { login.set($0) })) {
          Label("Launch at Login", systemImage: "power")
        }.toggleStyle(SettingsSwitchStyle())
        if login.needsApproval || login.changeFailed {
          LabeledContent {
            Button("Login Items…") { SMAppService.openSystemSettingsLoginItems() }
          } label: {
            Text(
              login.needsApproval
                ? "Allow Pocket Bar in System Settings › General › Login Items."
                : "macOS didn’t save this change. Try it in System Settings."
            ).foregroundStyle(.secondary)
          }
        }
        Picker(selection: $model.dismissal) {
          ForEach(Dismissal.allCases, id: \.self) { Text($0.title) }
        } label: {
          Label("Close Tray", systemImage: "clock")
        }
        if model.dismissal == .delay {
          Stepper(
            "Close after \(model.dismissalDelaySeconds) \(model.dismissalDelaySeconds == 1 ? "second" : "seconds")",
            value: $model.dismissalDelaySeconds, in: 1...60)
        }
      } footer: {
        Text(
          model.dismissal == .delay
            ? "The timer restarts when the pointer leaves the tray."
            : model.dismissal == .manual
              ? "Click the menu bar icon again to close the tray."
              : "Click an app or anywhere outside the tray to close it.")
      }
      if #available(macOS 27.3, *) {
        if model.pinned.isEmpty {
          Section("Tray Clicks") {
            Button {
              selection.query = ""
              selection.page = .items
            } label: {
              Label("Pin an app to choose what a click opens", systemImage: "plus.circle")
            }.buttonStyle(.link)
          }
        } else {
          Section {
            ForEach(model.pinnedApps) { app in
              let access = model.menuAccess
              let direct = access.enabled.contains(app.id)
              let needsAccess =
                access.pending.contains(app.id) || access.needsAccess.contains(app.id)
              LabeledContent {
                if MenuAction.accessOptions(for: app.id, prompt: false) != nil {
                  Menu(needsAccess ? "Access Needed" : direct ? "Open Menu" : "Open App") {
                    Button("Open App") { access.useOpenApp(for: app.id) }
                    Button(needsAccess ? "Retry Access…" : "Open Menu…") { enableMenu(app) }
                      .disabled(direct)
                  }.fixedSize().accessibilityLabel("Click action for \(app.name)")
                } else {
                  Text("Open App").foregroundStyle(.secondary)
                }
              } label: {
                HStack {
                  Image(nsImage: app.icon).resizable().frame(width: 22, height: 22)
                    .accessibilityHidden(true)
                  Text(app.name).lineLimit(1)
                }
              }
            }
          } header: {
            Text("Tray Clicks")
          } footer: {
            Text(
              "Opening a menu requires access to the running app. Choose Open App to cancel a request."
            )
          }
        }
      }
    }.formStyle(.grouped)
      .onAppear { login.refresh() }
      .onReceive(
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
      ) { _ in login.refresh() }
  }
}
