import Foundation
import Security

/// 本地 API 随机令牌。
///
/// 稳定性策略：server.json（0600）是跨启动/跨构建的快速通道；Keychain 作为
/// 令牌正本由后台线程异步维护（仅写入）。跨 ad-hoc 签名读取 Keychain 会触发
/// securityd 授权交互，绝不能出现在启动关键路径上。
enum KeychainTokenStore {
    static let service = "com.todaynote.localapi"
    static let account = "api-token"

    static func loadOrCreateToken() -> String {
        if let file = ServerInfoFile.read()?.token, !file.isEmpty {
            saveInBackground(file)
            return file
        }
        let token = generateToken()
        saveInBackground(token)
        return token
    }

    /// 后台维护 Keychain 镜像；即使弹出授权框也不阻塞启动。
    private static func saveInBackground(_ token: String) {
        DispatchQueue.global(qos: .utility).async {
            save(token)
        }
    }

    private static func save(_ token: String) {
        let data = Data(token.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let update: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        guard status != errSecSuccess else { return }
        SecItemAdd(query.merging(update) { _, new in new } as CFDictionary, nil)
    }

    private static func generateToken() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        let result = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        if result != errSecSuccess {
            // SecRandom 理论上不会失败；兜底用系统随机源。
            for index in bytes.indices {
                bytes[index] = UInt8.random(in: 0...255)
            }
        }
        return bytes.map { String(format: "%02x", $0) }.joined()
    }
}
