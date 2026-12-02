import Foundation

/// server.json：端口与令牌的本地发现文件，供 MCP 适配器读取。
/// 令牌正本在 Keychain，这里只是本机 (0600) 镜像。
struct ServerInfo: Codable, Equatable {
    let port: Int
    let token: String
}

enum ServerInfoFile {
    static var url: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("TodayNote", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("server.json")
    }

    static func write(port: Int, token: String) {
        let info = ServerInfo(port: port, token: token)
        guard let data = try? JSONEncoder().encode(info) else { return }
        do {
            try data.write(to: url, options: .atomic)
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: url.path
            )
        } catch {
            NSLog("TodayNote: 写入 server.json 失败：\(error)")
        }
    }

    static func read() -> ServerInfo? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(ServerInfo.self, from: data)
    }
}
