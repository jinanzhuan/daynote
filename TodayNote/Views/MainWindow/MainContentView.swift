import SwiftUI

/// 主窗口：侧栏六个视图 + 任务列表 + 编辑表单 + 撤销提示。
struct MainContentView: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var model: MainWindowModel

    var body: some View {
        // 不用 NavigationSplitView：它在 macOS 会给 detail 区注入系统工具栏，
        // 该工具栏会覆盖内容区顶部，表现为列表首行被整行盖住。
        // HSplitView 是纯布局容器，不引入任何系统栏。
        HSplitView {
            List(selection: $model.section) {
                ForEach(MainWindowModel.Section.allCases) { section in
                    Label(section.title, systemImage: section.systemImage)
                        .badge(badgeText(for: section))
                        .tag(section)
                }
                Section {
                    HStack(spacing: 10) {
                        Menu {
                            Button("导出 JSON") {
                                _ = ImportExportService.runExportJSON(store: store)
                            }
                            Button("导出 Markdown") {
                                _ = ImportExportService.runExportMarkdown(store: store)
                            }
                        } label: {
                            Label("导出", systemImage: "square.and.arrow.up")
                        }
                        Menu {
                            Button("从 JSON / Markdown 导入…") {
                                importTasks()
                            }
                        } label: {
                            Label("导入", systemImage: "square.and.arrow.down")
                        }
                        Spacer()
                        Button {
                            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                        } label: {
                            Image(systemName: "gearshape")
                        }
                        .buttonStyle(.plain)
                        .help("设置")
                    }
                    .font(.system(size: 12))
                }
            }
            .listStyle(.sidebar)
            .frame(minWidth: 190, idealWidth: 200, maxWidth: 320)
            detail
                .frame(minWidth: 480)
        }
        .overlay(alignment: .bottom) { toastOverlay }
        .animation(.spring(duration: 0.3), value: model.toast)
        .sheet(item: $model.editingTask) { task in
            TaskEditSheet(store: store, existingTask: task)
        }
        .sheet(item: $model.cancellingTask) { task in
            CancelTaskSheet(store: store, task: task)
        }
        .sheet(isPresented: $model.isAdding) {
            TaskEditSheet(store: store, existingTask: nil)
        }
        .alert(
            "导入完成",
            isPresented: Binding(
                get: { model.importResultMessage != nil },
                set: { if !$0 { model.importResultMessage = nil } }
            )
        ) {
            Button("好") { model.importResultMessage = nil }
        } message: {
            Text(model.importResultMessage ?? "")
        }
        .appAppearance()
        .frame(minWidth: 760, minHeight: 500)
    }

    private func importTasks() {
        if let count = ImportExportService.runImport(store: store) {
            model.importResultMessage = "已导入 \(count) 项任务。"
        } else {
            model.importResultMessage = "导入失败：文件无法解析为任务。"
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch model.section {
        case .today:
            TaskSectionView(
                store: store,
                model: model,
                title: "今天",
                tasks: store.todayTasks,
                supportsReorder: true,
                showsAddButton: true,
                showsTodayCompleted: true
            )
        case .overdue:
            TaskSectionView(
                store: store,
                model: model,
                title: "历史未完成",
                tasks: store.overdueTasks,
                subtitle: "按计划日期正序，最久未完成的优先"
            )
        case .future:
            TaskSectionView(
                store: store,
                model: model,
                title: "未来",
                tasks: store.futureTasks,
                showsAddButton: true
            )
        case .completed:
            TaskSectionView(
                store: store,
                model: model,
                title: "已完成",
                tasks: store.completedTasks,
                subtitle: "按完成时间倒序"
            )
        case .cancelled:
            TaskSectionView(
                store: store,
                model: model,
                title: "已废弃",
                tasks: store.cancelledTasks,
                subtitle: "放弃的任务归档于此，可随时重新打开；按废弃时间倒序"
            )
        case .all:
            TaskSectionView(
                store: store,
                model: model,
                title: "全部任务",
                tasks: store.allTasksForOverview,
                showsAddButton: true
            )
        case .search:
            SearchView(store: store, model: model)
        }
    }

    @ViewBuilder
    private var toastOverlay: some View {
        if let toast = model.toast {
            HStack(spacing: 12) {
                Text(toast.message)
                    .font(.system(size: 12))
                    .lineLimit(1)
                Button("撤销") {
                    model.undoToast(store: store)
                }
                .buttonStyle(.link)
                .font(.system(size: 12, weight: .semibold))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1)))
            .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
            .padding(.bottom, 18)
            .task {
                try? await Task.sleep(nanoseconds: 6_000_000_000)
                model.clearToast(id: toast.id)
            }
        }
    }

    private func badgeText(for section: MainWindowModel.Section) -> String? {
        let count: Int?
        switch section {
        case .today: count = store.todayTasks.count
        case .overdue: count = store.overdueCount
        case .future: count = store.futureTasks.count
        case .completed: count = store.completedTasks.count
        case .cancelled: count = store.cancelledTasks.count
        case .all: count = store.tasks.count
        case .search: count = nil
        }
        return count.map(String.init)
    }
}
