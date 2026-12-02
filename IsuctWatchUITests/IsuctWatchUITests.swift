import XCTest

final class IsuctWatchUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launch()
    }

    func testCachedScheduleAndWeekPicker() {
        let group = app.buttons["2/25"]
        XCTAssertTrue(group.waitForExistence(timeout: 5))
        group.tap()
        XCTAssertTrue(app.staticTexts["Сегодня"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Физика Смирнов А.Н., Твердова Н.В."].firstMatch.exists)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Неделя'")).firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label == '2 неделя' OR label == '• 2 неделя'")).firstMatch.tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Неделя,' AND label CONTAINS '2 неделя'")).firstMatch.waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Физика Смирнов А.Н., Твердова Н.В."].firstMatch.exists)
    }

    func testGroupSearchInput() {
        let add = app.buttons.matching(NSPredicate(format: "label == 'Добавить группу'")).element(boundBy: 1)
        if !add.isHittable { app.swipeUp() }
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        let field = app.textFields["Номер группы"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        XCTAssertEqual(field.placeholderValue, "Номер группы")
    }
}
