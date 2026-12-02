import AppKit
import SwiftUI

/// 美少女战士角色的定制立绘（512×640 透明底，伪 Live2D 分层友好）。
/// 每个角色的发型、服装、专属道具独立绘制。

// MARK: - 水野亚美（水手水星 + 全息面板）

struct SailorMercuryPortrait: View {
    let spec: MascotPortraitSpec

    var body: some View {
        ZStack {
            SailorPortraitBase(spec: spec, skirtColor: spec.bottomColor)
            // 全息面板（悬浮面前）
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: 0.55, green: 0.72, blue: 0.95).opacity(0.5))
                .overlay(
                    VStack(spacing: 6) {
                        Capsule().fill(.white.opacity(0.85)).frame(width: 60, height: 4)
                        Capsule().fill(.white.opacity(0.55)).frame(width: 44, height: 4)
                        Capsule().fill(.white.opacity(0.7)).frame(width: 52, height: 4)
                    }
                )
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(spec.bottomColor, lineWidth: 1.5))
                .frame(width: 110, height: 74)
                .rotationEffect(.degrees(-5))
                .offset(x: 118, y: 130)
            // 手（敲面板）
            Circle().fill(spec.skinColor).frame(width: 26, height: 26).offset(x: 66, y: 148)
        }
    }
}

// MARK: - 火野丽（水手火星 + 除魔纸符）

struct SailorMarsPortrait: View {
    let spec: MascotPortraitSpec

    var body: some View {
        ZStack {
            SailorPortraitBase(spec: spec, skirtColor: spec.bottomColor, longHairSides: true)
            // 手持除魔纸符
            Group {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(.white)
                    .frame(width: 26, height: 36)
                    .rotationEffect(.degrees(-14))
                    .overlay(
                        Text("悪")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(red: 0.85, green: 0.30, blue: 0.32))
                    )
                    .offset(x: 148, y: 150)
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(.white)
                    .frame(width: 22, height: 30)
                    .rotationEffect(.degrees(18))
                    .offset(x: 122, y: 210)
                    .opacity(0.85)
            }
        }
    }
}

// MARK: - 木野真琴（水手木星 + 天线）

struct SailorJupiterPortrait: View {
    let spec: MascotPortraitSpec

    var body: some View {
        ZStack {
            SailorPortraitBase(spec: spec, skirtColor: spec.bottomColor, ponytailUp: true)
            // 头饰天线
            Capsule().fill(Color(red: 0.85, green: 0.60, blue: 0.70)).frame(width: 5, height: 22)
                .offset(x: -14, y: -208)
            Circle().fill(Color(red: 0.95, green: 0.72, blue: 0.80)).frame(width: 8, height: 8).offset(x: -14, y: -220)
            Capsule().fill(Color(red: 0.85, green: 0.60, blue: 0.70)).frame(width: 5, height: 22)
                .offset(x: 14, y: -208)
            Circle().fill(Color(red: 0.95, green: 0.72, blue: 0.80)).frame(width: 8, height: 8).offset(x: 14, y: -220)
            // 便当盒（料理担当）
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(LinearGradient(colors: [Color(red: 0.72, green: 0.52, blue: 0.24), Color(red: 0.60, green: 0.42, blue: 0.18)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 110, height: 40)
                HStack(spacing: 10) {
                    Ellipse().fill(.white).frame(width: 22, height: 16)
                    Circle().fill(Color(red: 0.88, green: 0.62, blue: 0.30)).frame(width: 14, height: 14)
                    Circle().fill(Color(red: 0.55, green: 0.78, blue: 0.44)).frame(width: 13, height: 13)
                }
                .offset(y: -6)
            }
            .offset(x: -130, y: 235)
        }
    }
}

// MARK: - 爱野美奈子（水手金星 + 爱心锁链）

struct SailorVenusPortrait: View {
    let spec: MascotPortraitSpec

    var body: some View {
        ZStack {
            SailorPortraitBase(spec: spec, skirtColor: spec.bottomColor, longHairSides: true)
            // 头顶红蝴蝶结
            MascotHeart().fill(Color(red: 0.88, green: 0.30, blue: 0.38)).frame(width: 22, height: 20).offset(x: -18, y: -214)
            MascotHeart().fill(Color(red: 0.88, green: 0.30, blue: 0.38)).frame(width: 22, height: 20).offset(x: 18, y: -214)
            // 爱心锁链（环绕）
            ForEach(0..<5, id: \.self) { index in
                let angle = Double(index) * (.pi * 2 / 5)
                MascotHeart()
                    .fill(Color(red: 0.98, green: 0.52, blue: 0.62).opacity(0.85))
                    .frame(width: 30, height: 27)
                    .offset(
                        x: CGFloat(cos(angle) * 205),
                        y: CGFloat(200 + sin(angle) * 150)
                    )
                    .scaleEffect(index % 2 == 0 ? 1.0 : 0.8)
            }
        }
    }
}

// MARK: - 夜礼服假面（礼服 + 礼帽 + 玫瑰）

struct TuxedoMaskPortrait: View {
    let spec: MascotPortraitSpec

    var body: some View {
        ZStack {
            // 披风（身后）
            Ellipse()
                .fill(LinearGradient(colors: [Color(red: 0.10, green: 0.10, blue: 0.14), Color(red: 0.06, green: 0.06, blue: 0.09)], startPoint: .top, endPoint: .bottom))
                .frame(width: 360, height: 340)
                .offset(x: 20, y: 190)
            SailorPortraitBase(spec: spec, skirtColor: .black, topHat: true, bowTie: true)
            // 手持白玫瑰
            ZStack {
                Circle()
                    .fill(.white)
                    .overlay(Circle().strokeBorder(.black.opacity(0.2), lineWidth: 1.5))
                    .frame(width: 34, height: 34)
                ForEach(0..<5, id: \.self) { index in
                    let angle = Double(index) * (.pi * 2 / 5)
                    Ellipse()
                        .fill(.white)
                        .frame(width: 14, height: 10)
                        .rotationEffect(.degrees(Double(index) * 72))
                        .offset(x: CGFloat(cos(angle) * 10), y: CGFloat(sin(angle) * 10))
                }
                Capsule()
                    .fill(Color(red: 0.55, green: 0.78, blue: 0.44))
                    .frame(width: 6, height: 18)
                    .offset(y: 20)
            }
            .offset(x: 96, y: 130)
        }
    }
}

// MARK: - 露娜（额头月牙的黑猫）

struct LunaPortrait: View {
    let spec: MascotPortraitSpec

    private var furColor: Color { Color(red: 0.20, green: 0.20, blue: 0.24) }
    private var furLight: Color { Color(red: 0.30, green: 0.30, blue: 0.36) }
    private var moonColor: Color { Color(red: 0.95, green: 0.82, blue: 0.40) }

    var body: some View {
        ZStack {
            // 尾巴
            Capsule()
                .fill(furColor)
                .frame(width: 22, height: 120)
                .rotationEffect(.degrees(-50), anchor: .bottom)
                .offset(x: 150, y: 286)
            // 耳朵
            MascotTriangle().fill(furColor).frame(width: 58, height: 50).offset(x: -68, y: -138)
            MascotTriangle().fill(furColor).frame(width: 58, height: 50).offset(x: 68, y: -138)
            // 身体（坐姿）
            Ellipse()
                .fill(LinearGradient(colors: [furLight, furColor], startPoint: .top, endPoint: .bottom))
                .overlay(Ellipse().strokeBorder(.black.opacity(0.25), lineWidth: 2))
                .frame(width: 330, height: 240)
                .offset(y: 196)
            // 前爪
            Ellipse().fill(furLight).frame(width: 52, height: 26).offset(x: -50, y: 286)
            Ellipse().fill(furLight).frame(width: 52, height: 26).offset(x: 50, y: 286)
            // 眼睛（绿竖瞳）
            Ellipse().fill(moonColor).frame(width: 26, height: 32).offset(x: -56, y: -118)
            Ellipse().fill(moonColor).frame(width: 26, height: 32).offset(x: 56, y: -118)
            Ellipse().fill(.black).frame(width: 9, height: 22).offset(x: -56, y: -118)
            Ellipse().fill(.black).frame(width: 9, height: 22).offset(x: 56, y: -118)
            // 胡须
            Capsule().fill(.white.opacity(0.6)).frame(width: 46, height: 2.5).rotationEffect(.degrees(5)).offset(x: -72, y: -96)
            Capsule().fill(.white.opacity(0.6)).frame(width: 46, height: 2.5).rotationEffect(.degrees(-5)).offset(x: 72, y: -96)
            // 鼻
            MascotTriangle().fill(Color(red: 0.88, green: 0.48, blue: 0.52)).frame(width: 16, height: 11).offset(y: -86)
            // 额头月牙
            ZStack {
                Circle().fill(moonColor).frame(width: 30, height: 30)
                Circle()
                    .fill(furColor)
                    .frame(width: 27, height: 27)
                    .offset(x: 8, y: -5)
            }
            .offset(y: -186)
        }
    }
}

// MARK: - 共用人物骨架（美少女战士组通用）

/// 美少女战士风格的 Q 版人物骨架：发型/服装色可配置，身体比例 2.5 头身。
struct SailorPortraitBase: View {
    let spec: MascotPortraitSpec
    let skirtColor: Color
    var longHairSides = false
    var ponytailUp = false
    var topHat = false
    var bowTie = false

    var body: some View {
        ZStack {
            // 腿 + 鞋
            Capsule().fill(spec.skinColor).frame(width: 18, height: 84).offset(x: -42, y: 160)
            Capsule().fill(spec.skinColor).frame(width: 18, height: 84).offset(x: 42, y: 160)
            Capsule()
                .fill(Color(red: 0.85, green: 0.30, blue: 0.32))
                .frame(width: 30, height: 26)
                .offset(x: -42, y: 208)
                .rotationEffect(.degrees(-8))
            Capsule()
                .fill(Color(red: 0.85, green: 0.30, blue: 0.32))
                .frame(width: 30, height: 26)
                .offset(x: 42, y: 208)
                .rotationEffect(.degrees(8))
            // 长发侧垂（黑长直 / 披肩）
            if longHairSides {
                Capsule().fill(spec.hairTop).frame(width: 30, height: 130).offset(x: -100, y: -40)
                Capsule().fill(spec.hairTop).frame(width: 30, height: 130).offset(x: 100, y: -40)
            }
            // 裙
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 150, height: 76)
                .rotationEffect(.degrees(180))
                .offset(y: 128)
            // 躯干（白上衣）
            RoundedRectangle(cornerRadius: 22)
                .fill(LinearGradient(colors: [spec.topColor, spec.topBottom], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.black.opacity(0.10), lineWidth: 1.5))
                .frame(width: 130, height: 108)
                .offset(y: 32)
            // 水手领
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 64, height: 34)
                .rotationEffect(.degrees(180))
                .offset(y: -10)
            // 蝴蝶结（胸）
            MascotHeart().fill(Color(red: 0.88, green: 0.35, blue: 0.42)).frame(width: 34, height: 30).offset(x: -13, y: 18)
            MascotHeart().fill(Color(red: 0.88, green: 0.35, blue: 0.42)).frame(width: 34, height: 30).offset(x: 13, y: 18)
            Circle().fill(Color(red: 0.95, green: 0.85, blue: 0.45)).frame(width: 14, height: 14).offset(y: 18)
            // 手臂
            Capsule().fill(spec.skinColor).frame(width: 17, height: 70)
                .rotationEffect(.degrees(14), anchor: .top)
                .offset(x: -68, y: 8)
            Capsule().fill(spec.skinColor).frame(width: 17, height: 70)
                .rotationEffect(.degrees(-14), anchor: .top)
                .offset(x: 68, y: 8)
            // 头
            Ellipse()
                .fill(LinearGradient(colors: [spec.skinColor, Color(red: 0.96, green: 0.84, blue: 0.74)], startPoint: .top, endPoint: .bottom))
                .frame(width: 216, height: 186)
                .offset(y: -150)
            // 头发后层
            hairBackLayer
            // 脸
            MascotPortraitEye(color: spec.eyeColor).offset(x: -42, y: -162)
            MascotPortraitEye(color: spec.eyeColor).offset(x: 42, y: -162)
            Ellipse().fill(Color(red: 0.99, green: 0.72, blue: 0.72).opacity(0.4))
                .frame(width: 26, height: 13).offset(x: -62, y: -134)
            Ellipse().fill(Color(red: 0.99, green: 0.72, blue: 0.72).opacity(0.4))
                .frame(width: 26, height: 13).offset(x: 62, y: -134)
            Ellipse().fill(.black.opacity(0.55)).frame(width: 14, height: 7).offset(y: -106)
        }
    }

    @ViewBuilder
    private var hairBackLayer: some View {
        switch spec.hairStyle {
        case .longStraight:
            // 黑长直：头顶 + 两侧长直发
            Ellipse()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 212, height: 130)
                .offset(y: -200)
            Ellipse().fill(spec.skinColor).frame(width: 150, height: 80).offset(y: -155)
        case .ponytail:
            if ponytailUp {
                // 高马尾上飘
                Capsule()
                    .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .bottom, endPoint: .top))
                    .frame(width: 30, height: 90)
                    .rotationEffect(.degrees(18), anchor: .bottom)
                    .offset(x: 24, y: -228)
            }
            Ellipse()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 210, height: 120)
                .offset(y: -195)
            Ellipse().fill(spec.skinColor).frame(width: 152, height: 80).offset(y: -152)
        case .fluffy:
            // 披肩长发
            Capsule().fill(spec.hairTop).frame(width: 32, height: 110).offset(x: -98, y: -30)
            Capsule().fill(spec.hairTop).frame(width: 32, height: 110).offset(x: 98, y: -30)
            Ellipse()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 214, height: 124)
                .offset(y: -196)
            Ellipse().fill(spec.skinColor).frame(width: 154, height: 82).offset(y: -152)
        case .short:
            Ellipse()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 212, height: 122)
                .offset(y: -198)
            Ellipse().fill(spec.skinColor).frame(width: 152, height: 80).offset(y: -152)
        default:
            Ellipse()
                .fill(LinearGradient(colors: [spec.hairTop, spec.hairBottom], startPoint: .top, endPoint: .bottom))
                .frame(width: 212, height: 122)
                .offset(y: -198)
        }
        if topHat {
            // 高顶礼帽
            Ellipse().fill(Color.black).frame(width: 170, height: 40).offset(y: -242)
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: 0.10, green: 0.10, blue: 0.13))
                .frame(width: 108, height: 66)
                .offset(y: -270)
            Capsule().fill(Color(red: 0.80, green: 0.32, blue: 0.34)).frame(width: 108, height: 12).offset(y: -246)
        }
        if bowTie {
            Circle().fill(.black).frame(width: 18, height: 18).offset(y: -14)
        }
    }
}
