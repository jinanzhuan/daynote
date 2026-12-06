import SwiftUI

/// 废弃任务的确认小表单：展示任务与超期天数，理由可选填。
/// 理由同时充当「超期理由」的记录载体——写不写都不影响废弃动作本身。
struct CancelTaskSheet: View {
    let store: TaskStore
    let task: TaskItem

    @Environment(\.dismiss) private var dismiss
    @State private var note = ""
    @State private var loadedOnce = false

    var body: some View {
        VStack(spacing: 16) {
            Text("废弃任务")
                .font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                Text(task.title)
                    .font(.system(size: 13, weight: .medium))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 6))

            Form {
                TextField("理由（可选）：为什么放弃 / 为什么没做成", text: $note, axis: .vertical)
                    .lineLimit(2...4)
            }
            .formStyle(.grouped)

            Text("废弃后任务从待办与便签中移出，保留在「已废弃」归档中，可随时重新打开。")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("废弃", role: .destructive) { cancel() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 420)
        .onAppear(perform: load)
    }

    private var subtitle: String {
        let days = TaskClassification.overdueDays(
            plannedDate: task.plannedDate,
            now: store.now,
            dueDate: task.dueDate
        )
        let dateText = Formatting.shortDate.string(from: task.plannedDate)
        if days > 0 {
            return "已超期 \(days) 天 · 计划于 \(dateText)"
        }
        return "计划于 \(dateText)"
    }

    private func load() {
        guard !loadedOnce else { return }
        loadedOnce = true
        note = task.outcomeNote ?? ""
    }

    private func cancel() {
        _ = store.cancelTask(id: task.id, note: note)
        dismiss()
    }
}
