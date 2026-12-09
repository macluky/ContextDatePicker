import XCTest

/// M5: the UIKit control mirrors the SwiftUI happy path.
@MainActor
final class UIKitTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @discardableResult
    private func launch(_ screen: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", screen, "-fixedNow", "YES", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    private func value(_ app: XCUIApplication) -> String { app.staticTexts["demo.value"].label }

    func testSheetHappyPathSendsValueChanged() {
        let app = launch("uikit")
        let field = app.buttons["cdp.compactField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        if !app.buttons["cdp.done"].waitForExistence(timeout: 4) { field.tap() }
        XCTAssertTrue(app.buttons["cdp.done"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["cdp.decadeLabel"].label, "1990 – 1999")
        app.buttons["cdp.prevDecade"].tap()
        app.buttons["cdp.year.1987"].tapWhenSettled()
        app.buttons["cdp.month.3"].tapWhenSettled()
        app.buttons["cdp.day.14"].tapWhenSettled()
        app.buttons["cdp.done"].tap()
        XCTAssertEqual(value(app), "1987-03-14")
    }

    func testInlineHappyPath() {
        let app = launch("uikit-inline")
        XCTAssertTrue(app.buttons["cdp.year.1991"].waitForExistence(timeout: 10))
        app.buttons["cdp.prevDecade"].tap()
        app.buttons["cdp.year.1987"].tapWhenSettled()
        app.buttons["cdp.month.3"].tapWhenSettled()
        app.buttons["cdp.day.14"].tapWhenSettled()
        XCTAssertEqual(value(app), "1987-03-14")
    }

    func testWithoutContextEmbedsUIDatePicker() {
        let app = launch("uikit-native")
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["cdp.compactField"].exists)
    }
}
