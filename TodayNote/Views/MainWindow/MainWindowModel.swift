import Foundation

/// 主窗口的界面状态：当前分区、编辑表单、删除撤销提示。
@MainActor
final class MainWindowModel: ObservableObject {
    enum Section: String, CaseIterable, Identifiable {
        case today
        case overdue
        case future
        case completed
        case cancelled
        case all
        case search

        var id: String { rawValue }

        var title: String {
            switch self {
            case .today: return "今天"
            case .overdue: return "历史未完成"
            case .future: return "未来"
            case .completed: return "已完成"
            case .cancelled: return "已废弃"
            case .all: return "全部任务"
            case .search: return "搜索"
            }
        }

        var systemImage: String {
            switch self {
            case .today: return "sun.max"
            case .overdue: return "clock.badge.exclamationmark"
            case .future: return "calendar"
            case .completed: return "checkmark.circle"
            case .cancelled: return "xmark.circle"
            case .all: return "tray.full"
            case .search: return "magnifyingglass"
            }
        }
    }

    struct Toast: Identifiable, Equatable {
        let id = UUID()
        let taskID: UUID
        let message: String
    }

    @Published var section: Section = .today
    @Published var editingTask: TaskItem?
    /// 待废弃确认的任务（弹出 CancelTaskSheet）。
    @Published var cancellingTask: TaskItem?
    @Published var isAdding = false
    @Published var toast: Toast?
    /// 导入结果等一次性提示。
    @Published var importResultMessage: String?

    /// 从便签点击任务文字：定位为打开该任务的编辑表单。
    func openTask(id: UUID, store: TaskStore) {
        guard let task = store.find(id: id) else { return }
        editingTask = task
    }

    func confirmDelete(_ task: TaskItem, store: TaskStore) {
        guard store.deleteTask(id: task.id) != nil else { return }
        toast = Toast(taskID: task.id, message: "已删除「\(task.title)」")
    }

    func undoToast(store: TaskStore) {
        if let toast {
            store.restoreTask(id: toast.taskID)
        }
        toast = nil
    }

    func clearToast(id: UUID) {
        if toast?.id == id {
            toast = nil
        }
    }
}
