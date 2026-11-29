#if os(iOS)
import SwiftUI
import ContextDateCore

/// How a `ContextDatePicker` with a context presents itself.
///
/// SwiftUI has no public way to read the `DatePickerStyle` applied with `.datePickerStyle(_:)`,
/// so the picker has its own style modifier (see DECISIONS.md, M2).
public enum ContextDatePickerStyle: Sendable, Hashable {
    /// A field that opens a popover (adapts to a sheet on iPhone).
    case compact
    /// The grid, inline in the layout. Commits on day tap.
    case inline
    /// A field that opens a sheet. Default.
    case sheet
}

struct ContextDatePickerTextOverrides {
    var footer: LocalizedStringResource?
    var unavailableReason: LocalizedStringResource?
}

private struct ContextKey: EnvironmentKey { static let defaultValue: DatePickerContext? = nil }
private struct StyleKey: EnvironmentKey { static let defaultValue: ContextDatePickerStyle = .sheet }
private struct SelectionColorKey: EnvironmentKey { static let defaultValue: Color? = nil }
private struct TextKey: EnvironmentKey { static let defaultValue = ContextDatePickerTextOverrides() }

extension EnvironmentValues {
    var cdpContext: DatePickerContext? {
        get { self[ContextKey.self] }
        set { self[ContextKey.self] = newValue }
    }
    var cdpStyle: ContextDatePickerStyle {
        get { self[StyleKey.self] }
        set { self[StyleKey.self] = newValue }
    }
    var cdpSelectionColor: Color? {
        get { self[SelectionColorKey.self] }
        set { self[SelectionColorKey.self] = newValue }
    }
    var cdpText: ContextDatePickerTextOverrides {
        get { self[TextKey.self] }
        set { self[TextKey.self] = newValue }
    }
}

extension View {
    /// Declares what the date is for. Without a context the picker is the system `DatePicker`.
    public func datePickerContext(_ context: DatePickerContext?) -> some View {
        environment(\.cdpContext, context)
    }

    public func contextDatePickerStyle(_ style: ContextDatePickerStyle) -> some View {
        environment(\.cdpStyle, style)
    }

    public func contextDatePickerSelectionColor(_ color: Color) -> some View {
        environment(\.cdpSelectionColor, color)
    }

    /// Code overrides for the two translated strings.
    public func datePickerText(footer: LocalizedStringResource? = nil,
                               unavailableReason: LocalizedStringResource? = nil) -> some View {
        transformEnvironment(\.cdpText) { text in
            if let footer { text.footer = footer }
            if let unavailableReason { text.unavailableReason = unavailableReason }
        }
    }
}
#endif
