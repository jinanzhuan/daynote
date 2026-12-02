import Foundation
import UserNotifications

/// 每日本地通知：到达设定时间且存在滞留事项时提醒。
/// 通知内容是静态的，因此在触发回调里检查滞留数量：为 0 则不展示，
/// 并顺延安排下一天。
@MainActor
final class ReminderService: NSObject, UNUserNotificationCenterDelegate {
    static let dailyIdentifier = "todaynote.daily-reminder"

    private let store: TaskStore
    private var onOpenMainWindow: (() -> Void)?

    init(store: TaskStore, onOpenMainWindow: @escaping () -> Void) {
        self.store = store
        self.onOpenMainWindow = onOpenMainWindow
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    // MARK: - 开关与排期

    /// 用户开启提醒时调用：请求授权并安排下一次。
    func enable(hour: Int, minute: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return false }
        scheduleNext(hour: hour, minute: minute)
        return true
    }

    func disable() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.dailyIdentifier])
    }

    /// 安排下一次触发（今天未到则今天，否则明天）。App 常驻，触发后再排下一天。
    func scheduleNext(hour: Int, minute: Int, asOf now: Date = Date()) {
        let calendar = Calendar.current
        guard let next = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: hour, minute: minute),
            matchingPolicy: .nextTime
        ) else { return }

        let content = UNMutableNotificationContent()
        content.title = "今日签"
        content.body = "还有滞留的事项没有处理，打开今日签看看吧"
        content.sound = .default

        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: next)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: Self.dailyIdentifier,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - UNUserNotificationCenterDelegate

    /// 前台展示时检查滞留数量：没有滞留就不打扰，并顺延下一天。
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        await MainActor.run { [weak self] () -> UNNotificationPresentationOptions in
            guard let self else { return [] }
            self.rescheduleFromSettings()
            if self.store.overdueCount == 0 {
                return []
            }
            return [.banner, .sound]
        }
    }

    /// 点击通知打开主窗口。
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        await MainActor.run { [weak self] in
            guard let self else { return }
            self.rescheduleFromSettings()
            self.onOpenMainWindow?()
        }
    }

    private func rescheduleFromSettings() {
        let defaults = UserDefaults.standard
        scheduleNext(
            hour: defaults.object(forKey: "reminder.hour") as? Int ?? 9,
            minute: defaults.object(forKey: "reminder.minute") as? Int ?? 30
        )
    }
}
