import SwiftUI

struct AboutView: View {
  var body: some View {
    let info = Bundle.main.infoDictionary
    let version = info?["CFBundleShortVersionString"] as? String
    let built = info?["PocketBarBuildTime"] as? TimeInterval
    return ScrollView {
      VStack(spacing: 8) {
        Image(nsImage: NSApp.applicationIconImage)
          .resizable().scaledToFit().frame(width: 92, height: 92)
          .accessibilityHidden(true)
        Text("Pocket Bar").font(.title.bold())
        Text("Open your favorite apps and their menus from one tray in the menu bar.")
          .multilineTextAlignment(.center).foregroundStyle(.secondary).frame(maxWidth: 330)
        VStack(spacing: 12) {
          HStack {
            Text("Version")
            Spacer()
            Text(version ?? "—").foregroundStyle(.secondary)
          }
          Divider()
          HStack {
            Text("Built")
            Spacer()
            Text(
              built.map {
                Date(timeIntervalSince1970: $0).formatted(date: .long, time: .omitted)
              } ?? "—"
            ).foregroundStyle(.secondary)
          }
          Divider()
          HStack {
            Text("Repository")
            Spacer()
            Link(destination: URL(string: "https://github.com/rvanhorn/pocket-bar")!) {
              Label("rvanhorn/pocket-bar", systemImage: "arrow.up.right")
            }
          }
        }
        .padding(16).background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
        .frame(maxWidth: 370).padding(.top, 8)
      }.padding(20).frame(maxWidth: .infinity)
    }
  }
}
