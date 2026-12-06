// today-note-mcp：MCP stdio 适配器。
//
// 由 DSH、Codex 等支持 MCP 的工具作为子进程启动，将 MCP 的 JSON-RPC 消息
// 转发到运行中的今日签 App（127.0.0.1 + 随机令牌）。数据始终由 App 统一写入。
//
// 用法：today-note-mcp [--source dsh|codex|<自定义>] [--no-launch]

import Foundation

// MARK: - 配置

// 只在启动时赋值一次，之后只读；nonisolated(unsafe) 消除隔离限制。
nonisolated(unsafe) var adapterSource = "dsh"
nonisolated(unsafe) var allowLaunch = true

var argumentIterator = CommandLine.arguments.dropFirst().makeIterator()
while let argument = argumentIterator.next() {
    switch argument {
    case "--source":
        if let value = argumentIterator.next() {
            adapterSource = value.trimmingCharacters(in: .whitespaces).lowercased()
        }
    case "--no-launch":
        allowLaunch = false
    case "--help", "-h":
        FileHandle.standardError.write(Data("用法：today-note-mcp [--source dsh|codex|<自定义>] [--no-launch]\n".utf8))
        exit(0)
    default:
        break
    }
}

// MARK: - server.json（与 App 共享同一发现文件）

struct AdapterServerInfo: Codable {
    let port: Int
    let token: String
}

enum ServerInfoReader {
    static var url: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base
            .appendingPathComponent("TodayNote", isDirectory: true)
            .appendingPathComponent("server.json")
    }

    static func read() -> AdapterServerInfo? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(AdapterServerInfo.self, from: data)
    }
}

// MARK: - HTTP 客户端

struct HTTPResult {
    let status: Int
    let body: Data
}

final class ResultBox: @unchecked Sendable {
    private var value: HTTPResult?
    private let lock = NSLock()

    func set(_ newValue: HTTPResult) {
        lock.lock()
        value = newValue
        lock.unlock()
    }

    func get() -> HTTPResult? {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}

func httpRequest(method: String, path: String, body: Data? = nil) -> HTTPResult? {
    guard let info = ServerInfoReader.read() else { return nil }
    guard let url = URL(string: "http://127.0.0.1:\(info.port)\(path)") else { return nil }
    var request = URLRequest(url: url)
    request.httpMethod = method
    request.httpBody = body
    request.timeoutInterval = 15
    request.setValue("Bearer \(info.token)", forHTTPHeaderField: "Authorization")
    if body != nil {
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    }

    let box = ResultBox()
    let semaphore = DispatchSemaphore(value: 0)
    URLSession.shared.dataTask(with: request) { data, response, error in
        if let http = response as? HTTPURLResponse, error == nil {
            box.set(HTTPResult(status: http.statusCode, body: data ?? Data()))
        } else {
            box.set(HTTPResult(status: 0, body: Data()))
        }
        semaphore.signal()
    }.resume()
    semaphore.wait()
    return box.get()
}

func isAppHealthy() -> Bool {
    guard let result = httpRequest(method: "GET", path: "/api/health"), result.status == 200 else { return false }
    return true
}

func launchApp() {
    let bundleURL = Bundle.main.bundleURL
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    if bundleURL.pathExtension == "app" {
        // 适配器内嵌在 App bundle 中：优先启动同一个 App。
        process.arguments = [bundleURL.path]
    } else if FileManager.default.fileExists(atPath: "/Applications/TodayNote.app") {
        process.arguments = ["/Applications/TodayNote.app"]
    } else {
        process.arguments = ["-a", "TodayNote"]
    }
    try? process.run()
}

func ensureAppRunning(allowLaunch: Bool) -> Bool {
    if isAppHealthy() { return true }
    guard allowLaunch else { return false }
    launchApp()
    for _ in 0..<40 {
        usleep(500_000)
        if isAppHealthy() { return true }
    }
    return false
}

// MARK: - MCP 消息

func writeMessage(_ object: [String: Any]) {
    guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else { return }
    FileHandle.standardOutput.write(data + Data("\n".utf8))
}

func sendResult(_ id: Any, _ result: Any) {
    writeMessage(["jsonrpc": "2.0", "id": id, "result": result])
}

func sendProtocolError(_ id: Any, _ code: Int, _ message: String) {
    writeMessage(["jsonrpc": "2.0", "id": id, "error": ["code": code, "message": message]])
}

func toolSuccess(_ text: String) -> [String: Any] {
    ["content": [["type": "text", "text": text]], "isError": false]
}

func toolError(_ message: String) -> [String: Any] {
    ["content": [["type": "text", "text": message]], "isError": true]
}

func prettyJSON(_ data: Data) -> String {
    guard let object = try? JSONSerialization.jsonObject(with: data),
          let pretty = try? JSONSerialization.data(
              withJSONObject: object,
              options: [.prettyPrinted, .sortedKeys]
          ),
          let text = String(data: pretty, encoding: .utf8) else {
        return String(data: data, encoding: .utf8) ?? "{}"
    }
    return text
}

func encodeBody(_ object: [String: Any]) -> Data {
    (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
}

// MARK: - 工具定义

enum ToolDefinitions {
    static var all: [[String: Any]] {
        return [
            [
                "name": "todo_list",
            "description": "查询今日签任务。视图可选：desktop（桌面便签当前展示，含历史未完成预览与今日）、today（今日）、overdue（历史未完成，按计划日期正序）、future（未来）、completed（已完成历史，按完成时间倒序）、all（全部）。",
            "inputSchema": [
                "type": "object",
                "properties": [
                    "view": [
                        "type": "string",
                        "enum": ["desktop", "today", "overdue", "future", "completed", "all"],
                        "description": "查询视图，默认 desktop",
                    ],
                    "limit": [
                        "type": "integer",
                        "minimum": 1,
                        "maximum": 200,
                        "description": "返回数量上限，默认 50；结果被截断时响应含 truncated 标记",
                    ],
                ],
            ],
        ],
        [
            "name": "todo_add",
            "description": "添加今日签任务。日期省略时归入今天。设置 dueDate 可创建跨天任务（计划日到截止日之间每天出现在今日列表）。写操作会立即反映到桌面便签。",
            "inputSchema": [
                "type": "object",
                "properties": [
                    "title": ["type": "string", "description": "任务标题（必填）"],
                    "notes": ["type": "string", "description": "备注（可选）"],
                    "plannedDate": [
                        "type": "string",
                        "description": "计划日期（开始日），格式 yyyy-MM-dd（可选，省略为今天）",
                    ],
                    "dueDate": [
                        "type": "string",
                        "description": "截止日期（含），格式 yyyy-MM-dd（可选，省略为单日任务）；早于计划日时按计划日处理",
                    ],
                ],
                "required": ["title"],
            ],
        ],
        [
            "name": "todo_update",
            "description": "修改任务标题、备注、日期区间或结局说明。必须使用 todo_list / todo_search 返回的任务 ID。改计划日时截止日不动（期限语义）；dueDate 传空字符串清除截止日；outcomeNote 传空字符串清除理由。",
            "inputSchema": [
                "type": "object",
                "properties": [
                    "id": ["type": "string", "description": "任务 ID（必填，UUID）"],
                    "title": ["type": "string", "description": "新标题"],
                    "notes": ["type": "string", "description": "新备注"],
                    "plannedDate": ["type": "string", "description": "新计划日期（开始日），格式 yyyy-MM-dd"],
                    "dueDate": ["type": "string", "description": "新截止日期，格式 yyyy-MM-dd；传空字符串清除截止日"],
                    "outcomeNote": ["type": "string", "description": "结局说明（超期理由/废弃理由）；传空字符串清除"],
                ],
                "required": ["id"],
            ],
        ],
        [
            "name": "todo_complete",
            "description": "完成任务或重新打开任务。必须使用查询返回的任务 ID。完成后任务从桌面消失，保留在已完成历史中。",
            "inputSchema": [
                "type": "object",
                "properties": [
                    "id": ["type": "string", "description": "任务 ID（必填，UUID）"],
                    "completed": [
                        "type": "boolean",
                        "description": "true 完成任务（默认），false 重新打开",
                    ],
                ],
                "required": ["id"],
            ],
        ],
        [
            "name": "todo_cancel",
            "description": "废弃任务（放弃、不再做）。任务从待办与便签移出，进入「已废弃」归档，可重新打开。理由可选填，同时作为超期理由被记录。",
            "inputSchema": [
                "type": "object",
                "properties": [
                    "id": ["type": "string", "description": "任务 ID（必填，UUID）"],
                    "note": ["type": "string", "description": "废弃/超期理由（可选）"],
                ],
                "required": ["id"],
            ],
        ],
        [
            "name": "todo_search",
            "description": "搜索未完成和已完成历史任务。支持关键词（标题与备注）与日期范围（计划日期或完成日期）。",
            "inputSchema": [
                "type": "object",
                "properties": [
                    "query": ["type": "string", "description": "关键词（可选）"],
                    "fromDate": ["type": "string", "description": "起始日期 yyyy-MM-dd（可选）"],
                    "toDate": ["type": "string", "description": "结束日期 yyyy-MM-dd（可选）"],
                    "limit": ["type": "integer", "minimum": 1, "maximum": 200, "description": "返回数量上限，默认 50"],
                ],
            ],
        ],
        ]
    }
}

// MARK: - 工具调用

func callTool(_ params: [String: Any]) -> [String: Any] {
    guard let name = params["name"] as? String else {
        return toolError("缺少工具名称")
    }
    let args = params["arguments"] as? [String: Any] ?? [:]

    func call(_ method: String, _ path: String, body: Data? = nil) -> [String: Any] {
        guard ensureAppRunning(allowLaunch: allowLaunch) else {
            return toolError("今日签 App 未运行且无法自动启动")
        }
        guard let response = httpRequest(method: method, path: path, body: body), response.status > 0 else {
            return toolError("无法连接本地接口，请确认今日签 App 已启动")
        }
        guard response.status == 200 || response.status == 201 else {
            let message = ((try? JSONSerialization.jsonObject(with: response.body)) as? [String: Any])?["error"] as? String
                ?? "HTTP \(response.status)"
            return toolError(message)
        }
        return toolSuccess(prettyJSON(response.body))
    }

    func stringArg(_ key: String) -> String? {
        guard let raw = args[key] as? String else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : trimmed
    }

    switch name {
    case "todo_list":
        let view = stringArg("view") ?? "desktop"
        let limit = stringArg("limit") ?? "50"
        var components = URLComponents(string: "/api/tasks")!
        components.queryItems = [
            URLQueryItem(name: "view", value: view),
            URLQueryItem(name: "limit", value: limit),
        ]
        return call("GET", components.string ?? "/api/tasks?view=\(view)")

    case "todo_add":
        guard let title = stringArg("title") else {
            return toolError("title 不能为空")
        }
        var payload: [String: Any] = ["title": title, "source": adapterSource]
        if let notes = stringArg("notes") { payload["notes"] = notes }
        if let plannedDate = stringArg("plannedDate") { payload["plannedDate"] = plannedDate }
        if let dueDate = stringArg("dueDate") { payload["dueDate"] = dueDate }
        return call("POST", "/api/tasks", body: encodeBody(payload))

    case "todo_update":
        guard let id = stringArg("id"), UUID(uuidString: id) != nil else {
            return toolError("必须提供有效的任务 ID（先用 todo_list / todo_search 查询）")
        }
        var payload: [String: Any] = [:]
        if let title = stringArg("title") { payload["title"] = title }
        if let notes = stringArg("notes") { payload["notes"] = notes }
        if let plannedDate = stringArg("plannedDate") { payload["plannedDate"] = plannedDate }
        // dueDate 允许传空字符串以清除截止日。
        if args.keys.contains("dueDate") {
            if let dueDate = args["dueDate"] as? String {
                payload["dueDate"] = dueDate.trimmingCharacters(in: .whitespaces)
            } else if args["dueDate"] == nil {
                payload["dueDate"] = NSNull()
            }
        }
        // outcomeNote：缺省不修改，显式传（含空字符串）写入或清除。
        if args.keys.contains("outcomeNote") {
            payload["outcomeNote"] = (args["outcomeNote"] as? String) ?? NSNull()
        }
        guard !payload.isEmpty else {
            return toolError("没有提供任何要修改的内容")
        }
        return call("PATCH", "/api/tasks/\(id)", body: encodeBody(payload))

    case "todo_complete":
        guard let id = stringArg("id"), UUID(uuidString: id) != nil else {
            return toolError("必须提供有效的任务 ID（先用 todo_list / todo_search 查询）")
        }
        let completed = args["completed"] as? Bool ?? true
        let action = completed ? "complete" : "reopen"
        return call("POST", "/api/tasks/\(id)/\(action)")

    case "todo_cancel":
        guard let id = stringArg("id"), UUID(uuidString: id) != nil else {
            return toolError("必须提供有效的任务 ID（先用 todo_list / todo_search 查询）")
        }
        var payload: [String: Any] = [:]
        if let note = stringArg("note") { payload["note"] = note }
        return call("POST", "/api/tasks/\(id)/cancel", body: encodeBody(payload))

    case "todo_search":
        var items: [URLQueryItem] = []
        if let query = stringArg("query") {
            items.append(URLQueryItem(name: "q", value: query))
        }
        if let from = stringArg("fromDate") {
            items.append(URLQueryItem(name: "from", value: from))
        }
        if let to = stringArg("toDate") {
            items.append(URLQueryItem(name: "to", value: to))
        }
        items.append(URLQueryItem(name: "limit", value: stringArg("limit") ?? "50"))
        var components = URLComponents(string: "/api/search")!
        components.queryItems = items
        return call("GET", components.string ?? "/api/search")

    default:
        return toolError("未知工具 \(name)")
    }
}

// MARK: - 主循环

while let line = readLine() {
    let trimmed = line.trimmingCharacters(in: .whitespaces)
    guard !trimmed.isEmpty else { continue }
    guard let object = (try? JSONSerialization.jsonObject(with: Data(trimmed.utf8))) as? [String: Any] else {
        continue
    }
    guard let method = object["method"] as? String else { continue }

    // 无 id 的消息是通知，按规范不回复。
    let id = object["id"]
    if id == nil || id is NSNull { continue }
    let params = object["params"] as? [String: Any] ?? [:]

    switch method {
    case "initialize":
        let version = params["protocolVersion"] as? String ?? "2025-06-18"
        sendResult(id, [
            "protocolVersion": version,
            "capabilities": ["tools": [String: Any]()],
            "serverInfo": ["name": "today-note", "version": "0.1.0"],
        ])
    case "ping":
        sendResult(id, [String: Any]())
    case "tools/list":
        sendResult(id, ["tools": ToolDefinitions.all])
    case "tools/call":
        sendResult(id, callTool(params))
    default:
        sendProtocolError(id, -32601, "未知方法 \(method)")
    }
}

exit(0)
