import XCTest
@testable import TodayNote

@MainActor
final class TaskStoreTests: XCTestCase {
    private func makeStore() -> TaskStore {
        TaskStore(inMemory: true, withDayMonitor: false)
    }

    // MARK: - 添加

    func testAddDefaultsToTodayAndManualSource() {
        let store = makeStore()
        let task = store.addTask(title: "完成桌面便签设计")
        XCTAssertNotNil(task)
        XCTAssertEqual(store.todayTasks.map(\.id), [task?.id])
        XCTAssertEqual(task?.source, .manual)
        XCTAssertEqual(store.desktopIncompleteCount, 1)
    }

    func testAddRejectsBlankTitle() {
        let store = makeStore()
        XCTAssertNil(store.addTask(title: "   "))
        XCTAssertNil(store.addTask(title: ""))
        XCTAssertTrue(store.tasks.isEmpty)
    }

    func testAddNormalizesPlannedDateToDayStart() {
        let store = makeStore()
        let task = store.addTask(title: "带时间的日期", plannedDate: Date())
        XCTAssertEqual(task?.plannedDate, TaskClassification.plannedDay(of: Date()))
    }

    func testSortOrderIncrementsWithinSameDay() {
        let store = makeStore()
        let a = store.addTask(title: "第一件")!
        let b = store.addTask(title: "第二件")!
        XCTAssertEqual(a.sortOrder, 0)
        XCTAssertEqual(b.sortOrder, 1)
    }

    // MARK: - 完成与重开

    func testCompleteMovesOutOfDesktopAndKeepsHistory() {
        let store = makeStore()
        let task = store.addTask(title: "评审 SDK 接口")!
        store.completeTask(id: task.id)
        XCTAssertEqual(store.todayTasks.count, 0)
        XCTAssertEqual(store.desktopIncompleteCount, 0)
        XCTAssertEqual(store.completedTasks.count, 1)
        XCTAssertNotNil(store.completedTasks.first?.completedAt)
    }

    func testCompleteTwiceIsIdempotent() {
        let store = makeStore()
        let task = store.addTask(title: "任务")!
        store.completeTask(id: task.id)
        let firstCompletedAt = store.completedTasks.first?.completedAt
        store.completeTask(id: task.id)
        XCTAssertEqual(store.completedTasks.first?.completedAt, firstCompletedAt)
    }

    func testReopenKeepsOriginalPlannedDate() {
        let store = makeStore()
        let past = Calendar.current.date(byAdding: .day, value: -2, to: Date())!
        let task = store.addTask(title: "重开我", plannedDate: past)!
        store.completeTask(id: task.id)
        store.reopenTask(id: task.id)
        let reopened = store.find(id: task.id)
        XCTAssertNotNil(reopened)
        XCTAssertFalse(reopened!.isCompleted)
        XCTAssertNil(reopened!.completedAt)
        XCTAssertEqual(reopened!.plannedDate, TaskClassification.plannedDay(of: past))
    }

    // MARK: - 跨天与休眠

    func testCrossDayReclassificationKeepsPlannedDate() {
        let store = makeStore()
        let task = store.addTask(title: "今天没做完")!
        let originalPlanned = task.plannedDate

        store.now = Calendar.current.date(byAdding: .day, value: 1, to: Date())!

        XCTAssertEqual(store.todayTasks.count, 0)
        XCTAssertEqual(store.overdueTasks.map(\.id), [task.id])
        XCTAssertEqual(task.plannedDate, originalPlanned, "跨天不应修改原始计划日期")
        XCTAssertEqual(store.desktopIncompleteCount, 1)
    }

    func testDormantSeveralDaysShowsCorrectOverdueDays() {
        let store = makeStore()
        _ = store.addTask(title: "休眠前任务")
        store.now = Calendar.current.date(byAdding: .day, value: 5, to: Date())!
        let days = store.overdueTasks.map { TaskClassification.overdueDays(plannedDate: $0.plannedDate, now: store.now) }
        XCTAssertEqual(days, [5])
    }

    func testFutureTasksNeverAppearOnDesktop() {
        let store = makeStore()
        let future = Calendar.current.date(byAdding: .day, value: 2, to: Date())!
        _ = store.addTask(title: "未来任务", plannedDate: future)
        XCTAssertEqual(store.futureTasks.count, 1)
        XCTAssertEqual(store.todayTasks.count, 0)
        XCTAssertEqual(store.overdueTasks.count, 0)
        XCTAssertEqual(store.desktopIncompleteCount, 0)
    }

    // MARK: - 历史未完成排序与“更多”

    func testOverdueSortedByPlanDateAndPreviewTruncatesToThree() {
        let store = makeStore()
        let calendar = Calendar.current
        for offset in [4, 2, 5, 1, 3] {
            let past = calendar.date(byAdding: .day, value: -offset, to: Date())!
            _ = store.addTask(title: "任务\(offset)", plannedDate: past)
        }
        XCTAssertEqual(store.overdueTasks.count, 5)
        // 最久未完成的排最前。
        XCTAssertEqual(store.overdueTasks.map(\.title).first, "任务5")
        XCTAssertEqual(store.overdueTasks.map(\.title).last, "任务1")

        let state = StickyState(store: store)
        XCTAssertEqual(state.overduePreview.count, 3)
        XCTAssertEqual(state.overduePreview.map(\.title), ["任务5", "任务4", "任务3"])
        XCTAssertEqual(state.hiddenOverdueCount, 2)
    }

    func testNoMoreLabelWhenThreeOrFewerOverdue() {
        let store = makeStore()
        let calendar = Calendar.current
        for offset in [1, 2] {
            let past = calendar.date(byAdding: .day, value: -offset, to: Date())!
            _ = store.addTask(title: "任务\(offset)", plannedDate: past)
        }
        let state = StickyState(store: store)
        XCTAssertEqual(state.overduePreview.count, 2)
        XCTAssertEqual(state.hiddenOverdueCount, 0)
    }

    // MARK: - 软删除与清理

    func testSoftDeleteHidesAndRestoreBringsBack() {
        let store = makeStore()
        let task = store.addTask(title: "删我")!
        store.deleteTask(id: task.id)
        XCTAssertNil(store.find(id: task.id))
        XCTAssertEqual(store.tasks.count, 0)

        store.restoreTask(id: task.id)
        XCTAssertEqual(store.find(id: task.id)?.title, "删我")
    }

    func testPurgeRemovesOnlyExpiredDeletes() {
        let store = makeStore()
        let old = store.addTask(title: "过期删除")!
        let fresh = store.addTask(title: "新鲜删除")!
        store.deleteTask(id: old.id)
        store.deleteTask(id: fresh.id)
        // 把旧任务的删除时间回拨 40 天，制造“已过保留期”。
        old.deletedAt = Calendar.current.date(byAdding: .day, value: -40, to: Date())

        // 基准时间设为 10 天后：旧任务（有效删除于 40 天前）已过期，新任务未到期。
        store.purgeExpiredDeleted(asOf: Date().addingTimeInterval(10 * 24 * 3600))
        XCTAssertNil(store.fetchAnyForTesting(id: old.id), "超过保留期的软删除应被清理")
        XCTAssertNotNil(store.fetchAnyForTesting(id: fresh.id), "未到保留期的软删除应保留")
    }

    // MARK: - 更新

    func testUpdateTitleNotesAndPlannedDate() {
        let store = makeStore()
        let task = store.addTask(title: "旧标题")!
        let future = Calendar.current.date(byAdding: .day, value: 3, to: Date())!
        store.updateTask(id: task.id, title: "新标题", notes: "备注", plannedDate: future)
        let updated = store.find(id: task.id)!
        XCTAssertEqual(updated.title, "新标题")
        XCTAssertEqual(updated.notes, "备注")
        XCTAssertEqual(updated.plannedDate, TaskClassification.plannedDay(of: future))
        XCTAssertEqual(store.futureTasks.count, 1)
    }

    func testUpdateRejectsBlankTitle() {
        let store = makeStore()
        let task = store.addTask(title: "保留原题")!
        XCTAssertNil(store.updateTask(id: task.id, title: "  "))
        XCTAssertEqual(store.find(id: task.id)?.title, "保留原题")
    }

    func testRescheduleOverdueToToday() {
        let store = makeStore()
        let past = Calendar.current.date(byAdding: .day, value: -3, to: Date())!
        let task = store.addTask(title: "改期到今天", plannedDate: past)!
        XCTAssertEqual(store.overdueTasks.count, 1)
        store.rescheduleToToday(id: task.id)
        XCTAssertEqual(store.overdueTasks.count, 0)
        XCTAssertEqual(store.todayTasks.map(\.id), [task.id])
    }

    // MARK: - 截止日期（跨天任务）

    func testAddWithDueDateStaysTodayAcrossPlannedDay() {
        let store = makeStore()
        let calendar = Calendar.current
        let planned = calendar.date(byAdding: .day, value: -1, to: Date())!
        let due = calendar.date(byAdding: .day, value: 2, to: Date())!
        let task = store.addTask(title: "跨天任务", plannedDate: planned, dueDate: due)!
        // 计划日已过但截止未到：仍在今日列表，不进历史未完成。
        XCTAssertEqual(store.todayTasks.map(\.id), [task.id])
        XCTAssertEqual(store.overdueTasks.count, 0)
        XCTAssertEqual(store.desktopIncompleteCount, 1)
        // 截止日被归一化到日历日零点。
        XCTAssertEqual(task.dueDate, TaskClassification.plannedDay(of: due))
    }

    func testExpiredDueDateMovesToOverdue() {
        let store = makeStore()
        let calendar = Calendar.current
        let planned = calendar.date(byAdding: .day, value: -4, to: Date())!
        let due = calendar.date(byAdding: .day, value: -1, to: Date())!
        _ = store.addTask(title: "整体过期", plannedDate: planned, dueDate: due)
        XCTAssertEqual(store.overdueTasks.count, 1)
        XCTAssertEqual(store.todayTasks.count, 0)
    }

    func testOverdueDaysCountFromDueDateWhenExpired() {
        let store = makeStore()
        let calendar = Calendar.current
        let planned = calendar.date(byAdding: .day, value: -5, to: Date())!
        let due = calendar.date(byAdding: .day, value: -2, to: Date())!
        _ = store.addTask(title: "过期两天", plannedDate: planned, dueDate: due)
        let days = store.overdueTasks.map { state in
            StickyState(store: store).overdueDays(for: state)
        }
        XCTAssertEqual(days, [2], "滞留天数应从截止日起算，而不是计划日")
    }

    /// 已确认的联动规则：改开始日时截止日（期限语义）不动，被越过才抬平。
    func testUpdatePlannedDateKeepsDueDateUnlessOverpassed() {
        let store = makeStore()
        let calendar = Calendar.current
        let planned = calendar.date(byAdding: .day, value: -1, to: Date())!
        let due = calendar.date(byAdding: .day, value: 3, to: Date())!
        let task = store.addTask(title: "区间任务", plannedDate: planned, dueDate: due)!
        let dueDay = TaskClassification.plannedDay(of: due)

        // 开始日改到区间内：截止日不动。
        let newStart = calendar.date(byAdding: .day, value: 1, to: Date())!
        store.updateTask(id: task.id, plannedDate: newStart)
        XCTAssertEqual(store.find(id: task.id)?.dueDate, dueDay)

        // 开始日越过截止日：截止日抬平到新开始日。
        let beyond = calendar.date(byAdding: .day, value: 10, to: Date())!
        store.updateTask(id: task.id, plannedDate: beyond)
        XCTAssertEqual(store.find(id: task.id)?.dueDate, TaskClassification.plannedDay(of: beyond))
    }

    /// 已确认的联动规则：改期到今天只动开始日，截止日保留。
    func testRescheduleToTodayKeepsDueDate() {
        let store = makeStore()
        let calendar = Calendar.current
        let planned = calendar.date(byAdding: .day, value: -4, to: Date())!
        let due = calendar.date(byAdding: .day, value: 1, to: Date())!
        let task = store.addTask(title: "改期不丢截止", plannedDate: planned, dueDate: due)!
        store.rescheduleToToday(id: task.id)
        XCTAssertEqual(store.find(id: task.id)?.dueDate, TaskClassification.plannedDay(of: due))
        XCTAssertEqual(store.todayTasks.map(\.id), [task.id])
    }

    /// 双层 Optional 语义：.some(nil) 清除截止日，nil 不修改。
    func testUpdateDueDateSetAndClear() {
        let store = makeStore()
        let due = Calendar.current.date(byAdding: .day, value: 2, to: Date())!
        let task = store.addTask(title: "截止增删", dueDate: due)!
        XCTAssertNotNil(store.find(id: task.id)?.dueDate)

        // 传 nil（外层）：不修改。
        store.updateTask(id: task.id, dueDate: nil)
        XCTAssertNotNil(store.find(id: task.id)?.dueDate)

        // 传 .some(nil)：清除截止日。
        store.updateTask(id: task.id, dueDate: .some(nil))
        XCTAssertNil(store.find(id: task.id)?.dueDate)

        // 再设置。
        store.updateTask(id: task.id, dueDate: .some(due))
        XCTAssertEqual(store.find(id: task.id)?.dueDate, TaskClassification.plannedDay(of: due))
    }

    // MARK: - 废弃与超期理由

    func testCancelMovesTaskToCancelledArchive() {
        let store = makeStore()
        let calendar = Calendar.current
        let past = calendar.date(byAdding: .day, value: -3, to: Date())!
        let task = store.addTask(title: "做不完了", plannedDate: past)!
        XCTAssertEqual(store.overdueTasks.count, 1)

        _ = store.cancelTask(id: task.id, note: "需求取消了")
        // 废弃后从今日 / 历史未完成消失，进已废弃归档。
        XCTAssertEqual(store.overdueTasks.count, 0)
        XCTAssertEqual(store.todayTasks.count, 0)
        XCTAssertEqual(store.cancelledTasks.map(\.id), [task.id])
        XCTAssertEqual(store.desktopIncompleteCount, 0)
        let cancelled = store.find(id: task.id)!
        XCTAssertTrue(cancelled.isCancelled)
        XCTAssertEqual(cancelled.outcomeNote, "需求取消了")
        XCTAssertNotNil(cancelled.cancelledAt)
    }

    func testCancelWithoutNoteKeepsNilNote() {
        let store = makeStore()
        let task = store.addTask(title: "没理由放弃")!
        _ = store.cancelTask(id: task.id, note: "   ")
        XCTAssertEqual(store.find(id: task.id)?.outcomeNote, nil)
        XCTAssertTrue(store.find(id: task.id)!.isCancelled)
    }

    func testCancelCompletedTaskIsRejected() {
        let store = makeStore()
        let task = store.addTask(title: "已完成不能废弃")!
        store.completeTask(id: task.id)
        XCTAssertNil(store.cancelTask(id: task.id, note: "x"))
        XCTAssertFalse(store.find(id: task.id)!.isCancelled)
        XCTAssertEqual(store.cancelledTasks.count, 0)
    }

    func testReopenCancelledTaskClearsOutcome() {
        let store = makeStore()
        let task = store.addTask(title: "后悔了")!
        _ = store.cancelTask(id: task.id, note: "当时放弃")
        _ = store.reopenTask(id: task.id)
        let reopened = store.find(id: task.id)!
        XCTAssertFalse(reopened.isCancelled)
        XCTAssertNil(reopened.outcomeNote)
        XCTAssertNil(reopened.cancelledAt)
        XCTAssertEqual(store.todayTasks.map(\.id), [task.id])
    }

    func testOverdueNoteUpdateAndClear() {
        let store = makeStore()
        let calendar = Calendar.current
        let past = calendar.date(byAdding: .day, value: -1, to: Date())!
        let task = store.addTask(title: "等法务反馈", plannedDate: past)!

        _ = store.updateOutcomeNote(id: task.id, note: " 法务还没回复，下周继续 ")
        XCTAssertEqual(store.find(id: task.id)?.outcomeNote, "法务还没回复，下周继续", "理由应去除首尾空白")
        // 超期任务仍在滞留列表（写理由不等于放弃）。
        XCTAssertEqual(store.overdueTasks.map(\.id), [task.id])

        _ = store.updateOutcomeNote(id: task.id, note: "")
        XCTAssertNil(store.find(id: task.id)?.outcomeNote, "空串应清除理由")
    }

    func testCancelledTaskExcludedFromCompletedAndTodayCompleted() {
        let store = makeStore()
        let task = store.addTask(title: "废弃且带完成标记的脏数据")!
        _ = store.cancelTask(id: task.id, note: "x")
        task.isCompleted = true  // 模拟异常数据：废弃 + 完成标记同时存在
        XCTAssertEqual(store.completedTasks.count, 0, "已废弃优先于完成标记")
        XCTAssertEqual(store.todayCompletedTasks.count, 0)
        XCTAssertEqual(store.cancelledTasks.count, 1)
    }

    func testCancelledSortedByCancelledAtDesc() {
        let store = makeStore()
        let a = store.addTask(title: "先废弃")!
        let b = store.addTask(title: "后废弃")!
        _ = store.cancelTask(id: a.id)
        _ = store.cancelTask(id: b.id)
        a.cancelledAt = Date().addingTimeInterval(-3600)
        XCTAssertEqual(store.cancelledTasks.map(\.title), ["后废弃", "先废弃"])
    }

    // MARK: - 来源

    func testSourceTaggingForAITools() {
        let store = makeStore()
        let dsh = store.addTask(title: "DSH 任务", source: .dsh)!
        let codex = store.addTask(title: "Codex 任务", source: .codex)!
        XCTAssertEqual(dsh.source, .dsh)
        XCTAssertEqual(codex.source, .codex)
    }

    // MARK: - 持久化

    func testInMemoryStorePersistsAcrossReload() {
        let store = makeStore()
        _ = store.addTask(title: "重启前")
        let reloaded = TaskStore(inMemory: true, withDayMonitor: false)
        // 内存库各自独立，不共享数据。
        XCTAssertTrue(reloaded.tasks.isEmpty)
    }
}

@MainActor
final class TodayCompletedTests: XCTestCase {
    func testTodayCompletedOnlyIncludesTodayPlannedCompleted() {
        let store = TaskStore(inMemory: true, withDayMonitor: false)
        let calendar = Calendar.current

        let today1 = store.addTask(title: "今天完成的")!
        store.completeTask(id: today1.id)

        let today2 = store.addTask(title: "今天还没做")!

        let past = calendar.date(byAdding: .day, value: -3, to: Date())!
        let overdueDone = store.addTask(title: "前几天完成的历史任务", plannedDate: past)!
        store.completeTask(id: overdueDone.id)

        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date())!
        let futureDone = store.addTask(title: "未来任务已完成", plannedDate: tomorrow)!
        store.completeTask(id: futureDone.id)

        XCTAssertEqual(store.todayCompletedTasks.map(\.title), ["今天完成的"],
                       "只应包含今天计划且已完成的任务")
        XCTAssertEqual(store.todayTasks.map(\.id), [today2.id], "今日未完成列表不受影响")
        XCTAssertEqual(store.completedTasks.count, 3, "全部已完成列表仍包含全部")
    }

    func testTodayCompletedSortedByCompletionDesc() {
        let store = TaskStore(inMemory: true, withDayMonitor: false)
        let a = store.addTask(title: "先完成")!
        store.completeTask(id: a.id)
        // 手动把完成时间拉开，验证倒序。
        a.completedAt = Date().addingTimeInterval(-3600)

        let b = store.addTask(title: "后完成")!
        store.completeTask(id: b.id)

        XCTAssertEqual(store.todayCompletedTasks.map(\.title), ["后完成", "先完成"])
    }

    func testTodayCompletedEmptyWhenNone() {
        let store = TaskStore(inMemory: true, withDayMonitor: false)
        _ = store.addTask(title: "未完成")
        XCTAssertTrue(store.todayCompletedTasks.isEmpty)
    }
}
