import SwiftUI

/// 收起态小图标内的形象绘制。全部由 SwiftUI 矢量部件组成，
/// 姿态（MascotPose）由 MascotPoseCalculator 按活动与时间计算。
struct MascotArtworkView: View {
    let animal: MascotStyle
    let pose: MascotPose
    /// 活动内已进行的时间（秒），供轨迹类特效使用。
    var t: Double = 0

    var body: some View {
        Group {
            switch animal {
            case .pig: PigMascotView(pose: pose)
            case .cat: CatMascotView(pose: pose)
            case .dog: DogMascotView(pose: pose)
            case .rabbit: RabbitMascotView(pose: pose)
            case .magicalGirl, .ninja, .armorKnight:
                MascotPeopleArtworkView(animal: animal, pose: pose, t: t)
            case .soulReaper, .alchemist, .trainer, .sorcerer:
                MascotPeople2ArtworkView(animal: animal, pose: pose, t: t)
            case .mercury, .mars, .jupiter, .venus, .tuxedoMask, .luna:
                MascotSailorMoonArtworkView(animal: animal, pose: pose, t: t)
            }
        }
        .frame(width: 48, height: 44)
        .offset(y: pose.yOffset)
    }
}

// MARK: - 小猪

private struct PigMascotView: View {
    let pose: MascotPose

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase)
                    .offset(x: 13, y: -17)
            }
            // 卷尾巴
            Circle()
                .trim(from: 0, to: 0.72)
                .stroke(Color(red: 0.90, green: 0.48, blue: 0.66), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .frame(width: 9, height: 9)
                .rotationEffect(.degrees(40 + pose.tailWag))
                .offset(x: 20, y: 1)
            // 耳朵
            Capsule()
                .fill(Color(red: 0.90, green: 0.48, blue: 0.66))
                .frame(width: 7, height: 11)
                .rotationEffect(.degrees(-26 + pose.earAngleL), anchor: .bottom)
                .offset(x: -13, y: -12)
            Capsule()
                .fill(Color(red: 0.90, green: 0.48, blue: 0.66))
                .frame(width: 7, height: 11)
                .rotationEffect(.degrees(26 + pose.earAngleR), anchor: .bottom)
                .offset(x: 13, y: -12)
            // 身体
            RoundedRectangle(cornerRadius: 17)
                .fill(LinearGradient(
                    colors: [Color(red: 0.98, green: 0.66, blue: 0.80), Color(red: 0.93, green: 0.56, blue: 0.70)],
                    startPoint: .top, endPoint: .bottom
                ))
                .overlay(
                    RoundedRectangle(cornerRadius: 17)
                        .strokeBorder(.black.opacity(0.10), lineWidth: 0.6)
                )
                .frame(width: 38, height: 27)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 4 + pose.bodyYOffset)
            // 脸
            Group {
                MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                    .offset(x: -7.5, y: -4)
                MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                    .offset(x: 7.5, y: -4)
                Ellipse()
                    .fill(Color(red: 0.87, green: 0.44, blue: 0.62))
                    .frame(width: 15, height: 10)
                    .offset(y: 4.5 + pose.foodBob)
                Ellipse()
                    .fill(Color(red: 0.62, green: 0.30, blue: 0.45))
                    .frame(width: 2.2, height: 3.4)
                    .offset(x: -2.6, y: 4.5 + pose.foodBob)
                Ellipse()
                    .fill(Color(red: 0.62, green: 0.30, blue: 0.45))
                    .frame(width: 2.2, height: 3.4)
                    .offset(x: 2.6, y: 4.5 + pose.foodBob)
                MascotMouth(openness: pose.mouthOpen)
                    .offset(y: 11 + pose.foodBob)
                Ellipse()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 7, height: 3.5)
                    .offset(x: -14, y: 1)
                Ellipse()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 7, height: 3.5)
                    .offset(x: 14, y: 1)
            }
            .rotationEffect(.degrees(pose.headTilt))
            if pose.showFood {
                MascotFoodBowlView(animal: .pig)
                    .offset(y: 18)
            }
        }
    }
}

// MARK: - 橘猫

private struct CatMascotView: View {
    let pose: MascotPose

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase)
                    .offset(x: 13, y: -17)
            }
            // 尾巴
            Capsule()
                .fill(Color(red: 0.91, green: 0.58, blue: 0.30))
                .frame(width: 3.5, height: 15)
                .rotationEffect(.degrees(-40 + pose.tailWag), anchor: .bottom)
                .offset(x: 19, y: 9)
            // 耳朵
            MascotTriangle()
                .fill(Color(red: 0.94, green: 0.62, blue: 0.33))
                .frame(width: 11, height: 9)
                .rotationEffect(.degrees(-8 + pose.earAngleL), anchor: .bottom)
                .offset(x: -11.5, y: -12)
            MascotTriangle()
                .fill(Color(red: 0.94, green: 0.62, blue: 0.33))
                .frame(width: 11, height: 9)
                .rotationEffect(.degrees(8 + pose.earAngleR), anchor: .bottom)
                .offset(x: 11.5, y: -12)
            MascotTriangle()
                .fill(Color(red: 0.98, green: 0.78, blue: 0.78))
                .frame(width: 6, height: 4.5)
                .rotationEffect(.degrees(-8 + pose.earAngleL), anchor: .bottom)
                .offset(x: -11.5, y: -11)
            MascotTriangle()
                .fill(Color(red: 0.98, green: 0.78, blue: 0.78))
                .frame(width: 6, height: 4.5)
                .rotationEffect(.degrees(8 + pose.earAngleR), anchor: .bottom)
                .offset(x: 11.5, y: -11)
            // 身体 + 背条纹
            Ellipse()
                .fill(LinearGradient(
                    colors: [Color(red: 0.96, green: 0.65, blue: 0.36), Color(red: 0.89, green: 0.53, blue: 0.27)],
                    startPoint: .top, endPoint: .bottom
                ))
                .frame(width: 38, height: 25)
                .overlay(
                    HStack(spacing: 7) {
                        Capsule().fill(Color(red: 0.85, green: 0.47, blue: 0.22)).frame(width: 3, height: 8)
                        Capsule().fill(Color(red: 0.85, green: 0.47, blue: 0.22)).frame(width: 3, height: 9)
                        Capsule().fill(Color(red: 0.85, green: 0.47, blue: 0.22)).frame(width: 3, height: 8)
                    }
                    .offset(y: -5)
                )
                .clipShape(Ellipse())
                .overlay(Ellipse().strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 5 + pose.bodyYOffset)
            // 脸
            Group {
                MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .green)
                    .offset(x: -7, y: -4)
                MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale, style: .green)
                    .offset(x: 7, y: -4)
                MascotTriangle()
                    .fill(Color(red: 0.92, green: 0.52, blue: 0.55))
                    .frame(width: 4.5, height: 3.5)
                    .offset(y: 1.5 + pose.foodBob)
                MascotMouth(openness: pose.mouthOpen)
                    .offset(y: 5.5 + pose.foodBob)
                Capsule()
                    .fill(.black.opacity(0.35))
                    .frame(width: 7, height: 0.8)
                    .rotationEffect(.degrees(6))
                    .offset(x: -14.5, y: 1.5 + pose.foodBob)
                Capsule()
                    .fill(.black.opacity(0.35))
                    .frame(width: 7, height: 0.8)
                    .rotationEffect(.degrees(-6))
                    .offset(x: 14.5, y: 1.5 + pose.foodBob)
            }
            .rotationEffect(.degrees(pose.headTilt), anchor: .bottom)
            if pose.showFood {
                MascotFoodBowlView(animal: .cat)
                    .offset(y: 18)
            }
        }
    }
}

// MARK: - 柴犬

private struct DogMascotView: View {
    let pose: MascotPose

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase)
                    .offset(x: 13, y: -17)
            }
            // 卷尾（白尖）
            Circle()
                .trim(from: 0, to: 0.8)
                .stroke(Color(red: 0.84, green: 0.62, blue: 0.38), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 10, height: 10)
                .rotationEffect(.degrees(-60 + pose.tailWag))
                .offset(x: 19, y: -3)
            // 耳朵
            MascotTriangle()
                .fill(Color(red: 0.80, green: 0.57, blue: 0.32))
                .frame(width: 10, height: 11)
                .rotationEffect(.degrees(-12 + pose.earAngleL), anchor: .bottom)
                .offset(x: -12.5, y: -13)
            MascotTriangle()
                .fill(Color(red: 0.80, green: 0.57, blue: 0.32))
                .frame(width: 10, height: 11)
                .rotationEffect(.degrees(12 + pose.earAngleR), anchor: .bottom)
                .offset(x: 12.5, y: -13)
            // 身体
            RoundedRectangle(cornerRadius: 15)
                .fill(LinearGradient(
                    colors: [Color(red: 0.89, green: 0.66, blue: 0.41), Color(red: 0.82, green: 0.57, blue: 0.33)],
                    startPoint: .top, endPoint: .bottom
                ))
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .strokeBorder(.black.opacity(0.10), lineWidth: 0.6)
                )
                .frame(width: 38, height: 27)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 4 + pose.bodyYOffset)
            // 白肚皮
            Ellipse()
                .fill(Color(red: 0.99, green: 0.96, blue: 0.90))
                .frame(width: 20, height: 13)
                .offset(y: 9 + pose.bodyYOffset)
            // 脸
            Group {
                MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                    .offset(x: -7, y: -4)
                MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                    .offset(x: 7, y: -4)
                Ellipse()
                    .fill(Color(red: 0.99, green: 0.96, blue: 0.90))
                    .frame(width: 13, height: 8)
                    .offset(y: 6 + pose.foodBob)
                Circle()
                    .fill(.black.opacity(0.80))
                    .frame(width: 3.6, height: 3.6)
                    .offset(y: 4 + pose.foodBob)
                MascotMouth(openness: pose.mouthOpen)
                    .offset(y: 8.5 + pose.foodBob)
                Ellipse()
                    .fill(Color.white.opacity(0.4))
                    .frame(width: 6.5, height: 3.2)
                    .offset(x: -13, y: 1)
                Ellipse()
                    .fill(Color.white.opacity(0.4))
                    .frame(width: 6.5, height: 3.2)
                    .offset(x: 13, y: 1)
            }
            .rotationEffect(.degrees(pose.headTilt), anchor: .bottom)
            if pose.showFood {
                MascotFoodBowlView(animal: .dog)
                    .offset(y: 18)
            }
        }
    }
}

// MARK: - 小白兔

private struct RabbitMascotView: View {
    let pose: MascotPose

    var body: some View {
        ZStack {
            if pose.showZzz {
                MascotZzzView(phase: pose.zzzPhase)
                    .offset(x: 12, y: -17)
            }
            // 长耳朵（角度随姿态变化：睡觉耷拉 / 提醒竖起）
            Capsule()
                .fill(Color(red: 0.97, green: 0.96, blue: 0.99))
                .overlay(Capsule().strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 8, height: 20)
                .overlay(Capsule().fill(Color(red: 0.99, green: 0.80, blue: 0.85)).frame(width: 4, height: 13).offset(y: -2))
                .clipShape(Capsule())
                .rotationEffect(.degrees(6 + pose.earAngleL), anchor: .bottom)
                .offset(x: -7.5, y: -16)
            Capsule()
                .fill(Color(red: 0.97, green: 0.96, blue: 0.99))
                .overlay(Capsule().strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 8, height: 20)
                .overlay(Capsule().fill(Color(red: 0.99, green: 0.80, blue: 0.85)).frame(width: 4, height: 13).offset(y: -2))
                .clipShape(Capsule())
                .rotationEffect(.degrees(-6 + pose.earAngleR), anchor: .bottom)
                .offset(x: 7.5, y: -16)
            // 圆尾巴
            Circle()
                .fill(Color(red: 0.98, green: 0.97, blue: 1.0))
                .frame(width: 7, height: 7)
                .offset(x: 17, y: 10)
            // 身体
            Ellipse()
                .fill(LinearGradient(
                    colors: [Color(red: 0.99, green: 0.98, blue: 1.0), Color(red: 0.90, green: 0.88, blue: 0.94)],
                    startPoint: .top, endPoint: .bottom
                ))
                .overlay(Ellipse().strokeBorder(.black.opacity(0.10), lineWidth: 0.6))
                .frame(width: 33, height: 25)
                .scaleEffect(x: pose.bodyScaleX, y: pose.bodyScaleY, anchor: .bottom)
                .offset(y: 6 + pose.bodyYOffset)
            // 脸
            Group {
                MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                    .offset(x: -6.5, y: -4)
                MascotEye(openness: pose.eyeOpenness, scale: pose.eyeScale)
                    .offset(x: 6.5, y: -4)
                MascotTriangle()
                    .fill(Color(red: 0.96, green: 0.62, blue: 0.68))
                    .frame(width: 4, height: 3)
                    .offset(y: 0.5 + pose.foodBob)
                MascotMouth(openness: pose.mouthOpen)
                    .offset(y: 4.5 + pose.foodBob)
                Ellipse()
                    .fill(Color(red: 0.99, green: 0.72, blue: 0.78).opacity(0.55))
                    .frame(width: 7, height: 3.5)
                    .offset(x: -11, y: 0.5)
                Ellipse()
                    .fill(Color(red: 0.99, green: 0.72, blue: 0.78).opacity(0.55))
                    .frame(width: 7, height: 3.5)
                    .offset(x: 11, y: 0.5)
            }
            .rotationEffect(.degrees(pose.headTilt))
            if pose.showFood {
                MascotFoodBowlView(animal: .rabbit)
                    .offset(y: 18)
            }
        }
    }
}

// MARK: - 通用部件

struct MascotTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

/// 眼睛：眼白固定，瞳孔与高光随视线（mascotGaze）偏移；闭眼为短横线。
struct MascotEye: View {
    let openness: CGFloat
    let scale: CGFloat
    var style: EyeStyle = .dot

    @Environment(\.mascotGaze) private var gaze

    enum EyeStyle {
        case dot
        case green
        case blue
    }

    var body: some View {
        ZStack {
            if openness > 0.25 {
                Ellipse()
                    .fill(.white.opacity(0.92))
                    .frame(width: 5.6 * scale, height: 6.2 * scale)
                Ellipse()
                    .fill(eyeColor)
                    .frame(width: 3.9 * scale, height: 4.6 * scale)
                    .offset(x: gaze.width * scale, y: gaze.height * scale)
                Circle()
                    .fill(.white)
                    .frame(width: 1.6 * scale, height: 1.6 * scale)
                    .offset(
                        x: -0.9 * scale + gaze.width * 1.2 * scale,
                        y: -1.3 * scale + gaze.height * 1.2 * scale
                    )
            } else {
                Capsule()
                    .fill(.black.opacity(0.75))
                    .frame(width: 6, height: 1.4)
            }
        }
        .frame(width: 8, height: 8)
    }

    private var eyeColor: Color {
        switch style {
        case .dot: return .black.opacity(0.85)
        case .green: return Color(red: 0.35, green: 0.62, blue: 0.36)
        case .blue: return Color(red: 0.29, green: 0.35, blue: 0.66)
        }
    }
}

/// 嘴巴：闭拢为短弧线，张开随咀嚼幅度。
struct MascotMouth: View {
    let openness: CGFloat

    var body: some View {
        Ellipse()
            .fill(Color.black.opacity(0.55))
            .frame(width: 4.5, height: max(1.1, openness * 4))
    }
}

/// 睡觉时的 Zzz，随相位浮沉、字母轮流亮起。
struct MascotZzzView: View {
    let phase: Double

    var body: some View {
        HStack(alignment: .top, spacing: 1) {
            zLetter(size: 8, index: 0)
            zLetter(size: 11, index: 1)
            zLetter(size: 14, index: 2)
        }
        .offset(y: CGFloat(-sin(phase * 2) * 1.5))
    }

    private func zLetter(size: CGFloat, index: Int) -> some View {
        let brightness = (sin(phase * 2.2 + Double(index) * 1.3) + 1) / 2
        return Text("Z")
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(Color(red: 0.45, green: 0.60, blue: 0.95).opacity(0.35 + brightness * 0.55))
            .offset(y: CGFloat(-CGFloat(index) * 2))
    }
}

/// 食盆 + 各形象专属食物。
struct MascotFoodBowlView: View {
    let animal: MascotStyle

    var body: some View {
        VStack(spacing: 0.5) {
            food
            Ellipse()
                .fill(LinearGradient(
                    colors: [Color(red: 0.62, green: 0.72, blue: 0.82), Color(red: 0.48, green: 0.58, blue: 0.70)],
                    startPoint: .top, endPoint: .bottom
                ))
                .overlay(Ellipse().strokeBorder(.black.opacity(0.15), lineWidth: 0.5))
                .frame(width: 20, height: 8)
        }
    }

    @ViewBuilder
    private var food: some View {
        switch animal {
        case .pig:
            HStack(spacing: 2) {
                Circle().fill(Color(red: 0.91, green: 0.55, blue: 0.50)).frame(width: 3, height: 3)
                Circle().fill(Color(red: 0.94, green: 0.66, blue: 0.42)).frame(width: 2.6, height: 2.6)
                Circle().fill(Color(red: 0.91, green: 0.55, blue: 0.50)).frame(width: 2.8, height: 2.8)
            }
            .offset(y: -2)
        case .cat, .luna:
            HStack(spacing: 1) {
                Ellipse().fill(Color(red: 0.45, green: 0.65, blue: 0.88)).frame(width: 6, height: 2.8)
                MascotTriangle()
                    .fill(Color(red: 0.45, green: 0.65, blue: 0.88))
                    .frame(width: 3, height: 2.8)
                    .rotationEffect(.degrees(90))
            }
            .offset(y: -2.5)
        case .dog:
            HStack(spacing: 0) {
                Circle().fill(.white).frame(width: 3.4, height: 3.4)
                Capsule().fill(.white).frame(width: 6, height: 2.4)
                Circle().fill(.white).frame(width: 3.4, height: 3.4)
            }
            .shadow(color: .black.opacity(0.25), radius: 0.4)
            .offset(y: -2.5)
        case .rabbit:
            HStack(spacing: 1) {
                MascotTriangle()
                    .fill(Color(red: 0.95, green: 0.55, blue: 0.28))
                    .frame(width: 4.5, height: 7)
                    .rotationEffect(.degrees(180))
                Capsule()
                    .fill(Color(red: 0.55, green: 0.78, blue: 0.44))
                    .frame(width: 2.2, height: 4)
            }
            .offset(y: -3.5)
        case .magicalGirl, .mercury, .venus:
            // 草莓蛋糕
            VStack(spacing: 0.6) {
                Circle().fill(Color(red: 0.93, green: 0.35, blue: 0.42)).frame(width: 2.6, height: 2.6)
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color(red: 1.0, green: 0.94, blue: 0.96))
                    .frame(width: 8, height: 2.2)
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color(red: 0.98, green: 0.75, blue: 0.82))
                    .frame(width: 8, height: 2.4)
            }
            .offset(y: -4)
        case .ninja:
            // 拉面：面条 + 筷子
            ZStack {
                HStack(spacing: 1.2) {
                    Capsule().fill(Color(red: 0.96, green: 0.80, blue: 0.40)).frame(width: 7, height: 1.2)
                        .rotationEffect(.degrees(-4))
                    Capsule().fill(Color(red: 0.96, green: 0.80, blue: 0.40)).frame(width: 7, height: 1.2)
                        .rotationEffect(.degrees(3))
                }
                .offset(y: -1.5)
                Capsule()
                    .fill(Color(red: 0.72, green: 0.52, blue: 0.30))
                    .frame(width: 12, height: 1)
                    .rotationEffect(.degrees(-18))
                    .offset(x: 3, y: -5)
            }
            .offset(y: -2)
        case .soulReaper:
            // 饭团
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(.white)
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(.black.opacity(0.25), lineWidth: 0.5))
                    .frame(width: 8, height: 6)
                Rectangle()
                    .fill(Color(red: 0.18, green: 0.30, blue: 0.20))
                    .frame(width: 4.5, height: 2.6)
            }
            .offset(y: -3)
        case .alchemist:
            // 苹果
            ZStack {
                Ellipse()
                    .fill(LinearGradient(colors: [Color(red: 0.90, green: 0.30, blue: 0.30), Color(red: 0.74, green: 0.20, blue: 0.22)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 6.5, height: 6)
                Capsule()
                    .fill(Color(red: 0.55, green: 0.38, blue: 0.20))
                    .frame(width: 1, height: 2.4)
                    .offset(y: -3.6)
                Ellipse()
                    .fill(Color(red: 0.55, green: 0.78, blue: 0.44))
                    .frame(width: 3, height: 1.8)
                    .rotationEffect(.degrees(-25))
                    .offset(x: 2, y: -3.8)
            }
            .offset(y: -3)
        case .trainer:
            // 能量方块（宝可梦方块：粉紫格纹）
            VStack(spacing: 0.5) {
                HStack(spacing: 0.5) {
                    Rectangle().fill(Color(red: 0.85, green: 0.55, blue: 0.85)).frame(width: 3, height: 3)
                    Rectangle().fill(Color(red: 0.65, green: 0.45, blue: 0.85)).frame(width: 3, height: 3)
                }
                HStack(spacing: 0.5) {
                    Rectangle().fill(Color(red: 0.65, green: 0.45, blue: 0.85)).frame(width: 3, height: 3)
                    Rectangle().fill(Color(red: 0.85, green: 0.55, blue: 0.85)).frame(width: 3, height: 3)
                }
            }
            .overlay(Rectangle().strokeBorder(.black.opacity(0.15), lineWidth: 0.4))
            .offset(y: -3)
        case .sorcerer:
            // 布丁
            VStack(spacing: 0.4) {
                Ellipse()
                    .fill(Color(red: 0.72, green: 0.42, blue: 0.18))
                    .frame(width: 7.5, height: 2.2)
                Ellipse()
                    .fill(LinearGradient(colors: [Color(red: 0.98, green: 0.80, blue: 0.36), Color(red: 0.90, green: 0.68, blue: 0.28)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 8, height: 4.5)
            }
            .offset(y: -3.5)
        case .mars:
            // 团子串
            VStack(spacing: 0.8) {
                Ellipse().fill(.white).frame(width: 4.4, height: 4)
                Ellipse().fill(Color(red: 0.88, green: 0.62, blue: 0.72)).frame(width: 4.4, height: 4)
                Ellipse().fill(Color(red: 0.76, green: 0.88, blue: 0.62)).frame(width: 4.4, height: 4)
                Capsule().fill(Color(red: 0.72, green: 0.52, blue: 0.30)).frame(width: 1, height: 3)
            }
            .offset(y: -4.5)
        case .jupiter:
            // 便当盒
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(LinearGradient(colors: [Color(red: 0.72, green: 0.52, blue: 0.24), Color(red: 0.60, green: 0.42, blue: 0.18)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 13, height: 5.5)
                HStack(spacing: 1.5) {
                    Ellipse().fill(.white).frame(width: 3.4, height: 2.6)
                    Circle().fill(Color(red: 0.88, green: 0.62, blue: 0.30)).frame(width: 2.4, height: 2.4)
                    Circle().fill(Color(red: 0.55, green: 0.78, blue: 0.44)).frame(width: 2.2, height: 2.2)
                }
                .offset(y: -1.6)
            }
            .offset(y: -3.5)
        case .tuxedoMask:
            // 咖啡杯
            ZStack {
                VStack(spacing: 0.8) {
                    Capsule().fill(.white.opacity(0.6)).frame(width: 5, height: 1)
                    Capsule().fill(.white.opacity(0.4)).frame(width: 3.5, height: 1)
                }
                .offset(y: -6)
                HStack(spacing: 0) {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Color(red: 0.94, green: 0.94, blue: 0.96))
                        .frame(width: 7, height: 6)
                    Ellipse()
                        .stroke(Color(red: 0.94, green: 0.94, blue: 0.96), lineWidth: 1)
                        .frame(width: 3, height: 3)
                        .offset(x: 0.8, y: -2.5)
                }
            }
            .offset(y: -3.5)
        case .armorKnight:
            // 能量晶体
            ZStack {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(LinearGradient(colors: [Color(red: 0.55, green: 0.82, blue: 0.95), Color(red: 0.35, green: 0.60, blue: 0.85)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 5, height: 7)
                    .rotationEffect(.degrees(45))
                    .shadow(color: Color(red: 0.45, green: 0.80, blue: 0.95).opacity(0.6), radius: 1.5)
                RoundedRectangle(cornerRadius: 1)
                    .fill(glowColor)
                    .frame(width: 2.6, height: 3.6)
                    .rotationEffect(.degrees(45))
                    .offset(x: 4, y: -2)
            }
            .offset(y: -3.5)
        }
    }

    private var glowColor: Color { Color(red: 0.45, green: 0.80, blue: 0.95) }
}


// MARK: - 通用补充部件

/// 心形（爱野美奈子的爱心锁链）。
struct MascotHeart: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        path.move(to: CGPoint(x: w / 2, y: h))
        path.addCurve(
            to: CGPoint(x: 0, y: h * 0.32),
            control1: CGPoint(x: w * 0.12, y: h * 0.78),
            control2: CGPoint(x: 0, y: h * 0.55)
        )
        path.addArc(
            center: CGPoint(x: w * 0.25, y: h * 0.28),
            radius: w * 0.25,
            startAngle: .degrees(180),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addArc(
            center: CGPoint(x: w * 0.75, y: h * 0.28),
            radius: w * 0.25,
            startAngle: .degrees(180),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: w / 2, y: h),
            control1: CGPoint(x: w, y: h * 0.55),
            control2: CGPoint(x: w * 0.88, y: h * 0.78)
        )
        path.closeSubpath()
        return path
    }
}

/// 闪电（木野真琴的天线放电）。
struct MascotBolt: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.width * 0.55, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.width * 0.22, y: rect.height * 0.42))
            path.addLine(to: CGPoint(x: rect.width * 0.44, y: rect.height * 0.48))
            path.addLine(to: CGPoint(x: rect.width * 0.30, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.width * 0.68, y: rect.height * 0.52))
            path.addLine(to: CGPoint(x: rect.width * 0.46, y: rect.height * 0.44))
            path.closeSubpath()
        }
    }
}

/// 名场面台词气泡：提醒动作时在角色上方弹出。
struct MascotSpeechBubble: View {
    let text: String
    let opacity: Double
    /// 档位缩放系数：按此系数直接放大字号与内边距，
    /// 而不是让外层 scaleEffect 拉伸文字位图（那会发虚）。
    var scale: CGFloat = 1

    var body: some View {
        VStack(spacing: 0) {
            Text(text)
                .font(.system(size: 6.5 * scale, weight: .semibold))
                .foregroundStyle(.black.opacity(0.85))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 56 * scale)
                .padding(.horizontal, 5 * scale)
                .padding(.vertical, 3.5 * scale)
            MascotTriangle()
                .fill(.white.opacity(0.96))
                .frame(width: 7 * scale, height: 4 * scale)
                .rotationEffect(.degrees(180))
        }
        .background(
            RoundedRectangle(cornerRadius: 5 * scale)
                .fill(.white.opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 5 * scale)
                        .strokeBorder(.black.opacity(0.35), lineWidth: 0.7 * scale)
                )
        )
        .shadow(color: .black.opacity(0.12), radius: 2 * scale, y: 1 * scale)
        .opacity(opacity)
    }
}
