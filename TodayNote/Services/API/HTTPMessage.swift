import Foundation

/// 最小 HTTP/1.1 消息模型与解析，只服务本地 API 的简单请求。
struct HTTPRequest: Sendable, Equatable {
    var method: String
    /// 不含 query 的路径
    var path: String
    var query: [String: String]
    /// 小写 key
    var headers: [String: String]
    var body: Data

    var bearerToken: String? {
        guard let auth = headers["authorization"], auth.lowercased().hasPrefix("bearer ") else { return nil }
        return String(auth.dropFirst(7)).trimmingCharacters(in: .whitespaces)
    }
}

struct HTTPResponse: Sendable {
    var status: Int
    var body: Data
    var contentType: String

    static func json(_ status: Int, _ object: Any) -> HTTPResponse {
        let data = (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]))
            ?? Data("{}".utf8)
        return HTTPResponse(status: status, body: data, contentType: "application/json; charset=utf-8")
    }

    static func error(_ status: Int, _ message: String) -> HTTPResponse {
        .json(status, ["error": message])
    }

    var statusText: String {
        switch status {
        case 200: return "OK"
        case 201: return "Created"
        case 400: return "Bad Request"
        case 401: return "Unauthorized"
        case 404: return "Not Found"
        case 405: return "Method Not Allowed"
        case 413: return "Payload Too Large"
        case 500: return "Internal Server Error"
        default: return "Status \(status)"
        }
    }
}

enum HTTPParser {
    static let maxRequestSize = 1_048_576

    /// 解析单个完整请求；数据不完整时返回 nil。
    static func parse(_ data: Data) -> HTTPRequest? {
        let bytes = [UInt8](data)
        let separator = Array("\r\n\r\n".utf8)
        guard let headerEnd = find(bytes: bytes, pattern: separator) else { return nil }

        let headerBytes = bytes[0..<headerEnd]
        guard let headerText = String(bytes: headerBytes, encoding: .utf8) else { return nil }
        var lines = headerText.components(separatedBy: "\r\n")
        guard !lines.isEmpty else { return nil }

        let requestLine = lines.removeFirst().components(separatedBy: " ")
        guard requestLine.count >= 2 else { return nil }
        let method = requestLine[0].uppercased()
        let target = requestLine[1]

        var headers: [String: String] = [:]
        for line in lines {
            guard let index = line.firstIndex(of: ":") else { continue }
            let key = String(line[line.startIndex..<index]).trimmingCharacters(in: .whitespaces).lowercased()
            let value = String(line[line.index(after: index)...]).trimmingCharacters(in: .whitespaces)
            headers[key] = value
        }

        let contentLength = Int(headers["content-length"] ?? "0") ?? 0
        let bodyStart = headerEnd + separator.count
        guard bytes.count >= bodyStart + contentLength else { return nil }
        let body = Data(bytes[bodyStart..<(bodyStart + contentLength)])

        var path = target
        var query: [String: String] = [:]
        if let queryIndex = target.firstIndex(of: "?") {
            path = String(target[target.startIndex..<queryIndex])
            let queryString = String(target[target.index(after: queryIndex)...])
            for pair in queryString.components(separatedBy: "&") {
                let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                let key = parts.first.map(String.init) ?? ""
                let value = parts.count > 1 ? String(parts[1]) : ""
                query[key.removingPercentEncoding ?? key] = value.removingPercentEncoding ?? value
            }
        }

        return HTTPRequest(method: method, path: path, query: query, headers: headers, body: body)
    }

    private static func find(bytes: [UInt8], pattern: [UInt8]) -> Int? {
        guard pattern.count <= bytes.count else { return nil }
        for start in 0...(bytes.count - pattern.count) {
            var matched = true
            for offset in 0..<pattern.count where bytes[start + offset] != pattern[offset] {
                matched = false
                break
            }
            if matched { return start }
        }
        return nil
    }
}
