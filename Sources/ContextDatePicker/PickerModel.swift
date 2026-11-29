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

    func selectYear(_ y: Int) { state.selectYear(y) }
    func selectMonth(_ m: Int) { state.selectMonth(m) }
    func selectDay(_ d: Int) { state.selectDay(d) }
    func goBack(to step: PickerStep) { state.goBack(to: step) }
    func nextDecade() { state.nextDecade() }
    func previousDecade() { state.previousDecade() }

    func typedTextChanged() {
        state.applyTyped(typedText, locale: locale)
    }
}
#endif
