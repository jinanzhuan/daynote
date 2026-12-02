import SwiftUI

/// 人物形象（魔法少女 / 忍者少年 / 海盗船长 / 铠甲剑士）的矢量绘制。
/// Q 版大头小身，风格化原创设计；姿态由 MascotPoseCalculator 驱动。
struct MascotPeopleArtworkView: View {
    let animal: MascotStyle
    let pose: MascotPose
    var t: Double = 0

    var body: some View {
        Group {
            switch animal {
            case .magicalGirl: MagicalGirlMascotView(pose: pose)
            case .ninja: NinjaMascotView(pose: pose)
            case .armorKnight: ArmorKnightMascotView(pose: pose)
            default: EmptyView()
            }
        }
        .frame(width: 48, height: 44)
        .offset(y: pose.yOffset)
    }
}

// MARK: - 魔法少女

private struct MagicalGirlMascotView: View {
    let pose: MascotPose
    var t: Double = 0

    private var hairColor: Color { Color(red: 0.96, green: 0.78, blue: 0.31) }
    private var collarColor: Color { Color(red: 0.36, green: 0.48, blue: 0.84) }
    private var skinColor: Color { Color(red: 0.99, green: 0.91, blue: 0.83) }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 月光爆发 + 星光飘落循环
            if pose.effectGlow > 0.05 {
                MascotSlashArc(glow: pose.effectGlow, tint: Color(red: 1.0, green: 0.75, blue: 0.85))
                    .offset(x: 10, y: -14)
                let starDrifts: [(x: CGFloat, drift: CGFloat, cycle: Double)] = [
                    (x: -10, drift: -4, cycle: 1.1),
                    (x: 4, drift: 3, cycle: 1.25),
                    (x: 14, drift: -3, cycle: 1.4),
                ]
                ForEach(0..<3, id: \.self) { index in
                    let star = starDrifts[index]
                    let progress = (t / star.cycle).truncatingRemainder(dividingBy: 1)
                    MascotStar()
                        .fill(Color(red: 1.0, green: 0.80, blue: 0.90))
                        .frame(width: 5.5, height: 5.5)
                        .offset(
                            x: star.x + star.drift * progress,
                            y: -18 + 15 * progress
                        )
                        .opacity(Double(pose.effectGlow) * (1 - progress))
                }
            }
            // 双马尾（身后，随飘动摆）
            Capsule()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.88, green: 0.66, blue: 0.22)], startPoint: .top, endPoint: .bottom))
                .frame(width: 4.5, height: 16)
                .rotationEffect(.degrees(-7 + pose.scarfWave * 0.4), anchor: .top)
                .offset(x: -10, y: -5)
            Capsule()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.88, green: 0.66, blue: 0.22)], startPoint: .top, endPoint: .bottom))
                .frame(width: 4.5, height: 16)
                .rotationEffect(.degrees(7 - pose.scarfWave * 0.4), anchor: .top)
                .offset(x: 10, y: -5)
            // 腿
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(skinColor).frame(width: 3, height: 7).offset(x: 3.5, y: 16)
            // 裙
            MascotTriangle()
                .fill(collarColor)
                .frame(width: 16, height: 8)
                .rotationEffect(.degrees(180))
                .rotationEffect(.degrees(pose.scarfWave * 0.25))
                .offset(y: 10.5)
            // 躯干（白上衣）
            RoundedRectangle(cornerRadius: 4)
                .fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 12, height: 10)
                .offset(y: 4)
            // 水手领 + 蝴蝶结
            MascotTriangle()
                .fill(collarColor)
                .frame(width: 9, height: 5)
                .rotationEffect(.degrees(180))
                .offset(y: 0.8)
            MascotHeart()
                .fill(Color(red: 0.96, green: 0.55, blue: 0.72))
                .frame(width: 3.4, height: 3.2)
                .offset(x: -2, y: 2.6)
            MascotHeart()
                .fill(Color(red: 0.96, green: 0.55, blue: 0.72))
                .frame(width: 3.4, height: 3.2)
                .offset(x: 2, y: 2.6)
            // 左臂
            Capsule()
                .fill(.white)
                .frame(width: 3, height: 8)
                .rotationEffect(.degrees(14 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            // 右臂（持棒）
            Capsule()
                .fill(skinColor)
                .frame(width: 3, height: 8)
                .rotationEffect(.degrees(18 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 魔法棒
            Group {
                Capsule()
                    .fill(Color(red: 0.79, green: 0.66, blue: 0.31))
                    .frame(width: 2, height: 12)
                MascotCrescent()
                    .fill(Color(red: 1.0, green: 0.85, blue: 0.30))
                    .fill(style: FillStyle(eoFill: true))
                    .frame(width: 9.5, height: 9.5)
                    .offset(y: -10)
                Circle()
                    .fill(Color(red: 0.95, green: 0.55, blue: 0.70))
                    .frame(width: 2.6, height: 2.6)
                    .offset(y: -4)
            }
            .rotationEffect(.degrees(pose.propAngle), anchor: .bottom)
            .offset(x: 9, y: -3.5)
            if pose.showFood {
                MascotFoodBowlView(animal: .magicalGirl)
                    .offset(y: 19)
            }

            // 头
            Ellipse()
                .fill(skinColor)
                .frame(width: 19, height: 16)
                .offset(y: -8)
            // 头发（盖住头顶，刘海弧形）+ 标志性丸子头
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, hairColor], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 15)
                .offset(y: -11)
            Circle()
                .fill(hairColor)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.12), lineWidth: 0.4))
                .frame(width: 6, height: 6)
                .offset(x: -5, y: -17.5)
            Circle()
                .fill(hairColor)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.12), lineWidth: 0.4))
                .frame(width: 6, height: 6)
                .offset(x: 5, y: -17.5)
            Ellipse()
                .fill(skinColor)
                .frame(width: 15, height: 9.5)
                .offset(y: -6.5)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .blue)
                .offset(x: -4.5, y: -7)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .blue)
                .offset(x: 4.5, y: -7)
            Ellipse()
                .fill(Color(red: 0.99, green: 0.72, blue: 0.78).opacity(0.55))
                .frame(width: 6.5, height: 3.2)
                .offset(x: -7, y: -4.5)
            Ellipse()
                .fill(Color(red: 0.99, green: 0.72, blue: 0.78).opacity(0.55))
                .frame(width: 6.5, height: 3.2)
                .offset(x: 7, y: -4.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 忍者少年

private struct NinjaMascotView: View {
    let pose: MascotPose
    var t: Double = 0

    private var jacketColor: Color { Color(red: 0.94, green: 0.54, blue: 0.24) }
    private var hairColor: Color { Color(red: 0.91, green: 0.72, blue: 0.29) }
    private var skinColor: Color { Color(red: 0.99, green: 0.89, blue: 0.80) }
    private var scarfColor: Color { Color(red: 0.84, green: 0.27, blue: 0.27) }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 冲刺残影 + 速度线（闪烁）
            if pose.effectGlow > 0.08 {
                MascotAfterimage(glow: pose.effectGlow, color: jacketColor)
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(jacketColor.opacity(0.5))
                        .frame(width: CGFloat(7 + index * 4), height: 1.2)
                        .offset(x: CGFloat(-12 - index * 5), y: CGFloat(-8 + index * 8))
                        .opacity(Double(pose.effectGlow) * 0.5 * (0.5 + 0.5 * sin(t * 20 + Double(index))))
                }
            }
            // 围巾（颈后向左后方飘）
            Capsule()
                .fill(scarfColor)
                .frame(width: 4, height: 13)
                .rotationEffect(.degrees(-100 + pose.scarfWave * 0.5), anchor: .top)
                .offset(x: -3, y: -1)
            Capsule()
                .fill(scarfColor)
                .frame(width: 4, height: 8)
                .rotationEffect(.degrees(-70 + pose.scarfWave * 0.6), anchor: .top)
                .offset(x: -1, y: -2)
            // 腿
            Capsule().fill(jacketColor).frame(width: 3.4, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(jacketColor).frame(width: 3.4, height: 7).offset(x: 3.5, y: 16)
            // 躯干（橙色外套）
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [jacketColor, Color(red: 0.86, green: 0.46, blue: 0.18)], startPoint: .top, endPoint: .bottom))
                .overlay(
                    Capsule().fill(.white.opacity(0.85)).frame(width: 1, height: 8).offset(y: 1)
                )
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 12.5, height: 10)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 左臂（结印 / 伸展）
            Capsule()
                .fill(jacketColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(12 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            // 右臂（挥拳）
            Capsule()
                .fill(jacketColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(-14 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 头
            Ellipse()
                .fill(skinColor)
                .frame(width: 19, height: 16)
                .offset(y: -8)
            // 刺猬头
            MascotTriangle().fill(hairColor).frame(width: 8, height: 7).offset(x: -5.5, y: -15)
            MascotTriangle().fill(hairColor).frame(width: 9, height: 8).offset(x: 1, y: -16)
            MascotTriangle().fill(hairColor).frame(width: 7, height: 6).offset(x: 6.5, y: -14.5)
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.82, green: 0.62, blue: 0.22)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 13)
                .offset(y: -11.5)
            Ellipse()
                .fill(skinColor)
                .frame(width: 15, height: 9)
                .offset(y: -6.5)
            // 额带 + 护镜金属板
            Capsule()
                .fill(Color(red: 0.23, green: 0.29, blue: 0.55))
                .frame(width: 19, height: 3.6)
                .offset(y: -12.5)
            Ellipse()
                .fill(LinearGradient(colors: [Color(red: 0.85, green: 0.88, blue: 0.94), Color(red: 0.65, green: 0.70, blue: 0.80)], startPoint: .top, endPoint: .bottom))
                .frame(width: 5.5, height: 4)
                .offset(x: 1.5, y: -12.5)
            if pose.showFood {
                MascotFoodBowlView(animal: .ninja)
                    .offset(y: 19)
            }

            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 铠甲剑士

private struct ArmorKnightMascotView: View {
    let pose: MascotPose

    private var armorColor: Color { Color(red: 0.24, green: 0.31, blue: 0.55) }
    private var armorLight: Color { Color(red: 0.73, green: 0.76, blue: 0.85) }
    private var glowColor: Color { Color(red: 0.45, green: 0.80, blue: 0.95) }
    private var skinColor: Color { Color(red: 0.99, green: 0.89, blue: 0.80) }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 斩击光刃
            if pose.effectGlow > 0.1 {
                MascotSlashArc(glow: pose.effectGlow, tint: glowColor)
                    .offset(y: -8)
            }
            // 腿（甲靴）
            Capsule().fill(armorColor).frame(width: 3.6, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(armorColor).frame(width: 3.6, height: 7).offset(x: 3.5, y: 16)
            // 躯干（胸甲）
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [armorColor, Color(red: 0.17, green: 0.23, blue: 0.42)], startPoint: .top, endPoint: .bottom))
                .overlay(
                    Circle()
                        .fill(glowColor.opacity(0.9))
                        .frame(width: 3, height: 3)
                        .blur(radius: 0.8)
                        .offset(y: 1)
                )
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.15), lineWidth: 0.6))
                .frame(width: 12.5, height: 10)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 肩甲
            Ellipse().fill(armorLight).frame(width: 7, height: 4.5).offset(x: -7, y: 2)
            Ellipse().fill(armorLight).frame(width: 7, height: 4.5).offset(x: 7, y: 2)
            // 左臂
            Capsule()
                .fill(armorColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(12 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            // 右臂（持刀）
            Capsule()
                .fill(armorColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(-14 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 发光长刀
            Group {
                Capsule()
                    .fill(LinearGradient(colors: [.white, glowColor], startPoint: .top, endPoint: .bottom))
                    .frame(width: 2.4, height: 17)
                    .shadow(color: glowColor.opacity(Double(0.35 + pose.effectGlow * 0.5)), radius: 2 + pose.effectGlow * 2)
                Capsule()
                    .fill(armorLight)
                    .frame(width: 5, height: 1.6)
                    .offset(y: -7)
            }
            .rotationEffect(.degrees(pose.propAngle), anchor: .bottom)
            .offset(x: 9, y: -2)
            if pose.showFood {
                MascotFoodBowlView(animal: .armorKnight)
                    .offset(y: 19)
            }

            // 头盔（全包深蓝 + 面部开口）
            Ellipse()
                .fill(LinearGradient(colors: [armorColor, Color(red: 0.17, green: 0.23, blue: 0.42)], startPoint: .top, endPoint: .bottom))
                .frame(width: 19, height: 16)
                .offset(y: -8)
            Ellipse()
                .fill(skinColor)
                .frame(width: 13, height: 8.5)
                .offset(y: -5.5)
            // 盔顶脊角
            MascotTriangle()
                .fill(armorLight)
                .frame(width: 4.5, height: 6)
                .offset(y: -18.5)
            // 面甲缝线（发光）
            Capsule()
                .fill(glowColor.opacity(Double(0.3 + pose.effectGlow * 0.6)))
                .frame(width: 12, height: 1)
                .offset(y: -11.5)
            // 脸（发光的眼缝）
            Capsule()
                .fill(glowColor.opacity(Double(0.55 + pose.effectGlow * 0.4)))
                .frame(width: 3.2, height: 1.6)
                .offset(x: -3.2, y: -7)
            Capsule()
                .fill(glowColor.opacity(Double(0.55 + pose.effectGlow * 0.4)))
                .frame(width: 3.2, height: 1.6)
                .offset(x: 3.2, y: -7)
            MascotMouth(openness: pose.mouthOpen * 0.6)
                .offset(y: -3 + pose.foodBob)
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 通用部件

/// 五角星。
struct MascotStar: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.42
        for index in 0..<10 {
            let angle = Double(index) * .pi / 5 - .pi / 2
            let radius = index % 2 == 0 ? outer : inner
            let point = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}

/// 星光爆发：魔法棒尖的四散星星。
private struct MascotStarBurst: View {
    let glow: CGFloat

    var body: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { index in
                let angle = Double(index) * .pi / 2 + .pi / 4
                MascotStar()
                    .fill(Color(red: 1.0, green: 0.88, blue: 0.40))
                    .frame(width: 7, height: 7)
                    .offset(
                        x: CGFloat(cos(angle) * 13),
                        y: CGFloat(sin(angle) * 11)
                    )
                    .scaleEffect(0.4 + glow * 0.8)
                    .opacity(Double(glow))
            }
        }
    }
}

/// 冲刺残影 + 速度线。
private struct MascotAfterimage: View {
    let glow: CGFloat
    let color: Color

    var body: some View {
        ZStack {
            // 速度线
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(color.opacity(0.4))
                    .frame(width: CGFloat(6 + index * 3), height: 1.2)
                    .offset(x: -10 - CGFloat(index * 4), y: CGFloat(-6 + index * 6))
                    .opacity(Double(glow) * 0.7)
            }
            // 两层残影轮廓
            ForEach(0..<2, id: \.self) { index in
                Group {
                    Circle().fill(color).frame(width: 15, height: 13).offset(y: -7)
                    RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 10, height: 8).offset(y: 5)
                }
                .opacity(Double(glow) * (index == 0 ? 0.28 : 0.14))
                .offset(x: CGFloat(-6 - index * 6))
            }
        }
    }
}

/// 挥砍光弧。
struct MascotSlashArc: View {
    let glow: CGFloat
    let tint: Color

    var body: some View {
        Circle()
            .trim(from: 0.02, to: 0.36)
            .stroke(
                LinearGradient(colors: [.white, tint], startPoint: .leading, endPoint: .bottomTrailing),
                style: StrokeStyle(lineWidth: 3, lineCap: .round)
            )
            .frame(width: 44, height: 44)
            .rotationEffect(.degrees(-30))
            .opacity(Double(glow))
            .scaleEffect(0.7 + glow * 0.4)
    }
}
