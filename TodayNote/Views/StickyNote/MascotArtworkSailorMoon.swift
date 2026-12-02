import SwiftUI

/// 美少女战士角色（水野亚美 / 火野丽 / 木野真琴 / 爱野美奈子 / 夜礼服假面 / 露娜）的矢量绘制。
struct MascotSailorMoonArtworkView: View {
    let animal: MascotStyle
    let pose: MascotPose
    var t: Double = 0

    var body: some View {
        Group {
            switch animal {
            case .mercury: MercuryMascotView(pose: pose)
            case .mars: MarsMascotView(pose: pose)
            case .jupiter: JupiterMascotView(pose: pose)
            case .venus: VenusMascotView(pose: pose)
            case .tuxedoMask: TuxedoMaskMascotView(pose: pose)
            case .luna: LunaMascotView(pose: pose)
            default: EmptyView()
            }
        }
        .frame(width: 48, height: 44)
        .offset(y: pose.yOffset)
    }
}

// MARK: - 水野亚美（水手水星）

private struct MercuryMascotView: View {
    let pose: MascotPose

    private var hairColor: Color { Color(red: 0.36, green: 0.58, blue: 0.88) }
    private var skirtColor: Color { Color(red: 0.36, green: 0.58, blue: 0.88) }
    private var panelColor: Color { Color(red: 0.55, green: 0.72, blue: 0.95) }
    private var skinColor: Color { personSkin }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 水花粒子（提醒时）
            if pose.effectGlow > 0.2 {
                let droplets: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [
                    (x: -12, y: -6, size: 3),
                    (x: 14, y: -8, size: 2.5),
                    (x: -15, y: -13, size: 2),
                    (x: 17, y: -2, size: 2.5),
                ]
                ForEach(0..<4, id: \.self) { index in
                    let droplet = droplets[index]
                    Circle()
                        .fill(panelColor.opacity(0.8))
                        .frame(width: droplet.size, height: droplet.size)
                        .offset(x: droplet.x, y: droplet.y)
                        .opacity(Double(pose.effectGlow) * 0.9)
                }
            }
            // 齐耳短发侧发
            Capsule().fill(hairColor).frame(width: 4, height: 9).offset(x: -9.5, y: -8)
            Capsule().fill(hairColor).frame(width: 4, height: 9).offset(x: 9.5, y: -8)
            // 腿
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: 3.5, y: 16)
            // 裙（蓝）
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 16, height: 8)
                .rotationEffect(.degrees(180))
                .offset(y: 10.5)
            // 躯干（白上衣）
            RoundedRectangle(cornerRadius: 4)
                .fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 12, height: 10)
                .offset(y: 4)
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 9, height: 5)
                .rotationEffect(.degrees(180))
                .offset(y: 0.8)
            // 手臂（敲面板）
            Capsule().fill(skinColor).frame(width: 3, height: 8)
                .rotationEffect(.degrees(30 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            Capsule().fill(skinColor).frame(width: 3, height: 8)
                .rotationEffect(.degrees(-30 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 超小型电脑（全息面板）
            if pose.effectGlow > 0.05 {
                RoundedRectangle(cornerRadius: 2)
                    .fill(panelColor.opacity(0.55))
                    .overlay(
                        VStack(spacing: 1.5) {
                            Capsule().fill(.white.opacity(0.8)).frame(width: 9, height: 0.9)
                            Capsule().fill(.white.opacity(0.6)).frame(width: 7, height: 0.9)
                            Capsule().fill(.white.opacity(0.7)).frame(width: 8, height: 0.9)
                        }
                    )
                    .overlay(RoundedRectangle(cornerRadius: 2).strokeBorder(panelColor, lineWidth: 0.6))
                    .frame(width: 15, height: 11)
                    .rotationEffect(.degrees(-6))
                    .offset(x: 9, y: 2)
                    .opacity(Double(0.4 + pose.effectGlow * 0.6))
            }
            // 头
            Ellipse().fill(skinColor).frame(width: 19, height: 16).offset(y: -8)
            // 蓝短发
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.30, green: 0.48, blue: 0.76)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 14)
                .offset(y: -11)
            Ellipse().fill(skinColor).frame(width: 15, height: 9).offset(y: -6.5)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .blue)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .blue)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .mercury).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 火野丽（水手火星）

private struct MarsMascotView: View {
    let pose: MascotPose

    private var hairColor: Color { Color(red: 0.16, green: 0.15, blue: 0.18) }
    private var skirtColor: Color { Color(red: 0.85, green: 0.30, blue: 0.32) }
    private var flameColor: Color { Color(red: 0.95, green: 0.45, blue: 0.20) }
    private var skinColor: Color { personSkin }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 除魔纸符（提醒时飞出）
            if pose.effectGlow > 0.15 {
                let talismans: [(x: CGFloat, y: CGFloat, angle: Double)] = [
                    (x: 12, y: -20, angle: -12),
                    (x: 17, y: -12, angle: 16),
                    (x: 8, y: -8, angle: 4),
                    (x: 19, y: -20, angle: 24),
                ]
                ForEach(0..<4, id: \.self) { index in
                    let talisman = talismans[index]
                    RoundedRectangle(cornerRadius: 1)
                        .fill(.white)
                        .frame(width: 5, height: 7)
                        .rotationEffect(.degrees(talisman.angle))
                        .offset(x: talisman.x, y: talisman.y)
                        .opacity(Double(pose.effectGlow) * 0.9)
                }
            }
            // 火焰（提醒时）
            if pose.effectGlow > 0.3 {
                MascotTriangle()
                    .fill(flameColor.opacity(Double(pose.effectGlow)))
                    .frame(width: 9, height: 12)
                    .rotationEffect(.degrees(180))
                    .offset(x: 12, y: -12)
                MascotTriangle()
                    .fill(Color(red: 1.0, green: 0.75, blue: 0.35).opacity(Double(pose.effectGlow)))
                    .frame(width: 5, height: 7)
                    .rotationEffect(.degrees(180))
                    .offset(x: 12, y: -10)
            }
            // 黑长直侧发
            Capsule().fill(hairColor).frame(width: 5, height: 20).offset(x: -10.5, y: -2)
            Capsule().fill(hairColor).frame(width: 5, height: 20).offset(x: 10.5, y: -2)
            // 腿
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: 3.5, y: 16)
            // 裙（红）
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 16, height: 8)
                .rotationEffect(.degrees(180))
                .offset(y: 10.5)
            // 躯干
            RoundedRectangle(cornerRadius: 4)
                .fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 12, height: 10)
                .offset(y: 4)
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 9, height: 5)
                .rotationEffect(.degrees(180))
                .offset(y: 0.8)
            // 手臂（撒纸符 / 扫地）
            Capsule().fill(skinColor).frame(width: 3, height: 8)
                .rotationEffect(.degrees(20 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            Capsule().fill(skinColor).frame(width: 3, height: 8)
                .rotationEffect(.degrees(-20 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 扫帚（待机）
            Group {
                Capsule()
                    .fill(Color(red: 0.72, green: 0.52, blue: 0.30))
                    .frame(width: 1.8, height: 18)
                MascotTriangle()
                    .fill(Color(red: 0.88, green: 0.70, blue: 0.38))
                    .frame(width: 8, height: 6)
                    .offset(y: 10)
            }
            .rotationEffect(.degrees(pose.propAngle), anchor: .top)
            .offset(x: 8, y: 6)
            .opacity(activityIsSweeping ? 1 : 0)
            // 头
            Ellipse().fill(skinColor).frame(width: 19, height: 16).offset(y: -8)
            // 黑发
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.10, green: 0.10, blue: 0.13)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 14)
                .offset(y: -11)
            Ellipse().fill(skinColor).frame(width: 15, height: 9).offset(y: -6.5)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .mars).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }

    /// 扫帚只在扫地待机时出现。
    private var activityIsSweeping: Bool {
        pose.effectGlow < 0.1 && pose.showZzz == false && pose.showFood == false
    }
}

// MARK: - 木野真琴（水手木星）

private struct JupiterMascotView: View {
    let pose: MascotPose

    private var hairColor: Color { Color(red: 0.55, green: 0.38, blue: 0.22) }
    private var skirtColor: Color { Color(red: 0.38, green: 0.70, blue: 0.48) }
    private var boltColor: Color { Color(red: 0.98, green: 0.90, blue: 0.55) }
    private var skinColor: Color { personSkin }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 闪电（提醒时从天线劈下）
            if pose.effectGlow > 0.25 {
                MascotBolt()
                    .fill(boltColor.opacity(Double(pose.effectGlow)))
                    .shadow(color: boltColor.opacity(0.8), radius: 2)
                    .frame(width: 14, height: 22)
                    .offset(x: -3, y: -14)
            }
            // 高马尾（上飘）
            Capsule()
                .fill(hairColor)
                .frame(width: 5, height: 12)
                .rotationEffect(.degrees(6 + pose.scarfWave * 0.3), anchor: .bottom)
                .offset(x: 3, y: -17)
            // 天线（头饰）
            Capsule().fill(Color(red: 0.85, green: 0.60, blue: 0.70)).frame(width: 1.2, height: 5).offset(x: -3.5, y: -19)
            Circle().fill(Color(red: 0.95, green: 0.72, blue: 0.80)).frame(width: 1.8, height: 1.8).offset(x: -3.5, y: -21.8)
            Capsule().fill(Color(red: 0.85, green: 0.60, blue: 0.70)).frame(width: 1.2, height: 5).offset(x: 3.5, y: -19)
            Circle().fill(Color(red: 0.95, green: 0.72, blue: 0.80)).frame(width: 1.8, height: 1.8).offset(x: 3.5, y: -21.8)
            // 腿
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: 3.5, y: 16)
            // 裙（绿）
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 16, height: 8)
                .rotationEffect(.degrees(180))
                .offset(y: 10.5)
            // 躯干
            RoundedRectangle(cornerRadius: 4)
                .fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 12, height: 10)
                .offset(y: 4)
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 9, height: 5)
                .rotationEffect(.degrees(180))
                .offset(y: 0.8)
            // 手臂
            Capsule().fill(skinColor).frame(width: 3, height: 8)
                .rotationEffect(.degrees(20 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            Capsule().fill(skinColor).frame(width: 3, height: 8)
                .rotationEffect(.degrees(-20 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 头
            Ellipse().fill(skinColor).frame(width: 19, height: 16).offset(y: -8)
            // 棕发
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.46, green: 0.31, blue: 0.18)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 14)
                .offset(y: -11)
            Ellipse().fill(skinColor).frame(width: 15, height: 9).offset(y: -6.5)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .green)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .green)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .jupiter).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 爱野美奈子（水手金星）

private struct VenusMascotView: View {
    let pose: MascotPose

    private var hairColor: Color { Color(red: 0.96, green: 0.80, blue: 0.36) }
    private var skirtColor: Color { Color(red: 0.95, green: 0.62, blue: 0.28) }
    private var heartColor: Color { Color(red: 0.98, green: 0.52, blue: 0.62) }
    private var skinColor: Color { personSkin }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 爱心锁链（提醒时环绕）
            if pose.effectGlow > 0.15 {
                ForEach(0..<4, id: \.self) { index in
                    let angle = Double(index) * .pi / 2 + pose.effectGlow * 2
                    MascotHeart()
                        .fill(heartColor.opacity(Double(pose.effectGlow)))
                        .frame(width: 7, height: 6.5)
                        .offset(
                            x: CGFloat(cos(angle) * 16),
                            y: CGFloat(-8 + sin(angle) * 11)
                        )
                        .scaleEffect(0.7 + pose.effectGlow * 0.5)
                }
            }
            // 披肩长发
            Capsule().fill(hairColor).frame(width: 5, height: 16).offset(x: -9.5, y: -3)
            Capsule().fill(hairColor).frame(width: 5, height: 16).offset(x: 9.5, y: -3)
            // 腿
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: 3.5, y: 16)
            // 裙（橙）
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 16, height: 8)
                .rotationEffect(.degrees(180))
                .offset(y: 10.5)
            // 躯干
            RoundedRectangle(cornerRadius: 4)
                .fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 12, height: 10)
                .offset(y: 4)
            MascotTriangle()
                .fill(skirtColor)
                .frame(width: 9, height: 5)
                .rotationEffect(.degrees(180))
                .offset(y: 0.8)
            // 手臂（比心）
            Capsule().fill(skinColor).frame(width: 3, height: 8)
                .rotationEffect(.degrees(-55 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            Capsule().fill(skinColor).frame(width: 3, height: 8)
                .rotationEffect(.degrees(55 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 比心的爱心
            if pose.effectGlow < 0.2 {
                MascotHeart()
                    .fill(heartColor.opacity(0.9))
                    .frame(width: 6, height: 5.5)
                    .offset(x: 6, y: 8)
            }
            // 头
            Ellipse().fill(skinColor).frame(width: 19, height: 16).offset(y: -8)
            // 金发
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.88, green: 0.70, blue: 0.28)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 14)
                .offset(y: -11)
            Ellipse().fill(skinColor).frame(width: 15, height: 9).offset(y: -6.5)
            // 头顶红蝴蝶结
            MascotTriangle().fill(Color(red: 0.88, green: 0.30, blue: 0.38)).frame(width: 4, height: 3.4).rotationEffect(.degrees(-60)).offset(x: -2.6, y: -17.5)
            MascotTriangle().fill(Color(red: 0.88, green: 0.30, blue: 0.38)).frame(width: 4, height: 3.4).rotationEffect(.degrees(60)).offset(x: 2.6, y: -17.5)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .blue)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .blue)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .venus).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 夜礼服假面

private struct TuxedoMaskMascotView: View {
    let pose: MascotPose

    private var suitColor: Color { Color(red: 0.12, green: 0.12, blue: 0.16) }
    private var capeColor: Color { Color(red: 0.10, green: 0.10, blue: 0.14) }
    private var skinColor: Color { personSkin }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 白玫瑰飞出（提醒时）
            if pose.effectGlow > 0.1 {
                MascotHeart()
                    .fill(.white)
                    .frame(width: 8, height: 7.5)
                    .offset(x: 14 - pose.effectGlow * 4, y: -16 - pose.effectGlow * 8)
                    .opacity(Double(pose.effectGlow))
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(.white.opacity(0.85))
                        .frame(width: 2.2, height: 2.2)
                        .offset(
                            x: CGFloat(10 + cos(Double(index) * 2.1) * 8),
                            y: CGFloat(-16 + sin(Double(index) * 2.4) * 7)
                        )
                        .opacity(Double(pose.effectGlow) * 0.8)
                }
            }
            // 披风（身后）
            Ellipse()
                .fill(LinearGradient(colors: [capeColor, Color(red: 0.06, green: 0.06, blue: 0.09)], startPoint: .top, endPoint: .bottom))
                .frame(width: 25, height: 23)
                .rotationEffect(.degrees(5 + pose.scarfWave * 0.3), anchor: .top)
                .offset(x: 4, y: 4)
            // 腿（黑裤）
            Capsule().fill(suitColor).frame(width: 3.4, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(suitColor).frame(width: 3.4, height: 7).offset(x: 3.5, y: 16)
            // 躯干（黑礼服 + 白衬衫）
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [suitColor, Color(red: 0.08, green: 0.08, blue: 0.12)], startPoint: .top, endPoint: .bottom))
                .overlay(
                    MascotTriangle()
                        .fill(.white.opacity(0.92))
                        .frame(width: 6.5, height: 4.5)
                        .rotationEffect(.degrees(180))
                        .offset(y: -3)
                )
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.2), lineWidth: 0.6))
                .frame(width: 12.5, height: 10)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 黑领结
            Circle().fill(.black).frame(width: 2.6, height: 2.6).offset(y: 0.6)
            // 左臂
            Capsule().fill(suitColor).frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(14 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            // 右臂（持玫瑰 / 投掷）
            Capsule().fill(.white).frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(-14 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 白玫瑰
            Group {
                Circle()
                    .fill(.white)
                    .overlay(Circle().strokeBorder(.black.opacity(0.15), lineWidth: 0.4))
                    .frame(width: 4.5, height: 4.5)
                Capsule()
                    .fill(Color(red: 0.55, green: 0.78, blue: 0.44))
                    .frame(width: 1.4, height: 3.4)
                    .offset(y: 3.4)
            }
            .rotationEffect(.degrees(pose.propAngle), anchor: .bottom)
            .offset(x: 8.5, y: 1 + pose.hatOffsetY)
            // 头
            Ellipse().fill(skinColor).frame(width: 19, height: 16).offset(y: -8)
            // 黑发
            Ellipse()
                .fill(LinearGradient(colors: [Color.black, Color(red: 0.10, green: 0.10, blue: 0.13)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 13)
                .offset(y: -11)
            Ellipse().fill(skinColor).frame(width: 15, height: 9).offset(y: -6.5)
            // 白面具 + 眼
            Ellipse()
                .fill(.white.opacity(0.92))
                .frame(width: 14, height: 6.5)
                .offset(y: -9)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: -4.5, y: -8.6)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: 4.5, y: -8.6)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            // 高顶礼帽
            Group {
                Ellipse()
                    .fill(Color.black)
                    .overlay(Ellipse().strokeBorder(.black.opacity(0.3), lineWidth: 0.5))
                    .frame(width: 17, height: 4.5)
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color(red: 0.10, green: 0.10, blue: 0.13))
                    .frame(width: 11, height: 6)
                    .offset(y: -3.5)
                Capsule()
                    .fill(Color(red: 0.80, green: 0.32, blue: 0.34))
                    .frame(width: 11, height: 1.6)
                    .offset(y: -1)
            }
            .offset(y: -20 + pose.hatOffsetY)
            if pose.showFood {
                MascotFoodBowlView(animal: .tuxedoMask).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 露娜

private struct LunaMascotView: View {
    let pose: MascotPose

    private var furColor: Color { Color(red: 0.20, green: 0.20, blue: 0.24) }
    private var furLight: Color { Color(red: 0.30, green: 0.30, blue: 0.36) }
    private var moonColor: Color { Color(red: 0.95, green: 0.82, blue: 0.40) }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -17)
            }
            // 尾巴
            Capsule()
                .fill(furColor)
                .frame(width: 3.5, height: 14)
                .rotationEffect(.degrees(-40 + pose.tailWag), anchor: .bottom)
                .offset(x: 19, y: 9)
            // 耳朵
            MascotTriangle().fill(furColor).frame(width: 9, height: 8).offset(x: -10.5, y: -13)
            MascotTriangle().fill(furColor).frame(width: 9, height: 8).offset(x: 10.5, y: -13)
            // 身体
            Ellipse()
                .fill(LinearGradient(colors: [furLight, furColor], startPoint: .top, endPoint: .bottom))
                .overlay(Ellipse().strokeBorder(.black.opacity(0.2), lineWidth: 0.6))
                .frame(width: 38, height: 25)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 脸
            Ellipse()
                .fill(Color(red: 0.68, green: 0.72, blue: 0.42))
                .frame(width: 4, height: 5)
                .offset(x: -6, y: -6)
            Ellipse()
                .fill(Color(red: 0.68, green: 0.72, blue: 0.42))
                .frame(width: 4, height: 5)
                .offset(x: 6, y: -6)
            // 闭眼 / 眨眼（竖瞳换成弧线）
            if pose.eyeOpenness < 0.25 {
                Capsule().fill(.black.opacity(0.7)).frame(width: 5.5, height: 1.2).offset(x: -6, y: -6)
                Capsule().fill(.black.opacity(0.7)).frame(width: 5.5, height: 1.2).offset(x: 6, y: -6)
            }
            // 额头月牙
            ZStack {
                Circle().fill(moonColor).frame(width: 5, height: 5)
                Circle()
                    .fill(furColor)
                    .frame(width: 4.6, height: 4.6)
                    .offset(x: 1.4, y: -0.8)
            }
            .offset(y: -11.5)
            // 嘴
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -1 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .luna).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}


/// 月牙（月光杖顶 / 露娜额头标记）。
struct MascotCrescent: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addEllipse(in: CGRect(x: 0, y: 0, width: rect.width, height: rect.height))
        path.addEllipse(
            in: CGRect(
                x: rect.width * 0.30,
                y: rect.height * 0.12,
                width: rect.width * 0.85,
                height: rect.height * 0.85
            )
        )
        return path
    }
}
