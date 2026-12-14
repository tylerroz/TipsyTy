import Foundation

enum AppSettings {
    /// Drinks logged before this hour count toward the previous day (a 1am drink belongs
    /// to last night). Becomes a user setting in Phase 2.
    static let dayStartHour = 4

    static let appGroupID = "group.com.tipsyty.shared"
}
