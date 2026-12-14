import Foundation

struct PeriodSummary: Equatable {
    var drinks = 0
    var loggedDays = 0
    var alcoholFreeDays = 0
}

/// Pure functions over a `[dayKey: drinks]` dictionary, so they are easy to unit-test.
enum StatsCalculator {
    /// Consecutive days logged as 0 drinks, ending today. If today isn't logged yet the
    /// streak counts back from yesterday, so it doesn't drop to 0 every morning.
    /// An unlogged day ends the streak.
    static func currentAlcoholFreeStreak(_ drinksByDay: [String: Int], today: String,
                                         calendar: Calendar = DayKey.calendar) -> Int {
        var key = today
        if drinksByDay[today] == nil {
            guard let yesterday = DayKey.adding(-1, to: today, calendar: calendar) else { return 0 }
            key = yesterday
        }
        var count = 0
        while drinksByDay[key] == 0 {
            count += 1
            guard let previous = DayKey.adding(-1, to: key, calendar: calendar) else { break }
            key = previous
        }
        return count
    }

    /// Longest run of consecutive days logged as 0 drinks.
    static func longestAlcoholFreeStreak(_ drinksByDay: [String: Int],
                                         calendar: Calendar = DayKey.calendar) -> Int {
        let zeroDays = drinksByDay.filter { $0.value == 0 }.keys.sorted()
        var longest = 0, run = 0
        var previous: String?
        for key in zeroDays {
            if let previous, DayKey.adding(1, to: previous, calendar: calendar) == key {
                run += 1
            } else {
                run = 1
            }
            longest = max(longest, run)
            previous = key
        }
        return longest
    }

    /// Totals for the given day keys.
    static func summary(_ drinksByDay: [String: Int], days: [String]) -> PeriodSummary {
        var result = PeriodSummary()
        for key in days {
            guard let drinks = drinksByDay[key] else { continue }
            result.loggedDays += 1
            result.drinks += drinks
            if drinks == 0 { result.alcoholFreeDays += 1 }
        }
        return result
    }

    /// Day keys of the week containing `key`. `displayCalendar` decides which weekday starts the week.
    static func weekDays(containing key: String, displayCalendar: Calendar = .current) -> [String] {
        guard let date = DayKey.date(from: key),
              let week = displayCalendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        return (0..<7).compactMap { offset in
            displayCalendar.date(byAdding: .day, value: offset, to: week.start).map { DayKey.key(for: $0) }
        }
    }

    /// Day keys of every day in the month containing `date`.
    static func monthDays(containing date: Date, displayCalendar: Calendar = .current) -> [String] {
        guard let month = displayCalendar.dateInterval(of: .month, for: date),
              let count = displayCalendar.range(of: .day, in: .month, for: date)?.count else { return [] }
        return (0..<count).compactMap { offset in
            displayCalendar.date(byAdding: .day, value: offset, to: month.start).map { DayKey.key(for: $0) }
        }
    }
}
