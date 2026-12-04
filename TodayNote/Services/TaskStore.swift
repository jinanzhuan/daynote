import Combine
import Foundation
import SwiftData

/// 任务的统一读写入口。所有进程（含 MCP 适配器）都经由 App 写入数据库。
@MainActor
final class TaskStore: ObservableObject {
    /// 当前时间。跨天或系统唤醒时更新，所有分类随之重新计算。
    /// 测试中直接赋值以模拟跨天和休眠恢复。
    @Published var now = Date()
    @Published private(set) var tasks: [TaskItem] = []

    /// 软删除任务的保留时长，超过后由清理逻辑真正删除。
    static let purgeInterval: TimeInterval = 30 * 24 * 3600

    private let container: ModelContainer
    private let context: ModelContext
    private var dayMonitor: DayMonitor?

    static var storeURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("TodayNote", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("store.sqlite")
    }

    init(inMemory: Bool = false, withDayMonitor: Bool = true) {
        let configuration = inMemory
            ? ModelConfiguration(isStoredInMemoryOnly: true)
            : ModelConfiguration(url: Self.storeURL)
        do {
            container = try ModelContainer(for: TaskItem.self, configurations: configuration)
        } catch {
            NSLog("TodayNote: 打开本地数据库失败，降级为内存库：\(error)")
            container = try! ModelContainer(
                for: TaskItem.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
        }
        context = ModelContext(container)
        reload()
        purgeExpiredDeleted()
        if withDayMonitor {
            dayMonitor = DayMonitor { [weak self] in self?.handleDayChange() }
        }
    }

    // MARK: - 分类查询

    var todayTasks: [TaskItem] {
        tasks
            .filter { category(of: $0) == .today }
            .sorted { $0.sortOrder != $1.sortOrder ? $0.sortOrder < $1.sortOrder : $0.createdAt < $1.createdAt }
    }

    var overdueTasks: [TaskItem] {
        tasks.filter { category(of: $0) == .overdue }.sortedByPlanOrder()
    }

    var futureTasks: [TaskItem] {
        tasks.filter { category(of: $0) == .future }.sortedByPlanOrder()
    }

    /// 已完成归档（不含已废弃——废弃与完成是两种结局，分别归档）。
    var completedTasks: [TaskItem] {
        tasks.filter { $0.isCompleted && !$0.isCancelled }.sortedForCompleted()
    }

    /// 已废弃（放弃、不再做）的归档区，按废弃时间倒序。
    var cancelledTasks: [TaskItem] {
        tasks.filter(\.isCancelled).sortedForCancelled()
    }

    /// 今日已完成：计划日期是今天且已完成，按完成时间倒序。
    /// 「今天」页与「已完成」页的口径不同——这里只含今天计划且今天完成的项。
    var todayCompletedTasks: [TaskItem] {
        let today = TaskClassification.plannedDay(of: now)
        return tasks
            .filter { task in
                task.isCompleted
                    && !task.isCancelled
                    && TaskClassification.isSameDay(task.plannedDate, today)
            }
            .sortedForCompleted()
    }

    /// 桌面便签展示的未完成数 = 今日 + 此前待办。
    var desktopIncompleteCount: Int { todayTasks.count + overdueTasks.count }

    var overdueCount: Int { overdueTasks.count }

    /// “全部任务”视图：未完成按计划顺序在前，已完成与已废弃按各自时间倒序在后。
    var allTasksForOverview: [TaskItem] {
        tasks.filter { category(of: $0) == .today || category(of: $0) == .overdue || category(of: $0) == .future }.sortedByPlanOrder()
            + tasks.filter { $0.isCompleted && !$0.isCancelled }.sortedForCompleted()
            + tasks.filter(\.isCancelled).sortedForCancelled()
    }

    /// 批量导入（来自 JSON / Markdown），返回成功插入的数量。
    @discardableResult
    func importTasks(_ parsed: [ImportExportService.ParsedTask]) -> Int {
        var inserted = 0
        for item in parsed {
            guard let task = addTask(
                title: item.title,
                notes: item.notes,
                plannedDate: item.plannedDate,
                dueDate: item.dueDate,
                source: item.source
            ) else { continue }
            // 结局信息（废弃状态与理由）随导入保留。
            if let outcome = item.outcome {
                task.outcome = outcome
                task.outcomeNote = item.outcomeNote
                task.cancelledAt = item.cancelledAt ?? Date()
            } else if let note = item.outcomeNote, !note.isEmpty {
                task.outcomeNote = note
            }
            if item.isCompleted {
                _ = completeTask(id: task.id)
            }
            inserted += 1
        }
        return inserted
    }

    /// 主窗口拖拽排序：把列表顺序写回 sortOrder。
    func applyManualOrder(_ ordered: [TaskItem]) {
        var changed = false
        for (index, task) in ordered.enumerated() where task.sortOrder != index {
            task.sortOrder = index
            task.updatedAt = Date()
            changed = true
        }
        guard changed else { return }
        saveAndReload()
    }

    func find(id: UUID) -> TaskItem? {
        tasks.first { $0.id == id }
    }

    private func category(of task: TaskItem) -> TaskCategory {
        TaskClassification.category(
            isCompleted: task.isCompleted,
            plannedDate: task.plannedDate,
            now: now,
            dueDate: task.dueDate,
            isCancelled: task.isCancelled
        )
    }

    // MARK: - 写操作

    /// 添加任务。日期省略时归入今天；标题为空则拒绝。
    /// dueDate 省略时为单日任务；早于计划日时会被抬平到计划日。
    @discardableResult
    func addTask(
        title: String,
        notes: String = "",
        plannedDate: Date? = nil,
        dueDate: Date? = nil,
        source: TaskSource = .manual
    ) -> TaskItem? {
        addTask(title: title, notes: notes, plannedDate: plannedDate, dueDate: dueDate, sourceRaw: source.rawValue)
    }

    /// 供本地 API 使用：来源保留原始字符串，未知来源显示为手动。
    @discardableResult
    func addTask(
        title: String,
        notes: String = "",
        plannedDate: Date? = nil,
        dueDate: Date? = nil,
        sourceRaw: String
    ) -> TaskItem? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let day = TaskClassification.plannedDay(of: plannedDate ?? now)
        let task = TaskItem(
            title: trimmed,
            notes: notes,
            plannedDate: day,
            dueDate: dueDate,
            sortOrder: nextSortOrder(for: day),
            source: .manual
        )
        let normalized = sourceRaw.trimmingCharacters(in: .whitespaces).lowercased()
        task.sourceRaw = normalized.isEmpty ? TaskSource.manual.rawValue : normalized
        context.insert(task)
        saveAndReload()
        return task
    }

    /// 修改标题、备注或计划日期区间。
    /// 改计划日时截止日不动（期限语义）；截止日被越过则抬平到新计划日，保证不倒挂。
    @discardableResult
    func updateTask(
        id: UUID,
        title: String? = nil,
        notes: String? = nil,
        plannedDate: Date? = nil,
        dueDate: Date?? = nil
    ) -> TaskItem? {
        guard let task = find(id: id) else { return nil }
        if let title {
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            task.title = trimmed
        }
        if let notes { task.notes = notes }
        if let plannedDate {
            task.plannedDate = TaskClassification.plannedDay(of: plannedDate)
            // 开始日越过已设置的截止日时，把截止日抬平，避免区间倒挂。
            if let due = task.dueDate, due < task.plannedDate {
                task.dueDate = task.plannedDate
            }
        }
        // 双层 Optional：外层区分“未提供”，内层 nil 表示清除截止日。
        if let newDue = dueDate {
            task.dueDate = newDue.map { TaskClassification.plannedDay(of: $0) }
        }
        task.updatedAt = Date()
        saveAndReload()
        return task
    }

    /// 将任务改期到今天。
    @discardableResult
    func rescheduleToToday(id: UUID) -> TaskItem? {
        updateTask(id: id, plannedDate: now)
    }

    @discardableResult
    func completeTask(id: UUID) -> TaskItem? {
        guard let task = find(id: id) else { return nil }
        guard !task.isCompleted else { return task }
        task.isCompleted = true
        task.completedAt = Date()
        task.updatedAt = Date()
        saveAndReload()
        return task
    }

    /// 重新打开任务。保留原计划日期，改期由 updateTask 显式完成。
    /// 同时清除废弃结局（重新打开已废弃任务 = 恢复为待办）。
    @discardableResult
    func reopenTask(id: UUID) -> TaskItem? {
        guard let task = find(id: id) else { return nil }
        task.isCompleted = false
        task.completedAt = nil
        task.outcome = nil
        task.outcomeNote = nil
        task.cancelledAt = nil
        task.updatedAt = Date()
        saveAndReload()
        return task
    }

    /// 废弃任务（放弃、不再做）。理由可空；已完成的任务不能废弃（先重开）。
    @discardableResult
    func cancelTask(id: UUID, note: String? = nil) -> TaskItem? {
        guard let task = find(id: id) else { return nil }
        guard !task.isCompleted else { return nil }
        task.outcome = .cancelled
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        task.outcomeNote = trimmed?.isEmpty == true ? nil : trimmed
        task.cancelledAt = Date()
        task.updatedAt = Date()
        saveAndReload()
        return task
    }

    /// 更新超期/结局理由（不改变任务状态）。传 nil 或空白清除理由。
    @discardableResult
    func updateOutcomeNote(id: UUID, note: String?) -> TaskItem? {
        guard let task = find(id: id) else { return nil }
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        task.outcomeNote = trimmed?.isEmpty == true ? nil : trimmed
        task.updatedAt = Date()
        saveAndReload()
        return task
    }

    /// 软删除：任务保留在库中以便撤销，超过保留期后清理。
    @discardableResult
    func deleteTask(id: UUID) -> TaskItem? {
        guard let task = find(id: id) else { return nil }
        task.deletedAt = Date()
        task.updatedAt = Date()
        saveAndReload()
        return task
    }

    @discardableResult
    func restoreTask(id: UUID) -> TaskItem? {
        guard let task = fetchAny(id: id) else { return nil }
        task.deletedAt = nil
        task.updatedAt = Date()
        saveAndReload()
        return task
    }

    /// 真正删除超过保留期的软删除任务。
    func purgeExpiredDeleted(asOf now: Date = Date()) {
        let all = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let expired = all.filter { task in
            guard let deletedAt = task.deletedAt else { return false }
            return deletedAt.addingTimeInterval(Self.purgeInterval) < now
        }
        guard !expired.isEmpty else { return }
        for task in expired { context.delete(task) }
        try? context.save()
        reload()
    }

    func handleDayChange() {
        now = Date()
        reload()
        purgeExpiredDeleted()
    }

    #if DEBUG
    /// 测试辅助：查找包含已软删除在内的任意任务。
    func fetchAnyForTesting(id: UUID) -> TaskItem? {
        fetchAny(id: id)
    }
    #endif

    // MARK: - 内部

    private func nextSortOrder(for day: Date) -> Int {
        let sameDay = tasks.filter { TaskClassification.isSameDay($0.plannedDate, day) }
        return (sameDay.map(\.sortOrder).max() ?? -1) + 1
    }

    private func fetchAny(id: UUID) -> TaskItem? {
        var descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private func reload() {
        let descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate { $0.deletedAt == nil })
        tasks = (try? context.fetch(descriptor)) ?? []
    }

    private func saveAndReload() {
        try? context.save()
        reload()
    }
}
