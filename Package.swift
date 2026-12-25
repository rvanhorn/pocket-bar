// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "PocketBar",
  platforms: [.macOS(.v26)],
  targets: [
    .executableTarget(name: "PocketBar"),
    .testTarget(name: "PocketBarTests", dependencies: ["PocketBar"]),
  ]
)
