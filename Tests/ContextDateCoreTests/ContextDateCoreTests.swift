import Foundation
import Testing
@testable import ContextDateCore

// Gregorian, Europe/Amsterdam, now = 2026-11-28 12:00 (docs/API.md "Test vectors").

private let ams = TimeZone(identifier: "Europe/Amsterdam")!

private func calendar(_ id: Calendar.Identifier = .gregorian) -> Calendar {
    var c = Calendar(identifier: id)
    c.timeZone = ams
    c.locale = Locale(identifier: "en_US")
    return c
}

private func day(_ y: Int, _ m: Int, _ d: Int, hour: Int = 0) -> Date {
    let c = calendar()
    return c.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
}

private let now = day(2026, 11, 28, hour: 12)

private func resolved(_ context: DatePickerContext, now n: Date = now) -> ResolvedDateContext {
    context.resolve(calendar: calendar(), now: n)
}

private func state(_ context: DatePickerContext, selection: Date? = nil, now n: Date = now) -> PickerState {
    PickerState(resolved: resolved(context, now: n), calendar: calendar(), selection: selection)
}

@Suite("ContextDateCoreTests")
struct ContextDateCoreTests {
    private func year(of d: Date) -> Int { calendar().component(.year, from: d) }

    @Test("1 birthDate(18) window and anchor")
    func v1() {
        let r = resolved(.birthDate(minimumAge: 18))
        #expect(r.window.lowerBound == day(1915, 11, 29))
        #expect(r.window.upperBound == day(2008, 11, 28))
        #expect(year(of: r.anchor) == 1991)
        #expect(r.minimumAge == 18)
        #expect(r.precision == .day)
        #expect(state(.birthDate(minimumAge: 18)).decade == 1990)
        #expect(state(.birthDate(minimumAge: 18)).anchorYear == 1991)
    }

    @Test("2 2008-11-29 not selectable")
    func v2() {
        let r = resolved(.birthDate(minimumAge: 18))
        #expect(r.contains(day(2008, 11, 28), calendar: calendar()))
        #expect(!r.contains(day(2008, 11, 29), calendar: calendar()))
        #expect(r.contains(day(1915, 11, 29), calendar: calendar()))
        #expect(!r.contains(day(1915, 11, 28), calendar: calendar()))
    }

    @Test("3 months enabled in 2008")
    func v3() {
        let s = state(.birthDate(minimumAge: 18))
        #expect(s.enabledMonths(inYear: 2008) == Array(1...11))
        #expect(!s.isMonthEnabled(year: 2008, month: 12))
    }

    @Test("4 days enabled in Nov 2008")
    func v4() {
        let s = state(.birthDate(minimumAge: 18))
        #expect(s.enabledDays(year: 2008, month: 11) == Array(1...28))
        #expect(!s.isDayEnabled(year: 2008, month: 11, day: 29))
        #expect(!s.isDayEnabled(year: 2008, month: 11, day: 30))
    }

    @Test("5 months and days enabled in 1915")
    func v5() {
        let s = state(.birthDate(minimumAge: 18))
        #expect(s.enabledMonths(inYear: 1915) == [11, 12])
        #expect(s.enabledDays(year: 1915, month: 11) == [29, 30])
    }

    @Test("6 birthDate(0)")
    func v6() {
        let r = resolved(.birthDate(minimumAge: 0))
        #expect(r.window.lowerBound == day(1915, 11, 29))
        #expect(r.window.upperBound == day(2026, 11, 28))
        #expect(year(of: r.anchor) == 2021)
        #expect(r.minimumAge == nil)
    }

    @Test("7 now 2026-02-28 → 2008-02-29 disabled")
    func v7() {
        let n = day(2026, 2, 28, hour: 12)
        let r = resolved(.birthDate(minimumAge: 18), now: n)
        #expect(r.window.upperBound == day(2008, 2, 28))
        #expect(!r.contains(day(2008, 2, 29), calendar: calendar()))
    }

    @Test("8 now 2026-03-01 → 2008-02-29 enabled")
    func v8() {
        let n = day(2026, 3, 1, hour: 12)
        let r = resolved(.birthDate(minimumAge: 18), now: n)
        #expect(r.window.upperBound == day(2008, 3, 1))
        #expect(r.contains(day(2008, 2, 29), calendar: calendar()))
    }

    @Test("9 now 2028-02-29 → upper 2010-02-28")
    func v9() {
        let n = day(2028, 2, 29, hour: 12)
        let r = resolved(.birthDate(minimumAge: 18), now: n)
        #expect(r.window.upperBound == day(2010, 2, 28))
    }

    @Test("10 documentExpiry(10)")
    func v10() {
        let r = resolved(.documentExpiry(years: 10))
        #expect(r.window.lowerBound == day(2026, 11, 28))
        #expect(r.window.upperBound == day(2036, 11, 28))
        #expect(r.anchor == day(2031, 11, 28))
        #expect(r.precision == .day)
    }

    @Test("11 cardExpiry")
    func v11() {
        let r = resolved(.cardExpiry(now: nil))
        #expect(r.window.lowerBound == day(2026, 11, 1))
        #expect(r.window.upperBound == day(2041, 11, 30))
        let c = calendar()
        #expect(c.component(.year, from: r.anchor) == 2029)
        #expect(c.component(.month, from: r.anchor) == 11)
        #expect(r.precision == .month)
        #expect(DatePickerContext.cardExpiry == DatePickerContext.cardExpiry(now: nil))
    }

    @Test("12 year grid of decade 1990")
    func v12() {
        let cells = state(.birthDate(minimumAge: 18)).yearCells
        #expect(cells.map(\.year) == Array(1989...2000))
        #expect(cells.filter(\.isEdge).map(\.year) == [1989, 2000])
        #expect(cells.first { $0.year == 1991 }?.isAnchor == true)
        #expect(cells.allSatisfy { $0.isEnabled })
    }

    @Test("13 decade paging clamps to window")
    func v13() {
        var s = state(.birthDate(minimumAge: 18))
        #expect(s.canGoToNextDecade)
        s.nextDecade()
        #expect(s.decade == 2000)
        #expect(!s.canGoToNextDecade)
        s.nextDecade()
        #expect(s.decade == 2000)
        for _ in 0..<20 { s.previousDecade() }
        #expect(s.decade == 1910)
        #expect(!s.canGoToPreviousDecade)
        // Years of 2000 grid beyond 2008 are disabled.
        s.nextDecade(); s.nextDecade(); s.nextDecade(); s.nextDecade(); s.nextDecade(); s.nextDecade()
        s.nextDecade(); s.nextDecade(); s.nextDecade(); s.nextDecade()
        #expect(s.decade == 2000)
        #expect(s.yearCells.first { $0.year == 2009 }?.isEnabled == false)
        #expect(s.yearCells.first { $0.year == 2008 }?.isEnabled == true)
    }

    @Test("14 leap day clamp with notice")
    func v14() {
        var s = state(.birthDate(minimumAge: 0), selection: day(2000, 2, 29))
        #expect(s.step == .day)
        #expect(s.day == 29)
        s.goBack(to: .year)
        s.selectYear(1999)
        #expect(s.day == 28)
        #expect(s.leapDayMoved)
        #expect(s.step == .day)
        #expect(s.selectedDate == day(1999, 2, 28))
        // Notice clears on the next user change.
        s.selectDay(27)
        #expect(!s.leapDayMoved)
    }

    @Test("15 existing selection opens at day step")
    func v15() {
        let s = state(.birthDate(minimumAge: 18), selection: day(1987, 3, 14))
        #expect(s.step == .day)
        #expect(s.decade == 1980)
        #expect(s.year == 1987)
        #expect(s.month == 3)
        #expect(s.day == 14)
        #expect(s.breadcrumb == [.year, .month])
    }

    @Test("16 typed nl_NL")
    func v16() {
        var s = state(.birthDate(minimumAge: 18))
        let ok = s.applyTyped("14-03-1987", locale: Locale(identifier: "nl_NL"))
        #expect(ok)
        #expect(s.selectedDate == day(1987, 3, 14))
        #expect(s.step == .day)
    }

    @Test("17 typed en_US")
    func v17() {
        var s = state(.birthDate(minimumAge: 18))
        let r1 = s.applyTyped("03/14/1987", locale: Locale(identifier: "en_US"))
        #expect(r1)
        #expect(s.selectedDate == day(1987, 3, 14))
    }

    @Test("18 typed year only")
    func v18() {
        var s = state(.birthDate(minimumAge: 18), selection: day(1990, 5, 5))
        let r2 = s.applyTyped("1987", locale: Locale(identifier: "en_US"))
        #expect(r2)
        #expect(s.year == 1987)
        #expect(s.month == nil)
        #expect(s.day == nil)
        #expect(s.step == .month)
    }

    @Test("19 typed out-of-window rejected")
    func v19() {
        var s = state(.birthDate(minimumAge: 18), selection: day(1990, 5, 5))
        let before = s
        let r3 = s.applyTyped("01-01-2010", locale: Locale(identifier: "nl_NL"))
        #expect(!r3)
        #expect(s == before)
        let r4 = s.applyTyped("31-02-1990", locale: Locale(identifier: "nl_NL"))
        #expect(!r4)
        let r5 = s.applyTyped("garbage", locale: Locale(identifier: "nl_NL"))
        #expect(!r5)
        #expect(s == before)
    }

    @Test("20 window inside one year skips year step")
    func v20() {
        let r = resolved(.documentExpiry(years: 0))
        #expect(r.skipsYearStep)
        let s = state(.documentExpiry(years: 0))
        #expect(s.step == .month)
        #expect(s.year == 2026)
        #expect(s.breadcrumb.isEmpty)
        #expect(!resolved(.birthDate(minimumAge: 18)).skipsYearStep)
    }

    @Test("21 non-Gregorian calendar uses system fallback")
    func v21() {
        let r = DatePickerContext.birthDate(minimumAge: 18)
            .resolve(calendar: calendar(.japanese), now: now)
        #expect(r.usesSystemFallback)
        #expect(!resolved(.birthDate(minimumAge: 18)).usesSystemFallback)
    }

    // Extras beyond the vectors.

    @Test("anchorAge default and override")
    func anchors() {
        #expect(year(of: resolved(.birthDate(minimumAge: 18, anchorAge: 50)).anchor) == 1976)
        #expect(year(of: resolved(.birthDate(minimumAge: 0, anchorAge: 40)).anchor) == 1986)
    }

    @Test("historical anchor is the middle of the window")
    func historical() {
        let r = resolved(.historical(from: day(1900, 1, 1), to: day(2000, 1, 1)))
        #expect(r.window.lowerBound == day(1900, 1, 1))
        // 1900-01-01 … 2000-01-01 is 36524 days; half is 18262 days → 1950-01-01.
        #expect(r.anchor == day(1950, 1, 1))
    }

    @Test("flow: year → month → day → confirmed")
    func flow() {
        var s = state(.birthDate(minimumAge: 18))
        #expect(s.step == .year)
        #expect(!s.isComplete)
        s.selectYear(1987)
        #expect(s.step == .month)
        s.selectMonth(3)
        #expect(s.step == .day)
        s.selectDay(14)
        #expect(s.step == .day)
        #expect(s.isComplete)
        #expect(s.breadcrumb == [.year, .month])
        s.confirm()
        #expect(s.step == .confirmed)
        #expect(s.selectedDate == day(1987, 3, 14))
    }

    @Test("disabled picks are ignored")
    func disabled() {
        var s = state(.birthDate(minimumAge: 18))
        s.selectYear(2015)
        #expect(s.year == nil)
        #expect(s.step == .year)
        s.selectYear(2008)
        s.selectMonth(12)
        #expect(s.month == nil)
        s.selectMonth(11)
        s.selectDay(29)
        #expect(s.day == nil)
    }

    @Test("month precision completes after month step")
    func monthPrecision() {
        var s = state(.cardExpiry(now: nil))
        s.selectYear(2029)
        s.selectMonth(5)
        #expect(s.isComplete)
        #expect(s.selectedDate == day(2029, 5, 1))
    }

    @Test("picked date is start of day")
    func startOfDay() {
        let s = state(.birthDate(minimumAge: 18), selection: day(1987, 3, 14, hour: 15))
        #expect(s.selectedDate == day(1987, 3, 14))
    }

    @Test("existing selection outside the window is ignored")
    func outsideSelection() {
        let s = state(.birthDate(minimumAge: 18), selection: day(2020, 1, 1))
        #expect(s.step == .year)
        #expect(s.year == nil)
    }
}
