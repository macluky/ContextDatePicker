import XCTest

/// M2 style probe. Question: can `ContextDatePicker` learn which `.datePickerStyle(_:)` the app applied?
/// Answer, recorded in DECISIONS.md: no public API exposes it, so the picker has its own
/// `.contextDatePickerStyle(_:)`. These tests pin that behaviour:
///  - `.datePickerStyle(.compact | .graphical | .wheel)` has no effect on a picker with a context,
///  - `.contextDatePickerStyle(.inline)` shows the grid, `.compact` / `.sheet` show the field.
@MainActor
final class StyleProbeTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ screen: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", screen]
        app.launch()
        return app
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private func assertField(_ screen: String, file: StaticString = #filePath, line: UInt = #line) {
        let app = launch(screen)
        XCTAssertTrue(element(app, "cdp.compactField").waitForExistence(timeout: 10), screen, file: file, line: line)
        XCTAssertFalse(element(app, "cdp.inlineGrid").exists, screen, file: file, line: line)
    }

    func testSystemStylesDoNotChangePresentationWithContext() {
        for screen in ["probe-compact", "probe-graphical", "probe-wheel"] { assertField(screen) }
    }

    func testContextStyleCompactAndSheetShowField() {
        for screen in ["probe-ctx-compact", "probe-ctx-sheet"] { assertField(screen) }
    }

    func testContextStyleInlineShowsGrid() {
        let app = launch("probe-ctx-inline")
        XCTAssertTrue(element(app, "cdp.inlineGrid").waitForExistence(timeout: 10))
        XCTAssertFalse(element(app, "cdp.compactField").exists)
    }

    func testNoContextShowsSystemPicker() {
        let app = launch("probe-native")
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(element(app, "cdp.compactField").exists)
        XCTAssertFalse(element(app, "cdp.inlineGrid").exists)
    }
}
