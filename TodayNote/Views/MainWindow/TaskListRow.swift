import SwiftUI

/// 主窗口的任务行：完成切换、信息展示、右键菜单操作。
struct TaskListRow: View {
    let task: TaskItem
    let now: Date
    var onToggle: () -> Void
    var onEdit: () -> Void
    var onDelete: () -> Void
    var onRescheduleToday: () -> Void

    private var isOverdue: Bool {
        TaskClassification.category(
            isCompleted: task.isCompleted,
            plannedDate: task.plannedDate,
            now: now,
            dueDate: task.dueDate
        ) == .overdue
    }

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(task.isCompleted ? Color.green : (isOverdue ? Color.amberAccent : Color.secondary))
            }
            .buttonStyle(.plain)
            .help(task.isCompleted ? "重新打开" : "完成任务")

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 13, weight: .medium))
                    .strikethrough(task.isCompleted)
                    .foregroundStyle(task.isCompleted ? Color.secondary : Color.primary)
                if !task.notes.isEmpty {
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
        .contextMenu {
            if task.isCompleted {
                Button("重新打开") { onToggle() }
            } else {
                Button("完成") { onToggle() }
                if isOverdue {
                    Button("改期到今天") { onRescheduleToday() }
                }
            }
            Button("编辑…") { onEdit() }
            Divider()
            Button("删除", role: .destructive) { onDelete() }
        }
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
        if task.isCompleted, let completedAt = task.completedAt {
            Text("完成于 \(completedAt, formatter: Formatting.shortDate)")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        } else if isOverdue {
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
            Text(task.plannedDate, formatter: Formatting.shortDate)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }
}
