@_exported import ContextDateCore
#if os(iOS)
import SwiftUI
import OSLog

/// Drop-in replacement for `DatePicker`. Without a context (`.datePickerContext`) it renders the
/// system `DatePicker`; with one it opens on the likely date.
///
/// It also renders the system picker when the calendar isn't Gregorian or when the hour and minute
/// are displayed.
public struct ContextDatePicker<Label: View>: View {
    @Environment(\.cdpContext) private var context
    @Environment(\.cdpStyle) private var style
    @Environment(\.calendar) private var calendar

    let adapter: SelectionAdapter
    let range: RangeKind
    let components: DatePickerComponents
    let label: Label

    init(adapter: SelectionAdapter, range: RangeKind, components: DatePickerComponents, label: Label) {
        self.adapter = adapter
        self.range = range
        self.components = components
        self.label = label
    }

    private var usesSystemPicker: Bool {
        context == nil || calendar.identifier != .gregorian || components.contains(.hourAndMinute)
    }

    public var body: some View {
        if let context, !usesSystemPicker {
            let resolved = effectiveContext(context)
            switch style {
            case .inline:
                InlinePicker(resolved: resolved, allowsTyping: context.allowsTyping,
                             adapter: adapter, calendar: calendar)
            case .compact:
                FieldPicker(resolved: resolved, allowsTyping: context.allowsTyping, adapter: adapter,
                            calendar: calendar, presentation: .popover, label: label)
            case .sheet:
                FieldPicker(resolved: resolved, allowsTyping: context.allowsTyping, adapter: adapter,
                            calendar: calendar, presentation: .sheet, label: label)
            }
        } else {
            nativePicker
        }
    }

    private func effectiveContext(_ context: DatePickerContext) -> ResolvedDateContext {
        let resolved = context.resolve(calendar: calendar, now: Date())
        guard let closed = range.closedRange else { return resolved }
        let (result, ignored) = resolved.intersecting(closed, calendar: calendar)
        #if DEBUG
        if ignored {
            Logger(subsystem: "ContextDatePicker", category: "range")
                .fault("The `in:` range does not overlap the context window; the context window is used.")
        }
        #endif
        return result
    }

    @ViewBuilder private var nativePicker: some View {
        let binding = Binding<Date>(
            get: { adapter.get(calendar) ?? Date() },
            set: { adapter.set($0, calendar) })
        switch range {
        case .none:
            DatePicker(selection: binding, displayedComponents: components) { label }
        case let .closed(r):
            DatePicker(selection: binding, in: r, displayedComponents: components) { label }
        case let .from(r):
            DatePicker(selection: binding, in: r, displayedComponents: components) { label }
        case let .through(r):
            DatePicker(selection: binding, in: r, displayedComponents: components) { label }
        }
    }
}

// MARK: - Selection plumbing

enum RangeKind {
    case none
    case closed(ClosedRange<Date>)
    case from(PartialRangeFrom<Date>)
    case through(PartialRangeThrough<Date>)

    var closedRange: ClosedRange<Date>? {
        switch self {
        case .none: return nil
        case let .closed(r): return r
        case let .from(r): return r.lowerBound...Date.distantFuture
        case let .through(r): return Date.distantPast...r.upperBound
        }
    }
}

struct SelectionAdapter {
    var get: (Calendar) -> Date?
    var set: (Date?, Calendar) -> Void

    static func date(_ binding: Binding<Date>) -> SelectionAdapter {
        SelectionAdapter(get: { _ in binding.wrappedValue }, set: { date, _ in
            if let date { binding.wrappedValue = date }
        })
    }

    static func optionalDate(_ binding: Binding<Date?>) -> SelectionAdapter {
        SelectionAdapter(get: { _ in binding.wrappedValue }, set: { date, _ in binding.wrappedValue = date })
    }

    static func components(_ binding: Binding<DateComponents?>) -> SelectionAdapter {
        SelectionAdapter(
            get: { cal in binding.wrappedValue.flatMap { cal.date(from: $0) }.map { cal.startOfDay(for: $0) } },
            set: { date, cal in
                binding.wrappedValue = date.map { cal.dateComponents([.year, .month, .day], from: $0) }
            })
    }
}
#endif
