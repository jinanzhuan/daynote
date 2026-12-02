import XCTest
@testable import TodayNote

final class TaskClassificationTests: XCTestCase {
    private let calendar = Calendar.current

    private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    // MARK: - 分类

    func testCategoryBoundaries() {
        let now = day(2026, 10, 29, hour: 15)
        XCTAssertEqual(
            TaskClassification.category(isCompleted: false, plannedDate: day(2026, 10, 29), now: now),
            .today
        )
        XCTAssertEqual(
            TaskClassification.category(isCompleted: false, plannedDate: day(2026, 10, 28), now: now),
            .overdue
        )
        XCTAssertEqual(
            TaskClassification.category(isCompleted: false, plannedDate: day(2026, 10, 30), now: now),
            .future
        )
        // 已完成不参与今日 / 历史 / 未来分类。
        XCTAssertEqual(
            TaskClassification.category(isCompleted: true, plannedDate: day(2026, 10, 1), now: now),
            .completed
        )
    }

    func testCategoryIgnoresTimeOfDay() {
        let now = day(2026, 10, 29, hour: 23)
        XCTAssertEqual(
            TaskClassification.category(isCompleted: false, plannedDate: day(2026, 10, 29, hour: 0), now: now),
            .today
        )
    }

    // MARK: - 滞留天数

    func testOverdueDaysMatchesREADMEExample() {
        // README 示例：10月29日显示“滞留 5 天”的任务计划于 10月24日。
        let now = day(2026, 10, 29, hour: 10)
        XCTAssertEqual(TaskClassification.overdueDays(plannedDate: day(2026, 10, 24), now: now), 5)
        XCTAssertEqual(TaskClassification.overdueDays(plannedDate: day(2026, 10, 28), now: now), 1)
        XCTAssertEqual(TaskClassification.overdueDays(plannedDate: day(2026, 10, 29), now: now), 0)
        // 未来任务不产生滞留天数。
        XCTAssertEqual(TaskClassification.overdueDays(plannedDate: day(2026, 10, 30), now: now), 0)
    }

    func testOverdueDaysAcrossMonthBoundary() {
        let now = day(2026, 11, 2, hour: 0)
        XCTAssertEqual(TaskClassification.overdueDays(plannedDate: day(2026, 10, 29), now: now), 4)
    }

    func testOverdueDaysAcrossYearBoundary() {
        let now = day(2027, 1, 2, hour: 12)
        XCTAssertEqual(TaskClassification.overdueDays(plannedDate: day(2026, 12, 30), now: now), 3)
    }

    // MARK: - 排序

    func testOverdueSortPlannedDateFirst() {
        let a = TaskItem(title: "最早", plannedDate: day(2026, 10, 20), createdAt: day(2026, 10, 29))
        let b = TaskItem(title: "中间", plannedDate: day(2026, 10, 25), createdAt: day(2026, 10, 20))
        let c = TaskItem(title: "最近", plannedDate: day(2026, 10, 28), createdAt: day(2026, 10, 19))
        let sorted = [c, a, b].sortedByPlanOrder()
        XCTAssertEqual(sorted.map(\.title), ["最早", "中间", "最近"])
    }

    func testOverdueSortFallsBackToSortOrderThenCreatedAt() {
        let first = TaskItem(title: "同日第一", plannedDate: day(2026, 10, 25), createdAt: day(2026, 10, 26), sortOrder: 0)
        let second = TaskItem(title: "同日第二", plannedDate: day(2026, 10, 25), createdAt: day(2026, 10, 20), sortOrder: 1)
        // 创建时间更晚但 sortOrder 更小，sortOrder 优先。
        XCTAssertEqual([second, first].sortedByPlanOrder().map(\.title), ["同日第一", "同日第二"])

        let noOrderA = TaskItem(title: "先创建", plannedDate: day(2026, 10, 25), createdAt: day(2026, 10, 21), sortOrder: 0)
        let noOrderB = TaskItem(title: "后创建", plannedDate: day(2026, 10, 25), createdAt: day(2026, 10, 22), sortOrder: 0)
        // sortOrder 相同时按创建时间正序。
        XCTAssertEqual([noOrderB, noOrderA].sortedByPlanOrder().map(\.title), ["先创建", "后创建"])
    }

    func testCompletedSortByCompletedAtDesc() {
        let older = TaskItem(title: "较早完成", plannedDate: day(2026, 10, 20), createdAt: day(2026, 10, 20))
        older.completedAt = day(2026, 10, 27)
        let newer = TaskItem(title: "最近完成", plannedDate: day(2026, 10, 21), createdAt: day(2026, 10, 21))
        newer.completedAt = day(2026, 10, 28)
        let missing = TaskItem(title: "缺少完成时间", plannedDate: day(2026, 10, 22), createdAt: day(2026, 10, 22))
        let sorted = [older, missing, newer].sortedForCompleted()
        XCTAssertEqual(sorted.map(\.title), ["最近完成", "较早完成", "缺少完成时间"])
    }
}
