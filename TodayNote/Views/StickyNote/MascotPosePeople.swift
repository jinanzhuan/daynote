import Foundation

/// 人物形象（魔法少女 / 忍者少年 / 海盗船长 / 铠甲剑士）的姿态曲线。
/// 与动物共用 MascotActivity 框架：idle 呼吸、stretch 伸展、eat 进食、sleep 打盹、alert 剧烈提醒。
extension MascotPoseCalculator {
    // MARK: - 魔法少女

    static func magicalGirlPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.3)
            pose.bodyScaleY = 1 + breathe * 0.035
            pose.scarfWave = sin(t * .pi / 1.5) * 10   // 双马尾轻摆
        case .stretch:
            // 挥棒转一整圈。
            let progress = min(t / 2.6, 1)
            pose.propAngle = progress * 360
            pose.armAngle = -30 - sin(progress * .pi) * 50
            pose.bodyScaleY = 1 + sin(progress * .pi) * 0.06
            pose.scarfWave = sin(progress * .pi) * 24
        case .eat:
            let chew = sin(t * .pi * 3)
            pose.mouthOpen = max(0, chew) * 0.5
            pose.foodBob = chew
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.86
            pose.bodyYOffset = 3
            pose.headTilt = 8
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 蓄力下蹲 → 跳起挥棒 → 星光爆发。
            if t < 0.5 {
                let charge = t / 0.5
                pose.bodyScaleY = 1 - charge * 0.15
                pose.armAngle = charge * 40
                pose.eyeScale = 1 + charge * 0.2
            } else {
                let jump = mascotJumpCurve(t, start: 0.5, duration: 0.8)
                pose.yOffset = CGFloat(-jump * 12)
                pose.armAngle = -140 + jump * 40
                pose.propAngle = -30
                pose.effectGlow = CGFloat(jump)
                pose.scarfWave = 30 * jump
                pose.bodyScaleY = 1 + jump * 0.05
                pose.eyeScale = 1.25
            }
        }
        return pose
    }

    // MARK: - 忍者少年

    static func ninjaPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.2)
            pose.bodyScaleY = 0.96 + breathe * 0.03   // 微蹲
            pose.scarfWave = sin(t * .pi / 0.7) * 22  // 围巾飘动
        case .stretch:
            // 双臂上举伸展。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.armAngleL = -120 * curve
            pose.armAngle = -100 * curve
            pose.bodyScaleY = 1 + curve * 0.08
        case .eat:
            let chew = sin(t * .pi * 3.5)
            pose.mouthOpen = max(0, chew) * 0.8
            pose.foodBob = chew * 1.4
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.82
            pose.bodyYOffset = 4
            pose.headTilt = 6
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 冲刺挥拳带残影，收尾跳一下。
            let swing = sin(min(t / 0.9, 1) * .pi)
            pose.rotation = 10 * swing
            pose.armAngle = -90 * swing + 20
            pose.effectGlow = CGFloat(swing)
            pose.scarfWave = 40 * swing
            pose.eyeScale = 1.2
            pose.yOffset = CGFloat(-mascotJumpCurve(t, start: 1.0, duration: 0.6) * 10)
        }
        return pose
    }

    // MARK: - 铠甲剑士

    static func armorKnightPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.5)
            pose.bodyScaleY = 1 + breathe * 0.02
            pose.effectGlow = 0.12 + CGFloat(sin(t * .pi / 1.8) * 0.06)   // 刀刃常亮微光
        case .stretch:
            // 举刀过头舒展。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.propAngle = -150 * curve
            pose.armAngle = -150 * curve
            pose.bodyScaleY = 1 + curve * 0.07
            pose.effectGlow = 0.2 + CGFloat(curve * 0.3)
        case .eat:
            let chew = sin(t * .pi * 2.8)
            pose.mouthOpen = max(0, chew) * 0.35
            pose.foodBob = chew * 0.8
            pose.showFood = true
            pose.effectGlow = 0.15 + CGFloat(max(0, chew) * 0.2)
        case .sleep:
            // 单膝休眠，刀刃弱光。
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.85
            pose.bodyYOffset = 3
            pose.showZzz = true
            pose.zzzPhase = t
            pose.effectGlow = 0.08
        case .alert:
            // 拔刀斩：凝神蓄力 → 瞬间挥出弧形光刃。
            if t < 0.6 {
                let charge = t / 0.6
                pose.bodyScaleY = 1 - charge * 0.10
                pose.propAngle = -110 * charge
                pose.armAngle = -110 * charge
                pose.eyeOpenness = 1 - charge * 0.7   // 凝神眯眼
                pose.effectGlow = 0.3 + CGFloat(charge * 0.4)
            } else {
                let slashProgress = min((t - 0.6) / 0.5, 1)
                pose.propAngle = -110 + slashProgress * 130
                pose.armAngle = -110 + slashProgress * 130
                pose.effectGlow = CGFloat(sin(min((t - 0.6) / 1.0, 1) * .pi))
                pose.rotation = 8 * slashProgress
                pose.yOffset = CGFloat(-sin(slashProgress * .pi) * 6)
                pose.eyeScale = 1.2
            }
        }
        return pose
    }
}
