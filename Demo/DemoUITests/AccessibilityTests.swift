import XCTest

/// M4 UI tests: the VoiceOver element comes first, AX5 layout keeps 44 pt targets.
/// (The adjust-and-activate path itself is covered by `AdjustmentTests` in the package, because
/// XCUITest cannot send accessibilityIncrement to a custom adjustable element.)
@MainActor
final class AccessibilityTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @discardableResult
    private func launch(_ screen: String = "birth18", extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", screen, "-fixedNow", "YES", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + extra
        app.launch()
        return app
    }

    private func openSheet(_ app: XCUIApplication) {
        let field = app.buttons["cdp.compactField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        if !app.buttons["cdp.done"].waitForExistence(timeout: 4) { field.tap() }
        XCTAssertTrue(app.buttons["cdp.done"].waitForExistence(timeout: 10))
    }

    private func adjustable(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "cdp.adjustable").firstMatch
    }

    func testAdjustableElementPerStep() {
        let app = launch()
        openSheet(app)
        let el = adjustable(app)
        XCTAssertTrue(el.waitForExistence(timeout: 15))
        XCTAssertEqual(el.label, "1990 – 1999")
        XCTAssertEqual(el.value as? String, "1991")
        app.buttons["cdp.year.1991"].tapWhenSettled()
        XCTAssertTrue(app.buttons["cdp.month.3"].waitForExistence(timeout: 15))
        XCTAssertEqual(adjustable(app).label, "1991")
        XCTAssertEqual(adjustable(app).value as? String, "November")
        app.buttons["cdp.month.3"].tapWhenSettled()
        XCTAssertTrue(app.buttons["cdp.day.14"].waitForExistence(timeout: 15))
        XCTAssertEqual(adjustable(app).label, "March 1991")
    }

    func testDisabledCellsCarryTheReason() {
        let app = launch()
        openSheet(app)
        app.buttons["cdp.nextDecade"].tap()
        XCTAssertTrue(app.buttons["cdp.year.2009"].waitForExistence(timeout: 5))
        let label = app.buttons["cdp.year.2009"].label
        XCTAssertTrue(label.hasPrefix("2009"), label)
        XCTAssertTrue(label.contains("18"), label) // "2009, You must be 18 or older."
    }

    func testAX5GridsReflowAndTargetsAre44pt() {
        let app = launch(extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openSheet(app)
        XCTAssertTrue(app.buttons["cdp.year.1991"].waitForExistence(timeout: 10))
        func check(_ ids: [String]) {
            for id in ids {
                let b = app.buttons[id]
                guard b.exists else { continue }
                XCTAssertGreaterThanOrEqual(b.frame.height, 44, "\(id) height \(b.frame.height)")
                XCTAssertGreaterThanOrEqual(b.frame.width, 44, "\(id) width \(b.frame.width)")
            }
        }
        check(["cdp.year.1990", "cdp.year.1991", "cdp.year.1995", "cdp.prevDecade", "cdp.nextDecade", "cdp.done", "cdp.cancel"])
        // Two columns at AX5. The grid runs 1989 (edge), 1990 … 2000 (edge): 1989 and 1990 share
        // a row, 1991 starts the next one.
        let a = app.buttons["cdp.year.1989"].frame, b = app.buttons["cdp.year.1990"].frame, c = app.buttons["cdp.year.1991"].frame
        XCTAssertEqual(a.minY, b.minY, accuracy: 2)
        XCTAssertGreaterThan(c.minY, a.minY)
        app.buttons["cdp.year.1991"].tapWhenSettled()
        XCTAssertTrue(app.buttons["cdp.month.3"].waitForExistence(timeout: 5))
        check((1...12).map { "cdp.month.\($0)" })
        app.buttons["cdp.month.3"].tapWhenSettled()
        XCTAssertTrue(app.buttons["cdp.day.14"].waitForExistence(timeout: 5))
        app.buttons["cdp.day.14"].tapWhenSettled()
        XCTAssertTrue(app.buttons["cdp.done"].isEnabled)
    }

    func testDefaultSizeTargetsAre44pt() {
        let app = launch()
        openSheet(app)
        Thread.sleep(forTimeInterval: 1.5) // let the sheet presentation settle
        // At the medium detent the sheet renders at ~0.96 scale and XCUI reports scaled frames. The
        // adjustable element is 1 pt tall by design, so its height is the scale factor.
        let scale = adjustable(app).frame.height
        XCTAssertGreaterThan(scale, 0.5)
        for id in ["cdp.year.1991", "cdp.prevDecade", "cdp.nextDecade"] {
            let f = app.buttons[id].frame
            XCTAssertGreaterThanOrEqual(f.height / scale, 43.9, id)
            XCTAssertGreaterThanOrEqual(f.width / scale, 43.9, id)
        }
        app.buttons["cdp.year.1991"].tapWhenSettled()
        app.buttons["cdp.month.3"].tapWhenSettled()
        XCTAssertTrue(app.buttons["cdp.day.14"].waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(app.buttons["cdp.day.14"].frame.height / scale, 43.9)
    }
}
