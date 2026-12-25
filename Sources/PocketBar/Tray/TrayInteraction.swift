import Observation
import SwiftUI

struct TrayGrid {
  let columns: Int
  let count: Int
  let pitch: CGFloat

  func center(of slot: Int) -> CGPoint {
    CGPoint(
      x: (CGFloat(slot % columns) + 0.5) * pitch, y: (CGFloat(slot / columns) + 0.5) * pitch)
  }

  func slot(at point: CGPoint) -> Int {
    let column = min(columns - 1, max(0, Int(point.x / pitch)))
    let row = max(0, Int(point.y / pitch))
    return min(count - 1, row * columns + column)
  }

  func clamped(_ point: CGPoint) -> CGPoint {
    let last = center(of: count / columns * columns + columns - 1)
    return CGPoint(
      x: min(last.x, max(pitch / 2, point.x)), y: min(last.y, max(pitch / 2, point.y)))
  }
}

@MainActor @Observable
final class TrayInteraction {
  private(set) var draggedID: String?
  private var grab = CGSize.zero
  private var iconCenter = CGPoint.zero

  /// Follows the pointer and returns the slot under the dragged icon.
  func drag(_ id: String, from start: CGPoint, to location: CGPoint, in grid: TrayGrid) -> Int {
    if draggedID != id {
      let origin = grid.center(of: grid.slot(at: start))
      grab = CGSize(width: start.x - origin.x, height: start.y - origin.y)
      draggedID = id
    }
    iconCenter = grid.clamped(
      CGPoint(x: location.x - grab.width, y: location.y - grab.height))
    return grid.slot(at: iconCenter)
  }

  func endDrag() { draggedID = nil }

  func offset(of id: String, in slot: Int, grid: TrayGrid) -> CGSize {
    guard draggedID == id else { return .zero }
    let center = grid.center(of: slot)
    return CGSize(width: iconCenter.x - center.x, height: iconCenter.y - center.y)
  }
}
