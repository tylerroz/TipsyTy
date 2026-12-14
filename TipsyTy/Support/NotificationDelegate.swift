import UserNotifications

/// Handles the reminder's "Log alcohol-free day" button and shows reminders while the app is open.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == ReminderScheduler.logAlcoholFreeActionID else { return }
        let key = response.notification.request.content.userInfo[ReminderScheduler.dayKeyUserInfo] as? String
        await MainActor.run { _ = DrinkLogger.logAlcoholFree(on: key) }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
