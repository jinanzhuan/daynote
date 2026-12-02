import AppKit
import Combine

/// 菜单栏状态项：显示“N · M 滞留”概况，快速打开便签或主窗口。
@MainActor
final class StatusItemController: NSObject {
    private let store: TaskStore
    private var statusItem: NSStatusItem?
    private var cancellable: AnyCancellable?
    private var onOpenSticky: (() -> Void)?
    private var onOpenMainWindow: (() -> Void)?
    private var onOpenSettings: (() -> Void)?

    init(store: TaskStore) {
        self.store = store
        super.init()
    }

    func start(
        onOpenSticky: @escaping () -> Void,
        onOpenMainWindow: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void
    ) {
        self.onOpenSticky = onOpenSticky
        self.onOpenMainWindow = onOpenMainWindow
        self.onOpenSettings = onOpenSettings

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.autoenablesItems = false

        let openSticky = NSMenuItem(title: "打开便签", action: #selector(openStickyClicked), keyEquivalent: "")
        openSticky.target = self
        openSticky.isEnabled = true
        menu.addItem(openSticky)

        let openMain = NSMenuItem(title: "打开主窗口", action: #selector(openMainClicked), keyEquivalent: "")
        openMain.target = self
        openMain.isEnabled = true
        menu.addItem(openMain)

        let settings = NSMenuItem(title: "设置…", action: #selector(settingsClicked), keyEquivalent: ",")
        settings.target = self
        settings.isEnabled = true
        menu.addItem(settings)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出今日签", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)

        item.menu = menu
        updateTitle(item)
        statusItem = item

        cancellable = store.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let item = self?.statusItem else { return }
                self?.updateTitle(item)
            }
    }

    private func updateTitle(_ item: NSStatusItem) {
        let today = store.todayTasks.count
        let overdue = store.overdueCount
        let title = overdue > 0 ? "\(today) · \(overdue) 滞留" : "\(today)"
        let attributed = NSAttributedString(
            string: title,
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium),
                .foregroundColor: overdue > 0 ? NSColor.systemOrange : NSColor.labelColor,
            ]
        )
        item.button?.attributedTitle = attributed
        item.button?.toolTip = overdue > 0
            ? "今日 \(today) 项，滞留 \(overdue) 项"
            : "今日 \(today) 项待办"
    }

    @objc private func openStickyClicked() {
        onOpenSticky?()
    }

    @objc private func openMainClicked() {
        onOpenMainWindow?()
    }

    @objc private func settingsClicked() {
        onOpenSettings?()
    }
}
