// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "PocketBar",
  platforms: [.macOS(.v26)],
  dependencies: [
    .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.1")
  ],
  targets: [
    .executableTarget(name: "PocketBar", dependencies: ["Sparkle"]),
    .testTarget(name: "PocketBarTests", dependencies: ["PocketBar"]),
  ]
)
