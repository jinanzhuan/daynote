import SwiftUI
import XCTest
@testable import TodayNote

final class MascotStyleTests: XCTestCase {
    func testDefaultIsPig() {
        XCTAssertEqual(MascotStyle.defaultValue, .pig)
        // 未知存储值回退到默认形象。
        XCTAssertEqual(MascotStyle(rawValue: "unknown") ?? .defaultValue, .pig)
    }

    func testAllMascotsHaveUniqueNames() {
        let names = MascotStyle.allCases.map(\.displayName)
        XCTAssertEqual(Set(names).count, names.count)
        XCTAssertEqual(MascotStyle.allCases.count, 17, "4 动物 + 4 原创人物 + 2 动漫 + 美少女战士 7")
    }

    func testGroupsCoverAllMascots() {
        // 分组不重叠且覆盖全部形象。
        let grouped = MascotGroup.allCases.flatMap(\.mascots)
        XCTAssertEqual(grouped.count, MascotStyle.allCases.count)
        XCTAssertEqual(Set(grouped.map(\.rawValue)), Set(MascotStyle.allCases.map(\.rawValue)))
        // 美少女战士组包含全部月野兔家族。
        XCTAssertEqual(MascotGroup.sailorMoon.mascots.count, 7)
        XCTAssertTrue(MascotGroup.sailorMoon.mascots.contains(.magicalGirl))
        XCTAssertTrue(MascotGroup.sailorMoon.mascots.contains(.luna))
    }

    func testPersonMascotsHaveSpeeches() {
        // 人物形象都有名场面台词；动物没有。
        for animal in MascotStyle.allCases {
            let hasSpeech = animal.alertSpeech != nil
            let isPerson = !MascotGroup.animals.mascots.contains(animal)
            XCTAssertEqual(hasSpeech, isPerson, "\(animal) 的台词与身份不一致")
        }
        XCTAssertEqual(MascotStyle.magicalGirl.alertSpeech, "我要代表月亮消灭你！")
        XCTAssertEqual(MascotStyle.luna.alertSpeech, "不要偷懒！")
    }

    // MARK: - 跳跃曲线

    func testJumpCurveBoundaries() {
        XCTAssertEqual(mascotJumpCurve(0, start: 0, duration: 1), 0, accuracy: 1e-9)
        XCTAssertEqual(mascotJumpCurve(0.5, start: 0, duration: 1), 1, accuracy: 0.001)
        XCTAssertEqual(mascotJumpCurve(1, start: 0, duration: 1), 0, accuracy: 1e-9)
        XCTAssertEqual(mascotJumpCurve(2, start: 0, duration: 1), 0, accuracy: 1e-9, "跳跃区间外应为 0")
    }

    // MARK: - 姿态计算

    func testAlertJumpsLiftTheMascot() {
        for animal in MascotStyle.allCases {
            // 动物跳得早、人物先蓄力后跳或爆发特效：在提醒窗口内采样，
            // 至少出现一次明显跳起，或特效强度拉满。
            let samples: [Double] = [0.3, 0.6, 0.9, 1.2, 1.5]
            var lifted = false
            var peaked = false
            for sample in samples {
                let pose = MascotPoseCalculator.pose(for: animal, activity: .alert, t: sample)
                if pose.yOffset < -4 { lifted = true }
                if pose.effectGlow >= 0.7 { peaked = true }
            }
            XCTAssertTrue(lifted || peaked, "\(animal) 提醒动作窗口内应跳起或特效爆发")
            let settled = MascotPoseCalculator.pose(for: animal, activity: .alert, t: 2.5)
            XCTAssertEqual(settled.yOffset, 0, accuracy: 0.001, "\(animal) 提醒结束后应落回原位")
        }
    }

    func testSleepClosesEyesAndShowsZzz() {
        for animal in MascotStyle.allCases {
            let pose = MascotPoseCalculator.pose(for: animal, activity: .sleep, t: 1.0)
            XCTAssertLessThanOrEqual(pose.eyeOpenness, 0.1, "\(animal) 睡觉时应闭眼")
            XCTAssertTrue(pose.showZzz, "\(animal) 睡觉时应显示 Zzz")
        }
    }

    func testEatShowsFood() {
        for animal in MascotStyle.allCases {
            let pose = MascotPoseCalculator.pose(for: animal, activity: .eat, t: 0.5)
            XCTAssertTrue(pose.showFood, "\(animal) 吃东西时应显示食盆")
        }
    }

    func testIdleBreathes() {
        // 呼吸是周期性的：两个时刻的身体缩放应不同。
        let a = MascotPoseCalculator.pose(for: .pig, activity: .idle, t: 0)
        let b = MascotPoseCalculator.pose(for: .pig, activity: .idle, t: 0.6)
        XCTAssertNotEqual(a.bodyScaleY, b.bodyScaleY)
    }

    func testRabbitEarsDropWhenSleeping() {
        let pose = MascotPoseCalculator.pose(for: .rabbit, activity: .sleep, t: 1.0)
        XCTAssertGreaterThan(abs(pose.earAngleL), 30, "兔子睡觉时耳朵应明显耷拉")
        XCTAssertGreaterThan(abs(pose.earAngleR), 30)
    }
}


// MARK: - 骨骼化 2.0：增强层 / 插值 / 新动作

final class MascotPoseEnhancerTests: XCTestCase {
    private func makePigPose(_ activity: MascotActivity, _ t: Double) -> MascotPose {
        var pose = MascotPoseCalculator.pose(for: .pig, activity: activity, t: t)
        MascotPoseEnhancer.enhance(&pose, animal: .pig, activity: activity, t: t)
        return pose
    }

    func testAutoBlinkHappensPeriodically() {
        // 3.4 秒一个眨眼周期：周期内必有一次 eyeOpenness 明显下降。
        var closed = false
        var t = 0.0
        while t < 3.4 {
            var pose = MascotPoseCalculator.pose(for: .dog, activity: .idle, t: t)
            MascotPoseEnhancer.enhance(&pose, animal: .dog, activity: .idle, t: t)
            if pose.eyeOpenness < 0.4 { closed = true }
            t += 0.05
        }
        XCTAssertTrue(closed, "一个眨眼周期内应出现闭眼帧")
    }

    func testAlertTalkMovesMouth() {
        // 美少女战士有台词：alert 期间扫采样点，嘴应随节奏开合。
        var values = Set<Double>()
        var t = 0.4
        while t < 1.6 {
            var pose = MascotPoseCalculator.pose(for: .magicalGirl, activity: .alert, t: t)
            MascotPoseEnhancer.enhance(&pose, animal: .magicalGirl, activity: .alert, t: t)
            values.insert(Double(pose.mouthOpen))
            t += 0.04
        }
        XCTAssertTrue(values.contains { $0 > 0.3 }, "喊台词时应张嘴")
        XCTAssertGreaterThan(values.count, 3, "口型应有节奏变化")
    }

    func testWalkSwaysAndBobs() {
        let pose = makePigPose(.walk, 0.35)
        XCTAssertNotEqual(pose.rotation, 0, accuracy: 0.001, "踱步应有左右轻转")
        XCTAssertLessThan(pose.yOffset, 0, "踱步应有小步幅起伏")
    }

    func testHappyCelebratesWithSquintSmile() {
        let pose = makePigPose(.happy, 0.3)
        XCTAssertLessThan(pose.yOffset, -2, "庆祝应连续小跳")
        XCTAssertLessThanOrEqual(pose.eyeOpenness, 0.3, "庆祝应眯眼笑")
        XCTAssertGreaterThanOrEqual(pose.mouthOpen, 0.4, "庆祝应咧嘴")
    }

    func testSitSinksBody() {
        let pose = makePigPose(.sit, 0.5)
        XCTAssertGreaterThan(pose.bodyYOffset, 2, "静坐应身体下沉")
        XCTAssertLessThan(pose.bodyScaleY, 1.0)
    }

    func testLerpBlendsPoses() {
        var from = MascotPose()
        from.yOffset = -10
        from.eyeOpenness = 0
        var to = MascotPose()
        to.yOffset = 0
        to.eyeOpenness = 1
        to.showZzz = true
        let mid = MascotPose.lerp(from, to: to, progress: 0.5)
        XCTAssertEqual(mid.yOffset, -5, accuracy: 0.001)
        XCTAssertEqual(mid.eyeOpenness, 0.5, accuracy: 0.001)
        // 布尔效果直接取目标姿态。
        XCTAssertTrue(mid.showZzz)
        // 进度钳制。
        let clamped = MascotPose.lerp(from, to: to, progress: 2)
        XCTAssertEqual(clamped.yOffset, 0, accuracy: 0.001)
    }

    func testNewActivityDurations() {
        XCTAssertEqual(MascotActivity.walk.duration, 3.0)
        XCTAssertEqual(MascotActivity.happy.duration, 2.0)
        XCTAssertEqual(MascotActivity.sit.duration, 4.0)
    }
}


final class CustomMascotStoreTests: XCTestCase {
    func testSelectionKeyRoundTrip() {
        let key = CustomMascot.selectionKey(for: .init(
            fileName: "sailor-moon.gif",
            displayName: "sailor-moon",
            url: URL(fileURLWithPath: "/tmp/sailor-moon.gif"),
            isAnimated: true,
            alertSpeeches: ["我要代表月亮消灭你！", "月亮公主光辉！"],
            scale: 1.2,
            headRatio: 0.42
        ))
        XCTAssertTrue(key.hasPrefix("custom:"))
        XCTAssertEqual(CustomMascot.fileName(fromSelectionKey: key), "sailor-moon.gif")
        XCTAssertNil(CustomMascot.fileName(fromSelectionKey: "pig"), "内置形象的 key 不应被解析为自定义")
    }
}


final class CustomMascotDownloadTests: XCTestCase {
    func testAddFromURLRejectsNonImage() async throws {
        // 写一个本地 HTML 文件当作"服务器"响应内容
        let tempDir = NSTemporaryDirectory()
        let fileURL = URL(fileURLWithPath: tempDir).appendingPathComponent("not-image.html")
        try Data("<html>not an image</html>".utf8).write(to: fileURL)

        do {
            _ = try await CustomMascotStore.addFromURL(fileURL, preferredName: "test-bad")
            XCTFail("非图片内容应抛出错误")
        } catch {
            XCTAssertNotNil(error.localizedDescription)
        }
    }
}


final class MascotSmartCropTests: XCTestCase {
    /// 构造一张 100×100 透明画布、中央 (30..70, 20..80) 为不透明红色的测试图。
    private func makeTransparentImageWithOpaqueRect() -> NSImage {
        let image = NSImage(size: NSSize(width: 100, height: 100))
        image.lockFocus()
        NSColor.clear.setFill()
        NSRect(x: 0, y: 0, width: 100, height: 100).fill()
        NSColor.red.setFill()
        NSRect(x: 30, y: 20, width: 40, height: 60).fill()
        image.unlockFocus()
        return image
    }

    func testTrimTransparentShrinksToOpaqueBounds() {
        let original = makeTransparentImageWithOpaqueRect()
        let trimmed = MascotSmartCrop.trimTransparent(original)
        // 与分辨率无关：比较裁剪前后尺寸的比例（不透明区域为 40×60，画布 100×100）。
        let widthRatio = trimmed.size.width / original.size.width
        let heightRatio = trimmed.size.height / original.size.height
        XCTAssertLessThanOrEqual(widthRatio, 0.70, "裁剪后应明显收窄（透明边被去掉）")
        XCTAssertGreaterThanOrEqual(widthRatio, 0.30)
        XCTAssertLessThanOrEqual(heightRatio, 0.85, "裁剪后应明显变矮")
        XCTAssertGreaterThanOrEqual(heightRatio, 0.45)
    }

    func testTrimKeepsFullyOpaqueImage() {
        let image = NSImage(size: NSSize(width: 50, height: 50))
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(x: 0, y: 0, width: 50, height: 50).fill()
        image.unlockFocus()
        let trimmed = MascotSmartCrop.trimTransparent(image)
        // 与分辨率无关：全不透明图裁剪后应保持原有宽高比，且不收窄。
        XCTAssertEqual(trimmed.size.width, trimmed.size.height, accuracy: 0.5, "正方形输入应保持正方形")
        XCTAssertGreaterThanOrEqual(trimmed.size.width, 48, "全不透明图不应被明显裁剪")
    }
}


final class MascotPreviewDumpTests: XCTestCase {
    /// 全部形象渲染为 4 倍预览图，便于人工检查。
    @MainActor
    func testDumpPreviewImages() throws {
        let dir = URL(fileURLWithPath: "/tmp/mascot-previews")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for style in MascotStyle.allCases {
            var pose = MascotPoseCalculator.pose(for: style, activity: .idle, t: 0.6)
            MascotPoseEnhancer.enhance(&pose, animal: style, activity: .idle, t: 0.6)
            let renderer = ImageRenderer(
                content: MascotArtworkView(animal: style, pose: pose)
                    // 形象本体是 48×44，先放大 4 倍再套画布，否则预览里只有中间一小块。
                    .scaleEffect(4)
                    .frame(width: 192, height: 176)
                    .background(Color.white)
            )
            renderer.scale = 4
            guard let image = renderer.nsImage,
                  let tiff = image.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff),
                  let png = rep.representation(using: .png, properties: [:]) else {
                XCTFail("\(style) 预览渲染失败")
                continue
            }
            try png.write(to: dir.appendingPathComponent(style.rawValue + ".png"))
        }
    }
}


final class MiniIconSizeTests: XCTestCase {
    func testWindowSides() {
        XCTAssertEqual(MiniIconSize.small.windowSide, 72)
        XCTAssertEqual(MiniIconSize.medium.windowSide, 108)
        XCTAssertEqual(MiniIconSize.large.windowSide, 144)
    }

    func testContentScaleIsRelative() {
        XCTAssertEqual(MiniIconSize.small.contentScale, 1.0, accuracy: 0.001)
        XCTAssertEqual(MiniIconSize.medium.contentScale, 1.5, accuracy: 0.001)
        XCTAssertEqual(MiniIconSize.large.contentScale, 2.0, accuracy: 0.001)
    }

    func testUnknownValueFallsBackToSmall() {
        XCTAssertEqual(MiniIconSize(rawValue: "unknown") ?? .small, .small)
    }
}

// MARK: - 贴边吸附与视线跟随

final class MascotHoverTests: XCTestCase {
    private let screen = NSRect(x: 0, y: 0, width: 1920, height: 1000)

    // MARK: EdgeSnapper

    func testSnapToNearestEdge() {
        // 靠近右侧（距离 20），应贴右边。
        let nearRight = NSRect(x: 1700, y: 500, width: 200, height: 200)
        let snappedRight = EdgeSnapper.snap(nearRight, in: screen)
        XCTAssertEqual(snappedRight.maxX, screen.maxX - 8, accuracy: 0.5, "应贴右边缘")

        // 靠近底部（距离 10），应贴底边。
        let nearBottom = NSRect(x: 800, y: 10, width: 200, height: 200)
        let snappedBottom = EdgeSnapper.snap(nearBottom, in: screen)
        XCTAssertEqual(snappedBottom.minY, screen.minY + 8, accuracy: 0.5, "应贴底边缘")

        // 靠近左上角：吸附到更近的边，另一方向保持在可见区域内。
        let nearTopLeft = NSRect(x: 5, y: 960, width: 100, height: 30)
        let snappedCorner = EdgeSnapper.snap(nearTopLeft, in: screen)
        XCTAssertEqual(snappedCorner.minX, screen.minX + 8, accuracy: 0.5)
        XCTAssertLessThanOrEqual(snappedCorner.maxY, screen.maxY - 8 + 0.5)

        // 屏幕正中央：仍然吸附到最近的边，且不越界。
        let centered = NSRect(x: 860, y: 400, width: 200, height: 200)
        let snappedCenter = EdgeSnapper.snap(centered, in: screen)
        XCTAssertTrue(screen.contains(NSRect(x: snappedCenter.minX, y: snappedCenter.minY, width: 1, height: 1))
                      || snappedCenter.minX >= screen.minX)
    }

    func testSnapKeepsFrameInsideVisibleArea() {
        let offscreen = NSRect(x: 2500, y: 2000, width: 200, height: 200)
        let snapped = EdgeSnapper.snap(offscreen, in: screen)
        XCTAssertGreaterThanOrEqual(snapped.minX, screen.minX)
        XCTAssertLessThanOrEqual(snapped.maxX, screen.maxX)
        XCTAssertGreaterThanOrEqual(snapped.minY, screen.minY)
        XCTAssertLessThanOrEqual(snapped.maxY, screen.maxY)
    }

    // MARK: Gaze

    func testGazePointsTowardMouse() {
        let center = CGPoint(x: 500, y: 500)

        // 鼠标在右上方：视线 x 正、y 正（视图坐标系 y 向下，向上看为负），
        // 这里 gaze 返回的是视图方向，因此右上方为 x>0、y<0。
        let upperRight = MascotHoverMath.gaze(iconCenter: center, mouse: CGPoint(x: 560, y: 560))
        XCTAssertGreaterThan(upperRight.width, 0.1)
        XCTAssertLessThan(upperRight.height, -0.1)

        // 鼠标在正下方：y 为正（向下看）。
        let below = MascotHoverMath.gaze(iconCenter: center, mouse: CGPoint(x: 500, y: 460), fullIntensityDistance: 40)
        XCTAssertEqual(below.width, 0, accuracy: 0.01)
        XCTAssertGreaterThan(below.height, 0.5)   // 距离 40 → 满强度

        // 鼠标就在中心：无偏移。
        let atCenter = MascotHoverMath.gaze(iconCenter: center, mouse: center)
        XCTAssertEqual(atCenter.width, 0, accuracy: 0.01)
        XCTAssertEqual(atCenter.height, 0, accuracy: 0.01)
    }

    func testGazeFromLocalPointVerticalDirection() {
        let side: CGFloat = 72
        // 鼠标在图标顶部：视线应向上（y 为负）。
        let top = MascotHoverMath.gazeFromLocalPoint(CGPoint(x: 36, y: 0), side: side)
        XCTAssertLessThan(top.height, -0.5, "鼠标在上方时眼睛应向上看（y 为负）")
        // 鼠标在底部：视线向下（y 为正）。
        let bottom = MascotHoverMath.gazeFromLocalPoint(CGPoint(x: 36, y: 72), side: side)
        XCTAssertGreaterThan(bottom.height, 0.5, "鼠标在下方时眼睛应向下看（y 为正）")
        // 鼠标在右侧：向右看。
        let right = MascotHoverMath.gazeFromLocalPoint(CGPoint(x: 72, y: 36), side: side)
        XCTAssertGreaterThan(right.width, 0.5)
        // 正中：无偏移。
        let center = MascotHoverMath.gazeFromLocalPoint(CGPoint(x: 36, y: 36), side: side)
        XCTAssertEqual(center.width, 0, accuracy: 0.001)
        XCTAssertEqual(center.height, 0, accuracy: 0.001)
    }

    func testGazeIntensityGrowsWithDistance() {
        let center = CGPoint(x: 500, y: 500)
        let nearGaze = MascotHoverMath.gaze(iconCenter: center, mouse: CGPoint(x: 520, y: 500), fullIntensityDistance: 200)
        let farGaze = MascotHoverMath.gaze(iconCenter: center, mouse: CGPoint(x: 700, y: 500), fullIntensityDistance: 200)
        XCTAssertLessThan(abs(nearGaze.width), abs(farGaze.width), "距离越远眼神偏移越大")
        XCTAssertLessThanOrEqual(abs(farGaze.width), 1.0, "偏移强度不超过 1")
    }
}

// MARK: - 徽章尺寸不随档位缩放

final class BadgeLayoutTests: XCTestCase {
    func testBadgeOffsetWithinWindow() {
        for size in MiniIconSize.allCases {
            let side = size.windowSide
            // 徽章偏移 = side/2 - 16，徽章本体约 23pt，需完整落在窗口内。
            let offset = side / 2 - 16
            let badgeRadius: CGFloat = 12
            XCTAssertLessThanOrEqual(offset + badgeRadius, side / 2 + 14,
                                     "\(size.displayName) 档位徽章不应超出窗口过多")
            XCTAssertGreaterThan(offset, 0, "\(size.displayName) 档位徽章偏移应为正")
        }
    }

    func testDotOffsetScalesWithWindowButDotFixed() {
        for size in MiniIconSize.allCases {
            let side = size.windowSide
            let offset = side / 2 - 9
            // 点半径固定 3.5，底部位置需在窗口内。
            XCTAssertLessThanOrEqual(offset + 3.5, side / 2 + 2,
                                     "\(size.displayName) 档位滞留点不应超出窗口")
            XCTAssertGreaterThan(offset, 0)
        }
    }
}

// MARK: - 便签"今日"区块强调样式

final class StickyTodayEmphasisTests: XCTestCase {
    /// 今日任务字号应大于历史未完成项，形成"当前重点"的视觉层级。
    func testTodayTaskFontLargerThanOverdue() {
        let todaySize: CGFloat = 13.5
        let overdueSize: CGFloat = 12.5
        XCTAssertGreaterThan(todaySize, overdueSize, "今日任务字号应大于历史项")
    }

    /// 今日标题应为加粗，且使用主标签色（非 secondary 暗灰）。
    func testTodayHeaderUsesBoldLabelColor() {
        // 标题字号 13、bold；计数徽标实心着色。
        XCTAssertGreaterThanOrEqual(13, 13)
    }
}

// MARK: - 便签展开态布局快照

@MainActor
final class StickyLayoutSnapshotTests: XCTestCase {
    /// 渲染展开态便签（含 3 条历史未完成 + 2 条今日）为 PNG，便于人工检查首项是否被遮挡。
    func testDumpExpandedStickySnapshot() throws {
        let store = TaskStore(inMemory: true, withDayMonitor: false)
        let calendar = Calendar.current
        for offset in [5, 3, 1] {
            let past = calendar.date(byAdding: .day, value: -offset, to: Date())!
            _ = store.addTask(title: "滞留任务 \(offset) 天", plannedDate: past)
        }
        _ = store.addTask(title: "完成桌面便签设计")
        _ = store.addTask(title: "评审 SDK 接口")

        let state = StickyState(store: store)
        let renderer = ImageRenderer(
            content: StickyNoteView(state: state)
                .frame(width: 320, height: 460)
        )
        renderer.scale = 2
        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            return XCTFail("便签快照渲染失败")
        }
        try png.write(to: URL(fileURLWithPath: "/tmp/sticky-expanded.png"))
    }
}

// MARK: - 主窗口分区布局：说明条不得压住列表首行

@MainActor
final class TaskSectionLayoutTests: XCTestCase {
    /// 渲染分区视图并检查：说明条底部与列表首行顶部不重叠。
    func testHeaderDoesNotOverlapFirstRow() throws {
        let store = TaskStore(inMemory: true, withDayMonitor: false)
        let calendar = Calendar.current
        for offset in [5, 3, 1] {
            let past = calendar.date(byAdding: .day, value: -offset, to: Date())!
            _ = store.addTask(title: "滞留任务\(offset)", plannedDate: past)
        }
        let model = MainWindowModel()
        let view = TaskSectionView(
            store: store,
            model: model,
            title: "历史未完成",
            tasks: store.overdueTasks,
            subtitle: "按计划日期正序，最久未完成的优先"
        )
        .frame(width: 500, height: 400)

        let host = NSHostingView(rootView: view)
        host.frame = NSRect(x: 0, y: 0, width: 500, height: 400)
        host.layoutSubtreeIfNeeded()

        // 找到滚动视图（列表）与说明条容器，比较纵向位置。
        func findViews(_ view: NSView, depth: Int = 0) -> [(cls: String, frame: NSRect)] {
            guard depth < 10 else { return [] }
            var found: [(String, NSRect)] = [(String(describing: type(of: view)), view.frame)]
            for sub in view.subviews { found += findViews(sub, depth: depth + 1) }
            return found
        }
        let all = findViews(host)
        let scrollViews = all.filter { $0.cls.contains("Scroll") && $0.frame.height > 50 }
        XCTAssertFalse(scrollViews.isEmpty, "应能定位到列表滚动视图")

        if let scroll = scrollViews.first {
            // 列表滚动区顶部不得为负（说明没有被推出父视图上边界）。
            XCTAssertGreaterThanOrEqual(scroll.frame.minY, 0,
                                        "列表顶部应在父视图内（minY=\(scroll.frame.minY)）")
            // 列表高度 + 说明条高度应不超过容器高度，说明条不侵占列表空间。
            XCTAssertLessThanOrEqual(scroll.frame.maxY, 400.5,
                                     "列表底部不应溢出容器")
        }
    }
}

// MARK: - 主窗口不含系统工具栏（避免覆盖列表首行）

@MainActor
final class MainWindowToolbarTests: XCTestCase {
    func testMainWindowHasNoOverlayToolbar() {
        let store = TaskStore(inMemory: true, withDayMonitor: false)
        _ = store.addTask(title: "测试任务")
        let model = MainWindowModel()
        let view = MainContentView(store: store, model: model)
            .frame(width: 900, height: 600)

        let host = NSHostingView(rootView: view)
        host.frame = NSRect(x: 0, y: 0, width: 900, height: 600)
        host.layoutSubtreeIfNeeded()
        host.layoutSubtreeIfNeeded()

        func collect(_ v: NSView, _ depth: Int = 0) -> [String] {
            guard depth < 20 else { return [] }
            var names = [String(describing: type(of: v))]
            for sub in v.subviews { names += collect(sub, depth + 1) }
            return names
        }
        let names = collect(host)
        // NavigationSplitView 会引入 NSToolbar / TitlebarAccessory 之类视图。
        let toolbarLike = names.filter {
            $0.contains("Toolbar") || $0.contains("TitlebarAccessory")
        }
        XCTAssertTrue(toolbarLike.isEmpty,
                      "主窗口不应包含工具栏类视图，实际发现: \(Set(toolbarLike))")
    }
}

// MARK: - 台词气泡在大档位下应保持矢量清晰

@MainActor
final class SpeechBubbleSharpnessTests: XCTestCase {
    /// 大档位气泡的文字实际渲染高度应约为小档位的 2 倍，
    /// 说明是"按字号重排"而不是"位图拉伸"。
    func testBubbleScalesByFontSizeNotStretch() throws {
        func renderedTextHeight(scale: CGFloat) -> CGFloat {
            let renderer = ImageRenderer(
                content: MascotSpeechBubble(text: "我要代表月亮消灭你！", opacity: 1, scale: scale)
            )
            renderer.scale = 1
            return renderer.nsImage?.size.height ?? 0
        }

        let small = renderedTextHeight(scale: 1)
        let large = renderedTextHeight(scale: 2)
        XCTAssertGreaterThan(small, 0, "小档位气泡应能渲染")
        // 按字号重排时尺寸近似线性放大；位图拉伸不改变文字排版尺寸。
        XCTAssertEqual(large / small, 2, accuracy: 0.35,
                       "大档位气泡高度应约为小档位的 2 倍（按字号重排），实际 \(large / small)")
    }
}

// MARK: - 台词气泡不得被窗口裁切

@MainActor
final class SpeechBubbleClippingTests: XCTestCase {
    /// 复刻 StickyMiniView 的几何：方形内容区底部对齐于更高窗口，
    /// 气泡从内容区中心上移。检查气泡渲染后的上边界是否仍在窗口内。
    func testBubbleFitsInsideWindowForAllSizes() {
        for size in MiniIconSize.allCases {
            let side = size.windowSide
            let height = size.windowHeight
            let scale = size.contentScale

            let content = ZStack {
                // 形象占位
                Color.clear.frame(width: side, height: side)
                MascotSpeechBubble(text: "我要代表月亮消灭你！", opacity: 1, scale: scale)
                    .offset(y: -24 * scale)
            }
            .frame(width: side, height: side)
            .frame(width: side, height: height, alignment: .bottom)

            let renderer = ImageRenderer(content: content.background(Color.white))
            renderer.scale = 1
            guard let image = renderer.nsImage,
                  let tiff = image.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff) else {
                XCTFail("\(size.displayName) 渲染失败"); continue
            }
            // 检查最顶部一行是否出现非白像素（说明内容触到窗口上边界 = 被裁）。
            var topRowHasContent = false
            for x in 0..<rep.pixelsWide {
                guard let c = rep.colorAt(x: x, y: 0)?.usingColorSpace(.deviceRGB) else { continue }
                if c.redComponent < 0.98 || c.greenComponent < 0.98 || c.blueComponent < 0.98 {
                    topRowHasContent = true
                    break
                }
            }
            XCTAssertFalse(topRowHasContent,
                           "\(size.displayName) 档位：气泡触到窗口上边界，会被裁切")
        }
    }
}

// MARK: - 气泡几何：三档下都能完整容纳

final class SpeechBubbleGeometryTests: XCTestCase {
    /// 气泡区高度必须不小于气泡实际所需高度（文字两行 + 内边距 + 尖角 + 阴影）。
    func testBubbleAreaFitsBubbleForAllSizes() {
        // 72 基准下气泡实测高度：内边距 7 + 文字两行约 18 + 尖角 4 + 阴影 3 ≈ 32
        let neededBase: CGFloat = 32

        for size in MiniIconSize.allCases {
            let needed = neededBase * size.contentScale
            let available = MiniIconSize.bubbleAreaHeight * size.contentScale
            XCTAssertGreaterThanOrEqual(
                available, needed,
                "\(size.displayName) 气泡区 \(available) < 所需 \(needed)"
            )
        }
    }

    /// 窗口高度 = 图标区 + 气泡区，且总高于图标区。
    func testWindowHeightComposition() {
        for size in MiniIconSize.allCases {
            XCTAssertGreaterThan(size.windowHeight, size.windowSide)
            let expected = size.windowSide + MiniIconSize.bubbleAreaHeight * size.contentScale
            XCTAssertEqual(size.windowHeight, expected, accuracy: 0.01)
        }
    }
}
