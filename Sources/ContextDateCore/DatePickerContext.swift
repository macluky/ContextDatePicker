import Foundation

/// How precisely the picker asks for a date.
public enum DatePrecision: Sendable, Hashable {
    case year, month, day
}

/// A declared context for a date field: it decides the selectable window, where the picker opens,
/// and how precise the answer must be. There is no inference; no context means a native picker.
public struct DatePickerContext: Sendable, Hashable {
    enum Kind: Sendable, Hashable {
        case birthDate(minimumAge: Int, maximumAge: Int, anchorAge: Int?)
        case documentExpiry(years: Int)
        case cardExpiry
        case historical(from: Date, to: Date)
        case custom(lower: Date, upper: Date, anchor: Date, precision: DatePrecision)
    }

    let kind: Kind
    let now: Date?

    /// Optional typed entry. Default `false`.
    public var allowsTyping: Bool

    init(kind: Kind, now: Date?, allowsTyping: Bool = false) {
        self.kind = kind
        self.now = now
        self.allowsTyping = allowsTyping
    }

    /// Adults: `.birthDate(minimumAge: 18)`. `maximumAge` is inclusive.
    /// `anchorAge` nil → 35 if `minimumAge >= 18`, else 5.
    public static func birthDate(minimumAge: Int = 0, maximumAge: Int = 110,
                                 anchorAge: Int? = nil, now: Date? = nil) -> DatePickerContext {
        DatePickerContext(kind: .birthDate(minimumAge: max(0, minimumAge),
                                           maximumAge: max(max(0, minimumAge), maximumAge),
                                           anchorAge: anchorAge), now: now)
    }

    /// Window today … today + `years`, anchor today + `years / 2` (integer division).
    public static func documentExpiry(years: Int = 10, now: Date? = nil) -> DatePickerContext {
        DatePickerContext(kind: .documentExpiry(years: max(0, years)), now: now)
    }

    /// Month precision. Window this month … + 15 years, anchor + 3 years.
    public static var cardExpiry: DatePickerContext { cardExpiry(now: nil) }

    public static func cardExpiry(now: Date?) -> DatePickerContext {
        DatePickerContext(kind: .cardExpiry, now: now)
    }

    /// Window `from … to`, anchor = middle of the window (rounded down to a day).
    public static func historical(from: Date, to: Date) -> DatePickerContext {
        DatePickerContext(kind: .historical(from: from, to: to), now: nil)
    }

    public static func custom(window: ClosedRange<Date>, anchor: Date, precision: DatePrecision) -> DatePickerContext {
        DatePickerContext(kind: .custom(lower: window.lowerBound, upper: window.upperBound,
                                        anchor: anchor, precision: precision), now: nil)
    }

    public func allowingTyping(_ on: Bool = true) -> DatePickerContext {
        var copy = self
        copy.allowsTyping = on
        return copy
    }

    /// Resolve against a calendar and a date (`self.now ?? now`).
    public func resolve(calendar: Calendar, now: Date) -> ResolvedDateContext {
        let d0 = calendar.startOfDay(for: self.now ?? now)

        func add(_ component: Calendar.Component, _ value: Int, to date: Date) -> Date {
            calendar.date(byAdding: component, value: value, to: date) ?? date
        }
        func clamp(_ date: Date, _ lower: Date, _ upper: Date) -> Date {
            min(max(date, lower), upper)
        }

        var lower = d0, upper = d0, anchor = d0
        var precision = DatePrecision.day
        var minimumAge: Int?

        switch kind {
        case let .birthDate(minAge, maxAge, anchorAge):
            upper = add(.year, -minAge, to: d0)
            lower = add(.day, 1, to: add(.year, -(maxAge + 1), to: d0))
            let age = anchorAge ?? (minAge >= 18 ? 35 : 5)
            anchor = add(.year, -age, to: d0)
            minimumAge = minAge > 0 ? minAge : nil

        case let .documentExpiry(years):
            lower = d0
            upper = add(.year, years, to: d0)
            anchor = add(.year, years / 2, to: d0)

        case .cardExpiry:
            precision = .month
            lower = calendar.dateInterval(of: .month, for: d0)?.start ?? d0
            let end = add(.year, 15, to: d0)
            let endMonth = calendar.dateInterval(of: .month, for: end)
            upper = endMonth.map { add(.day, -1, to: calendar.startOfDay(for: $0.end)) } ?? end
            let a = add(.year, 3, to: d0)
            anchor = calendar.dateInterval(of: .month, for: a)?.start ?? a

        case let .historical(from, to):
            lower = calendar.startOfDay(for: from)
            upper = calendar.startOfDay(for: to)
            if upper < lower { upper = lower }
            let mid = Date(timeIntervalSinceReferenceDate:
                            (lower.timeIntervalSinceReferenceDate + upper.timeIntervalSinceReferenceDate) / 2)
            anchor = calendar.startOfDay(for: mid)

        case let .custom(l, u, a, p):
            lower = calendar.startOfDay(for: l)
            upper = max(lower, calendar.startOfDay(for: u))
            anchor = calendar.startOfDay(for: a)
            precision = p
        }

        anchor = clamp(anchor, lower, upper)
        let skips = calendar.component(.year, from: lower) == calendar.component(.year, from: upper)
        return ResolvedDateContext(window: lower...upper, anchor: anchor, precision: precision,
                                   minimumAge: minimumAge, skipsYearStep: skips,
                                   usesSystemFallback: calendar.identifier != .gregorian)
    }
}

/// A context resolved against a calendar and a date.
public struct ResolvedDateContext: Sendable, Hashable {
    /// Start-of-day bounds, inclusive.
    public let window: ClosedRange<Date>
    public let anchor: Date
    public let precision: DatePrecision
    /// Non-nil only for `.birthDate` with `minimumAge > 0`: footer and unavailable reason are shown.
    public let minimumAge: Int?
    /// True when the window's lower and upper bounds are in the same calendar year.
    public let skipsYearStep: Bool
    /// True when the calendar isn't Gregorian: the UI renders the system picker instead.
    public let usesSystemFallback: Bool

    public init(window: ClosedRange<Date>, anchor: Date, precision: DatePrecision,
                minimumAge: Int?, skipsYearStep: Bool, usesSystemFallback: Bool = false) {
        self.window = window
        self.anchor = anchor
        self.precision = precision
        self.minimumAge = minimumAge
        self.skipsYearStep = skipsYearStep
        self.usesSystemFallback = usesSystemFallback
    }

    /// Whether the day containing `date` is inside the window.
    public func contains(_ date: Date, calendar: Calendar) -> Bool {
        window.contains(calendar.startOfDay(for: date))
    }
}
