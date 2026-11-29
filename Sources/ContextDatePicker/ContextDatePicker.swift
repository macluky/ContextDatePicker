@_exported import ContextDateCore
#if os(iOS)
import SwiftUI

/// Drop-in replacement for `DatePicker`. Without a context (`.datePickerContext`) it renders the
/// system `DatePicker`; with one it opens on the likely date.
public struct ContextDatePicker<Label: View>: View {
    @Environment(\.cdpContext) private var context
    @Environment(\.cdpStyle) private var style
    @Environment(\.calendar) private var calendar

    private let selection: Binding<Date>
    private let range: ClosedRange<Date>?
    private let components: DatePickerComponents
    private let label: Label

    public init(selection: Binding<Date>, in range: ClosedRange<Date>,
                displayedComponents: DatePickerComponents = [.hourAndMinute, .date],
                @ViewBuilder label: () -> Label) {
        self.selection = selection
        self.range = range
        self.components = displayedComponents
        self.label = label()
    }

    public init(selection: Binding<Date>,
                displayedComponents: DatePickerComponents = [.hourAndMinute, .date],
                @ViewBuilder label: () -> Label) {
        self.selection = selection
        self.range = nil
        self.components = displayedComponents
        self.label = label()
    }

    private var usesSystemPicker: Bool {
        context == nil || calendar.identifier != .gregorian || components.contains(.hourAndMinute)
    }

    public var body: some View {
        if usesSystemPicker {
            if let range {
                DatePicker(selection: selection, in: range, displayedComponents: components) { label }
            } else {
                DatePicker(selection: selection, displayedComponents: components) { label }
            }
        } else {
            // M2 stub: presentation only. The real picker lands in M3.
            switch style {
            case .inline:
                Text(selection.wrappedValue, style: .date)
                    .accessibilityIdentifier("cdp.inlineGrid")
            case .compact, .sheet:
                HStack {
                    label
                    Spacer()
                    Text(selection.wrappedValue, style: .date)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("cdp.compactField")
            }
        }
    }
}
#endif
