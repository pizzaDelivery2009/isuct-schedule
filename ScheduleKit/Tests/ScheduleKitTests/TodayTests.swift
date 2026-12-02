import XCTest
@testable import ScheduleKit

final class TodayTests: XCTestCase {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    func test_lessonHappensOnMidRangeDate() {
        let lesson = makeLesson(weekday: 2)
        XCTAssertTrue(lesson.happens(on: date(2026, 9, 15), calendar: calendar))
    }

    func test_lessonDoesNotHappenBeforeFrom() {
        let lesson = makeLesson(weekday: 1)
        XCTAssertFalse(lesson.happens(on: date(2026, 8, 31), calendar: calendar))
    }

    func test_lessonDoesNotHappenAfterTo() {
        let lesson = makeLesson(weekday: 2, to: date(2026, 12, 29))
        XCTAssertTrue(lesson.happens(on: date(2026, 12, 29, 23), calendar: calendar))
        XCTAssertFalse(lesson.happens(on: date(2027, 1, 5), calendar: calendar))
    }

    func test_weekdayMustMatch() {
        let lesson = makeLesson(weekday: 2)
        XCTAssertFalse(lesson.happens(on: date(2026, 9, 16), calendar: calendar))
    }

    @MainActor
    func test_todayListSortedByStartTime() async {
        let suiteName = "ScheduleStoreTests.\(UUID().uuidString)"
        let storage = UserDefaults(suiteName: suiteName)!
        defer { storage.removePersistentDomain(forName: suiteName) }
        let group = Group(id: 1, name: "2/25")
        let late = makeLesson(weekday: 2, hour: 13)
        let early = makeLesson(weekday: 2, hour: 8)
        let store = ScheduleStore(storage: storage) { _ in ScheduleData(lessons: [late, early]) }
        store.add(group)
        await store.refresh()

        let today = store.lessonsToday(for: group.id, date: date(2026, 9, 15))
        XCTAssertEqual(today.map(\.starts), [early.starts, late.starts])
    }

    @MainActor
    func test_groupsSelectionAndLessonsPersist() async {
        let suiteName = "ScheduleStoreTests.\(UUID().uuidString)"
        let storage = UserDefaults(suiteName: suiteName)!
        defer { storage.removePersistentDomain(forName: suiteName) }
        let group = Group(id: 1, name: "2/25")
        let lesson = makeLesson(weekday: 2)

        let store = ScheduleStore(storage: storage) { _ in ScheduleData(lessons: [lesson]) }
        store.add(group)
        store.select(group)
        await store.refresh()

        let restored = ScheduleStore(storage: storage)
        XCTAssertEqual(restored.groups, [group])
        XCTAssertEqual(restored.selectedGroupID, group.id)
        XCTAssertEqual(restored.lessons[group.id]?.map(\.id), [lesson.id])
        XCTAssertEqual(restored.lessons[group.id]?.first?.starts, lesson.starts)

        restored.remove(group)
        let empty = ScheduleStore(storage: storage)
        XCTAssertEqual(empty.groups, [])
        XCTAssertNil(empty.selectedGroupID)
        XCTAssertEqual(empty.lessons, [:])
    }

    @MainActor
    func test_selectAndRefreshLoadsSelectedGroup() async {
        let suiteName = "ScheduleStoreTests.\(UUID().uuidString)"
        let storage = UserDefaults(suiteName: suiteName)!
        defer { storage.removePersistentDomain(forName: suiteName) }
        let group = Group(id: 1, name: "2/25")
        let lesson = makeLesson(weekday: 2)
        let store = ScheduleStore(storage: storage) { _ in ScheduleData(lessons: [lesson]) }
        store.add(group)

        await store.selectAndRefresh(group)

        XCTAssertEqual(store.selectedGroupID, group.id)
        XCTAssertEqual(store.lessons[group.id], [lesson])
    }

    @MainActor
    func test_refreshFailureKeepsCache() async {
        struct TestError: Error {}
        let suiteName = "ScheduleStoreTests.\(UUID().uuidString)"
        let storage = UserDefaults(suiteName: suiteName)!
        defer { storage.removePersistentDomain(forName: suiteName) }
        let group = Group(id: 1, name: "2/25")
        let lesson = makeLesson(weekday: 2)
        let store = ScheduleStore(storage: storage) { _ in ScheduleData(lessons: [lesson]) }
        store.add(group)
        await store.refresh()

        let failing = ScheduleStore(storage: storage) { _ in throw TestError() }
        await failing.refresh()
        XCTAssertEqual(failing.lessons[group.id], [lesson])
        XCTAssertNotNil(failing.lastError)
    }

    @MainActor
    func test_todayFiltersByAlternatingWeek() async {
        let suiteName = "ScheduleStoreTests.\(UUID().uuidString)"
        let storage = UserDefaults(suiteName: suiteName)!
        defer { storage.removePersistentDomain(forName: suiteName) }
        let group = Group(id: 1, name: "2/25")
        let first = makeLesson(week: 1, weekday: 2, title: "Неделя 1", from: date(2026, 9, 1))
        let second = makeLesson(week: 2, weekday: 2, title: "Неделя 2", from: date(2026, 9, 8))
        let store = ScheduleStore(storage: storage) { _ in ScheduleData(lessons: [first, second]) }
        store.add(group)
        await store.refresh()

        XCTAssertEqual(store.lessonsToday(for: group.id, date: date(2026, 9, 15)).map(\.title), ["Неделя 1"])
        XCTAssertEqual(store.lessonsToday(for: group.id, date: date(2026, 9, 22)).map(\.title), ["Неделя 2"])
    }

    @MainActor
    func test_siteMarkerDeterminesAndPersistsCurrentWeek() async {
        let suiteName = "ScheduleStoreTests.\(UUID().uuidString)"
        let storage = UserDefaults(suiteName: suiteName)!
        defer { storage.removePersistentDomain(forName: suiteName) }
        let group = Group(id: 1, name: "2/25")
        let lesson = makeLesson(weekday: 2)
        let store = ScheduleStore(storage: storage) { _ in ScheduleData(lessons: [lesson], currentWeek: 2) }
        store.add(group)
        await store.refresh()

        XCTAssertEqual(store.currentWeek(), 2)
        let restored = ScheduleStore(storage: storage)
        XCTAssertEqual(restored.currentWeek(), 2)
    }

    private func makeLesson(week: Int = 1, weekday: Int, hour: Int = 10, title: String = "Математика", from: Date? = nil, to: Date? = nil) -> Lesson {
        Lesson(
            week: week,
            weekday: weekday,
            starts: date(2026, 9, 15, hour),
            ends: date(2026, 9, 15, hour + 1),
            title: title,
            kind: .lecture,
            room: "ауд. 101",
            from: from ?? date(2026, 9, 1),
            to: to ?? date(2026, 12, 29)
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
