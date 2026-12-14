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
    static let reminderEnabled = "reminderEnabled"
    static let reminderMinutes = "reminderMinutes"  // minutes after midnight
    static let externalChange = "externalChange"    // set when a widget, Siri or a notification changed data
}

enum AppSettings {
    static let appGroupID = "group.com.tylerroz.tipsyty"

    /// Settings live in the App Group so the Phase 3 widget sees the same values.
    static let defaults: UserDefaults = UserDefaults(suiteName: appGroupID) ?? .standard

    static let defaultDayStartHour = 4
    static let defaultLightMax = 2
    static let defaultModerateMax = 4

    /// Drinks logged before this hour count toward the previous day (a 1am drink belongs to last night).
    static let defaultReminderMinutes = 21 * 60

    static var dayStartHour: Int {
        defaults.object(forKey: SettingsKey.dayStartHour) as? Int ?? defaultDayStartHour
    }

    static var colorScale: ColorScale {
        ColorScale(lightMax: defaults.object(forKey: SettingsKey.lightMax) as? Int ?? defaultLightMax,
                   moderateMax: defaults.object(forKey: SettingsKey.moderateMax) as? Int ?? defaultModerateMax)
    }

    static var weeklyLimit: Int { defaults.integer(forKey: SettingsKey.weeklyLimit) }

    static var reminderEnabled: Bool { defaults.bool(forKey: SettingsKey.reminderEnabled) }

    static var reminderMinutes: Int {
        defaults.object(forKey: SettingsKey.reminderMinutes) as? Int ?? defaultReminderMinutes
    }

    /// Records that data was written outside the app's own database connection
    /// (by the widget, Siri or a notification action), so the app reloads it.
    static func markExternalChange() {
        defaults.set(Date().timeIntervalSince1970, forKey: SettingsKey.externalChange)
    }

    /// True once after `markExternalChange()`, then false until it is called again.
    static func consumeExternalChange() -> Bool {
        guard defaults.double(forKey: SettingsKey.externalChange) > 0 else { return false }
        defaults.removeObject(forKey: SettingsKey.externalChange)
        return true
    }

    static var isAppExtension: Bool { Bundle.main.bundleURL.pathExtension == "appex" }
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
