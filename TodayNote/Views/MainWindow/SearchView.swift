import SwiftUI

/// 搜索视图：按标题、备注、计划日期和完成日期检索未完成与已完成历史。
struct SearchView: View {
    let store: TaskStore
    let model: MainWindowModel
    @State private var query = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜索标题、备注或日期（如 2026-10-29、10月29日）", text: $query)
                    .textFieldStyle(.plain)
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
            .padding(16)

            let results = searchResults(query: query)

            if results.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 28))
                        .foregroundStyle(.tertiary)
                    Text(query.isEmpty ? "输入关键词开始搜索" : "没有匹配的任务")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    Text("共 \(results.count) 项")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .listRowSeparator(.hidden)
                    ForEach(results) { task in
                        TaskListRow(
                            task: task,
                            now: store.now,
                            onToggle: {
                                if task.isCompleted {
                                    _ = store.reopenTask(id: task.id)
                                } else {
                                    _ = store.completeTask(id: task.id)
                                }
                            },
                            onEdit: { model.editingTask = task },
                            onDelete: { model.confirmDelete(task, store: store) },
                            onRescheduleToday: { _ = store.rescheduleToToday(id: task.id) },
                            onCancel: { model.cancellingTask = task }
                        )
                    }
                }
                .listStyle(.inset)
            }
        }
        .toolbar(.hidden, for: .automatic)
    }

    private func searchResults(query rawQuery: String) -> [TaskItem] {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let lowercased = trimmed.lowercased()
        let dayFilter = Formatting.parseFlexibleDate(trimmed)

        return store.tasks.filter { task in
            let textMatch = task.title.lowercased().contains(lowercased)
                || task.notes.lowercased().contains(lowercased)
            let dateMatch: Bool
            if let day = dayFilter {
                dateMatch = TaskClassification.isSameDay(task.plannedDate, day)
                    || (task.completedAt.map { TaskClassification.isSameDay($0, day) } ?? false)
            } else {
                dateMatch = false
            }
            return textMatch || dateMatch
        }
        .sortedByPlanOrder()
    }
}
