import SwiftUI

enum DrinkLevel: CaseIterable {
    case unlogged, none, light, moderate, heavy, blackout

    var color: Color {
        switch self {
        case .unlogged: .clear
        case .none: .green
        case .light: .yellow
        case .moderate: .orange
        case .heavy: .red
        case .blackout: .black
        }
    }

    /// Text color that stays readable on top of `color`.
    var foreground: Color {
        switch self {
        case .unlogged: .secondary
        case .light: .black
        default: .white
        }
    }
}

/// Maps a day's drink count to a color level. Thresholds are inclusive upper bounds.
struct ColorScale: Equatable {
    /// Highest count shown as "light" (yellow).
    var lightMax = 2
    /// Highest count shown as "moderate" (orange). Anything above is "heavy" (red).
    var moderateMax = 4

    static let standard = ColorScale()

    /// `blackout` wins over the count, so a blackout night always shows as black.
    func level(for drinks: Int?, blackout: Bool = false) -> DrinkLevel {
        guard let drinks else { return .unlogged }
        if blackout { return .blackout }
        if drinks <= 0 { return .none }
        if drinks <= lightMax { return .light }
        if drinks <= moderateMax { return .moderate }
        return .heavy
    }

    func label(for level: DrinkLevel) -> String {
        switch level {
        case .unlogged: "Not logged"
        case .none: "0"
        case .light: Self.range(1, lightMax)
        case .moderate: Self.range(lightMax + 1, moderateMax)
        case .heavy: "\(moderateMax + 1)+"
        case .blackout: "Blackout"
        }
    }

    private static func range(_ low: Int, _ high: Int) -> String {
        low >= high ? "\(low)" : "\(low)–\(high)"
    }
}

extension DrinkLevel {
    /// Blackout cells are black, so they get a red border to stay visible in dark mode.
    var border: Color? { self == .blackout ? .red : nil }
}
