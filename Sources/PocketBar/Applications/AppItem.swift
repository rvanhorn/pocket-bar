import AppKit

@MainActor struct AppItem: Identifiable {
  let id: String
  let name: String
  let icons: AppIcons
  let url: URL?
  let isRunning: Bool
  let isPrimaryRunning: Bool
  var icon: NSImage { icons.original }

  func opensMenu(using enabled: Set<String>) -> Bool {
    isPrimaryRunning && enabled.contains(id)
  }
}

@MainActor
final class AppIcons {
  let original: NSImage
  init(_ original: NSImage) { self.original = original }

  lazy var monochrome: NSImage = {
    let icon = original
    let size = 96
    var proposed = CGRect(x: 0, y: 0, width: size, height: size)
    guard let source = icon.cgImage(forProposedRect: &proposed, context: nil, hints: nil),
      let context = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8,
        bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return icon }
    context.interpolationQuality = .high
    context.draw(source, in: CGRect(x: 0, y: 0, width: size, height: size))
    guard let gray = context.makeImage() else { return icon }
    return NSImage(cgImage: gray, size: icon.size)
  }()
}
