# Public API (1.0)

Signatures are binding; parameter names and defaults must match. Internal design is free.

## ContextDateCore (re-exported by `ContextDatePicker` via `@_exported import ContextDateCore`)

```swift
public enum DatePrecision: Sendable, Hashable { case year, month, day }

public struct DatePickerContext: Sendable, Hashable {
    /// Adults: .birthDate(minimumAge: 18). maximumAge is inclusive. anchorAge nil → 35 if minimumAge >= 18, else 5.
    public static func birthDate(minimumAge: Int = 0, maximumAge: Int = 110,
                                 anchorAge: Int? = nil, now: Date? = nil) -> DatePickerContext
    /// Window today ... today + years, anchor today + years / 2 (integer division).
    public static func documentExpiry(years: Int = 10, now: Date? = nil) -> DatePickerContext
    /// Month precision. Window this month ... + 15 years, anchor + 3 years.
    public static var cardExpiry: DatePickerContext { get }
    public static func cardExpiry(now: Date?) -> DatePickerContext
    /// Window from ... to, anchor = middle of the window (rounded down to a day).
    public static func historical(from: Date, to: Date) -> DatePickerContext
    public static func custom(window: ClosedRange<Date>, anchor: Date, precision: DatePrecision) -> DatePickerContext

    /// Optional typed entry, default false.
    public var allowsTyping: Bool
    public func allowingTyping(_ on: Bool = true) -> DatePickerContext

    /// Resolve against a calendar and a date (now ?? Date()).
    public func resolve(calendar: Calendar, now: Date) -> ResolvedDateContext
}

public struct ResolvedDateContext: Sendable, Hashable {
    public let window: ClosedRange<Date>     // start-of-day bounds, inclusive
    public let anchor: Date
    public let precision: DatePrecision
    public let minimumAge: Int?              // non-nil only for .birthDate with minimumAge > 0 → footer + reason shown
    public let skipsYearStep: Bool           // true when window lower and upper are in the same calendar year
}
```

Window formulas (`d0` = start of day of `now` in `calendar.timeZone`):

- `.birthDate`: upper = `d0 − minimumAge years`; lower = `(d0 − (maximumAge + 1) years) + 1 day`.
- `.documentExpiry`: lower = `d0`, upper = `d0 + years`.
- `.cardExpiry`: lower = first day of `d0`'s month; upper = last day of the month `d0 + 15 years`.

The state machine (`ContextDatePickerModel`, `@MainActor`, `ObservableObject` so iOS 16 works) is internal but tested through `@testable import`.

## ContextDatePicker (SwiftUI)

```swift
public struct ContextDatePicker<Label: View>: View {
    // Mirrors every DatePicker initialiser (Binding<Date>), including:
    public init(selection: Binding<Date>, in range: ClosedRange<Date>,
                displayedComponents: DatePickerComponents = [.hourAndMinute, .date],
                @ViewBuilder label: () -> Label)
    public init(selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: …, label: …)
    public init(selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: …, label: …)
    public init(selection: Binding<Date>, displayedComponents: …, label: …)
    // Text-label variants: LocalizedStringKey and StringProtocol titles, as DatePicker has.

    // Extras (same shapes): selection: Binding<Date?>  and  selection: Binding<DateComponents?>
}

public enum ContextDatePickerStyle: Sendable { case compact, inline, sheet }   // only if M2 requires it

extension View {
    public func datePickerContext(_ context: DatePickerContext?) -> some View
    public func contextDatePickerStyle(_ style: ContextDatePickerStyle) -> some View   // only if M2 requires it
    public func contextDatePickerSelectionColor(_ color: Color) -> some View
    public func datePickerText(footer: LocalizedStringResource? = nil,
                               unavailableReason: LocalizedStringResource? = nil) -> some View
}
```

`range` passed by the app is intersected with the context window; if the intersection is empty, the context window wins and a debug `Logger` fault is logged.

## ContextDatePickerUIKit

```swift
@MainActor
open class ContextDatePickerView: UIControl {
    open var date: Date
    open var minimumDate: Date?
    open var maximumDate: Date?
    open var datePickerMode: UIDatePicker.Mode
    open var preferredDatePickerStyle: UIDatePickerStyle
    open var locale: Locale?
    open var calendar: Calendar!
    open var timeZone: TimeZone?
    open var context: DatePickerContext?
    open var text: ContextDatePickerText          // footer / unavailableReason overrides
    open var selectionColor: UIColor?
    open func setDate(_ date: Date, animated: Bool)
    // Sends .valueChanged when the user confirms a date.
}
```

## Test vectors (Gregorian, time zone Europe/Amsterdam, `now` = 2026-11-28 12:00)

| # | Input | Expected |
| --- | --- | --- |
| 1 | `.birthDate(minimumAge: 18)` | window 1915-11-29 … 2008-11-28; anchor year 1991; anchor decade 1990; `minimumAge` 18 |
| 2 | #1, is 2008-11-29 selectable? | no |
| 3 | #1, months enabled in 2008 | Jan–Nov; December disabled |
| 4 | #1, days enabled in Nov 2008 | 1–28; 29–30 disabled |
| 5 | #1, months enabled in 1915 | Nov, Dec; Nov days 29–30 only |
| 6 | `.birthDate(minimumAge: 0)` | window 1915-11-29 … 2026-11-28; anchor year 2021; `minimumAge` nil |
| 7 | `.birthDate(minimumAge: 18)`, now 2026-02-28 | upper 2008-02-28; 2008-02-29 disabled |
| 8 | `.birthDate(minimumAge: 18)`, now 2026-03-01 | upper 2008-03-01; 2008-02-29 enabled |
| 9 | `.birthDate(minimumAge: 18)`, now 2028-02-29 | upper 2010-02-28 |
| 10 | `.documentExpiry(years: 10)` | window 2026-11-28 … 2036-11-28; anchor 2031-11-28; day precision |
| 11 | `.cardExpiry` | window 2026-11-01 … 2041-11-30; anchor month 2029-11; month precision |
| 12 | Year grid, decade 1990 | cells 1989…2000 (12); 1989 and 2000 flagged edge |
| 13 | Decade paging from 1990 in #1 | next → 2000, next → stays 2000; prev repeatedly → stops at 1910 |
| 14 | State: 2000-02-29 picked, then year 1999 | day becomes 28, `leapDayMoved` notice set, step stays day |
| 15 | State: existing selection 1987-03-14 | opens at day step, decade 1980, breadcrumb year + month filled |
| 16 | Typed (allowsTyping), locale nl_NL, "14-03-1987" | 1987-03-14, step day |
| 17 | Typed, locale en_US, "03/14/1987" | 1987-03-14 |
| 18 | Typed "1987" | year 1987, month/day cleared, step month |
| 19 | Typed "01-01-2010" in #1 | rejected, selection unchanged |
| 20 | `.documentExpiry(years: 0)`-style window inside one year | `skipsYearStep` true, opens at month step |
| 21 | Calendar identifier `.japanese` | picker reports `usesSystemFallback == true` |
