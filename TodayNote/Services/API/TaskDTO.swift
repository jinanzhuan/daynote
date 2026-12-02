import Foundation

/// 任务的网络表示，供本地 API 与 MCP 工具返回使用。
struct TaskDTO: Codable, Equatable {
    let id: UUID
    let title: String
    let notes: String
    /// yyyy-MM-dd（本地日历日）
    let plannedDate: String
    let isCompleted: Bool
    /// ISO8601
    let createdAt: String
    let updatedAt: String
    let completedAt: String?
    let sortOrder: Int
    let source: String
    /// 未完成任务返回滞留天数；已完成返回 null
    let overdueDays: Int?
    /// today / overdue / future / completed
    let category: String
}

extension TaskItem {
    func makeDTO(now: Date) -> TaskDTO {
        let category: String
        switch TaskClassification.category(isCompleted: isCompleted, plannedDate: plannedDate, now: now) {
        case .today: category = "today"
        case .overdue: category = "overdue"
        case .future: category = "future"
        case .completed: category = "completed"
        }
        return TaskDTO(
            id: id,
            title: title,
            notes: notes,
            plannedDate: Formatting.isoDayLocal.string(from: plannedDate),
            isCompleted: isCompleted,
            createdAt: Formatting.isoTimestamp.string(from: createdAt),
            updatedAt: Formatting.isoTimestamp.string(from: updatedAt),
            completedAt: completedAt.map { Formatting.isoTimestamp.string(from: $0) },
            sortOrder: sortOrder,
            source: sourceRaw,
            // 只有历史未完成任务有“滞留天数”。
            overdueDays: category == "overdue"
                ? TaskClassification.overdueDays(plannedDate: plannedDate, now: now)
                : nil,
            category: category
        )
    }
}
