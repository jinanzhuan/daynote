import SwiftUI

/// 第二批人物形象（死神 / 钢之炼金术师 / 宝可梦训练家 / 咒术师）的矢量绘制。
struct MascotPeople2ArtworkView: View {
    let animal: MascotStyle
    let pose: MascotPose
    var t: Double = 0

    var body: some View {
        Group {
            switch animal {
            case .soulReaper: SoulReaperMascotView(pose: pose)
            case .alchemist: AlchemistMascotView(pose: pose)
            case .trainer: TrainerMascotView(pose: pose)
            case .sorcerer: SorcererMascotView(pose: pose)
            default: EmptyView()
            }
        }
        .frame(width: 48, height: 44)
        .offset(y: pose.yOffset)
    }
}

let personSkin = Color(red: 0.99, green: 0.89, blue: 0.80)

// MARK: - 死神

private struct SoulReaperMascotView: View {
    let pose: MascotPose
    var t: Double = 0

    private var robeColor: Color { Color(red: 0.14, green: 0.14, blue: 0.17) }
    private var hairColor: Color { Color(red: 0.93, green: 0.60, blue: 0.26) }
    private var reiatsuColor: Color { Color(red: 0.45, green: 0.70, blue: 0.95) }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 灵压光带
            if pose.effectGlow > 0.03 {
                let wisps: [(x: CGFloat, y: CGFloat, height: CGFloat, opacity: Double)] = [
                    (x: -5, y: -6, height: 6, opacity: 0.8),
                    (x: 8, y: -12, height: 8, opacity: 0.6),
                    (x: -11, y: -16, height: 10, opacity: 0.4),
                ]
                ForEach(0..<3, id: \.self) { index in
                    let wisp = wisps[index]
                    Capsule()
                        .fill(reiatsuColor.opacity(0.5))
                        .frame(width: 1.6, height: wisp.height)
                        .offset(x: wisp.x, y: wisp.y)
                        .opacity(Double(pose.effectGlow) * wisp.opacity)
                }
            }
            // 月牙光波（挥刀后沿轨迹飞出、放大并淡出）
            if t > 0.7 {
                let fly = min((t - 0.7) / 1.1, 1)
                MascotSlashArc(glow: pose.effectGlow, tint: reiatsuColor)
                    .scaleEffect(0.4 + fly * 1.4)
                    .offset(x: 6 + fly * 16, y: -8 - fly * 4)
                    .opacity(Double((1 - fly) * pose.effectGlow))
            }
            // 腿（黑袴）
            Capsule().fill(robeColor).frame(width: 3.6, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(robeColor).frame(width: 3.6, height: 7).offset(x: 3.5, y: 16)
            // 躯干（黑死霸装 + 白里衬）
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [robeColor, Color(red: 0.09, green: 0.09, blue: 0.12)], startPoint: .top, endPoint: .bottom))
                .overlay(
                    MascotTriangle()
                        .fill(.white.opacity(0.85))
                        .frame(width: 6, height: 4)
                        .rotationEffect(.degrees(180))
                        .offset(y: -3.2)
                )
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.2), lineWidth: 0.6))
                .frame(width: 12.5, height: 10)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 左臂
            Capsule()
                .fill(robeColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(14 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            // 右臂（持刀）
            Capsule()
                .fill(robeColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(-14 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 斩魄刀（扛肩 / 挥砍）
            Group {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(LinearGradient(colors: [.white, Color(red: 0.85, green: 0.92, blue: 1.0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 4.5, height: 16)
                Capsule()
                    .fill(Color(red: 0.30, green: 0.32, blue: 0.40))
                    .frame(width: 2, height: 6)
                    .offset(y: 10)
                Capsule()
                    .fill(reiatsuColor.opacity(Double(pose.effectGlow)))
                    .frame(width: 4.5, height: 16)
                    .blur(radius: 1.5)
            }
            .rotationEffect(.degrees(pose.propAngle), anchor: .bottom)
            .offset(x: 9, y: -4)
            // 头
            Ellipse()
                .fill(personSkin)
                .frame(width: 19, height: 16)
                .offset(y: -8)
            // 橙色刺发
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.85, green: 0.52, blue: 0.20)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 13)
                .offset(y: -11)
            MascotTriangle().fill(hairColor).frame(width: 8, height: 7).offset(x: -5.5, y: -15.5)
            MascotTriangle().fill(hairColor).frame(width: 9, height: 8).offset(x: 1, y: -16.5)
            MascotTriangle().fill(hairColor).frame(width: 7, height: 6).offset(x: 6.5, y: -15)
            Ellipse()
                .fill(personSkin)
                .frame(width: 15, height: 9)
                .offset(y: -6.5)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .soulReaper).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 钢之炼金术师

private struct AlchemistMascotView: View {
    let pose: MascotPose

    private var coatColor: Color { Color(red: 0.85, green: 0.28, blue: 0.24) }
    private var hairColor: Color { Color(red: 0.94, green: 0.78, blue: 0.38) }
    private var alchemyColor: Color { Color(red: 0.50, green: 0.75, blue: 0.95) }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 炼成阵（电光爆发时）
            if pose.effectGlow > 0.1 {
                MascotAlchemyCircle(glow: pose.effectGlow, tint: alchemyColor)
                    .offset(y: -6)
            }
            // 金色长辫（身后）
            Capsule()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.86, green: 0.68, blue: 0.30)], startPoint: .top, endPoint: .bottom))
                .frame(width: 5, height: 18)
                .rotationEffect(.degrees(-10 + pose.scarfWave * 0.5), anchor: .top)
                .offset(x: 11, y: -2)
            // 腿
            Capsule().fill(.black.opacity(0.75)).frame(width: 3.2, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(.black.opacity(0.75)).frame(width: 3.2, height: 7).offset(x: 3.5, y: 16)
            // 躯干（红外套）
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [coatColor, Color(red: 0.74, green: 0.22, blue: 0.19)], startPoint: .top, endPoint: .bottom))
                .overlay(
                    Ellipse()
                        .fill(.white.opacity(0.85))
                        .frame(width: 7, height: 4)
                        .offset(y: -3)
                )
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.12), lineWidth: 0.6))
                .frame(width: 12.5, height: 10)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 左臂（白手套）
            Capsule()
                .fill(coatColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(14 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            // 右臂
            Capsule()
                .fill(coatColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(-14 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 头
            Ellipse()
                .fill(personSkin)
                .frame(width: 19, height: 16)
                .offset(y: -8)
            // 金发 + 额前碎发
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.86, green: 0.68, blue: 0.30)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 14)
                .offset(y: -11)
            Ellipse()
                .fill(personSkin)
                .frame(width: 15, height: 9)
                .offset(y: -6.5)
            Capsule()
                .fill(hairColor)
                .frame(width: 5, height: 3.5)
                .rotationEffect(.degrees(-20))
                .offset(x: -3, y: -13.5)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .alchemist).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 宝可梦训练家

private struct TrainerMascotView: View {
    let pose: MascotPose

    private var capColor: Color { Color(red: 0.90, green: 0.28, blue: 0.26) }
    private var jacketColor: Color { Color(red: 0.30, green: 0.42, blue: 0.72) }
    private var ballRed: Color { Color(red: 0.90, green: 0.28, blue: 0.26) }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 掷球白光闪
            if pose.effectGlow > 0.08 {
                ZStack {
                    Circle()
                        .fill(.white)
                        .frame(width: 16, height: 16)
                        .blur(radius: 2)
                    ForEach(0..<4, id: \.self) { index in
                        MascotStar()
                            .fill(.white)
                            .frame(width: 6, height: 6)
                            .offset(
                                x: CGFloat(cos(Double(index) * .pi / 2 + .pi / 4) * 12),
                                y: CGFloat(sin(Double(index) * .pi / 2 + .pi / 4) * 10)
                            )
                            .opacity(Double(pose.effectGlow))
                    }
                }
                .offset(x: 12, y: -14)
                .opacity(Double(pose.effectGlow))
            }
            // 腿（蓝裤）
            Capsule().fill(jacketColor).frame(width: 3.4, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(jacketColor).frame(width: 3.4, height: 7).offset(x: 3.5, y: 16)
            // 书包带
            Capsule()
                .fill(Color(red: 0.55, green: 0.36, blue: 0.20))
                .frame(width: 2, height: 9)
                .rotationEffect(.degrees(14))
                .offset(x: -2, y: 4)
            // 躯干（蓝外套 + 白 T）
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [jacketColor, Color(red: 0.24, green: 0.34, blue: 0.62)], startPoint: .top, endPoint: .bottom))
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .fill(.white)
                        .frame(width: 5.5, height: 8.5)
                        .offset(x: 1.5)
                )
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 12.5, height: 10)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 左臂
            Capsule()
                .fill(jacketColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(14 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            // 右臂（抛球）
            Capsule()
                .fill(jacketColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(-14 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 精灵球（手中 / 抛起 / 怀里）
            Group {
                MascotPokeball()
                    .frame(width: 9, height: 9)
            }
            .rotationEffect(.degrees(pose.propAngle))
            .offset(x: 9, y: 1 + pose.propOffsetY)
            // 头
            Ellipse()
                .fill(personSkin)
                .frame(width: 19, height: 16)
                .offset(y: -8)
            // 棕发
            Ellipse()
                .fill(LinearGradient(colors: [Color(red: 0.42, green: 0.28, blue: 0.16), Color(red: 0.33, green: 0.21, blue: 0.12)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 13)
                .offset(y: -11)
            Ellipse()
                .fill(personSkin)
                .frame(width: 15, height: 9)
                .offset(y: -6.5)
            // 红白帽
            Group {
                Ellipse()
                    .fill(capColor)
                    .frame(width: 21, height: 11)
                    .offset(y: -13)
                Ellipse()
                    .fill(.white)
                    .frame(width: 8, height: 6)
                    .offset(x: 4, y: -13.5)
                Capsule()
                    .fill(Color(red: 0.28, green: 0.46, blue: 0.72))
                    .frame(width: 21, height: 2)
                    .offset(y: -9.5)
            }
            .offset(y: -2.5 + pose.hatOffsetY)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .trainer).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}

/// 精灵球：上半红、下半白、黑带 + 中央白钮。
struct MascotPokeball: View {
    private var ballRed: Color { Color(red: 0.90, green: 0.28, blue: 0.26) }

    var body: some View {
        ZStack {
            Circle()
                .fill(.white)
                .overlay(Circle().strokeBorder(.black.opacity(0.75), lineWidth: 1))
            Circle()
                .trim(from: 0, to: 0.5)
                .fill(ballRed)
            Circle()
                .trim(from: 0, to: 0.5)
                .stroke(.black.opacity(0.75), lineWidth: 1)
                .rotationEffect(.degrees(0))
            // 中线 + 钮
            Capsule()
                .fill(.black.opacity(0.75))
                .frame(width: 8, height: 1.2)
            Circle()
                .fill(.white)
                .frame(width: 3, height: 3)
                .overlay(Circle().strokeBorder(.black.opacity(0.75), lineWidth: 0.8))
        }
        .compositingGroup()
    }
}

// MARK: - 咒术师

private struct SorcererMascotView: View {
    let pose: MascotPose

    private var uniformColor: Color { Color(red: 0.20, green: 0.24, blue: 0.38) }
    private var hairColor: Color { Color(red: 0.96, green: 0.66, blue: 0.62) }
    private var curseColor: Color { Color(red: 0.85, green: 0.36, blue: 0.52) }

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase).offset(x: 13, y: -18)
            }
            // 领域展开光圈
            if pose.effectGlow > 0.12 {
                MascotDomainRing(glow: pose.effectGlow, tint: curseColor)
                    .offset(y: -4)
            }
            // 咒力红光粒子
            if pose.effectGlow > 0.03 {
                let particles: [(x: CGFloat, y: CGFloat, size: CGFloat, opacity: Double)] = [
                    (x: -9, y: -8, size: 2.4, opacity: 0.85),
                    (x: 10, y: -13, size: 1.8, opacity: 0.63),
                    (x: -13, y: -18, size: 1.2, opacity: 0.41),
                ]
                ForEach(0..<3, id: \.self) { index in
                    let particle = particles[index]
                    Circle()
                        .fill(curseColor.opacity(0.6))
                        .frame(width: particle.size, height: particle.size)
                        .offset(x: particle.x, y: particle.y)
                        .opacity(Double(pose.effectGlow) * particle.opacity)
                }
            }
            // 腿
            Capsule().fill(uniformColor).frame(width: 3.4, height: 7).offset(x: -3.5, y: 16)
            Capsule().fill(uniformColor).frame(width: 3.4, height: 7).offset(x: 3.5, y: 16)
            // 躯干（深蓝立领制服）
            RoundedRectangle(cornerRadius: 3)
                .fill(LinearGradient(colors: [uniformColor, Color(red: 0.15, green: 0.18, blue: 0.30)], startPoint: .top, endPoint: .bottom))
                .overlay(
                    Capsule()
                        .fill(Color(red: 0.15, green: 0.18, blue: 0.30))
                        .frame(width: 9, height: 2.4)
                        .offset(y: -4.4)
                )
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(.black.opacity(0.15), lineWidth: 0.6))
                .frame(width: 12.5, height: 10)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 双臂（结印 / 张开）
            Capsule()
                .fill(uniformColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(30 + pose.armAngleL), anchor: .top)
                .offset(x: -5.5, y: 3)
            Capsule()
                .fill(uniformColor)
                .frame(width: 3.2, height: 8)
                .rotationEffect(.degrees(-30 + pose.armAngle), anchor: .top)
                .offset(x: 5.5, y: 3)
            // 头
            Ellipse()
                .fill(personSkin)
                .frame(width: 19, height: 16)
                .offset(y: -8)
            // 粉色短发
            Ellipse()
                .fill(LinearGradient(colors: [hairColor, Color(red: 0.88, green: 0.55, blue: 0.52)], startPoint: .top, endPoint: .bottom))
                .frame(width: 20, height: 14)
                .offset(y: -11)
            Ellipse()
                .fill(personSkin)
                .frame(width: 15, height: 9)
                .offset(y: -6.5)
            // 脸
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: -4.5, y: -7.5)
            MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                .offset(x: 4.5, y: -7.5)
            MascotMouth(openness: pose.mouthOpen)
                .offset(y: -2.5 + pose.foodBob)
            if pose.showFood {
                MascotFoodBowlView(animal: .sorcerer).offset(y: 19)
            }
        }
        .scaleEffect(0.94)
    }
}

// MARK: - 第二批专属部件

/// 炼成阵：同心圆 + 内接三角 + 电光，旋转显现。
private struct MascotAlchemyCircle: View {
    let glow: CGFloat
    let tint: Color

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.85), lineWidth: 1.4)
                .frame(width: 34, height: 34)
            Circle()
                .stroke(tint.opacity(0.6), lineWidth: 1)
                .frame(width: 26, height: 26)
            MascotTriangle()
                .stroke(tint.opacity(0.75), lineWidth: 1.2)
                .frame(width: 22, height: 20)
            // 电弧
            ForEach(0..<4, id: \.self) { index in
                Capsule()
                    .fill(.white.opacity(0.9))
                    .frame(width: CGFloat(5 + index * 2), height: 1)
                    .rotationEffect(.degrees(Double(index) * 47 + 12))
                    .offset(
                        x: CGFloat(cos(Double(index) * 1.9) * 12),
                        y: CGFloat(sin(Double(index) * 2.4) * 10)
                    )
            }
        }
        .rotationEffect(.degrees(glow * 90))
        .opacity(Double(glow))
        .scaleEffect(0.6 + glow * 0.5)
    }
}

/// 领域展开：多层紫红光圈扩散。
private struct MascotDomainRing: View {
    let glow: CGFloat
    let tint: Color

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { index in
                let phase = max(0, min(1, glow * 1.6 - Double(index) * 0.28))
                Circle()
                    .stroke(
                        tint.opacity(0.75 - Double(index) * 0.2),
                        style: StrokeStyle(lineWidth: 1.6 - Double(index) * 0.4, dash: [3, 2.5])
                    )
                    .frame(width: CGFloat(26 + index * 11), height: CGFloat(26 + index * 11))
                    .scaleEffect(0.55 + phase * 0.55)
                    .opacity(Double(phase))
                Circle()
                    .fill(tint.opacity(0.10 * Double(phase)))
                    .frame(width: CGFloat(26 + index * 11), height: CGFloat(26 + index * 11))
                    .scaleEffect(0.55 + phase * 0.55)
            }
        }
    }
}
