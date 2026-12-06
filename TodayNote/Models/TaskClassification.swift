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
    /// 已废弃（放弃、不再做），独立归档区
    case cancelled
}

enum TaskClassification {
    /// 本地日历日的零点。所有日期比较都基于它。
    static func plannedDay(of date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    /// 按计划日期（可带截止日）分类，与"现在"比较而不是创建时间。
    /// 已废弃优先于一切日期判定；已完成次之。
    /// 单日任务：plannedDate == today → today；早于今天 → overdue；晚于今天 → future。
    /// 区间任务（截止日 ≥ 计划日）：计划日到截止日之间都算今日进行中，
    /// 只有整体过期（今天 > 截止日）才归入 overdue。
    static func category(
        isCompleted: Bool,
        plannedDate: Date,
        now: Date,
        dueDate: Date? = nil,
        isCancelled: Bool = false,
        calendar: Calendar = .current
    ) -> TaskCategory {
        if isCancelled { return .cancelled }
        if isCompleted { return .completed }
        let planned = plannedDay(of: plannedDate, calendar: calendar)
        let today = plannedDay(of: now, calendar: calendar)
        if let due = dueDate, due >= planned, today > planned, today <= due {
            return .today
        }
        if planned == today { return .today }
        return planned < today ? .overdue : .future
    }

    /// 滞留天数：截止日（如有且晚于计划日）或计划日（不含）到今天之间的日历日数。
    static func overdueDays(
        plannedDate: Date,
        now: Date,
        dueDate: Date? = nil,
        calendar: Calendar = .current
    ) -> Int {
        let start = effectiveDeadline(of: plannedDate, dueDate: dueDate, calendar: calendar)
        let diff = calendar.dateComponents(
            [.day],
            from: start,
            to: plannedDay(of: now, calendar: calendar)
        ).day ?? 0
        return max(0, diff)
    }

    /// 距截止日的剩余天数（含今天）：今天在区间内时返回 0…N，无截止日返回 nil。
    static func remainingDays(
        plannedDate: Date,
        now: Date,
        dueDate: Date?,
        calendar: Calendar = .current
    ) -> Int? {
        guard let due = dueDate else { return nil }
        let today = plannedDay(of: now, calendar: calendar)
        let dueDay = plannedDay(of: due, calendar: calendar)
        guard today <= dueDay else { return nil }
        return calendar.dateComponents([.day], from: today, to: dueDay).day ?? 0
    }

    /// 逾期起算日：截止日（不早于计划日时）否则计划日。
    static func effectiveDeadline(
        of plannedDate: Date,
        dueDate: Date?,
        calendar: Calendar
    ) -> Date {
        let planned = plannedDay(of: plannedDate, calendar: calendar)
        if let due = dueDate {
            let dueDay = plannedDay(of: due, calendar: calendar)
            if dueDay > planned { return dueDay }
        }
        return planned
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

    /// 已废弃排序：cancelledAt 倒序，最近废弃优先。
    func sortedForCancelled() -> [TaskItem] {
        sorted { ($0.cancelledAt ?? .distantPast) > ($1.cancelledAt ?? .distantPast) }
    }
}
