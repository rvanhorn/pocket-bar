import SwiftUI

struct AboutView: View {
  let model: AppPreferences

  var body: some View {
    let info = Bundle.main.infoDictionary
    let version = info?["CFBundleShortVersionString"] as? String
    let build = info?["CFBundleVersion"] as? String
    let built = info?["PocketBarBuildTime"] as? TimeInterval
    return ScrollView {
      VStack(spacing: 8) {
        Image(nsImage: model.symbol.image(open: false)).renderingMode(.template)
          .resizable().scaledToFit().frame(width: 42, height: 42)
          .foregroundStyle(.white).frame(width: 76, height: 76)
          .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 20))
          .accessibilityHidden(true)
        Text("Pocket Bar").font(.title.bold())
        Text("Open your favorite apps and their menus from one tray in the menu bar.")
          .multilineTextAlignment(.center).foregroundStyle(.secondary).frame(maxWidth: 330)
        VStack(spacing: 12) {
          HStack {
            Text("Version")
            Spacer()
            Text(version.map { v in v + (build.map { " (\($0))" } ?? "") } ?? "—").foregroundStyle(
              .secondary)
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
