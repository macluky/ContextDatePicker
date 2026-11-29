import Foundation
import Testing
@testable import ContextDateCore

@Suite("ContextDateCoreTests.WindowAndColors")
struct WindowAndColorsTests {
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        return c
    }
    private func day(_ y: Int, _ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d))! }

    @Test func rangeIntersectsWindow() {
        let r = DatePickerContext.birthDate(minimumAge: 18).resolve(calendar: cal, now: day(2026, 11, 28))
        let (out, ignored) = r.intersecting(day(1950, 1, 1)...day(2020, 1, 1), calendar: cal)
        #expect(!ignored)
        #expect(out.window == day(1950, 1, 1)...day(2008, 11, 28))
    }

    @Test func emptyIntersectionKeepsContextWindow() {
        let r = DatePickerContext.birthDate(minimumAge: 18).resolve(calendar: cal, now: day(2026, 11, 28))
        let (out, ignored) = r.intersecting(day(2015, 1, 1)...day(2020, 1, 1), calendar: cal)
        #expect(ignored)
        #expect(out == r)
    }

    @Test func selectionColourContrastIsAtLeast4_5() {
        #expect(SelectionColors.contrastWithWhite(hex: SelectionColors.lightHex) >= 4.5)
        #expect(SelectionColors.contrastWithWhite(hex: SelectionColors.darkHex) >= 4.5)
    }
}
