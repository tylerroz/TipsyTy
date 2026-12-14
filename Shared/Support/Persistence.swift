import Foundation
import SwiftData

enum Persistence {
    /// The store lives in the shared App Group container so the Phase 3 widget can read it.
    static func makeContainer() -> ModelContainer {
        let schema = Schema([DayEntry.self])
        let configuration: ModelConfiguration
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppSettings.appGroupID) {
            configuration = ModelConfiguration(schema: schema,
                                               url: groupURL.appending(path: "TipsyTy.store"),
                                               cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
        }
        do {
            return try ModelContainer(for: schema, configurations: configuration)
        } catch {
            fatalError("Could not open the TipsyTy database: \(error)")
        }
    }
}
