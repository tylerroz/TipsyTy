import Foundation

/// Converts between dates and "yyyy-MM-dd" day keys.
///
/// Days are stored as strings rather than `Date`s so a logged day never shifts when you
/// change time zones or around daylight-saving changes.
enum DayKey {
    /// Gregorian calendar in the device's current time zone. Keys always use Gregorian years,
    /// even if the phone is set to another calendar system.
    static var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        return cal
    }

    /// The key for the calendar day containing `date`.
    static func key(for date: Date, calendar: Calendar = DayKey.calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// The key a drink logged at `date` belongs to. Times before `dayStartHour`
    /// (e.g. 1am with a 4am day start) count toward the previous night.
    static func loggingKey(for date: Date, dayStartHour: Int, calendar: Calendar = DayKey.calendar) -> String {
        let shifted = calendar.date(byAdding: .hour, value: -dayStartHour, to: date) ?? date
        return key(for: shifted, calendar: calendar)
    }

    /// Midnight at the start of the day a key names.
    static func date(from key: String, calendar: Calendar = DayKey.calendar) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    /// The key `days` days after (or before, if negative) `key`.
    static func adding(_ days: Int, to key: String, calendar: Calendar = DayKey.calendar) -> String? {
        guard let date = date(from: key, calendar: calendar),
              let moved = calendar.date(byAdding: .day, value: days, to: date) else { return nil }
        return self.key(for: moved, calendar: calendar)
    }

    /// When the logging day after the one containing `date` begins (e.g. 4am tomorrow).
    /// Widgets refresh at this moment.
    static func nextDayStart(after date: Date, dayStartHour: Int, calendar: Calendar = DayKey.calendar) -> Date? {
        let today = loggingKey(for: date, dayStartHour: dayStartHour, calendar: calendar)
        guard let tomorrow = adding(1, to: today, calendar: calendar),
              let midnight = self.date(from: tomorrow, calendar: calendar) else { return nil }
        return calendar.date(byAdding: .hour, value: dayStartHour, to: midnight)
    }
}
