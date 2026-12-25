import Observation
import SwiftUI

/// A line is a row, or a column when the tray fills columns first.
struct TrayLayout: Equatable {
  let lineLimit: Int
  /// The lines shown before the tray scrolls.
  let maxLines: Int
  let fillsColumns: Bool

  func grid(count: Int, pitch: CGFloat) -> TrayGrid {
    TrayGrid(
      line: min(count + 1, lineLimit), count: count, pitch: pitch, fillsColumns: fillsColumns)
  }

  func size(of grid: TrayGrid) -> CGSize {
    let length = CGFloat(grid.line) * grid.pitch
    let depth = CGFloat(min(grid.lines, maxLines)) * grid.pitch
    return fillsColumns
      ? CGSize(width: depth, height: length) : CGSize(width: length, height: depth)
  }
}

struct TrayGrid {
  let line: Int
  let count: Int
  let pitch: CGFloat
  let fillsColumns: Bool

  /// The add button takes the slot after the last app.
  var lines: Int { count / line + 1 }

  func center(of slot: Int) -> CGPoint {
    let along = (CGFloat(slot % line) + 0.5) * pitch
    let across = (CGFloat(slot / line) + 0.5) * pitch
    return fillsColumns ? CGPoint(x: across, y: along) : CGPoint(x: along, y: across)
  }

  func slot(at point: CGPoint) -> Int {
    let (along, across) = fillsColumns ? (point.y, point.x) : (point.x, point.y)
    let place = min(line - 1, max(0, Int(along / pitch)))
    return min(count - 1, max(0, Int(across / pitch)) * line + place)
  }

  /// Moves over the apps and the add button after them, and stops at the ends.
  func slot(from slot: Int, moving direction: MoveCommandDirection) -> Int {
    switch direction {
    case fillsColumns ? .up : .left: return max(0, slot - 1)
    case fillsColumns ? .down : .right: return min(count, slot + 1)
    case fillsColumns ? .left : .up: return slot >= line ? slot - line : slot
    case fillsColumns ? .right : .down:
      return slot / line < count / line ? min(count, slot + line) : slot
    default: return slot
    }
  }

  func clamped(_ point: CGPoint) -> CGPoint {
    let last = center(of: lines * line - 1)
    return CGPoint(
      x: min(last.x, max(pitch / 2, point.x)), y: min(last.y, max(pitch / 2, point.y)))
  }
}

@MainActor @Observable
final class TrayInteraction {
  private(set) var draggedID: String?
  /// The slot chosen with the keyboard. The add button is the slot after the last app.
  var highlighted: Int?
  private var grab = CGSize.zero
  private var iconCenter = CGPoint.zero

  /// Follows the pointer and returns the slot under the dragged icon.
  func drag(_ id: String, from start: CGPoint, to location: CGPoint, in grid: TrayGrid) -> Int {
    if draggedID != id {
      let origin = grid.center(of: grid.slot(at: start))
      grab = CGSize(width: start.x - origin.x, height: start.y - origin.y)
      draggedID = id
      highlighted = nil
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
