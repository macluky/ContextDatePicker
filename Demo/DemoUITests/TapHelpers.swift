import XCTest

extension XCUIElement {
    /// Waits until the element exists and has stopped moving, then taps it. The picker's grids slide in
    /// between steps, and a tap during the slide can land on a neighbouring cell (April for March).
    @MainActor
    func tapWhenSettled(timeout: TimeInterval = 10) {
        XCTAssertTrue(waitForExistence(timeout: timeout))
        var last = frame
        for _ in 0..<20 {
            Thread.sleep(forTimeInterval: 0.25)
            let now = frame
            if now == last && isHittable { break }
            last = now
        }
        tap()
    }
}
