import Foundation
import SwiftData
import UserNotifications

struct PlannedReminder: Equatable {
    let dayKey: String
    let fireDate: Date
}

/// Schedules the daily "log today" reminder.
///
/// iOS can't skip a repeating notification on days you've logged, so instead this keeps
/// one-off notifications queued for the next week and leaves out days already logged.
/// It re-plans whenever data changes and whenever the app opens.
enum ReminderScheduler {
    static let categoryID = "DAILY_REMINDER"
    static let logAlcoholFreeActionID = "LOG_ALCOHOL_FREE"
    static let dayKeyUserInfo = "dayKey"
    private static let idPrefix = "reminder-"

    static func identifier(for dayKey: String) -> String { idPrefix + dayKey }

    /// Adds the "Alcohol-free today" button shown when you long-press the notification.
    static func registerCategories() {
        let action = UNNotificationAction(identifier: logAlcoholFreeActionID, title: "Log alcohol-free day",
                                          icon: UNNotificationActionIcon(systemImageName: "leaf.fill"))
        let category = UNNotificationCategory(identifier: categoryID, actions: [action], intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Which reminders to queue: one per day at `minutes` after midnight, for today and the
    /// next `daysAhead` days, skipping times already past and days already logged.
    static func plan(now: Date, minutes: Int, dayStartHour: Int, loggedKeys: Set<String>,
                     daysAhead: Int = 7, calendar: Calendar = DayKey.calendar) -> [PlannedReminder] {
        let startOfToday = calendar.startOfDay(for: now)
        return (0...daysAhead).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: startOfToday),
                  let fire = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  fire > now else { return nil }
            // A 1am reminder with a 4am day start is about the day before.
            let key = DayKey.loggingKey(for: fire, dayStartHour: dayStartHour, calendar: calendar)
            return loggedKeys.contains(key) ? nil : PlannedReminder(dayKey: key, fireDate: fire)
        }
    }

    /// Replaces all queued reminders with a fresh plan (or none, if reminders are off).
    @MainActor
    static func refresh(using context: ModelContext) async {
        let center = UNUserNotificationCenter.current()
        let queued = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: queued)

        guard AppSettings.reminderEnabled else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        let now = Date()
        let dayStartHour = AppSettings.dayStartHour
        let todayKey = DayKey.loggingKey(for: now, dayStartHour: dayStartHour)
        let logged = EntryStore.loggedKeys(onOrAfter: todayKey, in: context)

        for reminder in plan(now: now, minutes: AppSettings.reminderMinutes, dayStartHour: dayStartHour, loggedKeys: logged) {
            let content = UNMutableNotificationContent()
            content.title = "How was today?"
            content.body = "Tap to log your drinks in TipsyTy."
            content.sound = .default
            content.categoryIdentifier = categoryID
            content.userInfo = [dayKeyUserInfo: reminder.dayKey]
            let components = DayKey.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
            let request = UNNotificationRequest(identifier: identifier(for: reminder.dayKey), content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
            try? await center.add(request)
        }
    }
}
