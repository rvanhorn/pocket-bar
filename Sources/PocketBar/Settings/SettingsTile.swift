import SwiftUI

extension View {
  /// The outline and accent color shared by the choices drawn as tiles.
  func settingsTile(chosen: Bool) -> some View {
    foregroundStyle(chosen ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
      .background(
        chosen ? Color.accentColor.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 12)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 12).strokeBorder(
          chosen ? Color.accentColor : Color.secondary.opacity(0.25), lineWidth: chosen ? 2 : 1)
      )
      .contentShape(Rectangle())
  }
}
