import Foundation

/// 收起态小图标的卡通形象。每个形象有专属的待机动作与提醒动作，
/// 由 SwiftUI 矢量部件程序化绘制（MascotArtwork.swift / MascotArtworkPeople.swift）。
enum MascotStyle: String, CaseIterable, Identifiable {
    case pig           // 小猪（默认）
    case cat           // 橘猫
    case dog           // 柴犬
    case rabbit        // 小白兔
    case magicalGirl   // 美少女战士（风格化原创绘制）
    case ninja         // 火影忍者
    case armorKnight   // 铠甲剑士
    case soulReaper    // 死神
    case alchemist     // 钢之炼金术师
    case trainer       // 宝可梦训练家
    case sorcerer      // 咒术师
    case mercury       // 水野亚美（美少女战士）
    case mars          // 火野丽（美少女战士）
    case jupiter       // 木野真琴（美少女战士）
    case venus         // 爱野美奈子（美少女战士）
    case tuxedoMask    // 夜礼服假面（美少女战士）
    case luna          // 露娜（美少女战士）

    static let defaultValue: MascotStyle = .pig

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .pig: return "小猪"
        case .cat: return "橘猫"
        case .dog: return "柴犬"
        case .rabbit: return "小白兔"
        case .magicalGirl: return "月野兔"
        case .ninja: return "火影忍者"
        case .armorKnight: return "铠甲剑士"
        case .soulReaper: return "死神"
        case .alchemist: return "钢之炼金术师"
        case .trainer: return "宝可梦训练家"
        case .sorcerer: return "咒术师"
        case .mercury: return "水野亚美"
        case .mars: return "火野丽"
        case .jupiter: return "木野真琴"
        case .venus: return "爱野美奈子"
        case .tuxedoMask: return "夜礼服假面"
        case .luna: return "露娜"
        }
    }

    /// 形象所属的动漫作品分组（设置里按组展示）。
    var groupName: String {
        switch self {
        case .pig, .cat, .dog, .rabbit: return "动物"
        case .magicalGirl, .mercury, .mars, .jupiter, .venus, .tuxedoMask, .luna: return "美少女战士"
        case .ninja: return "火影忍者"
        case .soulReaper: return "死神"
        case .alchemist: return "钢之炼金术师"
        case .trainer: return "宝可梦"
        case .sorcerer: return "咒术师"
        case .armorKnight: return "铠甲剑士"
        }
    }

    /// 待机时轮流表演的特色动作提示（设置里展示用）。
    var traitDescription: String {
        switch self {
        case .pig: return "惊跳 + 打呼噜"
        case .cat: return "弓背伸懒腰 + 炸毛跳"
        case .dog: return "歪头摇尾 + 欢快蹦跳"
        case .rabbit: return "竖耳警觉 + 高跳"
        case .magicalGirl: return "挥棒转圈 + 星光爆发"
        case .ninja: return "结印围巾 + 冲刺残影"
        case .armorKnight: return "养刀蓄光 + 拔刀斩光"
        case .soulReaper: return "灵压微光 + 月牙光波"
        case .alchemist: return "辫子摆动 + 炼成电光"
        case .trainer: return "抛接精灵球 + 白光投掷"
        case .sorcerer: return "结印咒力 + 领域展开"
        case .magicalGirl: return "丝带转圈变身 + 月光杖"
        case .mercury: return "操作超小型电脑"
        case .mars: return "神社扫地 + 撒除魔纸符"
        case .jupiter: return "做便当 + 天线放电"
        case .venus: return "眨眼比心 + 爱心锁链"
        case .tuxedoMask: return "旋转白玫瑰 + 玫瑰投掷"
        case .luna: return "弓背伸懒腰 + 催促偷懒"
        }
    }

    /// 提醒动作时显示的名场面台词（气泡）；动物形象无台词。
    var alertSpeech: String? {
        switch self {
        case .magicalGirl: return "我要代表月亮消灭你！"
        case .mercury: return "水星幻影迷雾！"
        case .mars: return "恶灵退散！"
        case .jupiter: return "木星雷霆喷发！"
        case .venus: return "金星爱心锁链！"
        case .tuxedoMask: return "相信我，出发吧"
        case .luna: return "不要偷懒！"
        case .ninja: return "影分身之术！"
        case .soulReaper: return "月牙天冲！"
        case .alchemist: return "等价交换！"
        case .trainer: return "就决定是你了！"
        case .sorcerer: return "领域展开！"
        case .armorKnight: return "斩断一切！"
        case .pig, .cat, .dog, .rabbit: return nil
        }
    }
}

/// 形象的动漫作品分组，设置里按组展示。
enum MascotGroup: String, CaseIterable, Identifiable {
    case animals
    case sailorMoon
    case naruto
    case bleach
    case fma
    case pokemon
    case jujutsu
    case knight

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .animals: return "动物"
        case .sailorMoon: return "美少女战士"
        case .naruto: return "火影忍者"
        case .bleach: return "死神"
        case .fma: return "钢之炼金术师"
        case .pokemon: return "宝可梦"
        case .jujutsu: return "咒术师"
        case .knight: return "铠甲剑士"
        }
    }

    var mascots: [MascotStyle] {
        switch self {
        case .animals: return [.pig, .cat, .dog, .rabbit]
        case .sailorMoon: return [.magicalGirl, .mercury, .mars, .jupiter, .venus, .tuxedoMask, .luna]
        case .naruto: return [.ninja]
        case .bleach: return [.soulReaper]
        case .fma: return [.alchemist]
        case .pokemon: return [.trainer]
        case .jujutsu: return [.sorcerer]
        case .knight: return [.armorKnight]
        }
    }
}

/// 形象的当前活动。
enum MascotActivity: Equatable {
    case idle       // 待机呼吸
    case stretch    // 伸懒腰（每个形象的姿势不同）
    case eat        // 吃东西（食物各不相同）
    case sleep      // 睡觉（闭眼 + Zzz）
    case walk       // 原地踱步
    case sit        // 静坐休息
    case happy      // 庆祝：今日待办清零时触发
    case alert      // 提醒：剧烈动作 + 台词，今日有待办时定期打断

    /// 该活动的自然持续时长（秒）。
    var duration: Double {
        switch self {
        case .idle: return 3.5
        case .stretch: return 2.6
        case .eat: return 3.2
        case .sleep: return 5.0
        case .walk: return 3.0
        case .sit: return 4.0
        case .happy: return 2.0
        case .alert: return 1.8
        }
    }
}

/// 提醒动作的跳跃曲线：区间内正弦抛物线，峰值 1（向上跳），其余为 0。
func mascotJumpCurve(_ t: Double, start: Double, duration: Double) -> Double {
    guard t >= start, t <= start + duration else { return 0 }
    let progress = (t - start) / duration
    return sin(progress * .pi)
}

/// 各动物动作的姿态参数（由 MascotPoseCalculator 按 activity + t 计算）。
struct MascotPose: Equatable {
    var yOffset: CGFloat = 0          // 整体位移，负值向上跳
    var rotation: Double = 0          // 整体旋转（弓背 / 后仰）
    var bodyScaleX: CGFloat = 1       // 身体横向拉伸（伸懒腰）
    var bodyScaleY: CGFloat = 1       // 身体纵向缩放（呼吸 / 压扁）
    var bodyYOffset: CGFloat = 0      // 身体下沉（睡觉趴下）
    var headTilt: Double = 0          // 歪头
    var eyeOpenness: CGFloat = 1      // 0 闭眼 → 1 睁眼
    var eyeScale: CGFloat = 1         // 惊讶时放大
    var mouthOpen: CGFloat = 0        // 0~1 咀嚼 / 张嘴
    var earAngleL: Double = 0         // 左耳角度
    var earAngleR: Double = 0         // 右耳角度
    var tailWag: Double = 0           // 尾巴摆动角
    var showZzz = false               // 睡觉 Zzz
    var zzzPhase: Double = 0          // Zzz 浮动相位
    var showFood = false              // 吃东西时的食盆
    var foodBob: CGFloat = 0          // 进食时头部点动
    // 人物形象专用
    var armAngle: Double = 0          // 持物手臂角度（0 = 自然垂下）
    var armAngleL: Double = 0         // 左手臂角度
    var propAngle: Double = 0         // 道具（魔法棒 / 刀 / 精灵球）角度
    var propOffsetY: CGFloat = 0      // 道具位移（精灵球抛接等）
    var effectGlow: CGFloat = 0       // 0~1 特效强度（星光 / 残影 / 斩光 / 能量）
    var scarfWave: Double = 0         // 围巾 / 披风 / 马尾 / 裙摆飘动
    var hatOffsetY: CGFloat = 0       // 帽子跳动
    // 面部表情（半身特写形象用；普通形象忽略这两个字段）
    var browRaise: CGFloat = 0        // 眉毛：负值下压（皱眉）/ 正值抬高（惊讶）
    var smileCurve: CGFloat = 0.45    // 嘴角弧度：0 平 / 0.45 常态 / 1 大笑
}

/// 把 activity + 活动内时间映射为姿态。每个形象的动作曲线各具特色。
enum MascotPoseCalculator {
    static func pose(for animal: MascotStyle, activity: MascotActivity, t: Double) -> MascotPose {
        switch animal {
        case .pig: return pigPose(activity: activity, t: t)
        case .cat: return catPose(activity: activity, t: t)
        case .dog: return dogPose(activity: activity, t: t)
        case .rabbit: return rabbitPose(activity: activity, t: t)
        case .magicalGirl: return magicalGirlPose(activity: activity, t: t)
        case .ninja: return ninjaPose(activity: activity, t: t)
        case .armorKnight: return armorKnightPose(activity: activity, t: t)
        case .soulReaper: return soulReaperPose(activity: activity, t: t)
        case .alchemist: return alchemistPose(activity: activity, t: t)
        case .trainer: return trainerPose(activity: activity, t: t)
        case .sorcerer: return sorcererPose(activity: activity, t: t)
        case .mercury: return mercuryPose(activity: activity, t: t)
        case .mars: return marsPose(activity: activity, t: t)
        case .jupiter: return jupiterPose(activity: activity, t: t)
        case .venus: return venusPose(activity: activity, t: t)
        case .tuxedoMask: return tuxedoMaskPose(activity: activity, t: t)
        case .luna: return lunaPose(activity: activity, t: t)
        }
    }

    // MARK: - 小猪

    private static func pigPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.2)
            pose.bodyScaleY = 1 + breathe * 0.04
        case .stretch:
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.bodyScaleX = 1 + curve * 0.16
            pose.bodyScaleY = 1 - curve * 0.10
            pose.rotation = -curve * 5
            pose.eyeOpenness = t > 2.2 ? 0.1 : 1
        case .eat:
            let chew = sin(t * .pi * 3)
            pose.mouthOpen = max(0, chew) * 0.6
            pose.foodBob = chew * 1.2
            pose.showFood = true
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.92
            pose.bodyYOffset = 2
            pose.rotation = 8
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 惊跳：急速跳起两次，落地瞬间身体压扁回弹，眼睛瞪大。
            let jump = max(
                mascotJumpCurve(t, start: 0, duration: 0.7),
                mascotJumpCurve(t, start: 0.85, duration: 0.7)
            )
            pose.yOffset = CGFloat(-jump * 13)
            let landing = max(
                landSquash(t, start: 0, duration: 0.7),
                landSquash(t, start: 0.85, duration: 0.7)
            )
            pose.bodyScaleY = 1 - landing * 0.18
            pose.bodyScaleX = 1 + landing * 0.14
            pose.eyeScale = 1.35
            pose.earAngleL = -12
            pose.earAngleR = 12
        }
        return pose
    }

    // MARK: - 橘猫

    private static func catPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.4)
            pose.bodyScaleY = 1 + breathe * 0.035
            pose.tailWag = sin(t * .pi / 1.6) * 14
        case .stretch:
            // 招牌弓背伸懒腰。
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.bodyScaleX = 1 - curve * 0.10
            pose.bodyScaleY = 1 + curve * 0.14
            pose.rotation = curve * 8
            pose.tailWag = curve * 26
            pose.eyeOpenness = t > 2.0 ? 0.15 : 1
        case .eat:
            let chew = sin(t * .pi * 3.2)
            pose.mouthOpen = max(0, chew) * 0.55
            pose.foodBob = chew * 1.4
            pose.showFood = true
            pose.tailWag = sin(t * .pi * 2) * 10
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
            // 炸毛跳：弓背后仰 + 抖动跳起。
            let jump = max(
                mascotJumpCurve(t, start: 0.1, duration: 0.7),
                mascotJumpCurve(t, start: 0.95, duration: 0.7)
            )
            pose.yOffset = CGFloat(-jump * 12)
            pose.bodyScaleY = 1 + jump * 0.14
            pose.bodyScaleX = 1 - jump * 0.08
            pose.rotation = -jump * 10
            pose.earAngleL = -14
            pose.earAngleR = -14
            pose.eyeScale = 1.3
            pose.tailWag = 30
        }
        return pose
    }

    // MARK: - 柴犬

    private static func dogPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.3)
            pose.bodyScaleY = 1 + breathe * 0.04
            pose.headTilt = sin(t * .pi / 2.2) * 6
            pose.tailWag = sin(t * .pi * 1.4) * 20
        case .stretch:
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.bodyScaleX = 1 + curve * 0.14
            pose.bodyScaleY = 1 - curve * 0.08
            pose.headTilt = curve * -8
            pose.eyeOpenness = t > 2.1 ? 0.2 : 1
        case .eat:
            let chew = sin(t * .pi * 3.4)
            pose.mouthOpen = max(0, chew) * 0.7
            pose.foodBob = chew * 1.6
            pose.showFood = true
            pose.tailWag = sin(t * .pi * 3) * 24
        case .sleep:
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.90
            pose.bodyYOffset = 3
            pose.headTilt = 10
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 欢快蹦跳两下，尾巴高频摇。
            let jump = max(
                mascotJumpCurve(t, start: 0, duration: 0.65),
                mascotJumpCurve(t, start: 0.8, duration: 0.65)
            )
            pose.yOffset = CGFloat(-jump * 12)
            pose.tailWag = jump > 0 ? 45 : 20
            pose.mouthOpen = jump * 0.5
            pose.earAngleL = -10 * jump
            pose.earAngleR = 10 * jump
        }
        return pose
    }

    // MARK: - 小白兔

    private static func rabbitPose(activity: MascotActivity, t: Double) -> MascotPose {
        var pose = MascotPose()
        switch activity {
        case .walk, .happy, .sit:
            // 通用骨骼层动作，由 MascotPoseEnhancer 统一驱动。
            break
        case .idle:
            let breathe = sin(t * .pi / 1.1)
            pose.bodyScaleY = 1 + breathe * 0.045
            pose.earAngleL = sin(t * .pi / 1.8) * 4
            pose.earAngleR = -sin(t * .pi / 1.8) * 4
        case .stretch:
            let curve = sin(min(t / 2.6, 1) * .pi)
            pose.bodyScaleY = 1 + curve * 0.12
            pose.bodyScaleX = 1 - curve * 0.06
            pose.eyeOpenness = t > 2.0 ? 0.1 : 1
        case .eat:
            let chew = sin(t * .pi * 4)
            pose.mouthOpen = max(0, chew) * 0.5
            pose.foodBob = chew * 1.0
            pose.showFood = true
        case .sleep:
            // 耳朵耷拉下来。
            pose.eyeOpenness = 0
            pose.bodyScaleY = 0.92
            pose.bodyYOffset = 2
            pose.earAngleL = 52
            pose.earAngleR = -52
            pose.showZzz = true
            pose.zzzPhase = t
        case .alert:
            // 竖起长耳高跳。
            let jump = max(
                mascotJumpCurve(t, start: 0, duration: 0.7),
                mascotJumpCurve(t, start: 0.85, duration: 0.7)
            )
            pose.yOffset = CGFloat(-jump * 15)
            pose.earAngleL = -8 * jump
            pose.earAngleR = 8 * jump
            pose.eyeScale = 1.25
        }
        return pose
    }

    /// 跳跃落地瞬间的压扁量（0~1，起跳与滞空为 0）。
    private static func landSquash(_ t: Double, start: Double, duration: Double) -> Double {
        guard t >= start, t <= start + duration else { return 0 }
        let progress = (t - start) / duration
        // 接近落地（progress → 1）时压扁。
        return progress > 0.8 ? sin((progress - 0.8) / 0.2 * .pi / 2) : 0
    }
}


/// 收起态悬浮图标的尺寸档位。
enum MiniIconSize: String, CaseIterable, Identifiable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .small: return "小"
        case .medium: return "中"
        case .large: return "大"
        }
    }

    /// 图标区域宽度（正方形形象区）。
    var windowSide: CGFloat {
        switch self {
        case .small: return 72
        case .medium: return 108
        case .large: return 144
        }
    }

    /// 气泡区高度（72 基准）：容纳两行文字气泡 + 尖角 + 阴影，留少量呼吸空间。
    static let bubbleAreaHeight: CGFloat = 40

    /// 窗口高度 = 图标区 + 气泡区。
    var windowHeight: CGFloat { windowSide + Self.bubbleAreaHeight * contentScale }

    /// 内容相对小尺寸（72 基准）的缩放系数。
    var contentScale: CGFloat { windowSide / 72 }

    static var current: MiniIconSize {
        MiniIconSize(rawValue: UserDefaults.standard.string(forKey: "sticky.miniSize") ?? "") ?? .small
    }
}
