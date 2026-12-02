import XCTest
@testable import TodayNote

@MainActor
final class ImportExportTests: XCTestCase {
    private func makeStore() -> TaskStore {
        TaskStore(inMemory: true, withDayMonitor: false)
    }

    // MARK: - JSON

    func testExportImportJSONRoundTrip() throws {
        let store = makeStore()
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date())!
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date())!
        _ = store.addTask(title: "滞留任务", notes: "有备注", plannedDate: yesterday, source: .dsh)
        _ = store.addTask(title: "今日任务", plannedDate: nil, source: .codex)
        _ = store.addTask(title: "未来任务", plannedDate: tomorrow)
        let done = store.addTask(title: "已完成任务")!
        store.completeTask(id: done.id)

        let data = try XCTUnwrap(ImportExportService.exportJSON(store: store))

        let target = makeStore()
        let parsed = ImportExportService.importJSON(data)
        XCTAssertEqual(parsed.count, 4)
        let imported = target.importTasks(parsed)
        XCTAssertEqual(imported, 4)

        XCTAssertEqual(target.tasks.count, 4)
        XCTAssertTrue(target.tasks.contains { $0.title == "滞留任务" && $0.notes == "有备注" && $0.source == .dsh })
        XCTAssertTrue(target.tasks.contains { $0.title == "已完成任务" && $0.isCompleted })
        XCTAssertTrue(target.tasks.contains { $0.title == "未来任务" && !($0.isCompleted) })
        // 分类保持：滞留任务仍是历史未完成。
        XCTAssertEqual(target.overdueTasks.map(\.title), ["滞留任务"])
    }

    func testImportJSONRejectsGarbage() {
        let parsed = ImportExportService.importJSON(Data("not json".utf8))
        XCTAssertTrue(parsed.isEmpty)
    }

    func testJSONExportImportPreservesDueDate() throws {
        let store = makeStore()
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date())!
        let inTwoDays = calendar.date(byAdding: .day, value: 2, to: Date())!
        _ = store.addTask(title: "区间任务", plannedDate: yesterday, dueDate: inTwoDays)

        let data = try XCTUnwrap(ImportExportService.exportJSON(store: store))
        let parsed = ImportExportService.importJSON(data)
        XCTAssertEqual(parsed.count, 1)
        XCTAssertEqual(
            parsed.first?.dueDate,
            TaskClassification.plannedDay(of: inTwoDays)
        )

        let target = makeStore()
        target.importTasks(parsed)
        XCTAssertEqual(target.todayTasks.map(\.title), ["区间任务"], "导入后区间任务仍是今日进行中")
    }

    func testImportJSONWithoutDueDateFieldKeepsNil() throws {
        // 旧版导出文件没有 dueDate 字段：解码后应为 nil（单日任务）。
        let json = """
        {"exportedAt":"2026-12-01T09:00:00Z","app":"TodayNote","tasks":[
          {"id":"11111111-1111-1111-1111-111111111111","title":"旧版任务","notes":"",
           "plannedDate":"2026-12-01","isCompleted":false,
           "createdAt":"2026-12-01T09:00:00Z","completedAt":null,
           "sortOrder":0,"source":"manual"}
        ]}
        """
        let parsed = ImportExportService.importJSON(Data(json.utf8))
        XCTAssertEqual(parsed.count, 1)
        XCTAssertNil(parsed.first?.dueDate)
    }

    // MARK: - Markdown

    func testMarkdownExportContainsGroupsAndStates() throws {
        let store = makeStore()
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date())!
        _ = store.addTask(title: "昨日任务", notes: "备注内容", plannedDate: yesterday)
        let done = store.addTask(title: "完成的事")!
        store.completeTask(id: done.id)

        let markdown = ImportExportService.exportMarkdown(store: store)
        XCTAssertTrue(markdown.contains("## \(Formatting.isoDayLocal.string(from: yesterday))"))
        XCTAssertTrue(markdown.contains("- [ ] 昨日任务"))
        XCTAssertTrue(markdown.contains("  > 备注内容"))
        XCTAssertTrue(markdown.contains("- [x] 完成的事"))
    }

    func testMarkdownImportRoundTrip() throws {
        let store = makeStore()
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date())!
        _ = store.addTask(title: "昨日任务", notes: "备注内容", plannedDate: yesterday)
        let done = store.addTask(title: "完成的事")!
        store.completeTask(id: done.id)

        let markdown = ImportExportService.exportMarkdown(store: store)
        let target = makeStore()
        let parsed = ImportExportService.importMarkdown(markdown)
        XCTAssertEqual(parsed.count, 2)
        let imported = target.importTasks(parsed)
        XCTAssertEqual(imported, 2)
        XCTAssertTrue(target.tasks.contains { $0.title == "昨日任务" && $0.notes == "备注内容" })
        XCTAssertTrue(target.tasks.contains { $0.title == "完成的事" && $0.isCompleted })
        // 昨日分组日期保持。
        XCTAssertTrue(target.tasks.contains {
            $0.title == "昨日任务" && TaskClassification.isSameDay($0.plannedDate, yesterday)
        })
    }

    func testMarkdownImportHandlesDateTagAndBlankLines() throws {
        let markdown = """
        # 随便一个标题

        - [ ] 带内联日期 @2026-12-25
        - [ ] 普通任务
        """
        let parsed = ImportExportService.importMarkdown(markdown)
        XCTAssertEqual(parsed.count, 2)
        XCTAssertEqual(
            parsed.first?.plannedDate,
            TaskClassification.plannedDay(of: Formatting.parseISODate("2026-12-25")!)
        )
        XCTAssertEqual(parsed.first?.title, "带内联日期")
    }

    func testMarkdownDueDateRoundTrip() throws {
        let store = makeStore()
        let calendar = Calendar.current
        let planned = calendar.date(byAdding: .day, value: -1, to: Date())!
        let due = calendar.date(byAdding: .day, value: 2, to: Date())!
        _ = store.addTask(title: "区间任务", plannedDate: planned, dueDate: due)

        let markdown = ImportExportService.exportMarkdown(store: store)
        XCTAssertTrue(markdown.contains("~\(Formatting.isoDayLocal.string(from: due))"))

        let target = makeStore()
        let parsed = ImportExportService.importMarkdown(markdown)
        XCTAssertEqual(parsed.count, 1)
        XCTAssertEqual(parsed.first?.title, "区间任务", "~截止日标记应从标题中剥离")
        XCTAssertEqual(parsed.first?.dueDate, TaskClassification.plannedDay(of: due))
        XCTAssertEqual(parsed.first?.plannedDate, TaskClassification.plannedDay(of: planned))
    }

    // MARK: - store.importTasks

    func testImportTasksSkipsBlankTitles() {
        let store = makeStore()
        let count = store.importTasks([
            .init(title: "  ", notes: "", plannedDate: Date(), isCompleted: false, source: .manual),
            .init(title: "有效任务", notes: "", plannedDate: Date(), isCompleted: false, source: .dsh),
        ])
        XCTAssertEqual(count, 1)
        XCTAssertEqual(store.tasks.first?.source, .dsh)
    }
}
