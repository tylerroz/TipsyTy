import Foundation
import SwiftData
import WidgetKit

/// Everything a widget draws, read once per timeline refresh.
struct WidgetSnapshot: TimelineEntry {
    let date: Date
    let todayKey: String
    let drinksByDay: [String: Int]
    var blackoutDays: Set<String> = []
    let scale: ColorScale
    let weeklyLimit: Int

    var today: Int? { drinksByDay[todayKey] }
    var todayLevel: DrinkLevel { level(for: todayKey) }
    func level(for key: String) -> DrinkLevel {
        scale.level(for: drinksByDay[key], blackout: blackoutDays.contains(key))
    }
    var weekTotal: Int {
        StatsCalculator.summary(drinksByDay, days: StatsCalculator.weekDays(containing: todayKey)).drinks
    }
    var streak: Int { StatsCalculator.currentAlcoholFreeStreak(drinksByDay, today: todayKey) }

    private static let container = Persistence.makeContainer()

    /// Reads the shared database and settings.
    static func load(now: Date = .now) -> WidgetSnapshot {
        let context = ModelContext(container)
        let entries = (try? context.fetch(FetchDescriptor<DayEntry>())) ?? []
        return WidgetSnapshot(date: now,
                              todayKey: DayKey.loggingKey(for: now, dayStartHour: AppSettings.dayStartHour),
                              drinksByDay: entries.drinksByDay,
                              blackoutDays: entries.blackoutDays,
                              scale: AppSettings.colorScale,
                              weeklyLimit: AppSettings.weeklyLimit)
    }

    /// Made-up data for the widget gallery and previews.
    static func sample(today: Int? = 2) -> WidgetSnapshot {
        let todayKey = DayKey.key(for: .now)
        let pattern = [0, 0, 1, 0, 3, 5, 2, 0, 0, 0, 2, 0, 4, 1, 0, 0, 1, 0, 0, 6, 3, 0, 0, 2, 0, 0, 3, 1, 0, 0, 0, 0, 2, 4]
        var byDay: [String: Int] = [:]
        for (offset, drinks) in pattern.enumerated() {
            if let key = DayKey.adding(-(offset + 1), to: todayKey) { byDay[key] = drinks }
        }
        byDay[todayKey] = today
        return WidgetSnapshot(date: .now, todayKey: todayKey, drinksByDay: byDay, scale: .standard, weeklyLimit: 10)
    }
}
