import SwiftUI

/// 主窗口的任务行：完成切换、信息展示、右键菜单操作。
struct TaskListRow: View {
    let task: TaskItem
    let now: Date
    var onToggle: () -> Void
    var onEdit: () -> Void
    var onDelete: () -> Void
    var onRescheduleToday: () -> Void
    var onCancel: () -> Void

    private var isOverdue: Bool {
        TaskClassification.category(
            isCompleted: task.isCompleted,
            plannedDate: task.plannedDate,
            now: now,
            dueDate: task.dueDate,
            isCancelled: task.isCancelled
        ) == .overdue
    }

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: rowIcon)
                    .font(.system(size: 16))
                    .foregroundStyle(rowIconColor)
            }
            .buttonStyle(.plain)
            .help(rowIconHelp)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 13, weight: .medium))
                    .strikethrough(task.isCompleted || task.isCancelled)
                    .foregroundStyle(titleColor)
                if task.isCancelled, let note = task.outcomeNote, !note.isEmpty {
                    Text("理由：\(note)")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else if !task.notes.isEmpty {
                    Text(task.notes)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if task.source != .manual {
                Text(sourceLabel)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.06), in: Capsule())
            }

            dateInfo
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .contextMenu { contextMenu }
    }

    // MARK: - 行状态外观

    private var rowIcon: String {
        if task.isCancelled { return "xmark.circle" }
        return task.isCompleted ? "checkmark.circle.fill" : "circle"
    }

    private var rowIconColor: Color {
        if task.isCancelled { return .secondary }
        return task.isCompleted ? Color.green : (isOverdue ? Color.amberAccent : Color.secondary)
    }

    private var rowIconHelp: String {
        if task.isCancelled { return "重新打开" }
        return task.isCompleted ? "重新打开" : "完成任务"
    }

    private var titleColor: Color {
        (task.isCompleted || task.isCancelled) ? Color.secondary : Color.primary
    }

    // MARK: - 右键菜单

    @ViewBuilder
    private var contextMenu: some View {
        if task.isCancelled {
            Button("重新打开") { onToggle() }
            Button("编辑…") { onEdit() }
        } else if task.isCompleted {
            Button("重新打开") { onToggle() }
            Button("编辑…") { onEdit() }
        } else {
            Button("完成") { onToggle() }
            if isOverdue {
                Button("改期到今天") { onRescheduleToday() }
            }
            Button("标记为废弃…") { onCancel() }
            Button("编辑…") { onEdit() }
        }
        Divider()
        Button("删除", role: .destructive) { onDelete() }
    }

    private var sourceLabel: String {
        switch task.source {
        case .manual: return "手动"
        case .dsh: return "DSH"
        case .codex: return "Codex"
        }
    }

    @ViewBuilder
    private var dateInfo: some View {
        if task.isCancelled {
            HStack(spacing: 4) {
                if task.outcomeNote?.isEmpty == false {
                    Image(systemName: "text.bubble")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .help(task.outcomeNote ?? "")
                }
                Text("废弃于 \(task.cancelledAt ?? now, formatter: Formatting.shortDate)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        } else if task.isCompleted, let completedAt = task.completedAt {
            HStack(spacing: 4) {
                if task.outcomeNote?.isEmpty == false {
                    Image(systemName: "text.bubble")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .help(task.outcomeNote ?? "")
                }
                Text("完成于 \(completedAt, formatter: Formatting.shortDate)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        } else if isOverdue {
            HStack(spacing: 4) {
                let days = TaskClassification.overdueDays(
                    plannedDate: task.plannedDate,
                    now: now,
                    dueDate: task.dueDate
                )
                Text("滞留 \(days) 天")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.amberAccent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.amberAccent.opacity(0.12), in: Capsule())
                // 超期理由指示：hover 看内容，点击编辑走右键菜单「编辑…」。
                if task.outcomeNote?.isEmpty == false {
                    Image(systemName: "text.bubble")
                        .font(.system(size: 9))
                        .foregroundStyle(Color.amberAccent)
                        .help(task.outcomeNote ?? "")
                }
            }
        } else if let remaining = TaskClassification.remainingDays(
            plannedDate: task.plannedDate,
            now: now,
            dueDate: task.dueDate
        ) {
            // 区间进行中：截止日今天到期显示“今天截止”，否则“剩 N 天”。
            Text(remaining == 0 ? "今天截止" : "剩 \(remaining) 天")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(remaining == 0 ? Color.amberAccent : .secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    (remaining == 0 ? Color.amberAccent : Color.primary).opacity(0.08),
                    in: Capsule()
                )
        } else {
            HStack(spacing: 4) {
                if task.outcomeNote?.isEmpty == false {
                    Image(systemName: "text.bubble")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .help(task.outcomeNote ?? "")
                }
                Text(task.plannedDate, formatter: Formatting.shortDate)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
