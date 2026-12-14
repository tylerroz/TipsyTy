import SwiftData
import SwiftUI
import UserNotifications

@main
struct TipsyTyApp: App {
    @State private var container: ModelContainer
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let container = Persistence.makeContainer()
        _container = State(initialValue: container)

        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        ReminderScheduler.registerCategories()

        #if DEBUG
        if CommandLine.arguments.contains("-seedSampleData") {
            let context = container.mainContext
            let count = (try? context.fetchCount(FetchDescriptor<DayEntry>())) ?? 0
            if count == 0 { SampleData.seed(into: context) }
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if CommandLine.arguments.contains("-widgetGallery") {
                WidgetGallery()
            } else {
                RootView()
            }
            #else
            RootView()
            #endif
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            // A widget, Siri or a notification wrote to the database through its own
            // connection. Reopen it so every screen shows the change.
            if AppSettings.consumeExternalChange() {
                container = Persistence.makeContainer()
            }
            // Keeps a week of reminders queued and drops any for days now logged.
            Task { await ReminderScheduler.refresh(using: container.mainContext) }
        }
    }
}
