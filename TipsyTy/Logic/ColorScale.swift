import SwiftUI

enum DrinkLevel: CaseIterable {
    case unlogged, none, light, moderate, heavy

    var color: Color {
        switch self {
        case .unlogged: .clear
        case .none: .green
        case .light: .yellow
        case .moderate: .orange
        case .heavy: .red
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

    func level(for drinks: Int?) -> DrinkLevel {
        guard let drinks else { return .unlogged }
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
        }
    }

    private static func range(_ low: Int, _ high: Int) -> String {
        low >= high ? "\(low)" : "\(low)–\(high)"
    }
}
