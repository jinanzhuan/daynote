import Foundation

/// 任务的展示分类。跨天时只重新计算，不修改任务的原始计划日期。
enum TaskCategory: Equatable, CaseIterable {
    /// 未完成，计划日期是今天
    case today
    /// 未完成，计划日期早于今天（此前待办）
    case overdue
    /// 未完成，计划日期晚于今天
    case future
    /// 已完成
    case completed
}

enum TaskClassification {
    /// 本地日历日的零点。所有日期比较都基于它。
    static func plannedDay(of date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    /// 按计划日期分类，与"现在"比较而不是创建时间。
    static func category(
        isCompleted: Bool,
        plannedDate: Date,
        now: Date,
        calendar: Calendar = .current
    ) -> TaskCategory {
        if isCompleted { return .completed }
        let planned = plannedDay(of: plannedDate, calendar: calendar)
        let today = plannedDay(of: now, calendar: calendar)
        if planned == today { return .today }
        return planned < today ? .overdue : .future
    }

    /// 滞留天数：计划日（不含）到今天之间的日历日数。
    static func overdueDays(
        plannedDate: Date,
        now: Date,
        calendar: Calendar = .current
    ) -> Int {
        let diff = calendar.dateComponents(
            [.day],
            from: plannedDay(of: plannedDate, calendar: calendar),
            to: plannedDay(of: now, calendar: calendar)
        ).day ?? 0
        return max(0, diff)
    }

    static func isSameDay(_ a: Date, _ b: Date, calendar: Calendar = .current) -> Bool {
        calendar.isDate(a, inSameDayAs: b)
    }
}

extension Array where Element == TaskItem {
    /// 历史未完成 / 未来排序：plannedDate 正序 → sortOrder 正序 → createdAt 正序。
    func sortedByPlanOrder(calendar: Calendar = .current) -> [TaskItem] {
        sorted { lhs, rhs in
            let lhsDay = TaskClassification.plannedDay(of: lhs.plannedDate, calendar: calendar)
            let rhsDay = TaskClassification.plannedDay(of: rhs.plannedDate, calendar: calendar)
            if lhsDay != rhsDay { return lhsDay < rhsDay }
            if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
            return lhs.createdAt < rhs.createdAt
        }
    }

    /// 已完成排序：completedAt 倒序，最近完成优先。
    func sortedForCompleted() -> [TaskItem] {
        sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }
}
