import XCTest

/// Captures the images used in README.md and the docs (docs/images). Not a pass/fail test of
/// behaviour; it fails only if a step can't be reached. Output folder: `SCREENSHOT_DIR`
/// (pass `TEST_RUNNER_SCREENSHOT_DIR=...` to xcodebuild), default /tmp/cdp-shots.
@MainActor
final class ScreenshotTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private var outDir: URL {
        let path = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] ?? "/tmp/cdp-shots"
        let url = URL(fileURLWithPath: path, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func save(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8) // let animations settle
        let png = XCUIScreen.main.screenshot().pngRepresentation
        try? png.write(to: outDir.appendingPathComponent("\(name).png"))
    }

    private func capture(dark: Bool) {
        let mode = dark ? "dark" : "light"
        XCUIDevice.shared.appearance = dark ? .dark : .light
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "birth18", "-fixedNow", "YES",
                               "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let field = app.buttons["cdp.compactField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        save("\(mode)-field")

        field.tap()
        if !app.buttons["cdp.done"].waitForExistence(timeout: 4) { field.tap() }
        XCTAssertTrue(app.buttons["cdp.year.1991"].waitForExistence(timeout: 10))
        save("\(mode)-year")

        app.buttons["cdp.prevDecade"].tap()
        app.buttons["cdp.year.1987"].tapWhenSettled()
        XCTAssertTrue(app.buttons["cdp.month.3"].waitForExistence(timeout: 5))
        save("\(mode)-month")

        app.buttons["cdp.month.3"].tapWhenSettled()
        XCTAssertTrue(app.buttons["cdp.day.14"].waitForExistence(timeout: 5))
        app.buttons["cdp.day.14"].tapWhenSettled()
        save("\(mode)-day")

        app.buttons["cdp.done"].tap()
        XCTAssertTrue(app.staticTexts["demo.value"].waitForExistence(timeout: 5))
        save("\(mode)-done")
        app.terminate()
        XCUIDevice.shared.appearance = .light
    }

    func testCaptureLight() { capture(dark: false) }
    func testCaptureDark() { capture(dark: true) }
}
