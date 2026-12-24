// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "Foldbar",
  platforms: [.macOS(.v26)],
  targets: [
    .executableTarget(name: "Foldbar"),
    .testTarget(name: "FoldbarTests", dependencies: ["Foldbar"]),
  ]
)
