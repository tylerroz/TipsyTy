import AppIntents

struct AddDrinkIntent: AppIntent {
    static let title: LocalizedStringResource = "Add a Drink"
    static let description = IntentDescription("Adds one drink to today in TipsyTy.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let count = DrinkLogger.addToToday(1)
        return .result(dialog: "Logged. That's \(count) \(count == 1 ? "drink" : "drinks") today.")
    }
}

struct RemoveDrinkIntent: AppIntent {
    static let title: LocalizedStringResource = "Remove a Drink"
    static let description = IntentDescription("Takes one drink off today's count in TipsyTy.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard (DrinkLogger.drinks(on: DrinkLogger.todayKey) ?? 0) > 0 else {
            return .result(dialog: "There are no drinks logged today.")
        }
        let count = DrinkLogger.addToToday(-1)
        return .result(dialog: "Done. That's \(count) \(count == 1 ? "drink" : "drinks") today.")
    }
}

struct LogAlcoholFreeDayIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Alcohol-Free Day"
    static let description = IntentDescription("Marks today as alcohol-free in TipsyTy.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        if let existing = DrinkLogger.logAlcoholFree() {
            return .result(dialog: "You've already logged \(existing) \(existing == 1 ? "drink" : "drinks") today, so I left it as is.")
        }
        let streak = DrinkLogger.summary().streak
        return .result(dialog: "Nice. That's \(streak) alcohol-free \(streak == 1 ? "day" : "days") in a row.")
    }
}

struct TodayStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Today's Drinks"
    static let description = IntentDescription("Tells you today's drink count, this week's total and your streak.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let s = DrinkLogger.summary()
        let today = switch s.today {
        case nil: "Nothing logged today"
        case 0?: "Today is alcohol-free"
        case 1?: "1 drink today"
        case let n?: "\(n) drinks today"
        }
        return .result(dialog: "\(today), \(s.week) this week. Alcohol-free streak: \(s.streak) \(s.streak == 1 ? "day" : "days").")
    }
}
