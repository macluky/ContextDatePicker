import Foundation

public enum PickerStep: Sendable, Hashable, Comparable {
    case year, month, day, confirmed
}

public struct YearCell: Sendable, Hashable, Identifiable {
    public let year: Int
    /// Outside the decade (first and last cell of the 12-cell grid).
    public let isEdge: Bool
    public let isEnabled: Bool
    public let isAnchor: Bool
    public var id: Int { year }
}

/// The picker state machine: `year → month → day → confirmed`, with back-navigation,
/// leap-day clamping and decade paging. Pure value type; the SwiftUI model wraps it.
public struct PickerState: Sendable, Hashable {
    public let resolved: ResolvedDateContext
    public let calendar: Calendar

    public private(set) var step: PickerStep
    public private(set) var year: Int?
    public private(set) var month: Int?
    public private(set) var day: Int?
    public private(set) var decade: Int
    /// Set when a 29 February moved to 28 February; cleared on the next user change.
    public private(set) var leapDayMoved = false

    private let lowerYear: Int
    private let upperYear: Int

    public init(resolved: ResolvedDateContext, calendar: Calendar, selection: Date? = nil) {
        self.resolved = resolved
        self.calendar = calendar
        lowerYear = calendar.component(.year, from: resolved.window.lowerBound)
        upperYear = calendar.component(.year, from: resolved.window.upperBound)
        let anchorYear = calendar.component(.year, from: resolved.anchor)
        decade = Self.decade(of: anchorYear, lower: lowerYear, upper: upperYear)
        step = .year

        if resolved.skipsYearStep {
            year = lowerYear
            step = .month
        }
        if let selection, resolved.contains(selection, calendar: calendar) {
            let c = calendar.dateComponents([.year, .month, .day], from: selection)
            year = c.year
            month = c.month
            day = resolved.precision == .day ? c.day : nil
            if resolved.precision == .year { month = nil }
            decade = Self.decade(of: c.year ?? anchorYear, lower: lowerYear, upper: upperYear)
            switch resolved.precision {
            case .day: step = .day
            case .month: step = .month
            case .year: step = .year
            }
        }
    }

    // MARK: Window queries

    public var anchorYear: Int { calendar.component(.year, from: resolved.anchor) }
    public var anchorMonth: Int { calendar.component(.month, from: resolved.anchor) }

    private func start(_ y: Int, _ m: Int, _ d: Int) -> Date? {
        calendar.date(from: DateComponents(year: y, month: m, day: d))
    }

    public func daysInMonth(year y: Int, month m: Int) -> Int {
        guard let first = start(y, m, 1), let r = calendar.range(of: .day, in: .month, for: first) else { return 30 }
        return r.count
    }

    public func isYearEnabled(_ y: Int) -> Bool { y >= lowerYear && y <= upperYear }

    public func isMonthEnabled(year y: Int, month m: Int) -> Bool {
        guard (1...12).contains(m), let first = start(y, m, 1) else { return false }
        let last = start(y, m, daysInMonth(year: y, month: m)) ?? first
        return first <= resolved.window.upperBound && last >= resolved.window.lowerBound
    }

    public func isDayEnabled(year y: Int, month m: Int, day d: Int) -> Bool {
        guard (1...daysInMonth(year: y, month: m)).contains(d), let date = start(y, m, d) else { return false }
        return resolved.window.contains(date)
    }

    public func enabledMonths(inYear y: Int) -> [Int] {
        (1...12).filter { isMonthEnabled(year: y, month: $0) }
    }

    public func enabledDays(year y: Int, month m: Int) -> [Int] {
        (1...daysInMonth(year: y, month: m)).filter { isDayEnabled(year: y, month: m, day: $0) }
    }

    /// Weekday offset (0…6) of the first of the month, relative to `calendar.firstWeekday`.
    public func leadingBlanks(year y: Int, month m: Int) -> Int {
        guard let first = start(y, m, 1) else { return 0 }
        let weekday = calendar.component(.weekday, from: first)
        return (weekday - calendar.firstWeekday + 7) % 7
    }

    // MARK: Decades

    static func decade(of year: Int, lower: Int, upper: Int) -> Int {
        let d = Int((Double(year) / 10).rounded(.down)) * 10
        return min(max(d, lower / 10 * 10), upper / 10 * 10)
    }

    public var yearCells: [YearCell] {
        (decade - 1...decade + 10).map { y in
            YearCell(year: y, isEdge: y < decade || y > decade + 9,
                     isEnabled: isYearEnabled(y), isAnchor: y == anchorYear && y != year)
        }
    }

    public var canGoToPreviousDecade: Bool { decade > lowerYear / 10 * 10 }
    public var canGoToNextDecade: Bool { decade < upperYear / 10 * 10 }

    /// Pages to the decade that holds `year` (clamped to the window).
    public mutating func showDecade(of year: Int) {
        decade = PickerState.decade(of: year, lower: lowerYear, upper: upperYear)
    }

    public mutating func nextDecade() { if canGoToNextDecade { decade += 10 } }
    public mutating func previousDecade() { if canGoToPreviousDecade { decade -= 10 } }

    // MARK: Selection

    public var isComplete: Bool {
        switch resolved.precision {
        case .year: return year != nil
        case .month: return year != nil && month != nil
        case .day: return year != nil && month != nil && day != nil
        }
    }

    /// The picked date as start of day in `calendar.timeZone` (first of month / year at lower precision).
    public var selectedDate: Date? {
        guard isComplete, let y = year else { return nil }
        let m = resolved.precision == .year ? 1 : (month ?? 1)
        let d = resolved.precision == .day ? (day ?? 1) : 1
        return start(y, m, d)
    }

    /// Picked values before the current step, as tappable breadcrumb items.
    public var breadcrumb: [PickerStep] {
        var items: [PickerStep] = []
        if step > .year, year != nil, !resolved.skipsYearStep { items.append(.year) }
        if step > .month, month != nil { items.append(.month) }
        return items
    }

    public mutating func selectYear(_ y: Int) {
        guard isYearEnabled(y) else { return }
        leapDayMoved = false
        year = y
        decade = Self.decade(of: y, lower: lowerYear, upper: upperYear)
        revalidateAfterYearOrMonthChange()
    }

    public mutating func selectMonth(_ m: Int) {
        guard let y = year, isMonthEnabled(year: y, month: m) else { return }
        leapDayMoved = false
        month = m
        revalidateAfterYearOrMonthChange()
    }

    public mutating func selectDay(_ d: Int) {
        guard let y = year, let m = month, isDayEnabled(year: y, month: m, day: d) else { return }
        leapDayMoved = false
        day = d
        step = .day
    }

    private mutating func revalidateAfterYearOrMonthChange() {
        guard let y = year else { step = .year; return }
        if let m = month, !isMonthEnabled(year: y, month: m) { month = nil; day = nil }
        guard let m = month else {
            day = nil
            step = resolved.precision == .year ? .year : .month
            return
        }
        guard resolved.precision == .day else {
            day = nil
            step = resolved.precision == .year ? .year : .month
            return
        }
        guard var d = day else { step = .day; return }
        let count = daysInMonth(year: y, month: m)
        if d > count {
            if m == 2 && d == 29 { leapDayMoved = true }
            d = count
        }
        if isDayEnabled(year: y, month: m, day: d) {
            day = d
        } else {
            day = nil
            leapDayMoved = false
        }
        step = .day
    }

    /// Navigate back to an earlier step; picked values stay until they're replaced.
    public mutating func goBack(to target: PickerStep) {
        guard target < step || step == .confirmed, target != .confirmed else { return }
        if resolved.skipsYearStep, target == .year { return }
        if target == .year, let y = year { decade = Self.decade(of: y, lower: lowerYear, upper: upperYear) }
        step = target
    }

    public mutating func confirm() {
        guard isComplete else { return }
        step = .confirmed
    }

    // MARK: Typed entry

    /// Applies typed text. Returns false and leaves the state untouched when the text is invalid
    /// or outside the window.
    @discardableResult
    public mutating func applyTyped(_ text: String, locale: Locale) -> Bool {
        guard let parsed = TypedDateParser.parse(text, locale: locale) else { return false }
        switch parsed {
        case let .year(y):
            guard isYearEnabled(y) else { return false }
            leapDayMoved = false
            year = y
            month = nil
            day = nil
            decade = Self.decade(of: y, lower: lowerYear, upper: upperYear)
            step = resolved.precision == .year ? .year : .month
            return true
        case let .full(y, m, d):
            guard resolved.precision == .day, isDayEnabled(year: y, month: m, day: d) else { return false }
            leapDayMoved = false
            year = y
            month = m
            day = d
            decade = Self.decade(of: y, lower: lowerYear, upper: upperYear)
            step = .day
            return true
        }
    }
}
