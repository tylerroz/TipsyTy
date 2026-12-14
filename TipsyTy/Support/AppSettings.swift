import SwiftUI

/// UserDefaults keys for user settings. Read them in views with
/// `@AppStorage(SettingsKey.x, store: AppSettings.defaults)`.
enum SettingsKey {
    static let dayStartHour = "dayStartHour"
    static let lightMax = "colorLightMax"
    static let moderateMax = "colorModerateMax"
    static let weeklyLimit = "weeklyLimit"        // 0 = off
    static let pricePerDrink = "pricePerDrink"    // 0 = off
    static let appearance = "appearance"
}

enum AppSettings {
    static let appGroupID = "group.com.tipsyty.shared"

    /// Settings live in the App Group so the Phase 3 widget sees the same values.
    static let defaults: UserDefaults = UserDefaults(suiteName: appGroupID) ?? .standard

    static let defaultDayStartHour = 4
    static let defaultLightMax = 2
    static let defaultModerateMax = 4

    /// Drinks logged before this hour count toward the previous day (a 1am drink belongs to last night).
    static var dayStartHour: Int {
        defaults.object(forKey: SettingsKey.dayStartHour) as? Int ?? defaultDayStartHour
    }
}

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

extension EnvironmentValues {
    /// The user's color thresholds, set once in `RootView`.
    @Entry var colorScale: ColorScale = .standard
    /// The user's day start hour, set once in `RootView`.
    @Entry var dayStartHour: Int = AppSettings.defaultDayStartHour
}
