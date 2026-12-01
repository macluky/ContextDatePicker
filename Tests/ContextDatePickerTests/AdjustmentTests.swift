#if os(iOS)
import Foundation
import Testing
@testable import ContextDatePicker
import ContextDateCore

/// The VoiceOver path: adjust (increment/decrement) and activate, with no grid involved.
@MainActor
struct AdjustmentTests {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        return c
    }()

    private func model() -> ContextDatePickerModel {
        let now = cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 12))!
        let resolved = DatePickerContext.birthDate(minimumAge: 18, now: now).resolve(calendar: cal, now: now)
        return ContextDatePickerModel(resolved: resolved, calendar: cal, locale: Locale(identifier: "en_US"), selection: nil)
    }

    @Test func picksADateUsingOnlyAdjustments() {
        let m = model()
        #expect(m.adjustableValue == 1991)
        for _ in 0..<4 { m.adjust(by: -1) }
        #expect(m.adjustableValue == 1987)
        #expect(m.state.decade == 1980) // the grid follows the adjustment
        m.commitAdjustment()
        #expect(m.state.step == .month)
        #expect(m.adjustableValue == 11)
        for _ in 0..<8 { m.adjust(by: -1) }
        #expect(m.adjustableValue == 3)
        m.commitAdjustment()
        #expect(m.state.step == .day)
        for _ in 0..<13 { m.adjust(by: 1) }
        #expect(m.adjustableValue == 14)
        m.commitAdjustment()
        #expect(m.state.isComplete)
        #expect(m.state.selectedDate == cal.date(from: DateComponents(year: 1987, month: 3, day: 14)))
    }

    @Test func adjustmentStopsAtTheWindowEdges() {
        let m = model()
        for _ in 0..<100 { m.adjust(by: 1) }
        #expect(m.adjustableValue == 2008)
        for _ in 0..<200 { m.adjust(by: -1) }
        #expect(m.adjustableValue == 1915)
    }

    @Test func defaultValueIsNeverADisabledDate() {
        let m = model()
        for _ in 0..<200 { m.adjust(by: -1) }
        m.commitAdjustment() // 1915, the window starts on 29 November
        #expect(m.state.step == .month)
        for _ in 0..<12 { m.adjust(by: -1) }
        m.commitAdjustment() // November
        #expect(m.state.step == .day)
        #expect(m.adjustableValue == 29) // not 1, which is before the window
        m.commitAdjustment()
        #expect(m.state.isComplete)
        #expect(m.state.selectedDate == cal.date(from: DateComponents(year: 1915, month: 11, day: 29)))
    }

    @Test func typingClearsAStaleAdjustment() {
        let m = model()
        m.adjust(by: -1) // provisional year on the year step
        #expect(m.provisional != nil)
        m.typedText = "1987"
        m.typedTextChanged()
        #expect(m.state.step == .month)
        #expect(m.provisional == nil)
        #expect((1...12).contains(m.adjustableValue)) // would index month names with the stale year
    }

    @Test func disabledMonthsAndDaysAreSkipped() {
        let m = model()
        for _ in 0..<100 { m.adjust(by: 1) }
        m.commitAdjustment() // 2008
        for _ in 0..<20 { m.adjust(by: 1) }
        #expect(m.adjustableValue == 11) // December 2008 is after the window
        m.commitAdjustment()
        for _ in 0..<40 { m.adjust(by: 1) }
        #expect(m.adjustableValue == 28) // 29 November 2008 is disabled
    }
}
#endif
