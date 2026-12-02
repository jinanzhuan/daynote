import SwiftUI
import ServiceManagement

/// 设置窗口：悬浮行为、外观、开机启动、快捷键与每日提醒。
struct SettingsView: View {
    @AppStorage("sticky.floatingEnabled") private var floatingEnabled = true
    @AppStorage("sticky.opacity") private var opacity = 0.95
    @AppStorage("appearance.mode") private var appearanceMode = 0
    @AppStorage("hotkey.enabled") private var hotkeyEnabled = true
    @AppStorage("reminder.enabled") private var reminderEnabled = false
    @AppStorage("launchAtLogin.enabled") private var launchAtLoginEnabled = false
    @AppStorage("reminder.hour") private var reminderHour = 9
    @AppStorage("reminder.minute") private var reminderMinute = 30
    @AppStorage("mini.mascot") private var mascotRaw = MascotStyle.defaultValue.rawValue
    @AppStorage("mini.bounceEnabled") private var bounceEnabled = true
    @AppStorage("sticky.miniSize") private var miniSizeRaw = MiniIconSize.small.rawValue
    @AppStorage("sticky.snapToEdge") private var snapToEdge = true
    @AppStorage("sticky.hoverInteraction") private var hoverInteraction = true

    private var mascot: MascotStyle {
        MascotStyle(rawValue: mascotRaw) ?? MascotStyle.defaultValue
    }

    @State private var reminderTime = Date()
    @State private var loadedReminderTime = false
    @State private var customMascots: [CustomMascot] = []
    private static let mascotListRefreshTimer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()
    @State private var showAddURLAlert = false
    @State private var imageURLText = ""
    @State private var imageNameText = ""
    @State private var addURLMessage: String?
    @State private var isDownloadingImage = false
    @State private var showWallhavenSearch = false
    @State private var isRemovingBackground = false

    var body: some View {
        Form {
            Section("桌面便签") {
                Toggle("始终悬浮在桌面上", isOn: $floatingEnabled)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("透明度")
                        Spacer()
                        Text("\(Int(opacity * 100))%")
                            .foregroundStyle(.secondary)
                            .font(.callout)
                    }
                    Slider(value: $opacity, in: 0.4...1.0)
                }
            }
            Section("外观") {
                Picker("外观", selection: $appearanceMode) {
                    Text("跟随系统").tag(0)
                    Text("浅色").tag(1)
                    Text("深色").tag(2)
                }
                .pickerStyle(.segmented)
            }
            Section("快速添加") {
                Toggle("全局快捷键 ⌃⌥Space 唤起便签", isOn: $hotkeyEnabled)
            }
            Section("提醒") {
                Toggle("每日提醒未完成事项", isOn: $reminderEnabled)
                    .onChange(of: reminderEnabled) { _, enabled in
                        NotificationCenter.default.post(
                            name: .todayNoteReminderChanged,
                            object: nil
                        )
                    }
                if reminderEnabled {
                    DatePicker("提醒时间", selection: $reminderTime, displayedComponents: .hourAndMinute)
                        .onChange(of: reminderTime) { _, newValue in
                            let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                            reminderHour = components.hour ?? 9
                            reminderMinute = components.minute ?? 30
                            NotificationCenter.default.post(
                                name: .todayNoteReminderChanged,
                                object: nil
                            )
                        }
                }
            }
            Section("便签图标") {
                Picker("形象", selection: $mascotRaw) {
                    ForEach(MascotGroup.allCases) { group in
                        Section(group.displayName) {
                            ForEach(group.mascots) { style in
                                Text(style.displayName).tag(style.rawValue)
                            }
                        }
                    }
                    if !customMascots.isEmpty {
                        Section("自定义形象") {
                            ForEach(customMascots) { custom in
                                Text(custom.displayName).tag(CustomMascot.selectionKey(for: custom))
                            }
                        }
                    }
                }
                Picker("图标尺寸", selection: $miniSizeRaw) {
                    ForEach(MiniIconSize.allCases) { size in
                        Text(size.displayName).tag(size.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                Toggle("待机动作与提醒动画", isOn: $bounceEnabled)
                Toggle("拖动后自动贴边", isOn: $snapToEdge)
                Toggle("鼠标悬浮时眼神跟随与互动", isOn: $hoverInteraction)
                Button("打开形象素材文件夹…") {
                    NSWorkspace.shared.open(CustomMascotStore.directory)
                }
                Button("将 JPG 形象转为透明背景") {
                    Task { await removeBackgrounds() }
                }
                .disabled(isRemovingBackground || !customMascots.contains {
                    ["jpg", "jpeg"].contains($0.url.pathExtension.lowercased())
                })
                Button("从图片链接添加…") {
                    imageURLText = ""
                    imageNameText = ""
                    showAddURLAlert = true
                }
                .disabled(isDownloadingImage)
                Button("搜索动漫壁纸（wallhaven）…") {
                    showWallhavenSearch = true
                }
                Button("浏览可自由使用的图片（Openverse）…") {
                    if let url = URL(string: "https://openverse.org/search/?q=anime") {
                        NSWorkspace.shared.open(url)
                    }
                }
                Text("把角色的 PNG 立绘或 GIF / APNG 动画放入素材文件夹，或在浏览器复制图片地址后用「从图片链接添加」。同名 JSON 可配置台词（speech）与缩放（scale）。素材请自备，仅本地自用。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Text("\(mascot.displayName)会伸懒腰、吃东西、打盹；今日有待办时会做剧烈动作并喊出经典台词。右上角数字为今日未完成数，底部小圆点表示仍有滞留事项。\n当前形象特色：\(mascot.traitDescription)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Section("通用") {
                Toggle("登录时启动今日签", isOn: $launchAtLoginEnabled)
                    .onChange(of: launchAtLoginEnabled) { _, enabled in
                        applyLaunchAtLogin(enabled)
                    }
            }
        }
        .formStyle(.grouped)
        .padding(16)
        .frame(width: 420)
        .alert("从图片链接添加形象", isPresented: $showAddURLAlert) {
            TextField("图片地址（浏览器右键复制图片链接）", text: $imageURLText)
            TextField("名称（可选）", text: $imageNameText)
            Button("下载") {
                Task { await downloadImageFromURL() }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("支持 PNG / GIF（GIF 动画会自动播放）。请使用你有权使用的素材。")
        }
        .sheet(isPresented: $showWallhavenSearch) {
            WallhavenSearchSheet(onPicked: { key in
                mascotRaw = key
                loadCustomMascots()
            })
        }
        .alert("提示", isPresented: Binding(
            get: { addURLMessage != nil },
            set: { if !$0 { addURLMessage = nil } }
        )) {
            Button("好") { addURLMessage = nil }
        } message: {
            Text(addURLMessage ?? "")
        }
        .onAppear {
            loadReminderTime()
            loadCustomMascots()
        }
        .onReceive(Self.mascotListRefreshTimer) { _ in
            loadCustomMascots()   // 拷贝新文件进素材文件夹后 2 秒内自动出现在列表
        }
    }

    private func loadCustomMascots() {
        customMascots = CustomMascotStore.scan()
    }

    private func removeBackgrounds() async {
        isRemovingBackground = true
        defer { isRemovingBackground = false }
        var converted = 0
        var failures: [String] = []
        for mascot in customMascots
        where ["jpg", "jpeg"].contains(mascot.url.pathExtension.lowercased()) {
            do {
                let transparent = try await MascotBackgroundRemoval.removeBackground(for: mascot)
                if mascotRaw == CustomMascot.selectionKey(for: mascot) {
                    mascotRaw = CustomMascot.selectionKey(for: transparent)
                }
                converted += 1
            } catch {
                failures.append("\(mascot.displayName)：\(error.localizedDescription)")
            }
        }
        loadCustomMascots()
        if failures.isEmpty {
            addURLMessage = "转换完成，已生成 \(converted) 个透明背景形象。"
        } else {
            addURLMessage = "完成 \(converted) 个，失败：\n" + failures.joined(separator: "\n")
        }
    }

    private func downloadImageFromURL() async {
        let trimmedURL = imageURLText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL), url.scheme == "http" || url.scheme == "https" else {
            addURLMessage = "请输入有效的 http(s) 图片地址。"
            return
        }
        isDownloadingImage = true
        defer { isDownloadingImage = false }
        do {
            let mascot = try await CustomMascotStore.addFromURL(url, preferredName: imageNameText)
            loadCustomMascots()
            mascotRaw = CustomMascot.selectionKey(for: mascot)
            addURLMessage = "已添加形象「\(mascot.displayName)」并切换使用。"
        } catch {
            addURLMessage = error.localizedDescription
        }
    }

    private func loadReminderTime() {
        guard !loadedReminderTime else { return }
        loadedReminderTime = true
        var components = DateComponents()
        components.hour = reminderHour
        components.minute = reminderMinute
        reminderTime = Calendar.current.date(from: components) ?? Date()
    }

    private func applyLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("TodayNote: 开机启动设置失败：\(error)")
            // 回滚到系统真实状态。
            launchAtLoginEnabled = SMAppService.mainApp.status == .enabled
        }
    }
}

extension Notification.Name {
    static let todayNoteReminderChanged = Notification.Name("todayNoteReminderChanged")
}
