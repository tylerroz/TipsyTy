import Foundation
import SwiftData

/// Reads and writes `DayEntry` records, keeping at most one per day.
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

    /// Sets the drink count for a day, keeping its note.
    static func setDrinks(_ drinks: Int, for key: String, in context: ModelContext) {
        let note = entry(for: key, in: context)?.note
        save(drinks: drinks, note: note, for: key, in: context)
    }

    /// Creates or updates the entry for a day. Removes any duplicates for that day.
    static func save(drinks: Int, note: String?, for key: String, in context: ModelContext) {
        let existing = entries(for: key, in: context)
        let entry = existing.first ?? {
            let new = DayEntry(dayKey: key, drinks: 0)
            context.insert(new)
            return new
        }()
        entry.drinks = max(0, drinks)
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.note = (trimmed?.isEmpty ?? true) ? nil : trimmed
        entry.updatedAt = .now
        existing.dropFirst().forEach(context.delete)
        try? context.save()
    }

    /// Makes a day "not logged" again.
    static func clear(_ key: String, in context: ModelContext) {
        entries(for: key, in: context).forEach(context.delete)
        try? context.save()
    }
}
