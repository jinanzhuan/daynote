import SwiftUI

/// 展开状态的桌面便签。
struct StickyNoteView: View {
    @ObservedObject var state: StickyState
    @ObservedObject private var store: TaskStore
    @FocusState private var quickAddFocused: Bool
    @State private var isDragging = false

    init(state: StickyState) {
        self.state = state
        self.store = state.store
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .background(Color(nsColor: .windowBackgroundColor))
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    overdueSection
                    todaySection
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 12)
            }
            footer
                .background(Color(nsColor: .windowBackgroundColor))
        }
        // 关键：不忽略安全区。窗口使用 fullSizeContentView，系统会把标题栏高度
        // 作为安全区插入量传入，SwiftUI 内容因此从标题栏下方开始，
        // 滚动内容不会穿到标题栏区域被压住。
        .appAppearance()
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("今日签")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color(nsColor: .labelColor))
            Text(store.now, formatter: Formatting.stickyHeaderDate)
                .font(.system(size: 11.5))
                .foregroundStyle(Color(nsColor: .secondaryLabelColor))
            Spacer()
            Button {
                state.showQuickAdd()
            } label: {
                Image(systemName: "plus.circle")
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("添加今日任务")

            Button {
                state.onCollapse?()
            } label: {
                Image(systemName: "minus.circle")
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("收起为悬浮图标")
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
        // 标题栏拖动便签（空白区域，避开按钮）。
        .background(
            Color.clear
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 2)
                        .onChanged { value in
                            if !isDragging { isDragging = true; state.onDragBegan?() }
                            state.onDragChanged?(value.translation)
                        }
                        .onEnded { _ in
                            isDragging = false
                            state.onDragEnded?()
                        }
                )
        )
    }

    @ViewBuilder
    private var overdueSection: some View {
        if !state.overdueAll.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                sectionTitle("此前待办 · \(state.overdueAll.count)", color: .amberAccent)
                if state.isHistoryExpanded {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(state.overdueAll) { task in
                                OverdueTaskRow(
                                    task: task,
                                    overdueDays: state.overdueDays(for: task),
                                    onComplete: { state.complete(task) },
                                    onOpen: { state.openTask(task) }
                                )
                            }
                        }
                        .padding(.trailing, 4)
                    }
                    .frame(height: min(CGFloat(state.overdueAll.count) * 30 + 6, 200))
                    Button("收起") {
                        state.isHistoryExpanded = false
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                } else {
                    ForEach(state.overduePreview) { task in
                        OverdueTaskRow(
                            task: task,
                            overdueDays: state.overdueDays(for: task),
                            onComplete: { state.complete(task) },
                            onOpen: { state.openTask(task) }
                        )
                    }
                    if state.hiddenOverdueCount > 0 {
                        Button("更多 \(state.hiddenOverdueCount) 项 ›") {
                            state.isHistoryExpanded = true
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.amberAccent)
                    }
                }
            }
        }
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            todayHeader
            if state.todayTasks.isEmpty && !state.isQuickAddVisible {
                Text("今日没有待办，点击 + 添加")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)
            }
            ForEach(state.todayTasks) { task in
                TaskRowView(
                    task: task,
                    onComplete: { state.complete(task) },
                    onOpen: { state.openTask(task) }
                )
            }
            if state.isQuickAddVisible {
                quickAddField
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        // 今日区块用淡强调色托底，形成"当前重点"的视觉层级。
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.accentColor.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color.accentColor.opacity(0.18), lineWidth: 0.8)
                )
        )
    }

    /// 今日标题：加粗、放大、高对比，并用实心计数徽标强调。
    private var todayHeader: some View {
        HStack(spacing: 6) {
            Text("今日")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color(nsColor: .labelColor))
            Text("\(state.todayTasks.count)")
                .font(.system(size: 10, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.horizontal, 5)
                .padding(.vertical, 1.5)
                .background(Capsule().fill(Color.accentColor))
            Spacer(minLength: 0)
        }
    }

    private var quickAddField: some View {
        HStack(spacing: 8) {
            Image(systemName: "circle.dashed")
                .font(.system(size: 14))
                .foregroundStyle(.tertiary)
            TextField("输入任务，回车添加", text: $state.quickAddText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($quickAddFocused)
                .onSubmit { state.submitQuickAdd() }
                .onExitCommand { state.cancelQuickAdd() }
        }
        .padding(6)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
        .onAppear { quickAddFocused = true }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Spacer()
            Text("\(state.incompleteCount) 项待办")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Button("查看全部") {
                state.openMainWindow()
            }
            .buttonStyle(.link)
            .font(.system(size: 11))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private func sectionTitle(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(color)
    }
}
