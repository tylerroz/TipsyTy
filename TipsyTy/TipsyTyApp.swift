import SwiftData
import SwiftUI

@main
struct TipsyTyApp: App {
    let container: ModelContainer

    init() {
        container = Persistence.makeContainer()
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
            RootView()
        }
        .modelContainer(container)
    }
}
