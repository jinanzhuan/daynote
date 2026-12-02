import CoreGraphics
import Foundation

/// 姿态增强层：在基础姿态上叠加骨骼化的全局效果。
///
/// - 自动眨眼：非睡觉 / 非瞪眼状态下每 3~4 秒眨一次（按形象错开相位）
/// - 台词口型：提醒喊台词时嘴随节奏开合
/// - 通用动作（踱步 / 庆祝 / 静坐）：骨骼层 root 动画，所有形象零改动获得
enum MascotPoseEnhancer {
    static func enhance(_ pose: inout MascotPose, animal: MascotStyle, activity: MascotActivity, t: Double) {
        switch activity {
        case .walk:
            // 原地踱步：左右轻转 + 小步幅起伏。
            let stepCycle = t * 3
            pose.rotation = sin(stepCycle * .pi) * 4
            pose.yOffset = CGFloat(-abs(sin(stepCycle * .pi)) * 3)
            pose.bodyScaleY = 1 + sin(stepCycle * .pi * 2) * 0.02
            pose.headTilt = sin(stepCycle * .pi) * 2

        case .happy:
            // 连续小跳庆祝 + 眯眼笑。
            let jump = abs(sin(t * .pi * 2))
            pose.yOffset = CGFloat(-jump * 8)
            pose.eyeOpenness = 0.15
            pose.mouthOpen = 0.5
            pose.bodyScaleY = 1 - (1 - jump) * 0.06
            pose.armAngle = 50
            pose.armAngleL = -50

        case .sit:
            // 静坐：身体下沉，偶尔轻轻晃。
            pose.bodyYOffset = 5
            pose.bodyScaleY = 0.9
            pose.rotation = sin(t * .pi / 1.6) * 2

        default:
            break
        }

        // 自动眨眼：瞪眼（alert）与闭眼（睡觉）状态下不干扰。
        if activity != .alert, activity != .sleep, pose.eyeOpenness > 0.3 {
            pose.eyeOpenness = min(pose.eyeOpenness, blinkValue(t + phaseSeed(for: animal)))
        }

        // 台词口型：喊台词时嘴随节奏开合。
        if activity == .alert, animal.alertSpeech != nil {
            pose.mouthOpen = max(pose.mouthOpen, max(0, sin(t * .pi * 4)) * 0.45)
            // 说话时轻轻点头。
            pose.headTilt += sin(t * .pi * 4) * 2
        }
    }

    /// 眨眼值：正常 1，眨眼瞬间快速降到接近 0。
    static func blinkValue(_ t: Double) -> CGFloat {
        let cycle = t.truncatingRemainder(dividingBy: 3.4)
        if cycle < 0.14 {
            return CGFloat(1 - abs(sin(cycle / 0.14 * .pi)) * 0.9)
        }
        return 1
    }

    /// 按形象错开眨眼相位。
    private static func phaseSeed(for animal: MascotStyle) -> Double {
        Double(abs(animal.rawValue.hashValue % 97)) / 29.0
    }
}

// MARK: - 姿态插值（动作过渡混合）

extension MascotPose {
    /// 在两个姿态之间插值，用于动作切换的平滑过渡。布尔效果（Zzz / 食盆）直接取目标姿态。
    static func lerp(_ from: MascotPose, to target: MascotPose, progress: CGFloat) -> MascotPose {
        let clamped = max(0, min(1, progress))
        func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * clamped }
        func mixD(_ a: Double, _ b: Double) -> Double { a + (b - a) * Double(clamped) }

        var pose = target
        pose.yOffset = mix(from.yOffset, target.yOffset)
        pose.rotation = mixD(from.rotation, target.rotation)
        pose.bodyScaleX = mix(from.bodyScaleX, target.bodyScaleX)
        pose.bodyScaleY = mix(from.bodyScaleY, target.bodyScaleY)
        pose.bodyYOffset = mix(from.bodyYOffset, target.bodyYOffset)
        pose.headTilt = mixD(from.headTilt, target.headTilt)
        pose.eyeOpenness = mix(from.eyeOpenness, target.eyeOpenness)
        pose.eyeScale = mix(from.eyeScale, target.eyeScale)
        pose.mouthOpen = mix(from.mouthOpen, target.mouthOpen)
        pose.earAngleL = mixD(from.earAngleL, target.earAngleL)
        pose.earAngleR = mixD(from.earAngleR, target.earAngleR)
        pose.tailWag = mixD(from.tailWag, target.tailWag)
        pose.armAngle = mixD(from.armAngle, target.armAngle)
        pose.armAngleL = mixD(from.armAngleL, target.armAngleL)
        pose.propAngle = mixD(from.propAngle, target.propAngle)
        pose.propOffsetY = mix(from.propOffsetY, target.propOffsetY)
        pose.effectGlow = max(from.effectGlow, target.effectGlow)
        pose.scarfWave = mixD(from.scarfWave, target.scarfWave)
        pose.hatOffsetY = mix(from.hatOffsetY, target.hatOffsetY)
        pose.browRaise = mix(from.browRaise, target.browRaise)
        pose.smileCurve = mix(from.smileCurve, target.smileCurve)
        pose.foodBob = mix(from.foodBob, target.foodBob)
        return pose
    }
}
