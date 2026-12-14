import Foundation
import SwiftData

/// Realistic fake history for SwiftUI previews and for the simulator
/// (launch with the `-seedSampleData` argument).
@MainActor
enum SampleData {
    static let previewContainer: ModelContainer = {
        let container = try! ModelContainer(for: DayEntry.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        seed(into: container.mainContext)
        return container
    }()

    static func seed(into context: ModelContext, days: Int = 150) {
        var generator = SystemRandomNumberGenerator()
        let today = DayKey.loggingKey(for: .now, dayStartHour: AppSettings.dayStartHour)
        for offset in 1...days {
            guard let key = DayKey.adding(-offset, to: today) else { continue }
            if Int.random(in: 0..<12, using: &generator) == 0 { continue } // forgot to log
            let weekday = DayKey.date(from: key).map { Calendar.current.component(.weekday, from: $0) } ?? 1
            let isWeekend = weekday == 6 || weekday == 7 // Fri, Sat
            let roll = Int.random(in: 0..<100, using: &generator)
            let drinks: Int
            switch roll {
            case ..<(isWeekend ? 25 : 60): drinks = 0
            case ..<(isWeekend ? 55 : 85): drinks = Int.random(in: 1...2)
            case ..<(isWeekend ? 85 : 97): drinks = Int.random(in: 3...4)
            default: drinks = Int.random(in: 5...7)
            }
            context.insert(DayEntry(dayKey: key, drinks: drinks))
        }
        try? context.save()
    }
}
