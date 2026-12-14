import Foundation

struct PeriodSummary: Equatable {
    var drinks = 0
    var loggedDays = 0
    var alcoholFreeDays = 0

    /// Share of logged days that were alcohol-free, or nil if nothing is logged.
    var alcoholFreeShare: Double? {
        loggedDays == 0 ? nil : Double(alcoholFreeDays) / Double(loggedDays)
    }
}

struct WeekTotal: Identifiable, Equatable {
    let start: Date
    let drinks: Int
    let loggedDays: Int
    var id: Date { start }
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

    /// How many of `days` are marked as a blackout.
    static func blackoutCount(_ blackoutDays: Set<String>, days: [String]) -> Int {
        days.filter(blackoutDays.contains).count
    }

    /// Average drinks on days you drank at all, or nil if there are none.
    static func averagePerDrinkingDay(_ drinksByDay: [String: Int]) -> Double? {
        let drinkingDays = drinksByDay.values.filter { $0 > 0 }
        guard !drinkingDays.isEmpty else { return nil }
        return Double(drinkingDays.reduce(0, +)) / Double(drinkingDays.count)
    }

    /// Totals for the `count` weeks ending with the week containing `todayKey`, oldest first.
    static func weeklyTotals(_ drinksByDay: [String: Int], endingWith todayKey: String, count: Int,
                             displayCalendar: Calendar = .current) -> [WeekTotal] {
        guard let today = DayKey.date(from: todayKey),
              let thisWeek = displayCalendar.dateInterval(of: .weekOfYear, for: today) else { return [] }
        return (0..<count).reversed().compactMap { weeksBack in
            guard let start = displayCalendar.date(byAdding: .weekOfYear, value: -weeksBack, to: thisWeek.start)
            else { return nil }
            let total = summary(drinksByDay, days: days(from: start, count: 7, calendar: displayCalendar))
            return WeekTotal(start: start, drinks: total.drinks, loggedDays: total.loggedDays)
        }
    }

    /// Average drinks per week across weeks with at least one logged day, or nil if none.
    static func averagePerWeek(_ weeks: [WeekTotal]) -> Double? {
        let logged = weeks.filter { $0.loggedDays > 0 }
        guard !logged.isEmpty else { return nil }
        return Double(logged.map(\.drinks).reduce(0, +)) / Double(logged.count)
    }

    /// Day keys of the week containing `key`. `displayCalendar` decides which weekday starts the week.
    static func weekDays(containing key: String, displayCalendar: Calendar = .current) -> [String] {
        guard let date = DayKey.date(from: key),
              let week = displayCalendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        return days(from: week.start, count: 7, calendar: displayCalendar)
    }

    /// Day keys of every day in the month containing `date`.
    static func monthDays(containing date: Date, displayCalendar: Calendar = .current) -> [String] {
        days(in: .month, containing: date, calendar: displayCalendar)
    }

    /// Day keys of every day in the year containing `date`.
    static func yearDays(containing date: Date, displayCalendar: Calendar = .current) -> [String] {
        days(in: .year, containing: date, calendar: displayCalendar)
    }

    private static func days(in component: Calendar.Component, containing date: Date, calendar: Calendar) -> [String] {
        guard let interval = calendar.dateInterval(of: component, for: date),
              let count = calendar.dateComponents([.day], from: interval.start, to: interval.end).day
        else { return [] }
        return days(from: interval.start, count: count, calendar: calendar)
    }

    private static func days(from start: Date, count: Int, calendar: Calendar) -> [String] {
        (0..<count).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: start).map { DayKey.key(for: $0) }
        }
    }
}
