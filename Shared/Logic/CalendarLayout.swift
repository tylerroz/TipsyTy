import Foundation

/// Layout helpers shared by the month grid and the year view's mini months.
enum CalendarLayout {
    /// Days of the month containing `month`, padded at the front with `nil`
    /// so the 1st lands under the right weekday column.
    static func cells(for month: Date, calendar: Calendar = .current) -> [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let dayCount = calendar.range(of: .day, in: .month, for: month)?.count else { return [] }
        let leading = (calendar.component(.weekday, from: interval.start) - calendar.firstWeekday + 7) % 7
        let days: [Date?] = (0..<dayCount).map { calendar.date(byAdding: .day, value: $0, to: interval.start) }
        return Array(repeating: nil, count: leading) + days
    }

    /// Weekday initials, starting from the locale's first weekday.
    static func weekdaySymbols(calendar: Calendar = .current) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    /// Day keys for the `weeks` most recent weeks, oldest week first, each week in
    /// weekday order. The last row is the week containing `todayKey`.
    static func recentWeeks(endingWith todayKey: String, weeks: Int, calendar: Calendar = .current) -> [[String]] {
        guard let today = DayKey.date(from: todayKey),
              let thisWeek = calendar.dateInterval(of: .weekOfYear, for: today) else { return [] }
        return (0..<weeks).reversed().compactMap { weeksBack in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -weeksBack, to: thisWeek.start) else { return nil }
            return (0..<7).compactMap { day in
                calendar.date(byAdding: .day, value: day, to: start).map { DayKey.key(for: $0) }
            }
        }
    }
}
