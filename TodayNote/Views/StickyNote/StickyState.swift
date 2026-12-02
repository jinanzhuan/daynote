import Foundation

/// 桌面便签的界面状态，桥接 TaskStore 与便签视图、面板控制器。
@MainActor
final class StickyState: ObservableObject {
    /// 历史未完成项默认最多展示的数量。
    static let overduePreviewLimit = 3

    let store: TaskStore

    /// “更多”展开后显示全部历史未完成项；收起便签时会被重置。
    @Published var isHistoryExpanded = false
    @Published var isQuickAddVisible = false
    @Published var quickAddText = ""

    var onCollapse: (() -> Void)?
    var onExpand: (() -> Void)?
    var onOpenMainWindow: (() -> Void)?
    var onOpenTask: ((UUID) -> Void)?
    /// 拖动悬浮图标：开始 / 更新位移 / 结束（结束后吸附到最近的屏幕边缘）。
    var onDragBegan: (() -> Void)?
    var onDragChanged: ((CGSize) -> Void)?
    var onDragEnded: (() -> Void)?

    init(store: TaskStore) {
        self.store = store
    }

    var overdueAll: [TaskItem] { store.overdueTasks }

    /// 默认展示的历史未完成项：按排序规则取最早 N 项。
    var overduePreview: [TaskItem] { Array(overdueAll.prefix(Self.overduePreviewLimit)) }

    var hiddenOverdueCount: Int { max(0, overdueAll.count - Self.overduePreviewLimit) }

    var todayTasks: [TaskItem] { store.todayTasks }

    var incompleteCount: Int { store.desktopIncompleteCount }

    func overdueDays(for task: TaskItem) -> Int {
        TaskClassification.overdueDays(
            plannedDate: task.plannedDate,
            now: store.now,
            dueDate: task.dueDate
        )
    }

    func complete(_ task: TaskItem) {
        _ = store.completeTask(id: task.id)
    }

    func showQuickAdd() {
        isQuickAddVisible = true
        quickAddText = ""
    }

    func cancelQuickAdd() {
        isQuickAddVisible = false
        quickAddText = ""
    }

    func submitQuickAdd() {
        _ = store.addTask(title: quickAddText)
        cancelQuickAdd()
    }

    func openTask(_ task: TaskItem) {
        onOpenTask?(task.id)
    }

    func openMainWindow() {
        onOpenMainWindow?()
    }
}
