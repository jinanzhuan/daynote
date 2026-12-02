import SwiftUI

/// 收起状态的悬浮小图标：卡通动物形象。
///
/// - 动物由 SwiftUI 矢量部件绘制（MascotArtwork），经 TimelineView 逐帧驱动姿态
/// - 行为状态机：待机呼吸 → 每隔数秒轮换伸懒腰 / 吃东西 / 睡觉；
///   今日有待办时每约 10 秒插入一次剧烈的提醒动作
/// - 右上角红色徽章显示**今日未完成数**；有滞留事项时底部琥珀点
/// - 窗口 72×72 透明，动物直接浮在桌面上（桌面宠物形态）
struct StickyMiniView: View {
    @ObservedObject var state: StickyState
    @ObservedObject private var store: TaskStore

    @AppStorage("mini.mascot") private var mascotRaw = MascotStyle.defaultValue.rawValue
    @AppStorage("mini.bounceEnabled") private var animationsEnabled = true
    @AppStorage("sticky.miniSize") private var miniSizeRaw = MiniIconSize.small.rawValue
    @AppStorage("sticky.hoverInteraction") private var hoverInteractionEnabled = true

    private var windowSide: CGFloat { MiniIconSize(rawValue: miniSizeRaw)?.windowSide ?? 72 }
    private var windowHeight: CGFloat { MiniIconSize(rawValue: miniSizeRaw)?.windowHeight ?? (72 * 1.32) }
    private var contentScale: CGFloat { windowSide / 72 }

    /// 徽章挂点：贴图标右上角，随档位外移（尺寸本身不缩放）。
    private var badgeOffset: CGFloat { windowSide / 2 - 16 }
    /// 滞留点挂点：贴图标底部中央，随档位下移。
    private var dotOffset: CGFloat { windowSide / 2 - 9 }

    @State private var activity: MascotActivity = .idle
    @State private var activityStart = Date()
    @State private var tick = 0
    @State private var nextSpecialTick = 6
    @State private var lastAlertTick = -100
    @State private var customMascotImage: NSImage?
    @State private var customMascotData: CustomMascot?
    @State private var customMascotFileDate: Date?
    /// 测试钩子：启动时强制进入指定活动（仅用于布局快照验证）。
    var forcedActivityForTesting: MascotActivity?
    /// 伪 Live2D 分层（透明底立绘切分为头 / 身两片）
    @State private var splitRig: (head: NSImage, body: NSImage)?
    /// 切换活动时冻结的旧姿态，用于过渡混合。
    @State private var frozenPose: MascotPose?
    /// 本次提醒动作念出的台词。
    @State private var alertSpeechText: String?
    /// 鼠标是否悬停在图标上。
    @State private var isHovering = false
    /// 是否正在拖动图标。
    @State private var isDragging = false
    /// 瞳孔视线偏移（单位化，-1...1）。
    @State private var gaze: CGSize = .zero
    /// 悬浮时的未完成数提示气泡。
    @State private var showHoverSummary = false
    /// 下次允许触发悬浮随机动作的时间，避免过于频繁。
    @State private var nextHoverActionTime = Date.distantPast
    /// 悬停提示的自动隐藏任务。
    @State private var hoverSummaryTask: DispatchWorkItem?

    /// 行为状态机的节拍器，每秒推进一次。
    private static let behaviorTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    /// 动作过渡时长（秒）：切换活动时姿态在此时间内插值混合。
    private static let blendDuration: Double = 0.3

    init(state: StickyState, forcedActivityForTesting: MascotActivity? = nil) {
        self.state = state
        self.store = state.store
        self.forcedActivityForTesting = forcedActivityForTesting
        // 首帧同步加载参考图，避免 onAppear 之前回退到旧矢量形象。
    }

    private var mascot: MascotStyle {
        MascotStyle(rawValue: mascotRaw) ?? MascotStyle.defaultValue
    }

    private var isCustomMascot: Bool { mascotRaw.hasPrefix(CustomMascot.selectionPrefix) }

    private var customScale: CGFloat { customMascotData?.scale ?? 1.0 }

    private var todayCount: Int { store.todayTasks.count }

    /// 固定动作（设置里选定）→ 路飞动作。auto 返回 nil 表示自动轮换。
    private func loadCustomMascot(force: Bool = false) {
        guard isCustomMascot, let fileName = CustomMascot.fileName(fromSelectionKey: mascotRaw) else {
            customMascotImage = nil
            customMascotData = nil
            customMascotFileDate = nil
            splitRig = nil
            return
        }
        guard let mascot = CustomMascotStore.scan().first(where: { $0.fileName == fileName }) else {
            customMascotImage = nil
            customMascotData = nil
            customMascotFileDate = nil
            splitRig = nil
            return
        }
        // 文件被覆盖更新时自动重载（对比修改时间）。
        let modified = (try? FileManager.default.attributesOfItem(atPath: mascot.url.path)[.modificationDate]) as? Date
        if !force, customMascotData?.fileName == fileName, customMascotFileDate == modified {
            return
        }
        var image = CustomMascotStore.loadImage(for: mascot)
        customMascotData = mascot
        customMascotFileDate = modified
        // 智能裁剪：透明立绘裁掉空边；带背景壁纸裁出头像特写。
        if let loaded = image {
            if MascotSplitter.hasTransparency(loaded) {
                image = MascotSmartCrop.trimTransparent(loaded)
            } else if let cropped = MascotSmartCrop.cropToFace(loaded) {
                image = cropped
            }
        }
        customMascotImage = image
        // 伪 Live2D 分层：透明底立绘按颈部比例切分。
        splitRig = nil
        if let finalImage = customMascotImage, MascotSplitter.hasTransparency(finalImage) {
            let ratio = mascot.headRatio ?? 0.40
            splitRig = MascotSplitter.split(finalImage, headRatio: ratio)
        }
    }

    /// 自定义形象的骨骼动画：复用通用 root 层动作（呼吸 / 踱步 / 跳跃 / 庆祝）。
    private func customTimelineContent(_ date: Date, image: NSImage) -> some View {
        let elapsed = max(0, date.timeIntervalSince(activityStart))
        var displayPose = MascotPoseCalculator.pose(for: MascotStyle.defaultValue, activity: activity, t: elapsed)
        MascotPoseEnhancer.enhance(&displayPose, animal: MascotStyle.defaultValue, activity: activity, t: elapsed)
        if let frozen = frozenPose, elapsed < Self.blendDuration {
            displayPose = MascotPose.lerp(frozen, to: displayPose, progress: CGFloat(elapsed / Self.blendDuration))
        }
        return ZStack {
            // 形象本体整体缩放。
            Group {
                if let rig = splitRig {
                    // 伪 Live2D：头部绕颈部摆动，身体呼吸起伏。
                    MascotSplitPersonView(
                        headImage: rig.head,
                        bodyImage: rig.body,
                        headTilt: displayPose.headTilt + sin(elapsed * .pi * 1.2) * 1.6,
                        breath: (displayPose.bodyScaleY - 1) * 8,
                        displayHeight: 60
                    )
                    .scaleEffect(customScale)
                    .rotationEffect(.degrees(displayPose.rotation))
                    .offset(y: displayPose.yOffset)
                } else {
                    MascotCustomImageView(image: image)
                        .frame(width: 60, height: 60)
                        .scaleEffect(customScale)
                        .rotationEffect(.degrees(displayPose.rotation))
                        .offset(y: displayPose.yOffset)
                }
            }
            .scaleEffect(contentScale)
        }
    }

    /// 单帧内容。路飞走「图层 + 表情」通道，其余形象仍用原矢量/位图通道。
    private func timelineContent(_ date: Date) -> some View {
        let elapsed = max(0, date.timeIntervalSince(activityStart))

        var displayPose = MascotPoseCalculator.pose(for: mascot, activity: activity, t: elapsed)
        MascotPoseEnhancer.enhance(&displayPose, animal: mascot, activity: activity, t: elapsed)
        if let frozen = frozenPose, elapsed < Self.blendDuration {
            displayPose = MascotPose.lerp(frozen, to: displayPose, progress: CGFloat(elapsed / Self.blendDuration))
        }
        return AnyView(
            ZStack {
                MascotArtworkView(animal: mascot, pose: displayPose, t: elapsed)
            }
            .scaleEffect(contentScale)
            .frame(width: windowSide, height: windowSide)
        )
    }

    var body: some View {
        // 分层结构：上方是固定的气泡区（高度 bubbleAreaHeight），下方是图标区。
        // 气泡放在自己的区域内底部对齐，物理上不可能超出窗口被裁切；
        // 同时气泡与角色的距离固定为 0（气泡底边贴角色顶边），不会随档位拉远。
        VStack(spacing: 0) {
            bubbleSlot
            iconArea
        }
        // 填满整个窗口内容区（含标题栏区域，靠 ignoresSafeArea 实现），
        // 底部对齐：图标区贴底，气泡区在其正上方。
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .contentShape(Rectangle())
        .onTapGesture { state.onExpand?() }
        .simultaneousGesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    if !isDragging {
                        isDragging = true
                        state.onDragBegan?()
                    }
                    state.onDragChanged?(value.translation)
                }
                .onEnded { _ in
                    isDragging = false
                    state.onDragEnded?()
                }
        )
        .environment(\.mascotGaze, gaze)
        .onContinuousHover { phase in
            switch phase {
            case .active(let point):
                guard !isDragging else { return }
                isHovering = true
                if hoverInteractionEnabled {
                    updateGaze(localPoint: point)
                }
                hoverActionIfNeeded()
            case .ended:
                isHovering = false
                withAnimation(.easeOut(duration: 0.3)) { gaze = .zero }
            }
        }
        .help("展开今日签（今日待办 \(todayCount) 项，滞留 \(store.overdueCount) 项）")
        .onReceive(Self.behaviorTimer) { _ in
            advanceBehavior()
            if isCustomMascot {
                loadCustomMascot()
            }
        }
        .onAppear {
            loadCustomMascot(force: true)
            if let forced = forcedActivityForTesting {
                switchTo(forced)
            }
        }
        .onChange(of: mascotRaw) { _, _ in
            loadCustomMascot(force: true)
        }
        .onChange(of: store.todayTasks.count) { oldValue, newValue in
            if oldValue > 0, newValue == 0, animationsEnabled {
                switchTo(.happy)
                lastAlertTick = tick
                DispatchQueue.main.asyncAfter(deadline: .now() + MascotActivity.happy.duration) {
                    if activity == .happy {
                        switchTo(.idle)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .appAppearance()
    }

    /// 气泡区：固定高度、底部对齐（气泡紧贴角色头顶，不随档位拉远）。
    /// 非提醒状态时保持占位，避免布局跳动。
    private var bubbleSlot: some View {
        ZStack(alignment: .bottom) {
            // 悬浮提示：今日未完成数（此前用 overlay + 负 offset 画到了窗口外被裁切）。
            hoverSummary
            if activity == .alert, let speech = alertSpeechText {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let elapsed = max(0, timeline.date.timeIntervalSince(activityStart))
                    let duration = MascotActivity.alert.duration
                    let bubbleOpacity = min(1, min(elapsed / 0.25, max(0, duration - elapsed) / 0.3))
                    MascotSpeechBubble(text: speech, opacity: bubbleOpacity, scale: contentScale)
                }
            }
        }
        // 固定高度，内部底部对齐并留出顶部阴影余量（padding 在 frame 内生效，不撑高）。
        .frame(width: windowSide, height: MiniIconSize.bubbleAreaHeight * contentScale, alignment: .bottom)
        .padding(.top, 2 * contentScale)
    }

    /// 图标区：形象 + 徽章 + 滞留点（原 ZStack 内容）。
    private var iconArea: some View {
        ZStack {
            if isCustomMascot, let image = customMascotImage {
                // 自定义形象：用户素材 + 通用骨骼动效叠加。
                if animationsEnabled && !isDragging {
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                        customTimelineContent(timeline.date, image: image)
                    }
                } else {
                    MascotCustomImageView(image: image)
                        .frame(width: 60 * contentScale, height: 60 * contentScale)
                        .scaleEffect(customScale)
                }
            } else if animationsEnabled && !isDragging {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    timelineContent(timeline.date)
                }
            } else {
                // 关闭动画时使用静止的默认姿态。
                MascotArtworkView(animal: mascot, pose: MascotPose())
                    .scaleEffect(contentScale)
            }

            // 今日未完成徽章：字号与内边距固定，只随档位调整挂点位置，
            // 避免双重缩放导致大档位下溢出或被裁切。
            if todayCount > 0 {
                Text("\(todayCount)")
                    .font(.system(size: 13, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(5)
                    .background(Circle().fill(Color(red: 0.95, green: 0.30, blue: 0.25)))
                    .overlay(Circle().strokeBorder(.white, lineWidth: 1.2))
                    .shadow(color: .black.opacity(0.25), radius: 2)
                    .offset(x: badgeOffset, y: -badgeOffset)
            }

            // 滞留提示点：尺寸固定，仅位置随档位移动。
            if store.overdueCount > 0 {
                Circle()
                    .fill(Color.amberAccent)
                    .frame(width: 7, height: 7)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 1))
                    .offset(y: dotOffset)
            }
        }
        .frame(width: windowSide, height: windowSide)
    }

    /// 由鼠标在图标内的相对位置计算视线偏移（鼠标在上 → 向上看）。
    private func updateGaze(localPoint: CGPoint) {
        gaze = MascotHoverMath.gazeFromLocalPoint(localPoint, side: windowSide)
    }

    /// 悬浮时随机触发一次动作：让图标对鼠标有反应。
    private func hoverActionIfNeeded() {
        guard hoverInteractionEnabled, animationsEnabled, Date() >= nextHoverActionTime else { return }
        guard activity != .alert else { return }
        nextHoverActionTime = Date().addingTimeInterval(2.5)

        // 有一定概率只是把提示露出来，不打断当前动作。
        if Double.random(in: 0...1) < 0.45 {
            revealHoverSummary()
            return
        }

        let responses: [MascotActivity] = [.happy, .walk, .stretch, .eat, .idle]
        switchTo(responses.randomElement() ?? .idle)
        revealHoverSummary()
    }

    /// 显示"今日 N 项未完成"提示，2.5 秒后自动隐藏。
    private func revealHoverSummary() {
        hoverSummaryTask?.cancel()
        withAnimation(.spring(duration: 0.25)) { showHoverSummary = true }
        let work = DispatchWorkItem { [self] in
            withAnimation(.easeOut(duration: 0.25)) { showHoverSummary = false }
        }
        hoverSummaryTask = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: work)
    }

    @ViewBuilder
    private var hoverSummary: some View {
        if showHoverSummary || UserDefaults.standard.bool(forKey: "debug.forceHoverSummary") {
            VStack(spacing: 0) {
                Text(summaryText)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.88))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(.white.opacity(0.97))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(.black.opacity(0.28), lineWidth: 0.6)
                            )
                    )
                MascotTriangle()
                    .fill(.white.opacity(0.97))
                    .frame(width: 6, height: 4)
                    .rotationEffect(.degrees(180))
            }
            .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
            .transition(.opacity.combined(with: .scale(scale: 0.9)))
            .allowsHitTesting(false)
        }
    }

    private var summaryText: String {
        let overdue = store.overdueCount
        if todayCount == 0 && overdue == 0 {
            return "今天全部完成！"
        }
        if overdue > 0 {
            return "今日 \(todayCount) 项\n滞留 \(overdue) 项"
        }
        return "今日 \(todayCount) 项未完成"
    }

    private func poseEyeOpen(_ pose: MascotPose) -> Bool { pose.eyeOpenness > 0.3 }

    private func advanceBehavior() {
        tick += 1

        // 今日有待办时，每约 10 秒插入一次剧烈的提醒动作。
        if todayCount > 0, animationsEnabled, tick - lastAlertTick >= 10, activity != .alert {
            switchTo(.alert)
            lastAlertTick = tick
            DispatchQueue.main.asyncAfter(deadline: .now() + MascotActivity.alert.duration) {
                if activity == .alert {
                    switchTo(.idle)
                }
            }
            return
        }

        // 其余时间轮换待机动作：踱步 / 静坐 / 伸懒腰 / 吃东西 / 睡觉 / 静立。
        guard animationsEnabled, tick >= nextSpecialTick, activity != .alert, activity != .happy else { return }
        let choices: [MascotActivity] = [.idle, .walk, .sit, .stretch, .eat, .sleep]
        let next = choices.randomElement() ?? .idle
        switchTo(next)
        nextSpecialTick = tick + Int(next.duration) + Int.random(in: 2...5)
    }

    private func switchTo(_ new: MascotActivity) {
        // 冻结当前姿态，切换后做短促的插值过渡。
        let elapsed = max(0, Date().timeIntervalSince(activityStart))
        frozenPose = MascotPoseCalculator.pose(for: mascot, activity: activity, t: elapsed)
        activity = new
        activityStart = Date()
        // 进入提醒动作时选定台词：内置形象用名场面台词，自定义形象从台词库随机抽取。
        if new == .alert {
            if isCustomMascot {
                alertSpeechText = customMascotData?.alertSpeeches?.randomElement()
            } else {
                alertSpeechText = mascot.alertSpeech
            }
        } else {
            alertSpeechText = nil
        }
    }
}
