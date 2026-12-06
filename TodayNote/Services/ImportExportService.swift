import AppKit
import Foundation
import UniformTypeIdentifiers

/// JSON / Markdown 导入导出，用于备份和迁移。
@MainActor
enum ImportExportService {
    // MARK: - 数据结构

    struct TaskExport: Codable {
        let id: UUID
        let title: String
        let notes: String
        let plannedDate: String
        /// 可缺省：旧版导出文件没有截止日，解码时按 nil 处理。
        let dueDate: String?
        let isCompleted: Bool
        /// 可缺省：旧版导出文件没有结局字段。
        let outcome: String?
        let outcomeNote: String?
        let cancelledAt: String?
        let createdAt: String
        let completedAt: String?
        let sortOrder: Int
        let source: String
    }

    struct ExportFile: Codable {
        let exportedAt: String
        let app: String
        let tasks: [TaskExport]
    }

    /// 解析后的待导入任务。
    struct ParsedTask {
        let title: String
        let notes: String
        let plannedDate: Date
        var dueDate: Date? = nil
        let isCompleted: Bool
        var outcome: TaskOutcome? = nil
        var outcomeNote: String? = nil
        var cancelledAt: Date? = nil
        let source: TaskSource
    }

    // MARK: - 导出

    static func exportJSON(store: TaskStore) -> Data? {
        let exports = store.tasks.map { task -> TaskExport in
            TaskExport(
                id: task.id,
                title: task.title,
                notes: task.notes,
                plannedDate: Formatting.isoDayLocal.string(from: task.plannedDate),
                dueDate: task.dueDate.map { Formatting.isoDayLocal.string(from: $0) },
                isCompleted: task.isCompleted,
                outcome: task.outcome?.rawValue,
                outcomeNote: task.outcomeNote,
                cancelledAt: task.cancelledAt.map { Formatting.isoTimestamp.string(from: $0) },
                createdAt: Formatting.isoTimestamp.string(from: task.createdAt),
                completedAt: task.completedAt.map { Formatting.isoTimestamp.string(from: $0) },
                sortOrder: task.sortOrder,
                source: task.sourceRaw
            )
        }
        let file = ExportFile(
            exportedAt: Formatting.isoTimestamp.string(from: Date()),
            app: "TodayNote",
            tasks: exports
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(file)
    }

    static func exportMarkdown(store: TaskStore) -> String {
        let tasks = store.tasks
        var lines: [String] = []
        lines.append("# 今日签导出 · \(Formatting.isoDayLocal.string(from: Date()))")
        lines.append("")

        let groups = Dictionary(grouping: tasks) { task -> String in
            Formatting.isoDayLocal.string(from: task.plannedDate)
        }
        for day in groups.keys.sorted() {
            lines.append("## \(day)")
            let dayTasks = (groups[day] ?? []).sorted { $0.sortOrder < $1.sortOrder }
            for task in dayTasks {
                let marker = task.isCompleted ? "x" : " "
                var line = "- [\(marker)] \(task.title)"
                if let due = task.dueDate {
                    line += " ~\(Formatting.isoDayLocal.string(from: due))"
                }
                lines.append(line)
                if !task.notes.isEmpty {
                    lines.append("  > \(task.notes.replacingOccurrences(of: "\n", with: " "))")
                }
            }
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - 导入

    static func importJSON(_ data: Data, now: Date = Date()) -> [ParsedTask] {
        guard let file = try? JSONDecoder().decode(ExportFile.self, from: data) else { return [] }
        return file.tasks.compactMap { task in
            guard let plannedDate = Formatting.parseISODate(task.plannedDate) else { return nil }
            return ParsedTask(
                title: task.title,
                notes: task.notes,
                plannedDate: plannedDate,
                dueDate: task.dueDate.flatMap(Formatting.parseISODate),
                isCompleted: task.isCompleted,
                outcome: task.outcome.flatMap(TaskOutcome.init(rawValue:)),
                outcomeNote: task.outcomeNote,
                cancelledAt: task.cancelledAt.flatMap(Formatting.parseTimestamp),
                source: TaskSource(rawValue: task.source) ?? .manual
            )
        }
    }

    /// Markdown 约定：
    /// - `## yyyy-MM-dd` 开启日期分组（可省略，缺省为导入当天）
    /// - `- [ ] 标题` / `- [x] 标题` 为任务，标题内可带 `@yyyy-MM-dd` 覆盖分组日期
    /// - 标题内可带 `~yyyy-MM-dd` 设置截止日期（跨天任务）
    /// - `  > 备注` 为上一个任务的备注
    static func importMarkdown(_ text: String, now: Date = Date()) -> [ParsedTask] {
        var tasks: [ParsedTask] = []
        var currentDate = TaskClassification.plannedDay(of: now)

        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)

            if line.hasPrefix("##"), let day = Formatting.parseFlexibleDate(String(line.dropFirst(2))) {
                currentDate = day
                continue
            }
            if line.hasPrefix("- [") {
                let markerIndex = line.index(line.startIndex, offsetBy: 3)
                let isCompleted = markerIndex < line.endIndex && line[markerIndex] == "x"
                guard let titleStart = line.range(of: "]") else { continue }
                var title = String(line[titleStart.upperBound...]).trimmingCharacters(in: .whitespaces)
                guard !title.isEmpty else { continue }

                // 标题内 @yyyy-MM-dd 覆盖计划日期。
                var plannedDate = currentDate
                if let match = title.range(of: "@\\d{4}-\\d{2}-\\d{2}", options: .regularExpression) {
                    if let parsed = Formatting.parseISODate(String(title[match].dropFirst())) {
                        plannedDate = parsed
                    }
                    title = title.replacingOccurrences(of: String(title[match]), with: "")
                        .trimmingCharacters(in: .whitespaces)
                }
                // 标题内 ~yyyy-MM-dd 设置截止日期。
                var dueDate: Date? = nil
                if let match = title.range(of: "~\\d{4}-\\d{2}-\\d{2}", options: .regularExpression) {
                    dueDate = Formatting.parseISODate(String(title[title.index(after: match.lowerBound)..<match.upperBound]))
                    title = title.replacingOccurrences(of: String(title[match]), with: "")
                        .trimmingCharacters(in: .whitespaces)
                }
                tasks.append(ParsedTask(
                    title: title,
                    notes: "",
                    plannedDate: plannedDate,
                    dueDate: dueDate,
                    isCompleted: isCompleted,
                    source: .manual
                ))
                continue
            }
            if line.hasPrefix(">"), !tasks.isEmpty {
                let note = String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
                let last = tasks.removeLast()
                tasks.append(ParsedTask(
                    title: last.title,
                    notes: note,
                    plannedDate: last.plannedDate,
                    dueDate: last.dueDate,
                    isCompleted: last.isCompleted,
                    source: last.source
                ))
            }
        }
        return tasks
    }

    // MARK: - 文件面板

    @discardableResult
    static func runExportJSON(store: TaskStore) -> Bool {
        guard let data = exportJSON(store: store) else { return false }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "今日签导出-\(Formatting.isoDayLocal.string(from: Date())).json"
        panel.canCreateDirectories = true
        let response = panel.runModal()
        guard response == .OK, let url = panel.url else { return false }
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            NSLog("TodayNote: JSON 导出失败：\(error)")
            return false
        }
    }

    @discardableResult
    static func runExportMarkdown(store: TaskStore) -> Bool {
        let text = exportMarkdown(store: store)
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "今日签导出-\(Formatting.isoDayLocal.string(from: Date())).md"
        panel.canCreateDirectories = true
        let response = panel.runModal()
        guard response == .OK, let url = panel.url else { return false }
        do {
            try Data(text.utf8).write(to: url, options: .atomic)
            return true
        } catch {
            NSLog("TodayNote: Markdown 导出失败：\(error)")
            return false
        }
    }

    /// 返回导入的任务数量；解析失败返回 nil。
    static func runImport(store: TaskStore, asOf now: Date = Date()) -> Int? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json, .plainText, UTType(filenameExtension: "md") ?? .plainText]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        let response = panel.runModal()
        guard response == .OK, let url = panel.url else { return nil }

        guard let data = try? Data(contentsOf: url) else { return nil }
        let parsed: [ParsedTask]
        if url.pathExtension.lowercased() == "json",
           (try? JSONDecoder().decode(ExportFile.self, from: data)) != nil {
            parsed = importJSON(data, now: now)
        } else if let text = String(data: data, encoding: .utf8),
                  let file = try? JSONDecoder().decode(ExportFile.self, from: data) {
            parsed = importJSONFile(file, now: now) ?? importMarkdown(text, now: now)
        } else if let text = String(data: data, encoding: .utf8) {
            parsed = importMarkdown(text, now: now)
        } else {
            return nil
        }
        return store.importTasks(parsed)
    }

    private static func importJSONFile(_ file: ExportFile, now: Date) -> [ParsedTask]? {
        let tasks = file.tasks.compactMap { task -> ParsedTask? in
            guard let plannedDate = Formatting.parseISODate(task.plannedDate) else { return nil }
            return ParsedTask(
                title: task.title,
                notes: task.notes,
                plannedDate: plannedDate,
                dueDate: task.dueDate.flatMap(Formatting.parseISODate),
                isCompleted: task.isCompleted,
                outcome: task.outcome.flatMap(TaskOutcome.init(rawValue:)),
                outcomeNote: task.outcomeNote,
                cancelledAt: task.cancelledAt.flatMap(Formatting.parseTimestamp),
                source: TaskSource(rawValue: task.source) ?? .manual
            )
        }
        return tasks.isEmpty ? nil : tasks
    }
}
