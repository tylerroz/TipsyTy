import SwiftUI

/// What kind of day it is. Colors come from `ColorScale.style(for:blackout:)`, which blends
/// smoothly by count; the level is for meaning (icons, borders, accessibility, legend).
enum DrinkLevel: CaseIterable {
    case unlogged, none, light, moderate, heavy, blackout

    /// Blackout cells are black, so they get a red border to stay visible in dark mode.
    var border: Color? { self == .blackout ? .red : nil }
}

/// How to draw a day: its fill, the text on top of it, and an optional border.
struct DayStyle: Equatable {
    let level: DrinkLevel
    let fill: Color
    let foreground: Color
    var border: Color? { level.border }
}

/// A color as plain RGB numbers, so it can be blended and its brightness measured.
struct RGB: Equatable {
    var r, g, b: Double

    var color: Color { Color(red: r, green: g, blue: b) }

    /// Perceived brightness, 0 (black) to 1 (white).
    var luminance: Double { 0.2126 * r + 0.7152 * g + 0.0722 * b }

    func mixed(with other: RGB, _ t: Double) -> RGB {
        RGB(r: r + (other.r - r) * t, g: g + (other.g - g) * t, b: b + (other.b - b) * t)
    }

    static let green = RGB(r: 0.204, g: 0.780, b: 0.349)      // alcohol-free
    static let paleYellow = RGB(r: 1.0, g: 0.894, b: 0.420)   // 1 drink
    static let yellow = RGB(r: 1.0, g: 0.800, b: 0.0)
    static let orange = RGB(r: 1.0, g: 0.584, b: 0.0)
    static let red = RGB(r: 1.0, g: 0.231, b: 0.188)
    static let deepRed = RGB(r: 0.600, g: 0.059, b: 0.086)
}

/// Maps a day's drink count to a color. 0 is green; from 1 drink up the color blends from pale
/// yellow to yellow (at `lightMax`), orange (at `moderateMax`), red (one past that), and keeps
/// deepening for heavier days.
struct ColorScale: Equatable {
    /// Highest count in the yellow range.
    var lightMax = 2
    /// Highest count in the orange range. Anything above is red.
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

    func style(for drinks: Int?, blackout: Bool = false) -> DayStyle {
        let level = level(for: drinks, blackout: blackout)
        switch level {
        case .unlogged:
            return DayStyle(level: level, fill: .clear, foreground: .secondary)
        case .none:
            return DayStyle(level: level, fill: RGB.green.color, foreground: .white)
        case .blackout:
            return DayStyle(level: level, fill: .black, foreground: .white)
        case .light, .moderate, .heavy:
            let rgb = gradient(at: Double(drinks ?? 0))
            // Dark text on the yellows, white text once it's orange or deeper.
            return DayStyle(level: level, fill: rgb.color, foreground: rgb.luminance > 0.68 ? .black : .white)
        }
    }

    /// Where each anchor color sits on the drink-count axis.
    var stops: [(count: Double, color: RGB)] {
        let light = Double(max(lightMax, 1))
        let moderate = Double(max(moderateMax, lightMax + 1))
        // Red deepens over the same number of drinks the orange range spans (at least 3).
        let deepAt = moderate + 1 + max(3, moderate - light)
        return [(1, .paleYellow), (light, .yellow), (moderate, .orange), (moderate + 1, .red), (deepAt, .deepRed)]
    }

    /// The blended color for a count of 1 or more (fractional counts are fine, for legends).
    func gradient(at count: Double) -> RGB {
        let stops = self.stops
        // The first anchor above `count`; the one before it is the last anchor at or below it.
        // When two anchors share a count (e.g. a yellow cutoff of 1), the later one wins.
        guard let upper = stops.firstIndex(where: { $0.count > count }) else { return stops[stops.count - 1].color }
        guard upper > 0 else { return stops[0].color }
        let a = stops[upper - 1], b = stops[upper]
        if count == a.count { return a.color }
        return a.color.mixed(with: b.color, (count - a.count) / (b.count - a.count))
    }

    /// The darkest count on the scale; beyond it the color stays deep red.
    var gradientEnd: Double { stops[stops.count - 1].count }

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
