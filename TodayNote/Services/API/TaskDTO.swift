import Foundation

/// 任务的网络表示，供本地 API 与 MCP 工具返回使用。
struct TaskDTO: Codable, Equatable {
    let id: UUID
    let title: String
    let notes: String
    /// yyyy-MM-dd（本地日历日），计划开始日
    let plannedDate: String
    /// yyyy-MM-dd（本地日历日），截止日；null 表示单日任务
    let dueDate: String?
    let isCompleted: Bool
    /// ISO8601
    let createdAt: String
    let updatedAt: String
    let completedAt: String?
    /// 结局标记：cancelled（已废弃）或 null（进行中/已完成）
    let outcome: String?
    /// 结局说明：废弃理由或超期理由；null 表示未填写
    let outcomeNote: String?
    /// ISO8601，废弃时间；未废弃为 null
    let cancelledAt: String?
    let sortOrder: Int
    let source: String
    /// 未完成任务返回滞留天数（从截止日起算，无截止日从计划日起算）；已完成返回 null
    let overdueDays: Int?
    /// 区间内未完成任务返回距截止日剩余天数（含今天），其余返回 null
    let remainingDays: Int?
    /// today / overdue / future / completed / cancelled
    let category: String
}

extension TaskItem {
    func makeDTO(now: Date) -> TaskDTO {
        let category: String
        switch TaskClassification.category(
            isCompleted: isCompleted,
            plannedDate: plannedDate,
            now: now,
            dueDate: dueDate,
            isCancelled: isCancelled
        ) {
        case .today: category = "today"
        case .overdue: category = "overdue"
        case .future: category = "future"
        case .completed: category = "completed"
        case .cancelled: category = "cancelled"
        }
        return TaskDTO(
            id: id,
            title: title,
            notes: notes,
            plannedDate: Formatting.isoDayLocal.string(from: plannedDate),
            dueDate: dueDate.map { Formatting.isoDayLocal.string(from: $0) },
            isCompleted: isCompleted,
            createdAt: Formatting.isoTimestamp.string(from: createdAt),
            updatedAt: Formatting.isoTimestamp.string(from: updatedAt),
            completedAt: completedAt.map { Formatting.isoTimestamp.string(from: $0) },
            outcome: outcome?.rawValue,
            outcomeNote: outcomeNote,
            cancelledAt: cancelledAt.map { Formatting.isoTimestamp.string(from: $0) },
            sortOrder: sortOrder,
            source: sourceRaw,
            // 只有历史未完成任务有“滞留天数”，从截止日（如有）起算。
            overdueDays: category == "overdue"
                ? TaskClassification.overdueDays(plannedDate: plannedDate, now: now, dueDate: dueDate)
                : nil,
            // 进行中的区间任务显示“剩 N 天”。
            remainingDays: category == "today"
                ? TaskClassification.remainingDays(plannedDate: plannedDate, now: now, dueDate: dueDate)
                : nil,
            category: category
        )
    }
}
