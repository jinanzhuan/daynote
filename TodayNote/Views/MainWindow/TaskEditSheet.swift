import SwiftUI

/// 添加 / 编辑任务的表单。existingTask 为 nil 表示新建。
struct TaskEditSheet: View {
    let store: TaskStore
    let existingTask: TaskItem?

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var notes = ""
    @State private var plannedDate = Date()
    @State private var loadedOnce = false
    @State private var deletionConfirmed = false

    var body: some View {
        VStack(spacing: 16) {
            Text(existingTask == nil ? "添加任务" : "编辑任务")
                .font(.headline)

            Form {
                TextField("标题", text: $title)
                TextField("备注（可选）", text: $notes, axis: .vertical)
                    .lineLimit(2...4)
                DatePicker("计划日期", selection: $plannedDate, displayedComponents: .date)
                if let task = existingTask {
                    LabeledContent("来源", value: sourceLabel(task.source))
                    LabeledContent("创建于", value: task.createdAt.formatted(date: .abbreviated, time: .shortened))
                    if task.isCompleted, let completedAt = task.completedAt {
                        LabeledContent("完成于", value: completedAt.formatted(date: .abbreviated, time: .shortened))
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                if existingTask != nil {
                    Button(deletionConfirmed ? "确认删除" : "删除…", role: .destructive) {
                        deleteTask()
                    }
                }
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(existingTask == nil ? "添加" : "保存") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 460)
        .onAppear(perform: load)
    }

    private func load() {
        guard !loadedOnce else { return }
        loadedOnce = true
        if let task = existingTask {
            title = task.title
            notes = task.notes
            plannedDate = task.plannedDate
        } else {
            plannedDate = store.now
        }
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }
        if let task = existingTask {
            _ = store.updateTask(id: task.id, title: trimmedTitle, notes: notes, plannedDate: plannedDate)
        } else {
            _ = store.addTask(title: trimmedTitle, notes: notes, plannedDate: plannedDate)
        }
        dismiss()
    }

    private func deleteTask() {
        guard let task = existingTask else { return }
        if !deletionConfirmed {
            deletionConfirmed = true
            return
        }
        _ = store.deleteTask(id: task.id)
        dismiss()
    }

    private func sourceLabel(_ source: TaskSource) -> String {
        switch source {
        case .manual: return "手动"
        case .dsh: return "DSH"
        case .codex: return "Codex"
        }
    }
}
