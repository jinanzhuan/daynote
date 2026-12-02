import AppKit
import Foundation

/// 在跨天和系统唤醒时通知刷新。
///
/// 定时器和唤醒通知都在主线程触发；类标记为 @unchecked Sendable 只是为了能被
/// 系统回调的 @Sendable 闭包捕获，全部状态仍只在主线程访问。
final class DayMonitor: @unchecked Sendable {
    private let fire: @MainActor () -> Void
    private var midnightTimer: Timer?
    private var pollTimer: Timer?
    private var observers: [NSObjectProtocol] = []

    init(fire: @escaping @MainActor () -> Void) {
        self.fire = fire
        scheduleMidnightTimer()
        schedulePollTimer()
        observeWake()
    }

    func invalidate() {
        midnightTimer?.invalidate()
        pollTimer?.invalidate()
        let center = NSWorkspace.shared.notificationCenter
        for observer in observers { center.removeObserver(observer) }
        observers.removeAll()
    }

    /// 跨天时刻精确触发一次，并顺延到下一个午夜。
    private func scheduleMidnightTimer() {
        let calendar = Calendar.current
        guard let midnight = calendar.nextDate(
            after: Date(),
            matching: DateComponents(hour: 0, minute: 0, second: 1),
            matchingPolicy: .nextTime
        ) else { return }
        midnightTimer = Timer.scheduledTimer(withTimeInterval: midnight.timeIntervalSinceNow, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.fire()
                self?.scheduleMidnightTimer()
            }
        }
    }

    /// 兜底轮询：休眠唤醒后即使错过午夜定时器，也能在短时间内刷新分类。
    private func schedulePollTimer() {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.fire() }
        }
    }

    private func observeWake() {
        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.fire() }
        })
    }
}
