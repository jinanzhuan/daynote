import AppKit
import SwiftUI

/// 应用图标绘制：浅色便签纸 + 勾选行 + 琥珀色滞留角标，
/// 与「今日签」的产品语义（待办便签）一致。
struct AppIconCanvas: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            // macOS 图标圆角底（系统风格 squircle 近似）
            RoundedRectangle(cornerRadius: size * 0.2237, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.29, green: 0.55, blue: 0.98),
                            Color(red: 0.20, green: 0.38, blue: 0.86),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // 便签纸
            RoundedRectangle(cornerRadius: size * 0.07, style: .continuous)
                .fill(.white)
                .frame(width: size * 0.585, height: size * 0.585)
                .shadow(color: .black.opacity(0.18), radius: size * 0.03, y: size * 0.012)
                .offset(y: -size * 0.012)

            // 三行待办：两行已完成（勾）、一行未完成
            VStack(alignment: .leading, spacing: size * 0.052) {
                iconRow(done: true)
                iconRow(done: true)
                iconRow(done: false)
            }
            .offset(y: -size * 0.012)

            // 琥珀色滞留角标（产品里历史未完成的唯一强调色）
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.99, green: 0.75, blue: 0.26),
                            Color(red: 0.93, green: 0.58, blue: 0.06),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.155, height: size * 0.155)
                .overlay(
                    Circle().strokeBorder(.white, lineWidth: size * 0.016)
                )
                .shadow(color: .black.opacity(0.22), radius: size * 0.02, y: size * 0.008)
                .offset(x: size * 0.235, y: -size * 0.235)
        }
        .frame(width: size, height: size)
    }

    private func iconRow(done: Bool) -> some View {
        HStack(spacing: size * 0.042) {
            ZStack {
                Circle()
                    .fill(done ? Color(red: 0.24, green: 0.60, blue: 0.98) : Color.clear)
                Circle()
                    .strokeBorder(
                        done ? Color.clear : Color(red: 0.72, green: 0.74, blue: 0.78),
                        lineWidth: size * 0.013
                    )
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.062, weight: .heavy))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: size * 0.095, height: size * 0.095)

            Capsule()
                .fill(done ? Color(red: 0.78, green: 0.80, blue: 0.84) : Color(red: 0.42, green: 0.45, blue: 0.50))
                .frame(width: done ? size * 0.225 : size * 0.26, height: size * 0.042)
        }
    }
}

enum AppIconGenerator {
    /// 生成 .iconset 所需的全部尺寸 PNG。
    @MainActor
    static func generateIcons(into directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        // macOS 图标规范：16/32/128/256/512，各含 @1x @2x。
        let entries: [(name: String, pixels: Int)] = [
            ("icon_16x16", 16), ("icon_16x16@2x", 32),
            ("icon_32x32", 32), ("icon_32x32@2x", 64),
            ("icon_128x128", 128), ("icon_128x128@2x", 256),
            ("icon_256x256", 256), ("icon_256x256@2x", 512),
            ("icon_512x512", 512), ("icon_512x512@2x", 1024),
        ]

        for entry in entries {
            let side = CGFloat(entry.pixels)
            let renderer = ImageRenderer(content: AppIconCanvas(size: side))
            // 以 1:1 像素渲染：内容尺寸已等于目标像素数。
            renderer.scale = 1
            guard let image = renderer.nsImage,
                  let tiff = image.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff),
                  let png = rep.representation(using: .png, properties: [:]) else {
                throw NSError(
                    domain: "AppIconGenerator",
                    code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "渲染 \(entry.name) 失败"]
                )
            }
            try png.write(to: directory.appendingPathComponent(entry.name + ".png"))
        }
    }
}
