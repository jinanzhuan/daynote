import AppKit
import SwiftUI

/// 角色立绘渲染器：按角色的标志配色与元素，程序化绘制 512×640 的 Q 版透明立绘。
/// 性质为风格化原创重绘（致敬角色气质，非官方画面复刻），仅本地自用。
struct MascotPortraitSpec {
    enum HairStyle {
        case spiky        // 刺猬头
        case short        // 短发
        case ponytail     // 高马尾
        case braid        // 长辫
        case fluffy       // 蓬松
        case strawHat     // 草帽 + 短发
        case longStraight // 黑长直
    }

    enum Accessory {
        case none
        case headband              // 额带护镜（火影）
        case strawHat              // 草帽（海贼）
        case blindfold             // 眼罩（咒术）
        case pokeball              // 精灵球（宝可梦）
        case bigSword              // 巨刀（死神）
        case redCoatBraid          // 红外套 + 金辫（炼金）
        case hologramPanel         // 全息面板（水星）
        case ofuda                 // 除魔纸符（火星）
        case antenna               // 头饰天线（木星）
        case heartChain            // 爱心锁链（金星）
        case topHatRose            // 高帽 + 玫瑰（假面）
        case crescentMark          // 额头月牙（露娜）
    }

    let fileName: String
    let hairTop: Color
    let hairBottom: Color
    let hairStyle: HairStyle
    let eyeColor: Color
    let topColor: Color
    let topBottom: Color
    let bottomColor: Color
    let skinColor: Color
    let accessory: Accessory
}

enum MascotPortraitRenderer {
    /// 默认生成清单已清空（按用户要求移除自动生成的角色立绘）。
    /// 如需恢复，向此数组加入 MascotPortraitSpec 即可，启动时会自动渲染为透明 PNG。
    static let defaultSpecs: [MascotPortraitSpec] = []

    /// 把立绘渲染为透明 PNG 写入目标目录；已存在的文件跳过。
    /// 若同名壁纸 JPG（旧素材）存在，立绘生成后将其移除。
    @MainActor
    static func ensureRendered(into directory: URL) {
        for spec in defaultSpecs {
            let target = directory.appendingPathComponent(spec.fileName + ".png")
            guard !FileManager.default.fileExists(atPath: target.path) else { continue }
            guard let image = render(spec: spec), let tiff = image.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff),
                  let pngData = rep.representation(using: .png, properties: [:]) else { continue }
            try? pngData.write(to: target, options: .atomic)
            let oldWallpaper = directory.appendingPathComponent(spec.fileName + ".jpg")
            try? FileManager.default.removeItem(at: oldWallpaper)
        }
    }

    @MainActor
    static func render(spec: MascotPortraitSpec) -> NSImage? {
        let content: AnyView
        switch spec.fileName {
        case "水野亚美": content = AnyView(SailorMercuryPortrait(spec: spec))
        case "火野丽": content = AnyView(SailorMarsPortrait(spec: spec))
        case "木野真琴": content = AnyView(SailorJupiterPortrait(spec: spec))
        case "爱野美奈子": content = AnyView(SailorVenusPortrait(spec: spec))
        case "夜礼服假面": content = AnyView(TuxedoMaskPortrait(spec: spec))
        case "露娜": content = AnyView(LunaPortrait(spec: spec))
        default: content = AnyView(MascotPortraitCanvas(spec: spec))
        }
        let renderer = ImageRenderer(content: content.frame(width: 512, height: 640))
        renderer.scale = 1
        return renderer.nsImage
    }
}

// MARK: - 立绘画布（512×640）

struct MascotPortraitCanvas: View {
    let spec: MascotPortraitSpec

    var body: some View {
        ZStack {
            // 腿 + 鞋
            Capsule().fill(spec.bottomColor).frame(width: 16, height: 84).offset(x: -40, y: 160)
            Capsule().fill(spec.bottomColor).frame(width: 16, height: 84).offset(x: 40, y: 160)
            Capsule().fill(.black.opacity(0.75)).frame(width: 24, height: 12).offset(x: -40, y: 232)
            Capsule().fill(.black.opacity(0.75)).frame(width: 24, height: 12).offset(x: 40, y: 232)
            // 手臂（自然垂下）+ 手
            Capsule().fill(spec.topColor).frame(width: 15, height: 72)
                .rotationEffect(.degrees(12), anchor: .top)
                .offset(x: -64, y: -28)
            Capsule().fill(spec.topColor).frame(width: 15, height: 72)
                .rotationEffect(.degrees(-12), anchor: .top)
                .offset(x: 64, y: -28)
            Circle().fill(spec.skinColor).frame(width: 16, height: 16).offset(x: -72, y: 40)
            Circle().fill(spec.skinColor).frame(width: 16, height: 16).offset(x: 72, y: 40)
            // 躯干（中心 y=+40）
            RoundedRectangle(cornerRadius: 34)
                .fill(LinearGradient(colors: [spec.topColor, spec.topBottom], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 34).strokeBorder(.black.opacity(0.12), lineWidth: 2))
                .frame(width: 152, height: 128)
                .offset(y: 40)
            accessoryBody
            hairBack
            // 头（中心 y=-150）
            Ellipse()
                .fill(LinearGradient(colors: [spec.skinColor, Color(red: 0.96, green: 0.84, blue: 0.74)], startPoint: .top, endPoint: .bottom))
                .frame(width: 210, height: 185)
                .offset(y: -150)
            face
            hairFront
            accessoryHead
        }
        .frame(width: 512, height: 640)
    }

    // MARK: 脸（头中心 y=-150）

    private var face: some View {
        Group {
            if spec.accessory != .blindfold {
                MascotPortraitEye(color: spec.eyeColor).offset(x: -42, y: -162)
                MascotPortraitEye(color: spec.eyeColor).offset(x: 42, y: -162)
            }
            Ellipse().fill(Color(red: 0.99, green: 0.72, blue: 0.72).opacity(0.4))
                .frame(width: 26, height: 13).offset(x: -62, y: -134)
            Ellipse().fill(Color(red: 0.99, green: 0.72, blue: 0.72).opacity(0.4))
                .frame(width: 26, height: 13).offset(x: 62, y: -134)
            Ellipse().fill(.black.opacity(0.55)).frame(width: 14, height: 7).offset(y: -106)
        }
    }

    // MARK: 发型（脑后层 + 前层）

    @ViewBuilder
    private var hairBack: some View {
        switch spec.hairStyle {
        case .spiky:
            // 死神：巨刀背扛
            Group {
                RoundedRectangle(cornerRadius: 3)
                    .fill(LinearGradient(colors: [.white, Color(red: 0.85, green: 0.92, blue: 1.0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 22, height: 190)
                    .rotationEffect(.degrees(28))
                    .offset(x: 128, y: -95)
                Capsule().fill(Color(red: 0.30, green: 0.32, blue: 0.40)).frame(width: 10, height: 46)
                    .rotationEffect(.degrees(28))
                    .offset(x: 104, y: -165)
            }
            ForEach(0..<5, id: \.self) { index in
                MascotTriangle()
                    .fill(spec.hairTop)
                    .frame(width: CGFloat(34 + index * 6), height: CGFloat(30 + index * 4))
                    .rotationEffect(.degrees(Double(index - 2) * 18))
                    .offset(x: CGFloat((index - 2) * 40), y: CGFloat(-246 - abs(index - 2) * 12))
            }
        case .ponytail, .braid:
            // 长辫（炼金）：从头侧垂下
            Capsule()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 26, height: 210)
                .rotationEffect(.degrees(-12), anchor: .top)
                .offset(x: 92, y: -150)
            Circle().fill(spec.hairBottom).frame(width: 22, height: 22).offset(x: 66, y: -46)
        case .fluffy:
            Ellipse().fill(spec.hairTop).frame(width: 240, height: 130).offset(y: -212)
            Ellipse().fill(spec.hairBottom.opacity(0.6)).frame(width: 250, height: 60).offset(y: -238)
        case .strawHat:
            Ellipse().fill(spec.hairTop).frame(width: 205, height: 120).offset(y: -200)
        case .short, .longStraight:
            Ellipse().fill(spec.hairTop).frame(width: 210, height: 130).offset(y: -205)
        }
    }

    @ViewBuilder
    private var hairFront: some View {
        switch spec.hairStyle {
        case .spiky:
            ForEach(0..<5, id: \.self) { index in
                MascotTriangle()
                    .fill(spec.hairTop)
                    .frame(width: CGFloat(40 + index * 8), height: CGFloat(34 + index * 5))
                    .rotationEffect(.degrees(Double(index - 2) * 20))
                    .offset(x: CGFloat((index - 2) * 42), y: CGFloat(-248 - abs(index - 2) * 13))
            }
            Ellipse().fill(spec.skinColor).frame(width: 160, height: 70).offset(y: -122)
        case .short, .longStraight:
            Ellipse()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 212, height: 120)
                .offset(y: -204)
            Ellipse().fill(spec.skinColor).frame(width: 158, height: 82).offset(y: -156)
        case .ponytail, .braid:
            Ellipse()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 212, height: 118)
                .offset(y: -202)
            Ellipse().fill(spec.skinColor).frame(width: 156, height: 82).offset(y: -156)
        case .fluffy:
            Ellipse()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 216, height: 122)
                .offset(y: -200)
            Ellipse().fill(spec.skinColor).frame(width: 158, height: 84).offset(y: -156)
        case .strawHat:
            Ellipse().fill(spec.hairTop).frame(width: 200, height: 110).offset(y: -198)
            Ellipse().fill(spec.skinColor).frame(width: 156, height: 82).offset(y: -156)
        }
    }

    // MARK: 配饰

    @ViewBuilder
    private var accessoryBody: some View {
        switch spec.accessory {
        case .pokeball:
            ZStack {
                Circle().fill(.white).overlay(Circle().strokeBorder(.black.opacity(0.75), lineWidth: 4))
                Circle().trim(from: 0, to: 0.5).fill(ballRed)
                Capsule().fill(.black.opacity(0.75)).frame(width: 34, height: 5)
                Circle().fill(.white).frame(width: 12, height: 12).overlay(Circle().strokeBorder(.black.opacity(0.75), lineWidth: 2.5))
            }
            .frame(width: 44, height: 44)
            .offset(x: 92, y: 36)
        case .headband:
            Capsule().fill(Color(red: 0.23, green: 0.29, blue: 0.55)).frame(width: 170, height: 22).offset(y: -196)
            Ellipse().fill(LinearGradient(colors: [Color(red: 0.85, green: 0.88, blue: 0.94), Color(red: 0.65, green: 0.70, blue: 0.80)], startPoint: .top, endPoint: .bottom))
                .frame(width: 46, height: 30).offset(x: 8, y: -196)
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private var accessoryHead: some View {
        switch spec.accessory {
        case .strawHat:
            Group {
                Ellipse()
                    .fill(LinearGradient(colors: [Color(red: 0.91, green: 0.79, blue: 0.42), Color(red: 0.84, green: 0.70, blue: 0.34)], startPoint: .top, endPoint: .bottom))
                    .overlay(Ellipse().strokeBorder(.black.opacity(0.15), lineWidth: 2))
                    .frame(width: 250, height: 56)
                    .offset(y: -258)
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 0.88, green: 0.74, blue: 0.38))
                    .frame(width: 132, height: 62)
                    .offset(y: -296)
                Capsule()
                    .fill(Color(red: 0.80, green: 0.35, blue: 0.30))
                    .frame(width: 132, height: 14)
                    .offset(y: -282)
            }
        case .blindfold:
            Capsule().fill(.black).frame(width: 200, height: 34).offset(y: -162)
        case .none, .headband, .pokeball, .bigSword, .redCoatBraid, .hologramPanel, .ofuda, .antenna, .heartChain, .topHatRose, .crescentMark:
            EmptyView()
        }
    }

    private var ballRed: Color { Color(red: 0.90, green: 0.28, blue: 0.26) }
}

/// 大号眼睛（立绘用）。
struct MascotPortraitEye: View {
    let color: Color

    var body: some View {
        ZStack {
            Ellipse()
                .fill(color)
                .frame(width: 26, height: 30)
            Circle()
                .fill(.white)
                .frame(width: 9, height: 9)
                .offset(x: -5, y: -7)
            Circle()
                .fill(.white.opacity(0.6))
                .frame(width: 4.5, height: 4.5)
                .offset(x: 5, y: 6)
        }
        .frame(width: 34, height: 36)
    }
}

/// 启动时确保默认立绘已渲染（缺失才生成）。
enum PortraitGenerator {
    @MainActor
    static func ensureDefaultPortraitsRendered(into directory: URL) {
        MascotPortraitRenderer.ensureRendered(into: directory)
    }
}
