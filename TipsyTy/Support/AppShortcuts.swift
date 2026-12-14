import AppIntents

/// Siri phrases and Shortcuts app actions. Available as soon as the app is installed.
struct TipsyTyShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: AddDrinkIntent(),
                    phrases: ["Add a drink in \(.applicationName)",
                              "Log a drink in \(.applicationName)"],
                    shortTitle: "Add a Drink", systemImageName: "plus.circle")
        AppShortcut(intent: LogAlcoholFreeDayIntent(),
                    phrases: ["Log an alcohol-free day in \(.applicationName)",
                              "Mark today alcohol-free in \(.applicationName)"],
                    shortTitle: "Alcohol-Free Day", systemImageName: "leaf")
        AppShortcut(intent: TodayStatusIntent(),
                    phrases: ["How many drinks today in \(.applicationName)",
                              "Check \(.applicationName)"],
                    shortTitle: "Today's Drinks", systemImageName: "wineglass")
        AppShortcut(intent: RemoveDrinkIntent(),
                    phrases: ["Remove a drink in \(.applicationName)"],
                    shortTitle: "Remove a Drink", systemImageName: "minus.circle")
    }
}
