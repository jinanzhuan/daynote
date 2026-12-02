import AppKit
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var store: TaskStore!
    private var mainWindow: MainWindowController!
    private var stickyPanel: StickyPanelController!
    private var localAPIServer: LocalAPIServer!
    private var statusItem: StatusItemController!
    private var reminderService: ReminderService!
    private var hotKey = GlobalHotKey()
    private var settingsCancellable: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 素材文件夹中缺失的官方气质立绘（矢量重绘）在此生成。
        PortraitGenerator.ensureDefaultPortraitsRendered(into: CustomMascotStore.directory)
        store = TaskStore()
        mainWindow = MainWindowController(store: store)
        stickyPanel = StickyPanelController(store: store) { [weak self] taskID in
            self?.mainWindow.open(taskID: taskID)
        }
        applyPanelSettings()
        observePanelSettings()

        // 本地 MCP/HTTP 接口：127.0.0.1 + 随机令牌，供 DSH、Codex 等工具读写任务。
        // 测试宿主环境下跳过，避免 Keychain / 监听影响测试运行。
        #if DEBUG
        let runningTests = NSClassFromString("XCTestCase") != nil
        #else
        let runningTests = false
        #endif
        if !runningTests {
            localAPIServer = LocalAPIServer(store: store)
            localAPIServer.start()

            statusItem = StatusItemController(store: store)
            statusItem.start(
                onOpenSticky: { [weak self] in
                    self?.stickyPanel.showForQuickAdd()
                },
                onOpenMainWindow: { [weak self] in
                    self?.mainWindow.open()
                },
                onOpenSettings: {
                    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                }
            )

            reminderService = ReminderService(store: store) { [weak self] in
                self?.mainWindow.open()
            }
            applyReminderSettings()

            applyHotKeySettings()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// 点击 Dock 图标时打开主窗口；悬浮便签常驻不受影响。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            mainWindow?.open()
        }
        return true
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    // MARK: - 设置应用

    private func observePanelSettings() {
        settingsCancellable = NotificationCenter.default
            .publisher(for: UserDefaults.didChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.applyPanelSettings()
                self?.applyHotKeySettings()
                self?.applyReminderSettings()
                self?.stickyPanel?.applyMiniSize()
            }
    }

    private func applyPanelSettings() {
        let defaults = UserDefaults.standard
        let floating = defaults.object(forKey: "sticky.floatingEnabled") as? Bool ?? true
        let opacity = defaults.object(forKey: "sticky.opacity") as? Double ?? 0.95
        stickyPanel?.applyFloating(floating)
        stickyPanel?.applyOpacity(opacity)
    }

    private func applyHotKeySettings() {
        let enabled = UserDefaults.standard.object(forKey: "hotkey.enabled") as? Bool ?? true
        if enabled {
            hotKey.register { [weak self] in
                self?.stickyPanel.showForQuickAdd()
            }
        } else {
            hotKey.unregister()
        }
    }

    private func applyReminderSettings() {
        guard let reminderService else { return }
        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: "reminder.enabled") as? Bool ?? false
        let hour = defaults.object(forKey: "reminder.hour") as? Int ?? 9
        let minute = defaults.object(forKey: "reminder.minute") as? Int ?? 30
        if enabled {
            Task { [weak self] in
                let granted = await self?.reminderService.enable(hour: hour, minute: minute) ?? false
                if granted == false {
                    // 授权被拒：关闭开关，避免反复请求。
                    UserDefaults.standard.set(false, forKey: "reminder.enabled")
                }
            }
        } else {
            reminderService.disable()
        }
    }
}
