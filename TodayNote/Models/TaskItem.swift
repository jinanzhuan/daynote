import Foundation
import SwiftData

/// 任务来源：手动或 AI 工具（DSH / Codex）创建，仅用于识别，不改变行为。
enum TaskSource: String, CaseIterable, Codable {
    case manual
    case dsh
    case codex
}

@Model
final class TaskItem {
    @Attribute(.unique) var id: UUID
    var title: String
    var notes: String
    /// 计划日期（开始日），存储为本地日历日零点，决定今日 / 历史 / 未来分类。
    var plannedDate: Date
    /// 截止日期（含），存储为本地日历日零点；nil 表示单日任务（开始即结束）。
    var dueDate: Date?
    var isCompleted: Bool
    var createdAt: Date
    var updatedAt: Date
    var completedAt: Date?
    /// 同一计划日内的手动排序值，越小越靠前。
    var sortOrder: Int
    var sourceRaw: String
    /// 软删除时间；非空表示已删除（撤销期内），超过保留期后清理。
    var deletedAt: Date?

    var source: TaskSource {
        get { TaskSource(rawValue: sourceRaw) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        plannedDate: Date,
        dueDate: Date? = nil,
        isCompleted: Bool = false,
        createdAt: Date = Date.now,
        completedAt: Date? = nil,
        sortOrder: Int = 0,
        source: TaskSource = .manual,
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.plannedDate = TaskClassification.plannedDay(of: plannedDate)
        self.dueDate = dueDate.map { TaskClassification.plannedDay(of: $0) }
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.updatedAt = createdAt
        self.completedAt = completedAt
        self.sortOrder = sortOrder
        self.sourceRaw = source.rawValue
        self.deletedAt = deletedAt
    }
}
