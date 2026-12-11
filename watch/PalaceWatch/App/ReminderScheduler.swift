import Foundation
import UserNotifications

/// Mirrors the feed's upcoming reminders into local watch notifications.
enum ReminderScheduler {
    static let enabledKey = "remindersOn"
    private static let prefix = "palace.reminder."
    private static let maxPending = 60  // the system keeps at most 64

    static func sync(with feed: PalaceFeed) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })

        let enabled = FeedStore.defaults.object(forKey: enabledKey) as? Bool ?? true
        guard enabled, feed.sample != true else { return }

        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        for item in feed.upcomingReminders().prefix(maxPending) {
            let content = UNMutableNotificationContent()
            content.title = item.build.name
            content.body = item.reminder.text
            content.sound = .default
            content.userInfo = ["url": PalaceConfig.deepLink(build: item.build.id).absoluteString]
            content.threadIdentifier = item.build.id

            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.reminder.at)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            let request = UNNotificationRequest(identifier: prefix + item.build.id + "." + item.reminder.id,
                                                content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}
