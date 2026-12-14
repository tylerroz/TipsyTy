import Foundation
import SwiftData

/// Logs drinks from outside the app's screens: widget buttons, Siri and notification actions.
/// Uses its own database connection, so every write is marked external and the app reloads.
@MainActor
enum DrinkLogger {
    static let container = Persistence.makeContainer()
    private static var context: ModelContext { container.mainContext }

    static var todayKey: String { DayKey.loggingKey(for: .now, dayStartHour: AppSettings.dayStartHour) }

    static func drinks(on key: String) -> Int? { EntryStore.entry(for: key, in: context)?.drinks }

    /// Adds `delta` drinks to today (never below 0) and returns the new count.
    @discardableResult
    static func addToToday(_ delta: Int) -> Int {
        let key = todayKey
        let newValue = max(0, (drinks(on: key) ?? 0) + delta)
        EntryStore.setDrinks(newValue, for: key, in: context, external: true)
        return newValue
    }

    /// Logs a day as alcohol-free unless drinks are already logged for it.
    /// Returns the drinks already logged, or nil if the day was logged as alcohol-free.
    @discardableResult
    static func logAlcoholFree(on key: String? = nil) -> Int? {
        let key = key ?? todayKey
        if let existing = drinks(on: key), existing > 0 { return existing }
        EntryStore.setDrinks(0, for: key, in: context, external: true)
        return nil
    }

    static func summary() -> (today: Int?, week: Int, streak: Int) {
        let byDay = ((try? context.fetch(FetchDescriptor<DayEntry>())) ?? []).drinksByDay
        let key = todayKey
        let week = StatsCalculator.summary(byDay, days: StatsCalculator.weekDays(containing: key)).drinks
        return (byDay[key], week, StatsCalculator.currentAlcoholFreeStreak(byDay, today: key))
    }
}
