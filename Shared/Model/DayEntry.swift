import Foundation
import SwiftData

/// One logged day. A day with no `DayEntry` is "not logged", which is different from 0 drinks.
///
/// Every property has a default and there is no `.unique` attribute, so this model can sync
/// through iCloud (CloudKit) later without a migration. One-entry-per-day is enforced by
/// `EntryStore` instead.
@Model
final class DayEntry {
    /// Local calendar day, formatted "yyyy-MM-dd". See `DayKey`.
    var dayKey: String = ""
    /// Number of drinks. 0 means logged as alcohol-free.
    var drinks: Int = 0
    var note: String?
    var updatedAt: Date = Date()

    init(dayKey: String, drinks: Int, note: String? = nil, updatedAt: Date = .now) {
        self.dayKey = dayKey
        self.drinks = drinks
        self.note = note
        self.updatedAt = updatedAt
    }
}

extension Sequence where Element == DayEntry {
    /// Drinks per day key. If a day somehow has duplicates (e.g. after a sync merge),
    /// the most recently updated one wins.
    var drinksByDay: [String: Int] {
        var latest: [String: DayEntry] = [:]
        for entry in self {
            if let existing = latest[entry.dayKey], existing.updatedAt >= entry.updatedAt { continue }
            latest[entry.dayKey] = entry
        }
        return latest.mapValues(\.drinks)
    }
}
