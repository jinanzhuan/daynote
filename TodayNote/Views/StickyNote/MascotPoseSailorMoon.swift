import Foundation

/// 美少女战士角色（水野亚美 / 火野丽 / 木野真琴 / 爱野美奈子 / 夜礼服假面 / 露娜）的姿态曲线。
/// 月野兔沿用原 magicalGirlPose。
extension MascotPoseCalculator {
    // MARK: - 水野亚美

    static func mercuryPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.3)
            pose.bodyScaleY = 1 + breathe * 0.03
            // 操作超小型电脑：双手高频敲击。
            pose.armAngle = -35 + sin(t * .pi * 2.5) * 12
            pose.armAngleL = -35 - sin(t * .pi * 2.5) * 12
            pose.effectGlow = 0.3   // 全息面板常亮
        case .stretch:
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.armAngle = -110 * curve
            pose.armAngleL = -110 * curve
            pose.bodyScaleY = 1 + curve * 0.06
        case .eat:
            let chew = sin(t * .pi * 3)
            pose.mouthOpen = max(0, chew) * 0.45
            pose.foodBob = chew
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.84
            pose.bodyYOffset = 3
            pose.headTilt = 6
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 水星幻影迷雾：全屏操作 + 水蓝水花。
            pose.armAngle = -40 + sin(t * .pi * 3) * 14
            pose.armAngleL = -40 - sin(t * .pi * 3) * 14
            pose.effectGlow = CGFloat(0.5 + sin(min(t / 1.8, 1) * .pi) * 0.5)
            pose.eyeScale = 1.15
        }
        return pose
    }

    // MARK: - 火野丽

    static func marsPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.3)
            pose.bodyScaleY = 1 + breathe * 0.03
            // 神社扫地：扫帚左右摆。
            pose.propAngle = sin(t * .pi / 1.2) * 16
            pose.headTilt = sin(t * .pi / 1.2) * 3
        case .stretch:
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.armAngleL = -110 * curve
            pose.bodyScaleY = 1 + curve * 0.06
        case .eat:
            let chew = sin(t * .pi * 3)
            pose.mouthOpen = max(0, chew) * 0.45
            pose.foodBob = chew
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.85
            pose.bodyYOffset = 3
            pose.headTilt = 8
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 撒除魔纸符 + 火焰。
            if t < 0.5 {
                let charge = t / 0.5
                pose.armAngle = 45 * charge
                pose.armAngleL = 45 * charge
            } else {
                let cast = sin(min((t - 0.5) / 1.2, 1) * .pi)
                pose.armAngle = 45 - cast * 125
                pose.armAngleL = 45 - cast * 125
                pose.effectGlow = CGFloat(cast)
                pose.eyeScale = 1.2
            }
        }
        return pose
    }

    // MARK: - 木野真琴

    static func jupiterPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            // 做便当（料理担当）。
            pose.bodyScaleY = 1 + sin(t * .pi / 1.2) * 0.03
            pose.armAngle = -30 + sin(t * .pi * 2) * 10
            pose.armAngleL = -30 - sin(t * .pi * 2) * 10
            pose.showFood = true
        case .stretch:
            // 举重（力气担当）。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.armAngleL = -120 * curve
            pose.armAngle = -120 * curve
            pose.bodyScaleY = 1 + curve * 0.08
            pose.eyeOpenness = curve > 0.5 ? 0.5 : 1
        case .eat:
            let chew = sin(t * .pi * 3.4)
            pose.mouthOpen = max(0, chew) * 0.6
            pose.foodBob = chew
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.86
            pose.bodyYOffset = 3
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 天线放电：双臂张开引雷。
            let flash = sin(min(t / 1.8, 1) * .pi * 3)   // 三次脉动
            pose.armAngle = -80 * sin(min(t / 1.8, 1) * .pi)
            pose.armAngleL = 80 * sin(min(t / 1.8, 1) * .pi)
            pose.effectGlow = CGFloat(max(0, flash))
            pose.yOffset = CGFloat(-mascotJumpCurve(t, start: 1.2, duration: 0.6) * 8)
            pose.eyeScale = 1.2
        }
        return pose
    }

    // MARK: - 爱野美奈子

    static func venusPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.2)
            pose.bodyScaleY = 1 + breathe * 0.035
            // 眨眼比心。
            let blinkCycle = t.truncatingRemainder(dividingBy: 3)
            pose.eyeOpenness = blinkCycle < 0.18 ? 0 : 1
            pose.armAngle = 45
            pose.armAngleL = -45
            pose.effectGlow = 0.2 + CGFloat(sin(t * .pi / 1.4) * 0.1)
        case .stretch:
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.armAngle = -100 * curve
            pose.armAngleL = -100 * curve
            pose.bodyScaleY = 1 + curve * 0.05
        case .eat:
            let chew = sin(t * .pi * 3)
            pose.mouthOpen = max(0, chew) * 0.5
            pose.foodBob = chew
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.85
            pose.bodyYOffset = 3
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 金星爱心锁链：跳起 + 爱心环绕。
            let jump = mascotJumpCurve(t, start: 0.4, duration: 0.8)
            pose.yOffset = CGFloat(-jump * 10)
            pose.armAngle = 60 + jump * 30
            pose.armAngleL = -60 - jump * 30
            pose.effectGlow = CGFloat(sin(min(t / 1.8, 1) * .pi))
            pose.eyeScale = 1.25
        }
        return pose
    }

    // MARK: - 夜礼服假面

    static func tuxedoMaskPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.4)
            pose.bodyScaleY = 1 + breathe * 0.025
            // 优雅旋转白玫瑰。
            pose.propAngle = sin(t * .pi / 1.6) * 25
            pose.scarfWave = sin(t * .pi / 1.3) * 12   // 披风摆
        case .stretch:
            // 举帽行礼。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.hatOffsetY = CGFloat(-7 * curve)
            pose.armAngleL = -60 * curve
            pose.headTilt = -6 * curve
        case .eat:
            let sip = sin(t * .pi * 1.8)
            pose.mouthOpen = max(0, sip) * 0.35
            pose.foodBob = max(0, sip) * 1.5
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.80
            pose.bodyYOffset = 4
            pose.headTilt = 12
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 扔出白玫瑰登场。
            if t < 0.5 {
                let wind = t / 0.5
                pose.armAngle = 50 * wind
                pose.propAngle = 40 * wind
            } else {
                let throwProgress = min((t - 0.5) / 1.0, 1)
                let swing = sin(throwProgress * .pi)
                pose.armAngle = 50 - swing * 150
                pose.propAngle = 40 - swing * 100
                pose.effectGlow = CGFloat(swing)
                pose.scarfWave = 30 * swing
                pose.hatOffsetY = 0
            }
        }
        return pose
    }

    // MARK: - 露娜

    static func lunaPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.4)
            pose.bodyScaleY = 1 + breathe * 0.04
            pose.tailWag = sin(t * .pi / 1.5) * 18
        case .stretch:
            // 猫式弓背。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.bodyScaleX = 1 - curve * 0.10
            pose.bodyScaleY = 1 + curve * 0.14
            pose.eyeOpenness = t > 2.0 ? 0.15 : 1
        case .eat:
            let chew = sin(t * .pi * 3.4)
            pose.mouthOpen = max(0, chew) * 0.5
            pose.foodBob = chew * 1.2
            pose.showFood = true
        case .sleep:
            // 蜷成一团。
            pose.eyeOpenness = 0
            pose.bodyScaleX = 0.88
            pose.bodyScaleY = 0.74
            pose.bodyYOffset = 4
            pose.tailWag = 38
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 黑猫炸毛跳 + 催促。
            let jump = max(
                mascotJumpCurve(t, start: 0.1, duration: 0.7),
                mascotJumpCurve(t, start: 0.95, duration: 0.7)
            )
            pose.yOffset = CGFloat(-jump * 12)
            pose.bodyScaleY = 1 + jump * 0.14
            pose.bodyScaleX = 1 - jump * 0.08
            pose.eyeScale = 1.3
            pose.tailWag = 30
        }
        return pose
    }
}
