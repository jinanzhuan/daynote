import XCTest
@testable import TodayNote

@MainActor
final class HTTPAPITests: XCTestCase {
    private static let validToken = "test-token-abcdef123456"

    private var store: TaskStore!
    private var server: LocalAPIServer!
    private var token: String!

    override func setUp() async throws {
        store = TaskStore(inMemory: true, withDayMonitor: false)
        token = "test-token-abcdef123456"
        server = LocalAPIServer(store: store, token: token)
    }

    // MARK: - HTTP 解析

    func testParseGetWithQuery() throws {
        let raw = "GET /api/tasks?view=overdue&limit=10 HTTP/1.1\r\nHost: 127.0.0.1\r\nAuthorization: Bearer abc\r\n\r\n"
        let request = try XCTUnwrap(HTTPParser.parse(Data(raw.utf8)))
        XCTAssertEqual(request.method, "GET")
        XCTAssertEqual(request.path, "/api/tasks")
        XCTAssertEqual(request.query["view"], "overdue")
        XCTAssertEqual(request.query["limit"], "10")
        XCTAssertEqual(request.bearerToken, "abc")
    }

    func testParsePostWithBody() throws {
        let body = #"{"title":"写周报","source":"dsh"}"#
        let raw = "POST /api/tasks HTTP/1.1\r\nContent-Type: application/json\r\nContent-Length: \(body.utf8.count)\r\n\r\n\(body)"
        let request = try XCTUnwrap(HTTPParser.parse(Data(raw.utf8)))
        XCTAssertEqual(request.method, "POST")
        XCTAssertEqual(String(data: request.body, encoding: .utf8), body)
    }

    func testParseIncompleteRequestReturnsNil() {
        let raw = "GET /api/tasks HTTP/1.1\r\nHost: x\r\n"  // 缺少空行结尾
        XCTAssertNil(HTTPParser.parse(Data(raw.utf8)))
    }

    // MARK: - 鉴权

    func testHealthEndpointNeedsNoToken() throws {
        let response = server.process(Self.get("/api/health"))
        XCTAssertEqual(response.status, 200)
    }

    func testMissingTokenIsUnauthorized() throws {
        let response = server.process(Self.get("/api/tasks", token: nil))
        XCTAssertEqual(response.status, 401)
    }

    func testWrongTokenIsUnauthorized() throws {
        let response = server.process(Self.get("/api/tasks", token: "wrong"))
        XCTAssertEqual(response.status, 401)
    }

    // MARK: - 增查改完成

    func testAddListCompleteFlow() throws {
        let addBody = #"{"title":"AI 添加的任务","source":"dsh"}"#
        let addResponse = server.process(Self.post("/api/tasks", body: addBody))
        XCTAssertEqual(addResponse.status, 201)
        let added = try XCTUnwrap(try Self.decodeDTO(addResponse))
        XCTAssertEqual(added.title, "AI 添加的任务")
        XCTAssertEqual(added.source, "dsh")
        XCTAssertEqual(added.category, "today")

        let listResponse = server.process(Self.get("/api/tasks?view=today"))
        let list = try XCTUnwrap(try Self.decodeList(listResponse))
        XCTAssertEqual(list.total, 1)
        XCTAssertEqual(list.tasks.first?.id, added.id)
        XCTAssertFalse(list.truncated)

        let completeResponse = server.process(
            Self.post("/api/tasks/\(added.id)/complete")
        )
        XCTAssertEqual(completeResponse.status, 200)
        let completed = try XCTUnwrap(try Self.decodeDTO(completeResponse))
        XCTAssertTrue(completed.isCompleted)
        XCTAssertNotNil(completed.completedAt)
        XCTAssertEqual(completed.category, "completed")

        // 完成后不再出现在今日列表。
        let listAfter = try XCTUnwrap(try Self.decodeList(server.process(Self.get("/api/tasks?view=today"))))
        XCTAssertEqual(listAfter.total, 0)
    }

    func testAddWithoutTitleIsRejected() throws {
        let response = server.process(Self.post("/api/tasks", body: #"{"notes":"没有标题"}"#))
        XCTAssertEqual(response.status, 400)
    }

    func testAddWithInvalidPlannedDateIsRejected() throws {
        let response = server.process(Self.post("/api/tasks", body: #"{"title":"x","plannedDate":"不是日期"}"#))
        XCTAssertEqual(response.status, 400)
    }

    func testAddWithPlannedDateClassifiesOverdueAndFuture() throws {
        let yesterday = Formatting.isoDayLocal.string(
            from: Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        )
        let tomorrow = Formatting.isoDayLocal.string(
            from: Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        )

        let overdue = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"过期任务","plannedDate":"\#(yesterday)"}"#)
        )))
        XCTAssertEqual(overdue.category, "overdue")
        XCTAssertEqual(overdue.overdueDays, 1)

        let future = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"未来任务","plannedDate":"\#(tomorrow)"}"#)
        )))
        XCTAssertEqual(future.category, "future")
        XCTAssertNil(future.overdueDays)
    }

    // MARK: - 截止日期（跨天任务）

    func testAddWithDueDateCreatesRangeTask() throws {
        let calendar = Calendar.current
        let yesterday = Formatting.isoDayLocal.string(from: calendar.date(byAdding: .day, value: -1, to: Date())!)
        let inTwoDays = Formatting.isoDayLocal.string(from: calendar.date(byAdding: .day, value: 2, to: Date())!)

        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"跨天任务","plannedDate":"\#(yesterday)","dueDate":"\#(inTwoDays)"}"#)
        )))
        XCTAssertEqual(added.category, "today", "区间内任务应归入今日")
        XCTAssertEqual(added.dueDate, inTwoDays)
        XCTAssertEqual(added.remainingDays, 2)
        XCTAssertNil(added.overdueDays)
    }

    func testAddWithInvalidDueDateIsRejected() throws {
        let response = server.process(Self.post("/api/tasks", body: #"{"title":"x","dueDate":"不是日期"}"#))
        XCTAssertEqual(response.status, 400)
    }

    func testPatchDueDateSetAndClear() throws {
        let calendar = Calendar.current
        let inThreeDays = Formatting.isoDayLocal.string(from: calendar.date(byAdding: .day, value: 3, to: Date())!)
        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"补截止"}"#)
        )))
        XCTAssertNil(added.dueDate)

        // PATCH 设置截止日。
        let withDue = try XCTUnwrap(try Self.decodeDTO(server.process(Self.patch(
            "/api/tasks/\(added.id)",
            body: #"{"dueDate":"\#(inThreeDays)"}"#
        ))))
        XCTAssertEqual(withDue.dueDate, inThreeDays)

        // PATCH 传 null 清除截止日。
        let cleared = try XCTUnwrap(try Self.decodeDTO(server.process(Self.patch(
            "/api/tasks/\(added.id)",
            body: #"{"dueDate":null}"#
        ))))
        XCTAssertNil(cleared.dueDate)
    }

    func testPatchPlannedDateBeyondDueDateFlattensDeadline() throws {
        let calendar = Calendar.current
        let due = Formatting.isoDayLocal.string(from: calendar.date(byAdding: .day, value: 2, to: Date())!)
        let beyond = Formatting.isoDayLocal.string(from: calendar.date(byAdding: .day, value: 5, to: Date())!)
        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"倒挂防护","dueDate":"\#(due)"}"#)
        )))

        let updated = try XCTUnwrap(try Self.decodeDTO(server.process(Self.patch(
            "/api/tasks/\(added.id)",
            body: #"{"plannedDate":"\#(beyond)"}"#
        ))))
        XCTAssertEqual(updated.dueDate, beyond, "开始日越过截止日时截止日应抬平")
    }

    func testUpdateAndReopen() throws {
        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"旧标题"}"#)
        )))

        let updateResponse = server.process(Self.patch(
            "/api/tasks/\(added.id)",
            body: #"{"title":"新标题","notes":"备注"}"#
        ))
        let updated = try XCTUnwrap(try Self.decodeDTO(updateResponse))
        XCTAssertEqual(updated.title, "新标题")
        XCTAssertEqual(updated.notes, "备注")

        let completeResponse = server.process(Self.post("/api/tasks/\(added.id)/complete"))
        XCTAssertTrue(try XCTUnwrap(try Self.decodeDTO(completeResponse)).isCompleted)

        let reopenResponse = server.process(Self.post("/api/tasks/\(added.id)/reopen"))
        XCTAssertEqual(reopenResponse.status, 200)
        XCTAssertFalse(try XCTUnwrap(try Self.decodeDTO(reopenResponse)).isCompleted)
    }

    func testUnknownTaskReturns404() throws {
        let randomID = UUID()
        XCTAssertEqual(server.process(Self.get("/api/tasks/\(randomID)")).status, 404)
        XCTAssertEqual(server.process(Self.post("/api/tasks/\(randomID)/complete")).status, 404)
        XCTAssertEqual(server.process(Self.patch("/api/tasks/\(randomID)", body: #"{"title":"x"}"#)).status, 404)
    }

    func testMalformedIDReturns400() {
        XCTAssertEqual(server.process(Self.get("/api/tasks/not-a-uuid")).status, 400)
    }

    func testDesktopViewMatchesStickyStructure() throws {
        let calendar = Calendar.current
        for offset in [4, 2, 1] {
            let past = calendar.date(byAdding: .day, value: -offset, to: Date())!
            _ = store.addTask(title: "滞留\(offset)天", plannedDate: past)
        }
        _ = store.addTask(title: "今日任务")

        let response = server.process(Self.get("/api/tasks?view=desktop"))
        XCTAssertEqual(response.status, 200)
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: response.body) as? [String: Any])
        XCTAssertEqual(json["incompleteCount"] as? Int, 4)
        XCTAssertEqual(json["overdueTotal"] as? Int, 3)
        XCTAssertEqual(json["overdueHidden"] as? Int, 0)
        let overdue = try XCTUnwrap(json["overdue"] as? [[String: Any]])
        XCTAssertEqual(overdue.count, 3)
        XCTAssertEqual(overdue.first?["title"] as? String, "滞留4天")
    }

    func testListTruncationMarksOverLimit() throws {
        for index in 0..<5 {
            _ = store.addTask(title: "任务\(index)")
        }
        let list = try XCTUnwrap(try Self.decodeList(server.process(Self.get("/api/tasks?view=today&limit=3"))))
        XCTAssertEqual(list.total, 5)
        XCTAssertEqual(list.tasks.count, 3)
        XCTAssertTrue(list.truncated)
    }

    // MARK: - 搜索

    func testSearchByKeywordAndDate() throws {
        _ = store.addTask(title: "回复合同意见", notes: "法务给的意见")
        _ = store.addTask(title: "整理报销材料")

        let byTitle = try XCTUnwrap(try Self.decodeList(server.process(Self.get("/api/search?q=合同"))))
        XCTAssertEqual(byTitle.total, 1)
        XCTAssertEqual(byTitle.tasks.first?.title, "回复合同意见")

        let byNotes = try XCTUnwrap(try Self.decodeList(server.process(Self.get("/api/search?q=法务"))))
        XCTAssertEqual(byNotes.total, 1)

        let emptyQuery = try XCTUnwrap(try Self.decodeList(server.process(Self.get("/api/search"))))
        XCTAssertEqual(emptyQuery.total, 0, "无条件搜索应返回空，避免全量导出")

        let today = Formatting.isoDayLocal.string(from: Date())
        let byDate = try XCTUnwrap(try Self.decodeList(server.process(Self.get("/api/search?from=\(today)&to=\(today)"))))
        XCTAssertEqual(byDate.total, 2)
    }

    // MARK: - 废弃与超期理由

    func testCancelEndpointWithNote() throws {
        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"要废弃的"}"#)
        )))
        let cancelled = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks/\(added.id)/cancel", body: #"{"note":"需求取消"}"#)
        )))
        XCTAssertEqual(cancelled.category, "cancelled")
        XCTAssertEqual(cancelled.outcome, "cancelled")
        XCTAssertEqual(cancelled.outcomeNote, "需求取消")
        XCTAssertNotNil(cancelled.cancelledAt)

        // 废弃后不在今日列表。
        let list = try XCTUnwrap(try Self.decodeList(server.process(Self.get("/api/tasks?view=today"))))
        XCTAssertEqual(list.total, 0)
        // 在已废弃视图。
        let cancelList = try XCTUnwrap(try Self.decodeList(server.process(Self.get("/api/tasks?view=cancelled"))))
        XCTAssertEqual(cancelList.total, 1)
    }

    func testCancelWithoutBodySucceeds() throws {
        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"无理由废弃"}"#)
        )))
        let cancelled = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks/\(added.id)/cancel")
        )))
        XCTAssertEqual(cancelled.category, "cancelled")
        XCTAssertNil(cancelled.outcomeNote)
    }

    func testCancelCompletedTaskIsRejected() throws {
        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"先完成"}"#)
        )))
        _ = server.process(Self.post("/api/tasks/\(added.id)/complete"))
        let response = server.process(Self.post("/api/tasks/\(added.id)/cancel", body: #"{"note":"x"}"#))
        XCTAssertEqual(response.status, 400)
    }

    func testReopenClearsCancelledOutcome() throws {
        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"后悔"}"#)
        )))
        _ = server.process(Self.post("/api/tasks/\(added.id)/cancel", body: #"{"note":"放弃"}"#))
        let reopened = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks/\(added.id)/reopen")
        )))
        XCTAssertNil(reopened.outcome)
        XCTAssertNil(reopened.outcomeNote)
        XCTAssertEqual(reopened.category, "today")
    }

    func testPatchOutcomeNoteOnOverdueTask() throws {
        let yesterday = Formatting.isoDayLocal.string(
            from: Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        )
        let added = try XCTUnwrap(try Self.decodeDTO(server.process(
            Self.post("/api/tasks", body: #"{"title":"滞留中","plannedDate":"\#(yesterday)"}"#)
        )))

        // 写超期理由：任务仍是 overdue（写理由不等于放弃）。
        let withNote = try XCTUnwrap(try Self.decodeDTO(server.process(Self.patch(
            "/api/tasks/\(added.id)",
            body: #"{"outcomeNote":"等法务反馈"}"#
        ))))
        XCTAssertEqual(withNote.category, "overdue")
        XCTAssertEqual(withNote.outcomeNote, "等法务反馈")
        XCTAssertNil(withNote.outcome)

        // 传 null 清除。
        let cleared = try XCTUnwrap(try Self.decodeDTO(server.process(Self.patch(
            "/api/tasks/\(added.id)",
            body: #"{"outcomeNote":null}"#
        ))))
        XCTAssertNil(cleared.outcomeNote)
    }

    func testCancelledExcludedFromDesktopView() throws {
        let calendar = Calendar.current
        let past = Formatting.isoDayLocal.string(from: calendar.date(byAdding: .day, value: -2, to: Date())!)
        _ = store.addTask(title: "滞留任务", plannedDate: Formatting.parseISODate(past)!)
        let cancelled = store.addTask(title: "废弃任务", plannedDate: Formatting.parseISODate(past)!)!
        _ = store.cancelTask(id: cancelled.id, note: "不做了")

        let json = try XCTUnwrap(try JSONSerialization.jsonObject(
            with: server.process(Self.get("/api/tasks?view=desktop")).body
        ) as? [String: Any])
        XCTAssertEqual(json["incompleteCount"] as? Int, 1, "废弃任务不应计入便签未完成数")
        XCTAssertEqual(json["overdueTotal"] as? Int, 1)
        let overdue = try XCTUnwrap(json["overdue"] as? [[String: Any]])
        XCTAssertEqual(overdue.first?["title"] as? String, "滞留任务")
    }

    // MARK: - 工具

    private static func cleanPath(_ path: String) -> String {
        guard let index = path.firstIndex(of: "?") else { return path }
        return String(path[path.startIndex..<index])
    }

    private static func get(_ path: String, token: String? = validToken) -> HTTPRequest {
        HTTPRequest(
            method: "GET",
            path: cleanPath(path),
            query: queryOf(path),
            headers: token.map { ["authorization": "Bearer \($0)"] } ?? [:],
            body: Data()
        )
    }

    private static func post(_ path: String, body: String = "", token: String? = validToken) -> HTTPRequest {
        HTTPRequest(
            method: "POST",
            path: cleanPath(path),
            query: queryOf(path),
            headers: token.map { ["authorization": "Bearer \($0)"] } ?? [:],
            body: Data(body.utf8)
        )
    }

    private static func patch(_ path: String, body: String = "", token: String? = validToken) -> HTTPRequest {
        HTTPRequest(
            method: "PATCH",
            path: cleanPath(path),
            query: queryOf(path),
            headers: token.map { ["authorization": "Bearer \($0)"] } ?? [:],
            body: Data(body.utf8)
        )
    }

    private static func queryOf(_ path: String) -> [String: String] {
        guard let index = path.firstIndex(of: "?") else { return [:] }
        var query: [String: String] = [:]
        let queryString = path[path.index(after: index)...]
        for pair in queryString.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1)
            if parts.count == 2 {
                query[String(parts[0])] = String(parts[1])
            }
        }
        return query
    }

    private struct DecodedList {
        let tasks: [TaskDTO]
        let total: Int
        let truncated: Bool
    }

    private static func decodeList(_ response: HTTPResponse) throws -> DecodedList {
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: response.body) as? [String: Any])
        let taskJSONs = try XCTUnwrap(json["tasks"] as? [[String: Any]])
        let tasks = try taskJSONs.map { try JSONDecoder().decode(TaskDTO.self, from: JSONSerialization.data(withJSONObject: $0)) }
        return DecodedList(
            tasks: tasks,
            total: try XCTUnwrap(json["total"] as? Int),
            truncated: try XCTUnwrap(json["truncated"] as? Bool)
        )
    }

    private static func decodeDTO(_ response: HTTPResponse) throws -> TaskDTO? {
        guard let json = try? JSONSerialization.jsonObject(with: response.body) as? [String: Any],
              json["id"] != nil else { return nil }
        return try? JSONDecoder().decode(TaskDTO.self, from: JSONSerialization.data(withJSONObject: json))
    }
}
