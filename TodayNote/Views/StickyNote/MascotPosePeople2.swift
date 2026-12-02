import Foundation

/// 第二批人物形象（死神 / 钢之炼金术师 / 宝可梦训练家 / 咒术师）的姿态曲线。
extension MascotPoseCalculator {
    // MARK: - 死神

    static func soulReaperPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.4)
            pose.bodyScaleY = 1 + breathe * 0.03
            pose.propAngle = -125   // 巨刀扛肩
            pose.effectGlow = 0.14 + CGFloat(sin(t * .pi / 1.9) * 0.06)   // 灵压微光
        case .stretch:
            // 举刀过头舒展。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.propAngle = -125 - curve * 35
            pose.bodyScaleY = 1 + curve * 0.06
            pose.effectGlow = 0.2 + CGFloat(curve * 0.25)
        case .eat:
            let chew = sin(t * .pi * 2.8)
            pose.mouthOpen = max(0, chew) * 0.6
            pose.foodBob = chew * 1.0
            pose.showFood = true
            pose.propAngle = -125
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.86
            pose.bodyYOffset = 3
            pose.headTilt = 7
            pose.propAngle = -60    // 刀立在一旁
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 刀举头顶蓄势 → 横挥斩出蓝色月牙。
            if t < 0.7 {
                let charge = t / 0.7
                pose.propAngle = -125 - charge * 40
                pose.bodyScaleY = 1 - charge * 0.10
                pose.eyeOpenness = 1 - charge * 0.6
                pose.effectGlow = 0.3 + CGFloat(charge * 0.4)
            } else {
                let slash = sin(min((t - 0.7) / 0.8, 1) * .pi)
                pose.propAngle = -165 + slash * 140
                pose.rotation = 10 * slash
                pose.yOffset = CGFloat(-slash * 7)
                pose.effectGlow = CGFloat(slash)
                pose.eyeScale = 1.2
            }
        }
        return pose
    }

    // MARK: - 钢之炼金术师

    static func alchemistPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.3)
            pose.bodyScaleY = 1 + breathe * 0.035
            pose.scarfWave = sin(t * .pi / 1.5) * 12   // 辫子摆动
        case .stretch:
            // 双臂上举伸懒腰。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.armAngleL = -115 * curve
            pose.armAngle = -115 * curve
            pose.bodyScaleY = 1 + curve * 0.07
        case .eat:
            let chew = sin(t * .pi * 3)
            pose.mouthOpen = max(0, chew) * 0.5
            pose.foodBob = chew
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.82
            pose.bodyYOffset = 4
            pose.showZzz = true
            pose.zzzPhase = t
            pose.scarfWave = 0
        case .alert:
            // 双掌合十 → 炼成阵电光爆发。
            if t < 0.5 {
                let charge = t / 0.5
                pose.armAngle = 55 * charge
                pose.armAngleL = -55 * charge
                pose.bodyScaleY = 1 - charge * 0.12
                pose.effectGlow = 0.2 + CGFloat(charge * 0.3)
            } else {
                let burst = sin(min((t - 0.5) / 1.2, 1) * .pi)
                pose.effectGlow = CGFloat(0.4 + burst * 0.6)
                pose.bodyScaleY = 1 + burst * 0.05
                pose.eyeScale = 1.2
            }
        }
        return pose
    }

    // MARK: - 宝可梦训练家

    static func trainerPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.2)
            pose.bodyScaleY = 1 + breathe * 0.03
            // 手中抛接精灵球。
            pose.propOffsetY = CGFloat(-abs(sin(t * .pi / 0.8)) * 6)
            pose.propAngle = sin(t * .pi / 0.8) * 10
        case .stretch:
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.armAngleL = -110 * curve
            pose.armAngle = -110 * curve
            pose.bodyScaleY = 1 + curve * 0.06
            pose.propOffsetY = 0
        case .eat:
            let chew = sin(t * .pi * 3.2)
            pose.mouthOpen = max(0, chew) * 0.55
            pose.foodBob = chew
            pose.showFood = true
            pose.propOffsetY = 0
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.85
            pose.bodyYOffset = 3
            pose.propOffsetY = 6   // 精灵球抱在怀里
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 掷球姿势：后摆 → 前挥投出白光。
            if t < 0.5 {
                let wind = t / 0.5
                pose.armAngle = 60 * wind
                pose.propAngle = 50 * wind
                pose.propOffsetY = 0
                pose.bodyScaleY = 1 - wind * 0.10
            } else {
                let throwProgress = min((t - 0.5) / 0.6, 1)
                let swing = sin(throwProgress * .pi)
                pose.armAngle = 60 - swing * 140
                pose.propAngle = 50 - swing * 110
                pose.propOffsetY = CGFloat(-swing * 14)   // 球飞出
                pose.effectGlow = CGFloat(swing)
                pose.bodyScaleY = 1 + swing * 0.05
                pose.eyeScale = 1.2
            }
        }
        return pose
    }

    // MARK: - 咒术师

    static func sorcererPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.3)
            pose.bodyScaleY = 1 + breathe * 0.03
            // 双手结印于胸前。
            pose.armAngle = 55
            pose.armAngleL = -55
            pose.effectGlow = 0.12 + CGFloat(sin(t * .pi / 1.7) * 0.08)   // 咒力红光
        case .stretch:
            // 双臂大张舒展。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.armAngle = 110 * curve
            pose.armAngleL = -110 * curve
            pose.bodyScaleY = 1 + curve * 0.05
            pose.effectGlow = 0.15 + CGFloat(curve * 0.15)
        case .eat:
            let chew = sin(t * .pi * 3)
            pose.mouthOpen = max(0, chew) * 0.5
            pose.foodBob = chew
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.84
            pose.bodyYOffset = 3
            pose.headTilt = 5
            pose.showZzz = true
            pose.zzzPhase = t
            pose.effectGlow = 0.06
        case .alert:
            // 领域展开：合十蓄力 → 双臂张开，紫红光圈扩散。
            if t < 0.6 {
                let charge = t / 0.6
                pose.armAngle = 55 + charge * 25
                pose.armAngleL = -55 - charge * 25
                pose.bodyScaleY = 1 - charge * 0.10
                pose.effectGlow = 0.3 + CGFloat(charge * 0.4)
            } else {
                let open = sin(min((t - 0.6) / 1.1, 1) * .pi)
                pose.armAngle = 80 + open * 40
                pose.armAngleL = -80 - open * 40
                pose.effectGlow = CGFloat(0.4 + open * 0.6)
                pose.bodyScaleY = 1 + open * 0.04
                pose.eyeScale = 1.2
            }
        }
        return pose
    }
}
