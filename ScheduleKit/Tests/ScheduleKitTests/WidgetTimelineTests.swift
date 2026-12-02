import XCTest
@testable import ScheduleKit

final class WidgetTimelineTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    func test_entryDatesIncludeLessonBoundariesAndMidnight() {
        let now = date(2026, 12, 1, 7, 30)
        let dates = ScheduleTimeline.entryDates(lessons: [lesson], now: now, calendar: calendar)

        XCTAssertEqual(dates, [
            now,
            date(2026, 12, 1, 8, 0),
            date(2026, 12, 1, 11, 25),
            date(2026, 12, 2, 0, 0)
        ])
    }

    func test_entryDatesAfterLessonsOnlyAdvanceAtMidnight() {
        let now = date(2026, 12, 1, 23, 0)
        XCTAssertEqual(
            ScheduleTimeline.entryDates(lessons: [lesson], now: now, calendar: calendar),
            [now, date(2026, 12, 2, 0, 0)]
        )
    }

    private var lesson: Lesson {
        Lesson(
            week: 1,
            weekday: 2,
            starts: date(2000, 1, 1, 8, 0),
            ends: date(2000, 1, 1, 11, 25),
            title: "Физика",
            kind: .lab,
            room: "Д2.19",
            from: date(2026, 9, 1, 0, 0),
            to: date(2026, 12, 29, 0, 0)
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}
