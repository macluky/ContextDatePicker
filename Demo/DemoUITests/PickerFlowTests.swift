import XCTest

/// M3 exit tests. `now` is pinned to 2026-11-28 (`-fixedNow YES`).
@MainActor
final class PickerFlowTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @discardableResult
    private func launch(_ screen: String, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", screen, "-fixedNow", "YES", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + extra
        app.launch()
        return app
    }

    private func openSheet(_ app: XCUIApplication) {
        let field = app.buttons["cdp.compactField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        if !app.buttons["cdp.done"].waitForExistence(timeout: 4) { field.tap() } // cold-start flake
        XCTAssertTrue(app.buttons["cdp.done"].waitForExistence(timeout: 10))
    }

    /// The anchor decade is the 1990s; 1987 is one page back.
    private func pickYear1987(_ app: XCUIApplication) {
        let year = app.buttons["cdp.year.1987"]
        if !year.exists || !year.isHittable, app.buttons["cdp.prevDecade"].exists { app.buttons["cdp.prevDecade"].tap() }
        XCTAssertTrue(year.waitForExistence(timeout: 5))
        year.tap()
    }

    private func value(_ app: XCUIApplication) -> String { app.staticTexts["demo.value"].label }

    func testOpensOnAnchorDecade() {
        let app = launch("birth18")
        openSheet(app)
        XCTAssertEqual(app.staticTexts["cdp.decadeLabel"].label, "1990 – 1999")
        XCTAssertTrue(app.buttons["cdp.year.1991"].exists)
        XCTAssertTrue(app.staticTexts["cdp.footer"].exists)
        XCTAssertEqual(app.staticTexts["cdp.footer"].label, "You must be 18 or older.")
        XCTAssertFalse(app.buttons["cdp.done"].isEnabled)
    }

    func testArrowsAndSwipeStopAtWindowEdges() {
        let app = launch("birth18")
        openSheet(app)
        let next = app.buttons["cdp.nextDecade"], prev = app.buttons["cdp.prevDecade"]
        next.tap()
        XCTAssertEqual(app.staticTexts["cdp.decadeLabel"].label, "2000 – 2009")
        XCTAssertFalse(next.isEnabled)
        for _ in 0..<9 { prev.tap() }
        XCTAssertEqual(app.staticTexts["cdp.decadeLabel"].label, "1910 – 1919")
        XCTAssertFalse(prev.isEnabled)
        // Swipe: dragging the grid left shows the next decade.
        app.buttons["cdp.year.1915"].swipeLeft()
        XCTAssertEqual(app.staticTexts["cdp.decadeLabel"].label, "1920 – 1929")
        app.buttons["cdp.year.1925"].swipeRight()
        XCTAssertEqual(app.staticTexts["cdp.decadeLabel"].label, "1910 – 1919")
    }

    func testPickYearMonthDayDone() {
        let app = launch("birth18")
        openSheet(app)
        pickYear1987(app)
        app.buttons["cdp.month.3"].tap()
        app.buttons["cdp.day.14"].tap()
        XCTAssertTrue(app.buttons["cdp.done"].isEnabled)
        app.buttons["cdp.done"].tap()
        XCTAssertEqual(value(app), "1987-03-14")
    }

    func testCancelKeepsValue() {
        let app = launch("birth18-existing")
        openSheet(app)
        app.buttons["cdp.day.20"].tap()
        app.buttons["cdp.cancel"].tap()
        XCTAssertEqual(value(app), "1987-03-14")
    }

    func testBackViaBreadcrumb() {
        let app = launch("birth18")
        openSheet(app)
        pickYear1987(app)
        app.buttons["cdp.month.3"].tap()
        app.buttons["cdp.breadcrumb.month"].tap()
        XCTAssertTrue(app.buttons["cdp.month.3"].waitForExistence(timeout: 5))
        app.buttons["cdp.breadcrumb.year"].tap()
        XCTAssertTrue(app.buttons["cdp.year.1987"].waitForExistence(timeout: 5))
    }

    func testDisabledDatesAreNotTappable() {
        let app = launch("birth18")
        openSheet(app)
        app.buttons["cdp.nextDecade"].tap()
        XCTAssertFalse(app.buttons["cdp.year.2009"].isEnabled)
        XCTAssertTrue(app.buttons["cdp.year.2008"].isEnabled)
        app.buttons["cdp.year.2008"].tap()
        XCTAssertFalse(app.buttons["cdp.month.12"].isEnabled)
        XCTAssertTrue(app.buttons["cdp.month.11"].isEnabled)
        app.buttons["cdp.month.11"].tap()
        XCTAssertTrue(app.buttons["cdp.day.28"].isEnabled)
        XCTAssertFalse(app.buttons["cdp.day.29"].isEnabled)
        XCTAssertFalse(app.buttons["cdp.day.30"].isEnabled)
    }

    func testExistingValueOpensAtDayLevel() {
        let app = launch("birth18-existing")
        openSheet(app)
        XCTAssertTrue(app.buttons["cdp.day.14"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["cdp.day.14"].isSelected)
        XCTAssertTrue(app.buttons["cdp.breadcrumb.year"].exists)
        XCTAssertTrue(app.buttons["cdp.breadcrumb.month"].exists)
        XCTAssertTrue(app.buttons["cdp.done"].isEnabled)
        app.buttons["cdp.breadcrumb.year"].tap()
        XCTAssertEqual(app.staticTexts["cdp.decadeLabel"].label, "1980 – 1989")
    }

    func testJapaneseCalendarShowsSystemPicker() {
        let app = launch("japanese")
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["cdp.compactField"].exists)
    }

    func testHourAndMinuteShowsSystemPicker() {
        let app = launch("hour-minute")
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["cdp.compactField"].exists)
    }

    func testNoContextShowsSystemPicker() {
        let app = launch("native")
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["cdp.compactField"].exists)
    }

    func testTypedEntryOnlyWhenAllowed() {
        let plain = launch("birth18")
        openSheet(plain)
        XCTAssertFalse(plain.textFields["cdp.typedField"].exists)
        plain.terminate()

        let app = launch("birth18-typed")
        openSheet(app)
        let field = app.textFields["cdp.typedField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("03141987")
        app.buttons["cdp.done"].tap()
        XCTAssertEqual(value(app), "1987-03-14")
    }

    func testInlineCommitsOnDayTap() {
        let app = launch("birth18-inline")
        XCTAssertTrue(app.buttons["cdp.year.1991"].waitForExistence(timeout: 10))
        pickYear1987(app)
        app.buttons["cdp.month.3"].tap()
        app.buttons["cdp.day.14"].tap()
        XCTAssertEqual(value(app), "1987-03-14")
    }

    func testEveryPresetOpens() {
        for (screen, expect) in [("birth0", "cdp.year.2021"), ("document", "cdp.day.28"),
                                 ("card", "cdp.month.11"), ("historical", "cdp.year.1900")] {
            let app = launch(screen)
            openSheet(app)
            XCTAssertTrue(app.buttons[expect].waitForExistence(timeout: 10), screen)
            app.terminate()
        }
    }

    /// Waits until the element exists and has stopped moving, then taps it.
    private func tapWhenSettled(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 10))
        var last = element.frame
        for _ in 0..<20 {
            Thread.sleep(forTimeInterval: 0.25)
            let now = element.frame
            if now == last && element.isHittable { break }
            last = now
        }
        element.tap()
    }

    func testOptionalAndComponentsBindings() {
        for screen in ["birth18-optional", "birth18-components"] {
            let app = launch(screen)
            XCTAssertEqual(value(app), "none")
            openSheet(app)
            pickYear1987(app)
            tapWhenSettled(app.buttons["cdp.month.3"]) // the grid slides in; an early tap can hit a neighbour
            tapWhenSettled(app.buttons["cdp.day.14"])
            app.buttons["cdp.done"].tap()
            XCTAssertEqual(value(app), "1987-03-14", screen)
            app.terminate()
        }
    }
}
