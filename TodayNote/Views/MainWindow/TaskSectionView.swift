import SwiftUI

/// 主窗口中的任务分区列表。
struct TaskSectionView: View {
    let store: TaskStore
    let model: MainWindowModel
    let title: String
    let tasks: [TaskItem]
    var subtitle: String?
    var supportsReorder = false
    var showsAddButton = false
    /// 「今天」页额外展示今日已完成项。
    var showsTodayCompleted = false

    var body: some View {
        list
    }

    private var list: some View {
        // 用 VStack 明确分层，而不是 safeAreaInset：
        // safeAreaInset 与 navigationTitle 组合时高度计算不稳，
        // 会让说明条压住 List 首行几个像素（表现为首项"微微被遮挡"）。
        VStack(spacing: 0) {
            headerBar
            Divider()
            List {
                listContent
            }
            .listStyle(.inset)
        }
    }

    /// 顶部说明条：不透明底色，避免半透明材质让下方内容透出。
    @ViewBuilder
    private var headerBar: some View {
        HStack(spacing: 12) {
            Text(subtitle ?? sectionHint)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            if showsAddButton {
                Button {
                    model.isAdding = true
                } label: {
                    Label("添加任务", systemImage: "plus")
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 30)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var sectionHint: String {
        title == "已完成" ? "按完成时间倒序" : "共 \(tasks.count) 项"
    }

@ViewBuilder
    private var listContent: some View {
        if tasks.isEmpty && !(showsTodayCompleted && !store.todayCompletedTasks.isEmpty) {
            emptyState
                .listRowSeparator(.hidden)
        }
        ForEach(tasks) { task in
            TaskListRow(
                task: task,
                now: store.now,
                onToggle: { toggle(task) },
                onEdit: { model.editingTask = task },
                onDelete: { model.confirmDelete(task, store: store) },
                onRescheduleToday: { _ = store.rescheduleToToday(id: task.id) },
                onCancel: { model.cancellingTask = task }
            )
        }
        .onMove(perform: supportsReorder ? { offsets, newOffset in
            moveTasks(from: offsets, to: newOffset)
        } : nil)

        // 「今天」页额外展示今日已完成项，与未完成项区分开。
        if showsTodayCompleted, !store.todayCompletedTasks.isEmpty {
            Section {
                ForEach(store.todayCompletedTasks) { task in
                    TaskListRow(
                        task: task,
                        now: store.now,
                        onToggle: { toggle(task) },
                        onEdit: { model.editingTask = task },
                        onDelete: { model.confirmDelete(task, store: store) },
                        onRescheduleToday: { _ = store.rescheduleToToday(id: task.id) },
                        onCancel: { model.cancellingTask = task }
                    )
                }
            } header: {
                HStack(spacing: 6) {
                    Text("今日已完成")
                    Text("\(store.todayCompletedTasks.count)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .font(.callout.weight(.semibold))
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("暂无任务")
                .font(.headline)
            Text(emptyHint)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var emptyHint: String {
        if showsAddButton {
            return "点击工具栏 + 添加任务"
        }
        return title == "已完成" ? "完成的任务会出现在这里" : "这个分区目前没有内容"
    }

    private func toggle(_ task: TaskItem) {
        if task.isCompleted {
            _ = store.reopenTask(id: task.id)
        } else {
            _ = store.completeTask(id: task.id)
        }
    }

    private func moveTasks(from offsets: IndexSet, to newOffset: Int) {
        var reordered = tasks
        reordered.move(fromOffsets: offsets, toOffset: newOffset)
        store.applyManualOrder(reordered)
    }
}
