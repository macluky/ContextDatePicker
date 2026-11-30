#if os(iOS)
import SwiftUI
import ContextDateCore

/// `ObservableObject` (not `@Observable`) so iOS 16 works. Wraps the Core state machine.
@MainActor
final class ContextDatePickerModel: ObservableObject {
    @Published private(set) var state: PickerState
    @Published var typedText = ""
    let calendar: Calendar
    let locale: Locale

    init(resolved: ResolvedDateContext, calendar: Calendar, locale: Locale, selection: Date?) {
        var cal = calendar
        cal.locale = locale
        self.calendar = cal
        self.locale = locale
        state = PickerState(resolved: resolved, calendar: cal, selection: selection)
    }

    func selectYear(_ y: Int) { provisional = nil; state.selectYear(y) }
    func selectMonth(_ m: Int) { provisional = nil; state.selectMonth(m) }
    func selectDay(_ d: Int) { provisional = nil; state.selectDay(d) }
    func goBack(to step: PickerStep) { provisional = nil; state.goBack(to: step) }
    func showDecade(of year: Int) { state.showDecade(of: year) }
    func nextDecade() { state.nextDecade() }
    func previousDecade() { state.previousDecade() }

    // MARK: VoiceOver adjustment

    /// The value VoiceOver's increment/decrement is currently on. Reset whenever the step changes.
    @Published private(set) var provisional: Int?

    /// The value shown by the adjustable element for the current step.
    var adjustableValue: Int {
        if let provisional { return provisional }
        switch state.step {
        case .year: return state.year ?? state.anchorYear
        case .month: return state.month ?? state.anchorMonth
        default: return state.day ?? min(1, state.daysInMonth(year: adjustYear, month: adjustMonth))
        }
    }

    private var adjustYear: Int { state.year ?? state.anchorYear }
    private var adjustMonth: Int { state.month ?? state.anchorMonth }

    private var adjustableOptions: [Int] {
        switch state.step {
        case .year:
            let y = adjustYear
            let lo = max(y - 200, 0)
            return (lo...(y + 200)).filter { state.isYearEnabled($0) }
        case .month: return state.enabledMonths(inYear: adjustYear)
        default: return state.enabledDays(year: adjustYear, month: adjustMonth)
        }
    }

    /// Moves to the previous (-1) or next (+1) enabled value. Stops at the edges.
    func adjust(by direction: Int) {
        let options = adjustableOptions
        guard !options.isEmpty else { return }
        let current = adjustableValue
        if direction > 0 {
            provisional = options.first(where: { $0 > current }) ?? options.last
        } else {
            provisional = options.last(where: { $0 < current }) ?? options.first
        }
        if state.step == .year, let y = provisional { state.showDecade(of: y) }
    }

    /// VoiceOver's double-tap on the adjustable element: takes the value and moves to the next step.
    func commitAdjustment() {
        let value = adjustableValue
        switch state.step {
        case .year: selectYear(value)
        case .month: selectMonth(value)
        default: selectDay(value)
        }
        provisional = nil
    }

    func typedTextChanged() {
        state.applyTyped(typedText, locale: locale)
    }
}
#endif
