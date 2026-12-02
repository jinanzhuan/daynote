import AppKit
import SwiftUI

/// 正常主窗口：完整管理、历史查询与设置入口。
@MainActor
final class MainWindowController: NSWindowController {
    private let store: TaskStore
    private let model: MainWindowModel

    init(store: TaskStore) {
        self.store = store
        self.model = MainWindowModel()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "今日签"
        // 不用 unified toolbar / 全尺寸内容：避免系统工具栏覆盖内容区顶部。
        window.toolbarStyle = .expanded
        window.titlebarAppearsTransparent = false
        window.center()
        super.init(window: window)
        window.contentView = NSHostingView(rootView: MainContentView(store: store, model: model))
    }

    required init?(coder: NSCoder) {
        fatalError("今日签主窗口不支持从 NSCoder 初始化")
    }

    /// 打开主窗口；taskID 非空时定位到对应任务（打开编辑表单）。
    func open(taskID: UUID? = nil) {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        if let taskID {
            model.openTask(id: taskID, store: store)
        }
    }
}
