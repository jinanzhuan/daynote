import AppKit
import Foundation
import SwiftUI

/// 自定义形象：用户把角色素材（PNG 立绘 / GIF・APNG 动画）放入形象目录即可使用。
///
/// 目录：~/Library/Application Support/TodayNote/mascots/
/// 可选同名 JSON 配置（如 sailor-moon.json）：
///   { "speech": "我要代表月亮消灭你！", "scale": 1.15 }
struct CustomMascot: Identifiable, Equatable {
    let fileName: String       // 含扩展名，如 "sailor-moon.gif"
    let displayName: String    // 去扩展名
    let url: URL
    let isAnimated: Bool
    let alertSpeeches: [String]?
    let scale: CGFloat
    /// 伪 Live2D 分层：头部占立绘高度的比例（切线 = 颈部），nil 表示不切分。
    let headRatio: CGFloat?

    var id: String { fileName }

    /// 存储 key 前缀，与内置形象区分。
    static let selectionPrefix = "custom:"

    static func selectionKey(for mascot: CustomMascot) -> String {
        Self.selectionPrefix + mascot.fileName
    }

    static func make(fileName: String, displayName: String, url: URL, isAnimated: Bool,
                     alertSpeeches: [String]?, scale: CGFloat, headRatio: CGFloat?) -> CustomMascot {
        CustomMascot(
            fileName: fileName,
            displayName: displayName,
            url: url,
            isAnimated: isAnimated,
            alertSpeeches: alertSpeeches,
            scale: scale,
            headRatio: headRatio
        )
    }

    static func fileName(fromSelectionKey key: String) -> String? {
        guard key.hasPrefix(selectionPrefix) else { return nil }
        return String(key.dropFirst(selectionPrefix.count))
    }
}

enum CustomMascotStore {
    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("TodayNote", isDirectory: true)
            .appendingPathComponent("mascots", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static let supportedExtensions: Set<String> = ["png", "gif", "jpg", "jpeg", "webp", "heic"]

    /// 扫描形象目录，返回全部可用自定义形象。
    static func scan() -> [CustomMascot] {
        let contents = (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: .skipsHiddenFiles
        )) ?? []
        return contents
            .filter { supportedExtensions.contains($0.pathExtension.lowercased()) }
            .compactMap { url -> CustomMascot? in
                let fileName = url.lastPathComponent
                let displayName = url.deletingPathExtension().lastPathComponent
                let configuration = loadConfiguration(fileName: fileName)
                return CustomMascot(
                    fileName: fileName,
                    displayName: displayName,
                    url: url,
                    isAnimated: url.pathExtension.lowercased() == "gif",
                    alertSpeeches: configuration.speeches,
                    scale: configuration.scale,
                    headRatio: configuration.headRatio
                )
            }
            .sorted { $0.displayName < $1.displayName }
    }

    /// 加载形象图片；GIF / APNG 返回多帧表示，NSImageView 会自动播放。
    static func loadImage(for mascot: CustomMascot) -> NSImage? {
        guard let image = NSImage(contentsOf: mascot.url) else { return nil }
        // 限制缓存表示尺寸，避免超大原图占内存。
        image.size = NSSize(width: min(image.size.width, 200), height: min(image.size.height, 200))
        return image
    }

    /// 从图片链接下载并保存为自定义形象。
    /// - 支持链接直接指向 PNG / GIF；链接无扩展名时按 Content-Type 判断。
    /// - 同名文件会被覆盖。
    static func addFromURL(_ url: URL, preferredName: String?) async throws -> CustomMascot {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NSError(domain: "CustomMascot", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "图片下载失败（链接不可用或返回错误）"])
        }

        var ext = url.pathExtension.lowercased()
        if !supportedExtensions.contains(ext) {
            let mime = (httpResponse.value(forHTTPHeaderField: "Content-Type") ?? "").lowercased()
            if mime.contains("gif") {
                ext = "gif"
            } else if mime.contains("png") || mime.contains("image") {
                ext = "png"
            } else {
                throw NSError(domain: "CustomMascot", code: 2,
                              userInfo: [NSLocalizedDescriptionKey: "链接不是 PNG / GIF 图片"])
            }
        }
        guard NSImage(data: data) != nil else {
            throw NSError(domain: "CustomMascot", code: 3,
                          userInfo: [NSLocalizedDescriptionKey: "下载的内容无法解析为图片"])
        }

        let trimmedName = (preferredName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let baseName = trimmedName.isEmpty
            ? "mascot-" + String(Int(Date().timeIntervalSince1970))
            : trimmedName
        let target = directory.appendingPathComponent(baseName + "." + ext)
        try data.write(to: target, options: .atomic)

        let displayName = baseName
        let configuration = loadConfiguration(fileName: target.lastPathComponent)
        return CustomMascot(
            fileName: target.lastPathComponent,
            displayName: displayName,
            url: target,
            isAnimated: ext == "gif",
            alertSpeeches: configuration.speeches,
            scale: configuration.scale,
            headRatio: configuration.headRatio
        )
    }

    private static func configurationURL(for mascot: CustomMascot) -> URL {
        directory.appendingPathComponent(mascot.displayName + ".json")
    }

    private static func loadConfiguration(fileName: String) -> (speeches: [String]?, scale: CGFloat, headRatio: CGFloat?) {
        let displayName = (fileName as NSString).deletingPathExtension
        let url = directory.appendingPathComponent(displayName + ".json")
        guard let data = try? Data(contentsOf: url),
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return (nil, 1.0, nil)
        }
        // 兼容两种写法：speeches 数组（多句随机）或单句 speech。
        let speeches: [String]?
        if let list = object["speeches"] as? [String], !list.isEmpty {
            speeches = list
        } else if let single = object["speech"] as? String {
            speeches = [single]
        } else {
            speeches = nil
        }
        let scale = (object["scale"] as? Double).map { max(0.4, min(1.6, CGFloat($0))) } ?? 1.0
        let headRatio = (object["headRatio"] as? Double).map { max(0.2, min(0.7, CGFloat($0))) }
        return (speeches, scale, headRatio)
    }
}

/// 自定义形象渲染：NSImageView 自动播放 GIF / APNG 动画帧。
struct MascotCustomImageView: NSViewRepresentable {
    let image: NSImage

    func makeNSView(context: Context) -> NSImageView {
        let view = NSImageView()
        view.image = image
        view.imageScaling = .scaleProportionallyUpOrDown
        view.animates = true
        return view
    }

    func updateNSView(_ view: NSImageView, context: Context) {
        if view.image !== image {
            view.image = image
        }
        view.animates = true
    }
}
