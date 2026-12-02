import AppKit
import Foundation
import SwiftUI

/// wallhaven.cc 动漫壁纸搜索：App 内搜索角色壁纸并下载为自定义形象。
/// 素材由用户自行挑选使用（本地自用），平台自带 DMCA 权利处理机制。
struct WallhavenResult: Identifiable, Decodable {
    let id: String
    let path: String          // 原图直链（png/jpg）
    let resolution: String

    struct Thumbs: Decodable, Equatable {
        let small: String
    }

    let thumbs: Thumbs

    var fileExtension: String {
        let ext = (path as NSString).pathExtension.lowercased()
        return ext.isEmpty ? "jpg" : ext
    }
}

private struct WallhavenResponse: Decodable {
    let data: [WallhavenResult]
}

enum WallhavenStore {
    /// 搜索动漫分类壁纸（SFW）。
    static func search(query: String) async throws -> [WallhavenResult] {
        var components = URLComponents(string: "https://wallhaven.cc/api/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "categories", value: "010"),   // 仅 anime 分类
            URLQueryItem(name: "purity", value: "100"),       // 仅 SFW
            URLQueryItem(name: "sorting", value: "relevance"),
        ]
        let (data, _) = try await URLSession.shared.data(from: components.url!)
        return try JSONDecoder().decode(WallhavenResponse.self, from: data).data
    }

    /// 把选中的壁纸下载为自定义形象，返回用于选中切换的存储 key。
    static func downloadAsMascot(_ result: WallhavenResult) async throws -> String {
        let (data, response) = try await URLSession.shared.data(from: URL(string: result.path)!)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NSError(domain: "Wallhaven", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "壁纸下载失败，请换一张试试"])
        }
        let fileName = "wallhaven-\(result.id).\(result.fileExtension)"
        let target = CustomMascotStore.directory.appendingPathComponent(fileName)
        try data.write(to: target, options: .atomic)
        return CustomMascot.selectionKey(for: CustomMascot(
            fileName: fileName,
            displayName: "wallhaven-\(result.id)",
            url: target,
            isAnimated: result.fileExtension == "gif",
            alertSpeeches: nil,
            scale: 1.0,
            headRatio: nil
        ))
    }
}

/// wallhaven 搜索面板：关键词搜索 → 缩略图列表 → 一键设为形象。
struct WallhavenSearchSheet: View {
    /// 选中壁纸后回调（返回存储 key），调用方负责切换与关闭。
    let onPicked: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [WallhavenResult] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var message: String?

    var body: some View {
        VStack(spacing: 12) {
            Text("搜索动漫壁纸（wallhaven）")
                .font(.headline)
            HStack(spacing: 8) {
                TextField("角色名，如 月野兔 / 鸣人 / 路飞", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { Task { await search() } }
                Button("搜索") {
                    Task { await search() }
                }
                .disabled(query.trimmingCharacters(in: .whitespaces).isEmpty || isSearching)
            }
            if isSearching {
                ProgressView().controlSize(.small)
            } else if let errorMessage {
                Text(errorMessage)
                    .font(.callout)
                    .foregroundStyle(.red)
            } else if results.isEmpty {
                Text("输入角色名开始搜索（仅 SFW 动漫分类）")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                List(results) { result in
                    HStack(spacing: 10) {
                        AsyncImage(url: URL(string: result.thumbs.small)) { phase in
                            if let image = phase.image {
                                image.resizable().aspectRatio(contentMode: .fit)
                            } else {
                                Rectangle().fill(.quaternary)
                            }
                        }
                        .frame(width: 72, height: 44)
                        .cornerRadius(4)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(result.resolution)
                                .font(.system(size: 11, weight: .medium))
                            Text(result.fileExtension.uppercased())
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("设为形象") {
                            Task {
                                do {
                                    let key = try await WallhavenStore.downloadAsMascot(result)
                                message = "已下载并切换为该壁纸形象。"
                                    message = "已下载并切换为该壁纸形象。"
                                    onPicked(key)
                                    dismiss()
                                } catch {
                                    errorMessage = error.localizedDescription
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                    .padding(.vertical, 2)
                }
                .listStyle(.inset)
            }
            if let message {
                Text(message).font(.callout).foregroundStyle(.green)
            }
            HStack {
                Spacer()
                Button("关闭") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(16)
        .frame(width: 480, height: 460)
    }

    private func search() async {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isSearching = true
        errorMessage = nil
        defer { isSearching = false }
        do {
            results = try await WallhavenStore.search(query: trimmed)
            if results.isEmpty {
                errorMessage = "没有找到匹配的壁纸，换个关键词试试。"
            }
        } catch {
            errorMessage = "搜索失败：\(error.localizedDescription)"
        }
    }
}
