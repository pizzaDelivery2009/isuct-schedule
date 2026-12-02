import XCTest
@testable import ScheduleKit

final class ScheduleParserTests: XCTestCase {
    private let fixtures = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appendingPathComponent("Fixtures")

    private lazy var html = try! String(
        contentsOf: fixtures.appendingPathComponent("schedule_2_25.html"),
        encoding: .utf8
    )

    func test_parsesExpectedLessonCount() throws {
        XCTAssertEqual(try ScheduleParser.parseSchedule(html: html).lessons.count, 31)
    }

    func test_currentWeekParsedFromHighlight() throws {
        XCTAssertEqual(try ScheduleParser.parseSchedule(html: html).currentWeek, 1)
    }

    func test_currentWeekNilWithoutHighlight() throws {
        let plain = html.replacingOccurrences(of: "background-color:#fbdb69", with: "")
        XCTAssertNil(try ScheduleParser.parseSchedule(html: plain).currentWeek)
    }

    func test_labCellParsed() throws {
        let lesson = try XCTUnwrap(ScheduleParser.parseSchedule(html: html).lessons.first {
            $0.week == 1 && $0.weekday == 2 && $0.kind == .lab && $0.title.hasPrefix("Физика ")
        })

        XCTAssertEqual(lesson.title, "Физика Смирнов А.Н., Твердова Н.В.")
        XCTAssertEqual(lesson.room, "Д2.19")
        XCTAssertEqual(lesson.timeText, "08:00–11:25")
        XCTAssertEqual(lesson.kindRoomText, "лаб. Д2.19")
        assertDate(lesson.starts, hour: 8, minute: 0)
        assertDate(lesson.ends, hour: 11, minute: 25)
        assertDay(lesson.from, year: 2026, month: 9, day: 8)
        assertDay(lesson.to, year: 2026, month: 12, day: 29)
    }

    func test_emptyCellProducesNoLesson() throws {
        let lessons = try ScheduleParser.parseSchedule(html: html).lessons
        XCTAssertEqual(lessons.count, 31)
        XCTAssertFalse(lessons.contains { $0.title == "\u{00A0}" || $0.title.isEmpty })
    }

    func test_selfStudyDaySlotParsed() throws {
        let lesson = try XCTUnwrap(ScheduleParser.parseSchedule(html: html).lessons.first {
            $0.week == 1 && $0.title.hasPrefix("День самостоятельной работы")
        })

        XCTAssertEqual(lesson.weekday, 6)
        XCTAssertEqual(lesson.title, "День самостоятельной работы")
        XCTAssertNil(lesson.kind)
        XCTAssertNil(lesson.room)
        XCTAssertEqual(lesson.kindRoomText, "")
        assertDay(lesson.from, year: 2026, month: 9, day: 12)
        assertDay(lesson.to, year: 2026, month: 12, day: 19)
    }

    func test_bothWeeksPresent() throws {
        let weeks = Set(try ScheduleParser.parseSchedule(html: html).lessons.map(\.week))
        XCTAssertEqual(weeks, [1, 2])
    }

    func test_weekdayRangeIsMondayToSaturday() throws {
        XCTAssertTrue(try ScheduleParser.parseSchedule(html: html).lessons.allSatisfy { (1...6).contains($0.weekday) })
    }

    func test_missingScheduleTableThrows() {
        XCTAssertThrowsError(try ScheduleParser.parseSchedule(html: "<div>Сервис временно недоступен</div>"))
    }

    func test_groupSearchFixtureParsed() throws {
        let data = try Data(contentsOf: fixtures.appendingPathComponent("groups_search_2.json"))
        XCTAssertEqual(data.prefix(3), Data([0xEF, 0xBB, 0xBF]))

        let groups = try ScheduleParser.parseGroups(jsonData: data)
        XCTAssertEqual(groups.count, 15)
        XCTAssertTrue(groups.contains(Group(id: 22775, name: "1/120")))
    }

    private func assertDate(_ date: Date, hour: Int, minute: Int, file: StaticString = #filePath, line: UInt = #line) {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        XCTAssertEqual(components.hour, hour, file: file, line: line)
        XCTAssertEqual(components.minute, minute, file: file, line: line)
    }

    private func assertDay(_ date: Date, year: Int, month: Int, day: Int, file: StaticString = #filePath, line: UInt = #line) {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        XCTAssertEqual(components.year, year, file: file, line: line)
        XCTAssertEqual(components.month, month, file: file, line: line)
        XCTAssertEqual(components.day, day, file: file, line: line)
    }
}
