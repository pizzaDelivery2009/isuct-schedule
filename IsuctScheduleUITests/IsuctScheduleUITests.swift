import XCTest

final class IsuctScheduleUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launch()
    }

    func testScheduleAndWeekPicker() {
        let group = app.staticTexts["2/25"]
        XCTAssertTrue(group.waitForExistence(timeout: 5))
        group.tap()
        XCTAssertTrue(app.staticTexts["Сегодня"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Физика Смирнов А.Н., Твердова Н.В."].firstMatch.exists)
        app.buttons.matching(NSPredicate(format: "label ENDSWITH '2 неделя'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Физика Смирнов А.Н., Твердова Н.В."].firstMatch.exists)
    }

    func testGroupSearchInput() {
        app.buttons["Добавить группу"].tap()
        let field = app.searchFields["Номер группы"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("1/120")
        XCTAssertEqual(field.value as? String, "1/120")
    }
}
