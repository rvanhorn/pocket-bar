import AppKit

enum BarSymbol: String, CaseIterable {
  case fold = "Fold"
  case pocket = "Pocket"
  case tiles = "Tiles"
  case shelf = "Shelf"
  case layers = "Layers"
  case chevron = "Chevron"

  var title: LocalizedStringResource {
    switch self {
    case .pocket: "Pocket"
    case .fold: "Fold"
    case .tiles: "Tiles"
    case .shelf: "Shelf"
    case .layers: "Layers"
    case .chevron: "Chevron"
    }
  }

  @MainActor func image(open: Bool) -> NSImage {
    let description = open ? "Close Pocket Bar" : "Open Pocket Bar"
    if self == .chevron,
      let symbol = NSImage(
        systemSymbolName: open ? "chevron.up" : "chevron.down",
        accessibilityDescription: description)
    {
      return symbol
    }
    let image = NSImage(size: NSSize(width: 20, height: 18), flipped: true) { _ in
      NSColor.black.set()
      switch self {
      case .fold:
        let ribbon = NSBezierPath()
        ribbon.move(to: NSPoint(x: 3, y: 6.5))
        ribbon.line(to: NSPoint(x: 7.5, y: 2))
        ribbon.line(to: NSPoint(x: 18.5, y: 2))
        ribbon.line(to: NSPoint(x: 14, y: 6.5))
        ribbon.close()
        ribbon.move(to: NSPoint(x: 3, y: 8.25))
        ribbon.line(to: NSPoint(x: 13.5, y: 8.25))
        ribbon.line(to: NSPoint(x: 9.5, y: 12.25))
        ribbon.line(to: NSPoint(x: open ? 3 : 7, y: 12.25))
        if !open { ribbon.line(to: NSPoint(x: 3, y: 16.25)) }
        ribbon.close()
        ribbon.lineJoinStyle = .round
        ribbon.lineWidth = 0.5
        ribbon.fill()
        ribbon.stroke()
        if open {
          let tray = NSBezierPath()
          tray.move(to: NSPoint(x: 3.5, y: 15.5))
          tray.line(to: NSPoint(x: 16.5, y: 15.5))
          tray.line(to: NSPoint(x: 16.5, y: 10))
          tray.lineJoinStyle = .round
          tray.lineCapStyle = .round
          tray.lineWidth = 2.25
          tray.stroke()
        }
      case .pocket:
        let body = NSBezierPath()
        body.move(to: .init(x: 5, y: 2.25))
        body.line(to: .init(x: 15, y: 2.25))
        body.curve(
          to: .init(x: 18, y: 5.25), controlPoint1: .init(x: 17.2, y: 2.25),
          controlPoint2: .init(x: 18, y: 3.05))
        body.line(to: .init(x: 18, y: 9.15))
        body.curve(
          to: .init(x: 10, y: 16), controlPoint1: .init(x: 18, y: 13.25),
          controlPoint2: .init(x: 14.5, y: 16))
        body.curve(
          to: .init(x: 2, y: 9.15), controlPoint1: .init(x: 5.5, y: 16),
          controlPoint2: .init(x: 2, y: 13.25))
        body.line(to: .init(x: 2, y: 5.25))
        body.curve(
          to: .init(x: 5, y: 2.25), controlPoint1: .init(x: 2, y: 3.05),
          controlPoint2: .init(x: 2.8, y: 2.25))
        body.close()
        body.lineWidth = 1.5
        body.stroke()
        if open { body.fill() }

        let chevron = NSBezierPath()
        let endY: CGFloat = open ? 10.55 : 6.95
        chevron.move(to: NSPoint(x: 6.5, y: endY))
        chevron.line(to: NSPoint(x: 10, y: open ? 7.25 : 10.25))
        chevron.line(to: NSPoint(x: 13.5, y: endY))
        chevron.lineWidth = open ? 2 : 1.75
        chevron.lineCapStyle = .round
        chevron.lineJoinStyle = .round
        NSGraphicsContext.saveGraphicsState()
        if open { NSGraphicsContext.current?.cgContext.setBlendMode(.clear) }
        chevron.stroke()
        NSGraphicsContext.restoreGraphicsState()
      case .tiles:
        for (x, y) in [(2.5, 1.5), (11.0, 1.5), (2.5, 10.0), (11.0, 10.0)] {
          let tile = NSBezierPath(
            roundedRect: NSRect(x: x, y: y, width: 6.5, height: 6.5),
            xRadius: 2, yRadius: 2)
          let tilted = !open && x > 10 && y < 9
          if tilted {
            var rotation = AffineTransform()
            rotation.translate(x: x + 3.25, y: y + 3.25)
            rotation.rotate(byDegrees: 45)
            rotation.translate(x: -x - 3.25, y: -y - 3.25)
            tile.transform(using: rotation)
          }
          if open || tilted {
            tile.fill()
          } else {
            let border = NSBezierPath(
              roundedRect: tile.bounds.insetBy(dx: 0.75, dy: 0.75),
              xRadius: 1.5, yRadius: 1.5)
            border.lineWidth = 1.5
            border.stroke()
          }
        }
      case .shelf:
        let rail = NSBezierPath(
          roundedRect: NSRect(x: 1, y: 2, width: 18, height: 3), xRadius: 1.5, yRadius: 1.5)
        rail.fill()
        let drawer = NSBezierPath(
          roundedRect: NSRect(x: 2, y: 7.5, width: 16, height: 8), xRadius: 3, yRadius: 3)
        drawer.lineWidth = 1.6
        drawer.stroke()
        if open { drawer.fill() }
        for x: CGFloat in [5.5, 10, 14.5] {
          let dot = NSRect(x: x - 1.1, y: 10.4, width: 2.2, height: 2.2)
          if open {
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(ovalIn: dot).addClip()
            dot.fill(using: .clear)
            NSGraphicsContext.restoreGraphicsState()
          } else {
            NSBezierPath(ovalIn: dot).fill()
          }
        }
      case .layers:
        let paper = NSBezierPath()
        paper.move(to: NSPoint(x: 1.5, y: 6))
        paper.line(to: NSPoint(x: 10, y: 1.7))
        paper.line(to: NSPoint(x: 18.5, y: 6))
        paper.line(to: NSPoint(x: 10, y: 10.3))
        paper.close()
        paper.lineJoinStyle = .round
        paper.lineWidth = 1.7
        paper.stroke()
        if open { paper.fill() }
        let fold = NSBezierPath()
        fold.move(to: NSPoint(x: 1.5, y: 11))
        fold.line(to: NSPoint(x: 10, y: 15.5))
        fold.line(to: NSPoint(x: 18.5, y: 11))
        fold.lineJoinStyle = .round
        fold.lineCapStyle = .round
        fold.lineWidth = 1.9
        fold.stroke()
      case .chevron: break
      }
      return true
    }
    image.isTemplate = true
    image.accessibilityDescription = description
    return image
  }
}
