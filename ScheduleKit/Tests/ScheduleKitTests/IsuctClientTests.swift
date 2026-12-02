import XCTest
@testable import ScheduleKit

final class IsuctClientTests: XCTestCase {
    func test_emptyPrefixDoesNotHitNetwork() async throws {
        let groups = try await IsuctClient().searchGroups(prefix: "")
        XCTAssertEqual(groups, [])
    }

    func test_widgetSessionHasBoundedTimeout() {
        let session = IsuctClient.makeSession(requestTimeout: 10)
        XCTAssertEqual(session.configuration.timeoutIntervalForRequest, 10)
    }

    func test_liveGroupSearch() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["LIVE"] == "1")
        let groups = try await IsuctClient().searchGroups(prefix: "1/120")
        XCTAssertEqual(groups.first?.name, "1/120")
        XCTAssertEqual(groups.first?.id, 22775)
    }

    func test_liveFetchSchedule() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["LIVE"] == "1")
        let schedule = try await IsuctClient().fetchSchedule(group: Group(id: 23033, name: "2/25"))
        XCTAssertGreaterThan(schedule.lessons.count, 0)
        XCTAssertTrue(schedule.lessons.allSatisfy { (1...6).contains($0.weekday) })
    }
}
