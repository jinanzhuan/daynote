import SwiftUI

/// 便签中的今日任务行：点击圆圈完成任务，点击文字打开主窗口。
/// 今日任务是当前重点，字号与字重都比历史项略强。
struct TaskRowView: View {
    let task: TaskItem
    var onComplete: () -> Void
    var onOpen: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onComplete) {
                Image(systemName: "circle")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.accentColor.opacity(0.75))
            }
            .buttonStyle(.plain)
            .help("完成任务")

            Button(action: onOpen) {
                Text(task.title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(Color(nsColor: .labelColor))
                    .lineLimit(1)
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.plain)

            Spacer(minLength: 4)
        }
        .padding(.vertical, 2.5)
    }
}

/// 历史未完成行：琥珀侧线 + “滞留 N 天”标签。
struct OverdueTaskRow: View {
    let task: TaskItem
    let overdueDays: Int
    var onComplete: () -> Void
    var onOpen: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(Color.amberAccent)
                .frame(width: 3)
                .clipShape(Capsule())
            HStack(spacing: 8) {
                Button(action: onComplete) {
                    Image(systemName: "circle")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.amberAccent)
                }
                .buttonStyle(.plain)
                .help("完成任务")

                Button(action: onOpen) {
                    Text(task.title)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Color(nsColor: .secondaryLabelColor))
                        .lineLimit(1)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 4)

                Text("滞留 \(overdueDays) 天")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.amberAccent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.amberAccent.opacity(0.12), in: Capsule())
            }
            .padding(.leading, 10)
            .padding(.vertical, 2)
        }
        .padding(.vertical, 1)
    }
}
