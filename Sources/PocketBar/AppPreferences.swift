import SwiftUI

enum TrayMaterial: String, CaseIterable {
  case glass = "Glass"
  case frosted = "Frosted"
  case color = "Color"

  var title: LocalizedStringKey {
    switch self {
    case .glass: "Glass"
    case .frosted: "Frosted"
    case .color: "Color"
    }
  }
}

enum Placement: String, CaseIterable {
  case below = "Below the icon"
  case inline = "Beside the icon"
  case left = "Left edge"
  case right = "Right edge"

  var title: LocalizedStringKey {
    switch self {
    case .below: "Below the Icon"
    case .inline: "Beside the Icon"
    case .left: "Left Edge"
    case .right: "Right Edge"
    }
  }
}

enum Arrangement: String, CaseIterable {
  case horizontalSingle, verticalSingle, horizontalGrid, verticalGrid

  var title: LocalizedStringKey {
    switch self {
    case .horizontalSingle: "Horizontal Single"
    case .verticalSingle: "Vertical Single"
    case .horizontalGrid: "Horizontal Grid"
    case .verticalGrid: "Vertical Grid"
    }
  }
}

enum Dismissal: String, CaseIterable {
  case outside = "Click outside"
  case delay = "After a delay"
  case manual = "Keep open"

  var title: LocalizedStringKey {
    switch self {
    case .outside: "Click Outside"
    case .delay: "After a Delay"
    case .manual: "Keep Open"
    }
  }
}

@MainActor @Observable
final class AppPreferences {
  private let defaults: UserDefaults
  var placement: Placement { didSet { defaults.set(placement.rawValue, forKey: "placement") } }
  var dismissal: Dismissal { didSet { defaults.set(dismissal.rawValue, forKey: "dismissal") } }
  var dismissalDelaySeconds: Int {
    didSet { defaults.set(dismissalDelaySeconds, forKey: "seconds") }
  }
  var slidesIntoPlace: Bool { didSet { defaults.set(slidesIntoPlace, forKey: "slide") } }
  var arrangement: Arrangement {
    didSet { defaults.set(arrangement.rawValue, forKey: "arrangement") }
  }
  var usesGridLayout: Bool { arrangement == .horizontalGrid || arrangement == .verticalGrid }
  var showsRunningAppsOnly: Bool {
    didSet { defaults.set(showsRunningAppsOnly, forKey: "activeOnly") }
  }
  var iconSize: Double { didSet { defaults.set(iconSize, forKey: "iconSize") } }
  var usesMonochromeIcons: Bool {
    didSet { defaults.set(usesMonochromeIcons, forKey: "monochrome") }
  }
  var material: TrayMaterial { didSet { defaults.set(material.rawValue, forKey: "trayMaterial") } }
  var transparency: Double { didSet { defaults.set(transparency, forKey: "transparency") } }
  var tint: Color {
    didSet {
      guard let rgb = NSColor(tint).usingColorSpace(.sRGB) else { return }
      defaults.set([rgb.redComponent, rgb.greenComponent, rgb.blueComponent], forKey: "trayTint")
    }
  }
  var symbol: BarSymbol { didSet { defaults.set(symbol.rawValue, forKey: "symbol") } }
  private(set) var pinned: [String] { didSet { defaults.set(pinned, forKey: "pinned") } }
  let menuAccess: MenuAccess
  private let catalog = AppCatalog()
  private let visibility = VisibilityStore()
  private var refreshTask: Task<Void, Never>?
  private(set) var apps: [AppItem] = []
  private(set) var isRefreshingVisibility = false
  private(set) var allowed: [String: Bool] = [:]
  private enum Connection { case disconnected, connected, unavailable }
  private var connection = Connection.disconnected
  var isConnected: Bool { connection == .connected }
  var visibilityUnavailable: Bool { connection == .unavailable }

  init(defaults: UserDefaults, legacy: [String: Any] = [:]) {
    self.defaults = defaults
    let keys = [
      "pinned", "directMenus", "placement", "dismissal", "seconds", "slide", "grid", "arrangement",
      "activeOnly", "iconSize", "monochrome", "trayMaterial", "transparency", "trayTint", "symbol",
      "menuBarFile",
    ]
    if !legacy.isEmpty && keys.allSatisfy({ defaults.object(forKey: $0) == nil }) {
      for key in keys {
        if let value = legacy[key] { defaults.set(value, forKey: key) }
      }
    }
    let settings = defaults
    let placement = Placement(rawValue: settings.string(forKey: "placement") ?? "") ?? .below
    self.placement = placement
    dismissal = Dismissal(rawValue: settings.string(forKey: "dismissal") ?? "") ?? .outside
    dismissalDelaySeconds = min(60, max(1, settings.object(forKey: "seconds") as? Int ?? 3))
    slidesIntoPlace = settings.object(forKey: "slide") as? Bool ?? true
    if let saved = Arrangement(rawValue: settings.string(forKey: "arrangement") ?? "") {
      arrangement = saved
    } else {
      // Version 1.2.1 and earlier saved two switches and ran a strip vertically at an edge. Save the
      // result now, so that a later change of placement cannot change it.
      let earlier: Arrangement =
        if settings.bool(forKey: "grid") {
          settings.bool(forKey: "verticalGrid") ? .verticalGrid : .horizontalGrid
        } else {
          placement == .left || placement == .right ? .verticalSingle : .horizontalSingle
        }
      arrangement = earlier
      defaults.set(earlier.rawValue, forKey: "arrangement")
    }
    showsRunningAppsOnly = settings.object(forKey: "activeOnly") as? Bool ?? true
    iconSize = min(48, max(20, settings.object(forKey: "iconSize") as? Double ?? 32))
    usesMonochromeIcons = settings.bool(forKey: "monochrome")
    material = TrayMaterial(rawValue: settings.string(forKey: "trayMaterial") ?? "") ?? .glass
    transparency = min(1, max(0, settings.double(forKey: "transparency")))
    if let rgb = settings.array(forKey: "trayTint") as? [Double], rgb.count == 3 {
      tint = Color(red: rgb[0], green: rgb[1], blue: rgb[2])
    } else {
      tint = Color(red: 0.35, green: 0.45, blue: 0.62)
    }
    symbol = BarSymbol(rawValue: settings.string(forKey: "symbol") ?? "") ?? .pocket
    let savedPins = settings.stringArray(forKey: "pinned") ?? []
    var seen: Set<String> = []
    pinned = savedPins.filter { seen.insert($0).inserted }
    menuAccess = MenuAccess(
      enabled: Set(settings.stringArray(forKey: "directMenus") ?? []).intersection(savedPins),
      defaults: defaults)
  }

  var pinnedApps: [AppItem] {
    let byID = Dictionary(uniqueKeysWithValues: apps.map { ($0.id, $0) })
    return pinned.compactMap { byID[$0] }
  }

  var tray: [AppItem] { showsRunningAppsOnly ? pinnedApps.filter(\.isRunning) : pinnedApps }
  var pitch: CGFloat { iconSize + 14 }

  func needsVisibilityConfirmation(for id: String) -> Bool {
    allowed[id] == nil
  }

  func setPinned(_ value: Bool, for id: String, confirmedVisible: Bool = false) {
    if value {
      if !pinned.contains(id) { pinned.append(id) }
    } else {
      guard !isRefreshingVisibility, allowed[id] != false,
        confirmedVisible || !needsVisibilityConfirmation(for: id)
      else { return }
      pinned.removeAll { $0 == id }
      menuAccess.useOpenApp(for: id)
    }
  }

  func movePin(_ id: String, onto target: String) {
    guard id != target, let from = pinned.firstIndex(of: id), let to = pinned.firstIndex(of: target)
    else { return }
    var order = pinned
    order.remove(at: from)
    order.insert(id, at: to)
    pinned = order
  }

  func refreshApps() {
    apps = catalog.discover(pinned: pinned, known: allowed.keys)
  }

  func applyVisibility(_ values: [String: Bool]?) {
    allowed = values ?? [:]
    connection = values == nil ? .unavailable : .connected
  }

  func refreshVisibility(from selection: URL? = nil) {
    let bookmark = defaults.data(forKey: "menuBarFile")
    guard selection != nil || bookmark != nil else { return }
    if isRefreshingVisibility && selection == nil { return }
    refreshTask?.cancel()
    isRefreshingVisibility = true
    refreshTask = Task { [weak self, visibility] in
      do {
        let snapshot = try await visibility.read(selection: selection, bookmark: bookmark)
        guard !Task.isCancelled, let self else { return }
        if let bookmark = snapshot.renewedBookmark { defaults.set(bookmark, forKey: "menuBarFile") }
        applyVisibility(snapshot.entries.mapValues(\.allowed))
        catalog.updateHelpers(snapshot.entries)
      } catch {
        guard !Task.isCancelled, let self else { return }
        applyVisibility(nil)
        catalog.updateHelpers([:])
      }
      self?.isRefreshingVisibility = false
      self?.refreshApps()
    }
  }

  func stopRefreshing() {
    refreshTask?.cancel()
    refreshTask = nil
    isRefreshingVisibility = false
  }
}
