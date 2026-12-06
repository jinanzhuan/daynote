import Darwin
import Dispatch
import Foundation

/// 仅监听 127.0.0.1 的本地 HTTP API。
/// 所有写操作都经由本进程的 TaskStore 完成，避免多进程并发写库。
///
/// 网络层使用 BSD socket 直接绑定回环地址（Network.framework 的 NWListener
/// 无法绑定指定地址），I/O 由专用 poll 线程驱动。
///
/// 并发说明：可变状态只在主线程访问；类标记为 @unchecked Sendable 是为了
/// 能被 poll 线程回调捕获。请求通过信号量同步等待主线程处理结果。
final class LocalAPIServer: @unchecked Sendable {
    static let defaultPort: UInt16 = 47816
    /// 端口被占用时依次尝试的上限。
    static let portProbeLimit = 30

    private let store: TaskStore
    private let token: String

    private var listener: SocketListener?
    /// 只在主线程访问
    private(set) var port: UInt16 = 0

    init(store: TaskStore, token: String = KeychainTokenStore.loadOrCreateToken()) {
        self.store = store
        self.token = token
    }

    // MARK: - 启动

    func start() {
        let listener = SocketListener { [weak self] fd in
            guard let self else { return nil }
            return ConnectionIO(fileDescriptor: fd) { request, completion in
                self.dispatch(request, completion: completion)
            }
        }
        let boundPort = listener.bindAndListen(
            preferred: Self.defaultPort,
            probeLimit: Self.portProbeLimit
        )
        guard let boundPort else {
            NSLog("TodayNote: 本地 API 无法绑定任何端口")
            return
        }
        self.listener = listener
        DispatchQueue.main.async { [weak self] in
            self?.finishStartup(port: boundPort)
        }
    }

    func stop() {
        listener?.close()
        listener = nil
    }

    @MainActor
    private func finishStartup(port: UInt16) {
        self.port = port
        ServerInfoFile.write(port: Int(port), token: token)
        NSLog("TodayNote: 本地 API 已启动，端口 \(port)")
    }

    // MARK: - 连接

    /// poll 线程调用：跳到主线程处理，等待结果后回传。
    private func dispatch(_ request: HTTPRequest, completion: @escaping @Sendable (HTTPResponse) -> Void) {
        let box = LockedBox<HTTPResponse>()
        let semaphore = DispatchSemaphore(value: 0)
        Task { @MainActor in
            let response = process(request)
            box.set(response)
            semaphore.signal()
        }
        semaphore.wait()
        completion(box.get() ?? .error(500, "internal error"))
    }

    // MARK: - 路由（主线程）

    /// 处理单个 API 请求。internal 以便单元测试直接调用。
    @MainActor
    func process(_ request: HTTPRequest) -> HTTPResponse {
        guard request.path.hasPrefix("/api/") else {
            return .error(404, "not found")
        }
        if request.path == "/api/health" {
            return .json(200, ["status": "ok", "app": "TodayNote"])
        }
        guard let token = request.bearerToken, token == self.token else {
            return .error(401, "需要有效令牌（Authorization: Bearer <token>）")
        }

        let components = request.path.split(separator: "/").map(String.init)
        let parts = Array(components.dropFirst())  // 去掉 "api" 前缀
        let method = request.method

        if parts == ["tasks"] {
            switch method {
            case "GET": return listTasks(request)
            case "POST": return addTask(request)
            default: return .error(405, "方法不支持 \(method) \(request.path)")
            }
        }
        if parts.count == 2, parts[0] == "tasks" {
            let id = parts[1]
            switch method {
            case "GET": return getTask(id)
            case "PATCH", "PUT": return updateTask(id, request)
            default: return .error(405, "方法不支持 \(method) \(request.path)")
            }
        }
        if parts.count == 3, parts[0] == "tasks", parts[2] == "complete" {
            switch method {
            case "POST": return completeOrReopen(parts[1], complete: true)
            default: return .error(405, "方法不支持 \(method) \(request.path)")
            }
        }
        if parts.count == 3, parts[0] == "tasks", parts[2] == "reopen" {
            switch method {
            case "POST": return completeOrReopen(parts[1], complete: false)
            default: return .error(405, "方法不支持 \(method) \(request.path)")
            }
        }
        if parts.count == 3, parts[0] == "tasks", parts[2] == "cancel" {
            switch method {
            case "POST": return cancelTask(parts[1], request)
            default: return .error(405, "方法不支持 \(method) \(request.path)")
            }
        }
        if parts == ["search"] {
            switch method {
            case "GET": return search(request)
            default: return .error(405, "方法不支持 \(method) \(request.path)")
            }
        }
        return .error(404, "未知接口 \(request.method) \(request.path)")
    }

    @MainActor
    private func listTasks(_ request: HTTPRequest) -> HTTPResponse {
        let view = request.query["view"] ?? "today"
        let limit = intParam(request.query["limit"], default: 50, range: 1...200)

        let now = store.now
        let all: [TaskItem]
        switch view {
        case "today":
            all = store.todayTasks
        case "overdue":
            all = store.overdueTasks
        case "future":
            all = store.futureTasks
        case "completed":
            all = store.completedTasks
        case "cancelled":
            all = store.cancelledTasks
        case "desktop":
            // 桌面视图返回结构化摘要，与便签展示一致。
            let overdue = store.overdueTasks
            let preview = Array(overdue.prefix(StickyState.overduePreviewLimit))
            let payload: [String: Any] = [
                "view": "desktop",
                "overdue": preview.map { $0.makeDTO(now: now).asJSONObject },
                "overdueTotal": overdue.count,
                "overdueHidden": max(0, overdue.count - StickyState.overduePreviewLimit),
                "today": store.todayTasks.map { $0.makeDTO(now: now).asJSONObject },
                "incompleteCount": store.desktopIncompleteCount,
            ]
            return .json(200, payload)
        case "all":
            all = store.allTasksForOverview
        default:
            return .error(400, "未知视图 \(view)，可选 desktop/today/overdue/future/completed/cancelled/all")
        }

        let total = all.count
        let truncated = total > limit
        let tasks = all.prefix(limit).map { $0.makeDTO(now: now) }
        let payload: [String: Any] = [
            "view": view,
            "tasks": tasks.map(\.asJSONObject),
            "total": total,
            "truncated": truncated,
        ]
        return .json(200, payload)
    }

    @MainActor
    private func addTask(_ request: HTTPRequest) -> HTTPResponse {
        guard let payload = decodeObject(request.body) else {
            return .error(400, "请求体必须是 JSON 对象")
        }
        guard let title = payload["title"] as? String, !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            return .error(400, "title 不能为空")
        }
        let notes = payload["notes"] as? String ?? ""
        let source = payload["source"] as? String ?? "manual"
        let plannedDate: Date?
        if let raw = payload["plannedDate"] as? String, !raw.isEmpty {
            guard let date = parsePlannedDate(raw) else {
                return .error(400, "plannedDate 无法解析：\(raw)，请用 yyyy-MM-dd")
            }
            plannedDate = date
        } else {
            plannedDate = nil
        }
        let dueDate: Date?
        if let raw = payload["dueDate"] as? String, !raw.isEmpty {
            guard let date = parsePlannedDate(raw) else {
                return .error(400, "dueDate 无法解析：\(raw)，请用 yyyy-MM-dd")
            }
            dueDate = date
        } else {
            dueDate = nil
        }

        guard let task = store.addTask(title: title, notes: notes, plannedDate: plannedDate, dueDate: dueDate, sourceRaw: source) else {
            return .error(400, "任务创建失败")
        }
        return .json(201, task.makeDTO(now: store.now).asJSONObject)
    }

    @MainActor
    private func getTask(_ idText: String) -> HTTPResponse {
        guard let id = UUID(uuidString: idText) else {
            return .error(400, "任务 ID 格式错误：\(idText)")
        }
        guard let task = store.find(id: id) else {
            return .error(404, "任务不存在或已删除")
        }
        return .json(200, task.makeDTO(now: store.now).asJSONObject)
    }

    @MainActor
    private func updateTask(_ idText: String, _ request: HTTPRequest) -> HTTPResponse {
        guard let id = UUID(uuidString: idText) else {
            return .error(400, "任务 ID 格式错误：\(idText)")
        }
        guard store.find(id: id) != nil else {
            return .error(404, "任务不存在或已删除")
        }
        guard let payload = decodeObject(request.body) else {
            return .error(400, "请求体必须是 JSON 对象")
        }
        let plannedDate: Date?
        if let raw = payload["plannedDate"] as? String, !raw.isEmpty {
            guard let date = parsePlannedDate(raw) else {
                return .error(400, "plannedDate 无法解析：\(raw)，请用 yyyy-MM-dd")
            }
            plannedDate = date
        } else {
            plannedDate = nil
        }
        // dueDate 支持 null（清除）与 yyyy-MM-dd（设置）；字段缺省表示不修改。
        let dueDate: Date??
        if payload.keys.contains("dueDate") {
            if let raw = payload["dueDate"] as? String, !raw.isEmpty {
                guard let date = parsePlannedDate(raw) else {
                    return .error(400, "dueDate 无法解析：\(raw)，请用 yyyy-MM-dd")
                }
                dueDate = .some(date)
            } else {
                dueDate = .some(nil)
            }
        } else {
            dueDate = nil
        }
        guard let updated = store.updateTask(
            id: id,
            title: payload["title"] as? String,
            notes: payload["notes"] as? String,
            plannedDate: plannedDate,
            dueDate: dueDate
        ) else {
            return .error(400, "更新失败（标题不能为空）")
        }
        // 超期理由 / 结局说明：字段缺省不修改，null 或字符串（含空串）写入。
        if payload.keys.contains("outcomeNote") {
            let note = payload["outcomeNote"] as? String
            _ = store.updateOutcomeNote(id: id, note: note)
        }
        return .json(200, (store.find(id: id) ?? updated).makeDTO(now: store.now).asJSONObject)
    }

    @MainActor
    private func completeOrReopen(_ idText: String, complete: Bool) -> HTTPResponse {
        guard let id = UUID(uuidString: idText) else {
            return .error(400, "任务 ID 格式错误：\(idText)")
        }
        let result = complete ? store.completeTask(id: id) : store.reopenTask(id: id)
        guard let task = result else {
            return .error(404, "任务不存在或已删除")
        }
        return .json(200, task.makeDTO(now: store.now).asJSONObject)
    }

    /// 废弃任务（放弃、不再做）。请求体可选 {"note": "理由"}。
    @MainActor
    private func cancelTask(_ idText: String, _ request: HTTPRequest) -> HTTPResponse {
        guard let id = UUID(uuidString: idText) else {
            return .error(400, "任务 ID 格式错误：\(idText)")
        }
        guard store.find(id: id) != nil else {
            return .error(404, "任务不存在或已删除")
        }
        var note: String?
        if let payload = decodeObject(request.body) {
            note = payload["note"] as? String
        }
        guard let task = store.cancelTask(id: id, note: note) else {
            return .error(400, "废弃失败（已完成的任务不能废弃，先重新打开）")
        }
        return .json(200, task.makeDTO(now: store.now).asJSONObject)
    }

    @MainActor
    private func search(_ request: HTTPRequest) -> HTTPResponse {
        let query = request.query["q"] ?? ""
        let limit = intParam(request.query["limit"], default: 50, range: 1...200)
        let fromDate = request.query["from"].flatMap(Formatting.parseISODate)
        let toDate = request.query["to"].flatMap(Formatting.parseISODate)

        let lowercased = query.lowercased()
        let hasText = !lowercased.isEmpty
        let hasDate = fromDate != nil || toDate != nil
        // 无任何条件的搜索返回空结果，避免被用作全量导出。
        guard hasText || hasDate else {
            return .json(200, ["query": query, "tasks": [], "total": 0, "truncated": false])
        }

        let results = store.tasks.filter { task in
            let textMatch = hasText
                && (task.title.lowercased().contains(lowercased) || task.notes.lowercased().contains(lowercased))
            var dateMatch = false
            if let from = fromDate, let to = toDate {
                dateMatch = inRange(task.plannedDate, from, to) || inRangeOptional(task.completedAt, from, to)
            } else if let from = fromDate {
                dateMatch = sameDay(task.plannedDate, from) || sameDayOrNil(task.completedAt, from)
            } else if let to = toDate {
                dateMatch = sameDay(task.plannedDate, to) || sameDayOrNil(task.completedAt, to)
            }
            return textMatch || dateMatch
        }
        .sortedByPlanOrder()

        let total = results.count
        let tasks = results.prefix(limit).map { $0.makeDTO(now: store.now) }
        let payload: [String: Any] = [
            "query": query,
            "tasks": tasks.map(\.asJSONObject),
            "total": total,
            "truncated": total > limit,
        ]
        return .json(200, payload)
    }

    // MARK: - 辅助

    private func sameDay(_ a: Date, _ b: Date) -> Bool {
        TaskClassification.isSameDay(a, b)
    }

    private func sameDayOrNil(_ a: Date?, _ b: Date) -> Bool {
        a.map { TaskClassification.isSameDay($0, b) } ?? false
    }

    private func inRange(_ date: Date, _ from: Date, _ to: Date) -> Bool {
        let day = TaskClassification.plannedDay(of: date)
        return day >= from && day <= to
    }

    private func inRangeOptional(_ date: Date?, _ from: Date, _ to: Date) -> Bool {
        date.map { inRange($0, from, to) } ?? false
    }

    private func parsePlannedDate(_ raw: String) -> Date? {
        if let date = Formatting.parseISODate(raw) { return date }
        // 兼容完整 ISO8601 时间戳。
        if let date = Formatting.isoTimestamp.date(from: raw) {
            return TaskClassification.plannedDay(of: date)
        }
        return nil
    }

    private func intParam(_ raw: String?, default defaultValue: Int, range: ClosedRange<Int>) -> Int {
        guard let raw, let value = Int(raw), range.contains(value) else { return defaultValue }
        return value
    }

    private func decodeObject(_ data: Data) -> [String: Any]? {
        guard !data.isEmpty,
              let object = try? JSONSerialization.jsonObject(with: data),
              let payload = object as? [String: Any] else { return nil }
        return payload
    }
}

extension TaskDTO {
    var asJSONObject: [String: Any] {
        let data = (try? JSONEncoder().encode(self)) ?? Data()
        return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }
}

/// 信号量同步用的线程安全小盒子。
private final class LockedBox<T>: @unchecked Sendable {
    private var value: T?
    private let lock = NSLock()

    func set(_ newValue: T) {
        lock.lock()
        value = newValue
        lock.unlock()
    }

    func get() -> T? {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}

// MARK: - BSD Socket 监听（专用线程 + poll）

/// 只绑定 127.0.0.1 的 TCP 监听器。
///
/// 本机环境（macOS 27.0.1）上 DispatchSourceRead 对已 accept 的 socket 不触发，
/// 因此放弃 dispatch 事件源，改用专用后台线程 + 经典 poll 循环：
/// 确定性最高，且连接数量极小（本地单用户 API），开销可以忽略。
final class SocketListener: @unchecked Sendable {
    private var serverFD: Int32 = -1
    private var connections: [Int32: ConnectionIO] = [:]
    private let makeConnection: @Sendable (Int32) -> ConnectionIO?
    /// poll 线程与 close() 之间的停止标记。
    private let stateLock = NSLock()
    private var shouldRun = false

    init(makeConnection: @escaping @Sendable (Int32) -> ConnectionIO?) {
        self.makeConnection = makeConnection
    }

    /// 绑定并监听；从首选端口开始依次尝试，返回实际绑定的端口。
    func bindAndListen(preferred: UInt16, probeLimit: Int) -> UInt16? {
        var bound: UInt16?
        stateLock.lock()
        for offset in 0..<probeLimit {
            let candidate = preferred + UInt16(offset)
            if let port = bindAndListen(single: candidate) {
                bound = port
                break
            }
            if candidate == UInt16.max { break }
        }
        if bound != nil {
            shouldRun = true
        }
        stateLock.unlock()
        guard bound != nil else { return nil }

        let thread = Thread { [weak self] in
            self?.pollLoop()
        }
        thread.name = "todaynote.localapi"
        thread.start()
        return bound
    }

    private func bindAndListen(single port: UInt16) -> UInt16? {
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return nil }

        var reuse: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &reuse, socklen_t(MemoryLayout<Int32>.size))
        var noSigPipe: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &noSigPipe, socklen_t(MemoryLayout<Int32>.size))

        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = port.bigEndian
        address.sin_addr = in_addr(s_addr: INADDR_LOOPBACK.bigEndian)

        let bindResult = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
                Darwin.bind(fd, sa, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        guard bindResult == 0 else {
            Darwin.close(fd)
            return nil
        }
        guard Darwin.listen(fd, 16) == 0 else {
            Darwin.close(fd)
            return nil
        }
        // 监听 fd 也必须非阻塞：poll 提示可读后，accept 循环要能以 EAGAIN 收尾。
        let serverFlags = fcntl(fd, F_GETFL, 0)
        fcntl(fd, F_SETFL, serverFlags | O_NONBLOCK)
        serverFD = fd
        return port
    }

    func close() {
        stateLock.lock()
        shouldRun = false
        stateLock.unlock()
    }

    /// poll 主循环：只在专用线程上运行。
    private func pollLoop() {
        stateLock.lock()
        let running = shouldRun
        stateLock.unlock()
        guard running else { return }

        while true {
            stateLock.lock()
            let keepRunning = shouldRun
            stateLock.unlock()
            guard keepRunning else { break }

            var pollfds: [pollfd] = []
            if serverFD >= 0 {
                pollfds.append(pollfd(fd: serverFD, events: Int16(POLLIN), revents: 0))
            }
            for fd in connections.keys {
                pollfds.append(pollfd(fd: fd, events: Int16(POLLIN | POLLHUP), revents: 0))
            }
            guard !pollfds.isEmpty else { usleep(200_000); continue }

            let result = pollfds.withUnsafeMutableBufferPointer { buffer in
                poll(buffer.baseAddress, UInt32(buffer.count), 500)
            }
            guard result > 0 else { continue }

            for entry in pollfds {
                if entry.fd == serverFD {
                    if entry.revents & Int16(POLLIN) != 0 {
                        acceptPending()
                    }
                } else if entry.revents & (Int16(POLLIN) | Int16(POLLHUP) | Int16(POLLERR)) != 0 {
                    if let io = connections[entry.fd] {
                        io.drain()
                        if io.isMarkedClosed {
                            connections[entry.fd] = nil
                        }
                    }
                }
            }
        }

        // 退出前清理所有连接。
        for io in connections.values {
            io.closeConnection()
        }
        connections.removeAll()
        if serverFD >= 0 {
            Darwin.close(serverFD)
            serverFD = -1
        }
    }

    private func acceptPending() {
        while true {
            var address = sockaddr()
            var length = socklen_t(MemoryLayout<sockaddr>.size)
            let fd = Darwin.accept(serverFD, &address, &length)
            if fd < 0 {
                if errno == EAGAIN || errno == EWOULDBLOCK { return }
                if errno == EINTR { continue }
                return
            }
            var noSigPipe: Int32 = 1
            setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &noSigPipe, socklen_t(MemoryLayout<Int32>.size))
            // DispatchIO / poll 都要求非阻塞 socket。
            let flags = fcntl(fd, F_GETFL, 0)
            fcntl(fd, F_SETFL, flags | O_NONBLOCK)
            // 防御性校验：只处理回环来源。
            var clientAddress = sockaddr_in()
            memcpy(&clientAddress, &address, min(MemoryLayout<sockaddr_in>.size, Int(length)))
            let isLoopback = address.sa_family == sa_family_t(AF_INET)
                && clientAddress.sin_addr.s_addr == INADDR_LOOPBACK.bigEndian
            guard isLoopback else {
                Darwin.close(fd)
                continue
            }
            guard let io = makeConnection(fd) else {
                Darwin.close(fd)
                continue
            }
            connections[fd] = io
        }
    }
}

/// 单个连接：累积字节 → 解析请求 → 主线程处理 → 回写响应后关闭。
/// 全部状态只在 poll 线程上访问。
final class ConnectionIO: @unchecked Sendable {
    let fd: Int32
    private(set) var isMarkedClosed = false
    private var buffer = Data()
    private let onRequest: @Sendable (HTTPRequest, @escaping @Sendable (HTTPResponse) -> Void) -> Void

    init(fileDescriptor fd: Int32, onRequest: @escaping @Sendable (HTTPRequest, @escaping @Sendable (HTTPResponse) -> Void) -> Void) {
        self.fd = fd
        self.onRequest = onRequest
    }

    /// poll 线程调用：尽量读完可读数据。
    func drain() {
        guard !isMarkedClosed else { return }
        var chunk = [UInt8](repeating: 0, count: 65536)
        let chunkSize = chunk.count
        while true {
            let n = chunk.withUnsafeMutableBytes { raw in
                Darwin.read(fd, raw.baseAddress, chunkSize)
            }
            if n > 0 {
                buffer.append(contentsOf: chunk[0..<n])
                if let request = HTTPParser.parse(buffer) {
                    buffer.removeAll()
                    onRequest(request) { [weak self] response in
                        guard let self else { return }
                        self.send(response)
                    }
                    return
                }
                if buffer.count > HTTPParser.maxRequestSize {
                    send(.error(413, "请求过大"))
                    return
                }
                continue
            }
            if n == 0 {
                // 对端关闭
                closeConnection()
                return
            }
            if errno == EAGAIN || errno == EWOULDBLOCK {
                return  // 数据读完了
            }
            if errno == EINTR { continue }
            closeConnection()
            return
        }
    }

    private func send(_ response: HTTPResponse) {
        guard !isMarkedClosed else { return }
        let head = "HTTP/1.1 \(response.status) \(response.statusText)\r\n"
            + "Content-Type: \(response.contentType)\r\n"
            + "Content-Length: \(response.body.count)\r\n"
            + "Connection: close\r\n\r\n"
        let payload = Data(head.utf8) + response.body
        payload.withUnsafeBytes { raw in
            let bytes = raw.bindMemory(to: UInt8.self)
            guard let base = bytes.baseAddress else { return }
            var offset = 0
            while offset < bytes.count {
                let n = Darwin.write(fd, base + offset, bytes.count - offset)
                if n > 0 {
                    offset += n
                    continue
                }
                if n < 0, errno == EINTR { continue }
                if n < 0, errno == EAGAIN || errno == EWOULDBLOCK {
                    var pollFD = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
                    _ = poll(&pollFD, 1, 5000)
                    continue
                }
                break
            }
        }
        closeConnection()
    }

    func closeConnection() {
        guard !isMarkedClosed else { return }
        isMarkedClosed = true
        Darwin.close(fd)
    }
}
