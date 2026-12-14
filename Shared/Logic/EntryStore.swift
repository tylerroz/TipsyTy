import Foundation
import SwiftData
import UserNotifications
import WidgetKit

/// Reads and writes `DayEntry` records, keeping at most one per day.
/// Every write refreshes the widgets and the daily reminder.
@MainActor
enum EntryStore {
    static func entries(for key: String, in context: ModelContext) -> [DayEntry] {
        let descriptor = FetchDescriptor<DayEntry>(
            predicate: #Predicate { $0.dayKey == key },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    static func entry(for key: String, in context: ModelContext) -> DayEntry? {
        entries(for: key, in: context).first
    }

    /// Day keys that are logged, from `key` onward.
    static func loggedKeys(onOrAfter key: String, in context: ModelContext) -> Set<String> {
        let all = (try? context.fetch(FetchDescriptor<DayEntry>())) ?? []
        return Set(all.map(\.dayKey).filter { $0 >= key })
    }

    /// Sets the drink count for a day, keeping its note and blackout mark (the mark is dropped
    /// if the count falls below `DayEntry.blackoutMinimum`).
    /// `external` is true when the caller isn't the app's own screens (widget, Siri, notification).
    static func setDrinks(_ drinks: Int, for key: String, in context: ModelContext, external: Bool = false) {
        let existing = entry(for: key, in: context)
        save(drinks: drinks, note: existing?.note, blackout: existing?.blackout ?? false,
             for: key, in: context, external: external)
    }

    /// Creates or updates the entry for a day. Removes any duplicates for that day.
    static func save(drinks: Int, note: String?, blackout: Bool = false, for key: String,
                     in context: ModelContext, external: Bool = false) {
        let existing = entries(for: key, in: context)
        let entry = existing.first ?? {
            let new = DayEntry(dayKey: key, drinks: 0)
            context.insert(new)
            return new
        }()
        entry.drinks = max(0, drinks)
        entry.blackout = blackout && entry.drinks >= DayEntry.blackoutMinimum
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.note = (trimmed?.isEmpty ?? true) ? nil : trimmed
        entry.updatedAt = .now
        existing.dropFirst().forEach(context.delete)
        try? context.save()
        didChange(loggedKey: key, in: context, external: external)
    }

    /// Makes a day "not logged" again.
    static func clear(_ key: String, in context: ModelContext) {
        entries(for: key, in: context).forEach(context.delete)
        try? context.save()
        didChange(loggedKey: nil, in: context, external: false)
    }

    static func deleteAll(in context: ModelContext) {
        try? context.delete(model: DayEntry.self)
        try? context.save()
        didChange(loggedKey: nil, in: context, external: false)
    }

    private static func didChange(loggedKey: String?, in context: ModelContext, external: Bool) {
        if external { AppSettings.markExternalChange() }
        WidgetCenter.shared.reloadAllTimelines()
        if AppSettings.isAppExtension {
            // The widget only ever logs days, so just drop that day's pending reminder.
            // The app reschedules everything the next time it opens.
            if let loggedKey {
                UNUserNotificationCenter.current()
                    .removePendingNotificationRequests(withIdentifiers: [ReminderScheduler.identifier(for: loggedKey)])
            }
        } else {
            Task { await ReminderScheduler.refresh(using: context) }
        }
    }
}
