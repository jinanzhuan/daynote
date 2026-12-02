import AppKit
import SwiftUI

/// 桌面便签的悬浮面板：独立 NSPanel，可在其他应用原生全屏时保持显示。
@MainActor
final class StickyPanelController: NSObject, NSWindowDelegate {
    private let state: StickyState
    private var panel: NSPanel?
    private var savedExpandedFrame: NSRect = .zero
    /// 贴边吸附的状态保护。
    private var isSnapping = false
    /// 程序化调整窗口尺寸时跳过移动跟踪。
    private var isAdjustingFrame = false
    /// 窗口拖动期间的鼠标抬起监听。
    private var mouseUpMonitor: Any?
    /// 拖动开始时窗口原点；拖动中不使用吸附延迟任务。
    private var dragStartOrigin: CGPoint?
    /// 拖动按下时的屏幕鼠标位置（AppKit 屏幕坐标，y 向上）。
    private var dragStartMouseLocation: CGPoint?
    private var isDragging = false
    private var isCollapsed = false

    static let expandedFrameKey = "sticky.expandedFrame"
    static let collapsedFrameKey = "sticky.collapsedFrame"
    static let collapsedKey = "sticky.collapsed"

    init(store: TaskStore, openMainWindow: @escaping (UUID?) -> Void) {
        self.state = StickyState(store: store)
        super.init()
        state.onCollapse = { [weak self] in self?.collapse() }
        state.onExpand = { [weak self] in self?.expand() }
        state.onOpenMainWindow = { openMainWindow(nil) }
        state.onOpenTask = { openMainWindow($0) }
        state.onDragBegan = { [weak self] in self?.beginDrag() }
        state.onDragChanged = { [weak self] translation in self?.updateDrag(translation: translation) }
        state.onDragEnded = { [weak self] in self?.endDrag() }
        setupPanel()
        if UserDefaults.standard.bool(forKey: Self.collapsedKey) {
            collapse(animate: false)
        }
    }

    private func setupPanel() {
        restoreExpandedFrame()

        let panel = NSPanel(
            contentRect: savedExpandedFrame,
            // 不用 .utilityWindow：它带"App 失活时隐藏"行为，会让面板在
            // 后台启动等场景下直接消失；悬浮由 level + collectionBehavior 负责。
            styleMask: [.titled, .nonactivatingPanel, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = "今日签"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        // 关闭 AppKit 原生背景拖动：它与 SwiftUI 的 DragGesture 会同时移动窗口，
        // 导致拖动抖动/卡顿并反复触发贴边。拖动统一由 SwiftUI 手势负责。
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.minSize = NSSize(width: 260, height: 320)
        panel.maxSize = NSSize(width: 640, height: 1400)
        panel.delegate = self
        self.panel = panel
        installContent(expanded: true)
        panel.orderFrontRegardless()
        NSLog("TodayNote: 悬浮便签已显示 frame=\(NSStringFromRect(panel.frame))")
    }

    /// 读取保存的位置；若已不在任何屏幕的可见区域内（换显示器 / 分辨率变化）则重置。
    private func restoreExpandedFrame() {
        let defaults = UserDefaults.standard
        if let saved = defaults.string(forKey: Self.expandedFrameKey).map({ NSRectFromString($0) }),
           Self.isOnAnyScreen(saved) {
            savedExpandedFrame = saved
            return
        }
        savedExpandedFrame = Self.defaultFrame()
        defaults.set(NSStringFromRect(savedExpandedFrame), forKey: Self.expandedFrameKey)
    }

    /// 面板与任一屏幕可见区域的有效相交面积足够大才算在屏内。
    private static func isOnAnyScreen(_ frame: NSRect) -> Bool {
        NSScreen.screens.contains { screen in
            let intersection = frame.intersection(screen.visibleFrame)
            return intersection.width >= 80 && intersection.height >= 80
        }
    }

    /// 确保面板当前在某个屏幕的可见区域内，否则移回默认位置。
    private func ensureOnScreen() {
        guard let panel, !Self.isOnAnyScreen(panel.frame) else { return }
        if isCollapsed {
            let width = Self.miniWindowSize
            let height = Self.miniWindowHeight
            let fallback = Self.defaultFrame()
            panel.setFrame(
                NSRect(x: fallback.maxX - width, y: fallback.maxY - height, width: width, height: height),
                display: true
            )
        } else {
            savedExpandedFrame = Self.defaultFrame()
            panel.setFrame(savedExpandedFrame, display: true)
        }
    }

    private static func defaultFrame() -> NSRect {
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width = 320.0
        let height = 460.0
        return NSRect(x: screen.maxX - width - 24, y: screen.maxY - height - 12, width: width, height: height)
    }

    private func installContent(expanded: Bool) {
        guard let panel else { return }
        let root: AnyView = expanded
            ? AnyView(StickyNoteView(state: state))
            : AnyView(StickyMiniView(state: state))

        if expanded {
            // 展开态：毛玻璃底色由 NSVisualEffectView 提供（SwiftUI Material
            // 在透明 NSPanel 上可能不渲染），内容叠加其上。
            let effectView = NSVisualEffectView()
            effectView.material = .popover
            effectView.blendingMode = .behindWindow
            effectView.state = .active
            effectView.wantsLayer = true

            let hosting = NSHostingView(rootView: root)
            // 窗口尺寸完全由面板控制，阻止 hosting 把内容理想尺寸传导为窗口约束。
            hosting.sizingOptions = []
            hosting.translatesAutoresizingMaskIntoConstraints = false
            effectView.addSubview(hosting)
            NSLayoutConstraint.activate([
                hosting.leadingAnchor.constraint(equalTo: effectView.leadingAnchor),
                hosting.trailingAnchor.constraint(equalTo: effectView.trailingAnchor),
                hosting.topAnchor.constraint(equalTo: effectView.topAnchor),
                hosting.bottomAnchor.constraint(equalTo: effectView.bottomAnchor),
            ])
            panel.contentView = effectView
        } else {
            // 收起态：桌面宠物形态，动物直接浮在桌面上。
            // 注意不能通过隐藏 effectView 实现——isHidden 会连同内容树一起隐藏。
            // 裸 hosting 直接作为 contentView，由窗口自动铺满。
            let miniHosting = NSHostingView(rootView: root)
            miniHosting.sizingOptions = []
            panel.contentView = miniHosting
        }
    }

    // MARK: - 收起 / 展开

    /// 收起态窗口宽度按档位取值（小 72 / 中 108 / 大 144）。
    static var miniWindowSize: CGFloat { MiniIconSize.current.windowSide }
    /// 收起态窗口高度：图标区 + 气泡区。
    /// 窗口用 fullSizeContentView，SwiftUI 内容铺满整个窗口（含标题栏区域），
    /// 因此这里不需要额外叠加标题栏高度。
    static var miniWindowHeight: CGFloat { MiniIconSize.current.windowHeight }

    func collapse(animate: Bool = true) {
        guard let panel, !isCollapsed else { return }
        savedExpandedFrame = panel.frame
        UserDefaults.standard.set(NSStringFromRect(savedExpandedFrame), forKey: Self.expandedFrameKey)
        state.isHistoryExpanded = false
        state.cancelQuickAdd()
        let width = Self.miniWindowSize
        let height = Self.miniWindowHeight
        // 优先恢复上次收起态的位置（若仍在屏内），否则从展开态右上角收缩。
        let savedMini = UserDefaults.standard.string(forKey: Self.collapsedFrameKey)
            .map { NSRectFromString($0) }
        let miniFrame: NSRect
        if let savedMini, Self.isOnAnyScreen(savedMini) {
            miniFrame = NSRect(
                x: savedMini.maxX - width,
                y: savedMini.maxY - height,
                width: width,
                height: height
            )
        } else {
            miniFrame = NSRect(
                x: savedExpandedFrame.maxX - width,
                y: savedExpandedFrame.maxY - height,
                width: width,
                height: height
            )
        }
        isCollapsed = true
        panel.minSize = NSSize(width: width, height: height)
        installContent(expanded: false)
        panel.setFrame(miniFrame, display: true, animate: animate)
        panel.styleMask.remove(.resizable)
        UserDefaults.standard.set(true, forKey: Self.collapsedKey)
        // 收起后贴边，避免小图标悬在屏幕中间。
        DispatchQueue.main.asyncAfter(deadline: .now() + (animate ? 0.35 : 0.05)) { [weak self] in
            self?.snapToEdge()
        }
    }

    func expand() {
        guard let panel, isCollapsed else { return }
        isCollapsed = false
        panel.styleMask.insert(.resizable)
        panel.minSize = NSSize(width: 260, height: 320)
        installContent(expanded: true)
        ensureOnScreen()
        panel.setFrame(savedExpandedFrame, display: true, animate: true)
        UserDefaults.standard.set(false, forKey: Self.collapsedKey)
    }

    /// 全局快捷键 / 菜单栏唤起：确保在屏内展开并聚焦快速添加框。
    func showForQuickAdd() {
        if isCollapsed {
            expand()
        }
        ensureOnScreen()
        state.showQuickAdd()
        panel?.makeKey()
    }


















    // MARK: - 拖拽（图标与便签均可拖动，结束后吸附到最近边缘）

    private func beginDrag() {
        dragStartOrigin = panel?.frame.origin
        // 记录按下的屏幕鼠标位置（与窗口位置无关，避免反馈抖动）。
        dragStartMouseLocation = NSEvent.mouseLocation
        isDragging = true
        // 拖动期间关闭阴影：每帧重算大范围阴影也是抖动来源之一。
        panel?.hasShadow = false
    }

    /// SwiftUI 的 DragGesture.translation 是相对手势起点、且在视图局部坐标系中计算；
    /// 窗口一旦跟着移动，视图也移动，局部坐标随之重置，translation 被拉回 0，
    /// 导致窗口"跳回起点—再被拖开"的循环抖动。
    /// 因此这里忽略 translation，改用屏幕绝对鼠标位置计算位移。
    private func updateDrag(translation: CGSize) {
        guard let panel, let start = dragStartOrigin,
              let startMouse = dragStartMouseLocation else { return }
        let mouse = NSEvent.mouseLocation
        let origin = CGPoint(
            x: start.x + (mouse.x - startMouse.x),
            y: start.y + (mouse.y - startMouse.y)
        )
        panel.setFrameOrigin(origin)
    }

    private func endDrag() {
        isDragging = false
        dragStartOrigin = nil
        dragStartMouseLocation = nil
        guard let panel else { return }
        panel.hasShadow = true
        if isCollapsed {
            UserDefaults.standard.set(NSStringFromRect(panel.frame), forKey: Self.collapsedFrameKey)
        } else {
            savedExpandedFrame = panel.frame
            UserDefaults.standard.set(NSStringFromRect(panel.frame), forKey: Self.expandedFrameKey)
        }
        snapToEdge()
    }

    // MARK: - 设置

    /// “始终悬浮”开关：开启时跨 Space 全屏悬浮，关闭退化为普通窗口。
    func applyFloating(_ enabled: Bool) {
        guard let panel else { return }
        if enabled {
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        } else {
            panel.level = .normal
            panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        }
    }

    func applyOpacity(_ value: Double) {
        panel?.alphaValue = value
    }

    /// 收起态下尺寸档位变化：实时调整窗口（右上角锚点不动）。
    func applyMiniSize() {
        guard isCollapsed, let panel else { return }
        isAdjustingFrame = true
        defer {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.isAdjustingFrame = false
            }
        }
        let width = Self.miniWindowSize
        let height = Self.miniWindowHeight
        panel.minSize = NSSize(width: width, height: height)
        let frame = panel.frame
        let newFrame = NSRect(
            x: frame.maxX - width,
            y: frame.maxY - height,
            width: width,
            height: height
        )
        panel.setFrame(newFrame, display: true, animate: true)
    }

    // MARK: - NSWindowDelegate：记住位置、贴边吸附

    func windowDidMove(_ notification: Notification) {
        // 拖动过程中的每一次移动：不写盘、不吸附（用户要求松手才贴边）。
        // 仅注册一次"鼠标抬起"监听，松手时统一收尾。
        guard !isDragging, !isSnapping, !isAdjustingFrame else { return }
        beginMoveTracking()
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        persistFrameIfExpanded()
    }

    /// 监听鼠标抬起：窗口拖动结束的唯一可靠信号（NSWindow 没有 didEndMove 回调）。
    private func beginMoveTracking() {
        guard mouseUpMonitor == nil else { return }
        mouseUpMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] event in
            self?.finishMoveTracking()
            return event
        }
    }

    /// 松手：保存位置并吸附到最近的屏幕边缘。
    private func finishMoveTracking() {
        if let monitor = mouseUpMonitor {
            NSEvent.removeMonitor(monitor)
            mouseUpMonitor = nil
        }
        guard let panel else { return }
        panel.hasShadow = true
        if isCollapsed {
            UserDefaults.standard.set(NSStringFromRect(panel.frame), forKey: Self.collapsedFrameKey)
        } else {
            savedExpandedFrame = panel.frame
            UserDefaults.standard.set(NSStringFromRect(panel.frame), forKey: Self.expandedFrameKey)
        }
        snapToEdge()
    }

    private func snapToEdge() {
        guard let panel, !isSnapping, !isDragging else { return }
        guard UserDefaults.standard.object(forKey: "sticky.snapToEdge") as? Bool ?? true else { return }
        guard let screen = panel.screen ?? NSScreen.main else { return }
        let target = EdgeSnapper.snap(panel.frame, in: screen.visibleFrame)
        guard target != panel.frame else { return }
        isSnapping = true
        panel.setFrame(target, display: true, animate: true)
        if isCollapsed {
            UserDefaults.standard.set(NSStringFromRect(target), forKey: Self.collapsedFrameKey)
        } else {
            savedExpandedFrame = target
            UserDefaults.standard.set(NSStringFromRect(target), forKey: Self.expandedFrameKey)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.isSnapping = false
        }
    }

    private func persistFrameIfExpanded() {
        guard let panel, !isCollapsed else { return }
        savedExpandedFrame = panel.frame
        UserDefaults.standard.set(NSStringFromRect(panel.frame), forKey: Self.expandedFrameKey)
    }
}
