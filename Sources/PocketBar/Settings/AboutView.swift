import Sparkle
import SwiftUI

@MainActor @Observable
final class UpdateSettings {
  let updater: SPUUpdater
  var checks = false
  var installs = false
  var canCheck = false

  init(updater: SPUUpdater) {
    self.updater = updater
  }
}

struct AboutView: View {
  let updates: UpdateSettings
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    GeometryReader { geometry in
      let compact = geometry.size.height < 388
      ScrollView {
        VStack(spacing: compact ? 16 : 28) {
          HStack(spacing: 20) {
            appDetails
            if let tray = NSImage(named: "AboutTray") {
              Image(nsImage: tray)
                .resizable().scaledToFit().frame(
                  width: compact ? 196 : min(236, geometry.size.width * 0.4)
                )
                .overlay(.black.opacity(colorScheme == .dark ? 0.2 : 0))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .accessibilityHidden(true)
            }
          }
          softwareUpdates(compact: compact)
        }
        .frame(maxWidth: 544)
        .padding(.horizontal, 20)
        .padding(.vertical, compact ? 8 : 20)
        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
      }
    }
    .onReceive(updates.updater.publisher(for: \.automaticallyChecksForUpdates)) {
      updates.checks = $0
    }
    .onReceive(updates.updater.publisher(for: \.automaticallyDownloadsUpdates)) {
      updates.installs = $0
    }
    .onReceive(updates.updater.publisher(for: \.canCheckForUpdates)) { updates.canCheck = $0 }
  }

  private var appDetails: some View {
    let info = Bundle.main.infoDictionary
    let version = info?["CFBundleShortVersionString"] as? String
    let built = info?["PocketBarBuildTime"] as? TimeInterval
    return VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 8) {
        Image(nsImage: NSApp.applicationIconImage)
          .resizable().scaledToFit().frame(width: 76, height: 76)
          .padding(.leading, -8)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          Text("Pocket Bar").font(.title.bold())
          Text("Version \(version ?? "—")").fontWeight(.semibold)
          let date = built.map {
            Date(timeIntervalSince1970: $0).formatted(date: .long, time: .omitted)
          }
          Text("Built \(date ?? "—")").foregroundStyle(.primary.opacity(0.72))
        }
      }
      Text("Open your favorite apps and their menus from one tray in the menu bar.")
        .lineSpacing(2)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func softwareUpdates(compact: Bool) -> some View {
    let rowHeight: CGFloat = compact ? 52 : 66
    return VStack(spacing: compact ? 8 : 12) {
      HStack {
        Text("Software Updates").font(.title3.bold())
        Spacer()
        Button {
          updates.updater.checkForUpdates()
        } label: {
          Text("Check for Updates…").fontWeight(.semibold)
            .padding(.horizontal, 16).frame(height: 32)
            .foregroundStyle(.white).background(.tint, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!updates.canCheck)
      }
      VStack(spacing: 0) {
        Toggle(
          isOn: Binding(
            get: { updates.checks },
            set: { enabled in
              updates.updater.automaticallyDownloadsUpdates = false
              updates.updater.automaticallyChecksForUpdates = enabled
            })
        ) {
          VStack(alignment: .leading, spacing: 3) {
            Text("Automatic Updates")
            Text(
              updates.checks
                ? "Turn off to stop all automatic checks and installs."
                : "You can still check for updates manually."
            )
            .foregroundStyle(.primary.opacity(0.72))
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: rowHeight)
        Divider()
        Toggle(
          isOn: Binding(
            get: { updates.checks && updates.installs },
            set: { updates.updater.automaticallyDownloadsUpdates = $0 })
        ) {
          VStack(alignment: .leading, spacing: 3) {
            Text("Download and Install Automatically")
            Text(installHelp).foregroundStyle(.primary.opacity(0.72))
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .disabled(!updates.checks)
        .frame(minHeight: rowHeight)
      }
      .toggleStyle(SettingsSwitchStyle())
      .controlSize(.mini)
      .padding(.horizontal, 16)
      .background(
        Color.white.opacity(colorScheme == .dark ? 0.04 : 0.7),
        in: RoundedRectangle(cornerRadius: 12)
      )
      .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.quaternary))
    }
  }

  private var installHelp: String {
    if !updates.checks { return "Turn on automatic checks to enable this." }
    return updates.installs
      ? "Install updates without asking first." : "Ask before downloading updates."
  }
}
