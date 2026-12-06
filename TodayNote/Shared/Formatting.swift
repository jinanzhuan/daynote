import Foundation

enum Formatting {
    /// 便签标题栏日期，如“10月29日 周四”。
    static let stickyHeaderDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEE"
        return formatter
    }()

    /// 列表中使用的短日期，如“10月29日”。
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter
    }()

    /// ISO 日期，如 2026-10-29，用于导入导出与 API。
    static let isoDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter
    }()

    /// ISO 日期的本地时区版本，用于把本地日历日格式化为 yyyy-MM-dd。
    static let isoDayLocal: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// ISO8601 时间戳，用于 createdAt / updatedAt / completedAt。
    /// 仅在主线程使用（SwiftData 与 API 处理都在主线程），标记为 unsafe 以通过并发检查。
    nonisolated(unsafe) static let isoTimestamp: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static func parseISODate(_ string: String) -> Date? {
        let trimmed = string.trimmingCharacters(in: .whitespaces)
        guard let date = isoDay.date(from: trimmed) else { return nil }
        // ISO 日期按 UTC 零点解析，转回本地日历日零点。
        return TaskClassification.plannedDay(of: date)
    }

    /// 解析 ISO8601 时间戳（completedAt / cancelledAt 等）；失败返回 nil。
    static func parseTimestamp(_ string: String) -> Date? {
        isoTimestamp.date(from: string.trimmingCharacters(in: .whitespaces))
    }

    /// 搜索用的宽松日期解析：2026-10-29 / 2026/10/29 / 10月29日 / 10-29。
    static func parseFlexibleDate(_ string: String) -> Date? {
        let trimmed = string.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }

        if let date = parseISODate(trimmed) { return date }

        let current = Calendar.current
        let thisYear = current.component(.year, from: Date())

        var formats = ["yyyy/MM/dd", "M月d日", "M月d號", "M-d"]
        for format in formats {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = format
            if let date = formatter.date(from: trimmed) {
                // 只写了月日的，补全为当年。
                if !format.hasPrefix("yyyy") {
                    var components = current.dateComponents([.month, .day], from: date)
                    components.year = thisYear
                    if let full = current.date(from: components) {
                        return TaskClassification.plannedDay(of: full)
                    }
                }
                return TaskClassification.plannedDay(of: date)
            }
        }
        return nil
    }
}
