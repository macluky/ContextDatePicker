#if os(iOS)
import SwiftUI
import UIKit
import ContextDateCore

// MARK: - System strings

enum SystemStrings {
    /// "Cancel" and "Done" as the system words them, in the environment locale.
    static func string(_ key: String, locale: Locale) -> String {
        let uikit = Bundle(for: UIButton.self)
        let wanted = locale.identifier.replacingOccurrences(of: "_", with: "-")
        if let match = Bundle.preferredLocalizations(from: uikit.localizations, forPreferences: [wanted]).first,
           let path = uikit.path(forResource: match, ofType: "lproj"), let lproj = Bundle(path: path) {
            return lproj.localizedString(forKey: key, value: key, table: nil)
        }
        return key
    }
}

enum DateText {
    static func medium(_ date: Date, calendar: Calendar, locale: Locale) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: date)
    }
}

// MARK: - Inline

struct InlinePicker: View {
    let resolved: ResolvedDateContext
    let allowsTyping: Bool
    let adapter: SelectionAdapter
    let calendar: Calendar

    @Environment(\.locale) private var locale

    var body: some View {
        InlineHost(resolved: resolved, allowsTyping: allowsTyping, adapter: adapter,
                   calendar: calendar, locale: locale)
    }
}

private struct InlineHost: View {
    let adapter: SelectionAdapter
    let calendar: Calendar
    @StateObject private var model: ContextDatePickerModel
    let allowsTyping: Bool

    init(resolved: ResolvedDateContext, allowsTyping: Bool, adapter: SelectionAdapter,
         calendar: Calendar, locale: Locale) {
        self.adapter = adapter
        self.calendar = calendar
        self.allowsTyping = allowsTyping
        _model = StateObject(wrappedValue: ContextDatePickerModel(
            resolved: resolved, calendar: calendar, locale: locale, selection: adapter.get(calendar)))
    }

    var body: some View {
        PickerContent(model: model, allowsTyping: allowsTyping) {
            if model.state.isComplete { adapter.set(model.state.selectedDate, calendar) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("cdp.inlineGrid")
    }
}

// MARK: - Field + sheet

enum FieldPresentation { case sheet, popover }

struct FieldPicker<Label: View>: View {
    let resolved: ResolvedDateContext
    let allowsTyping: Bool
    let adapter: SelectionAdapter
    let calendar: Calendar
    let presentation: FieldPresentation
    let label: Label

    @State private var isPresented = false
    @Environment(\.locale) private var locale

    private var current: Date? { adapter.get(calendar) }

    var body: some View {
        Button { isPresented = true } label: {
            HStack {
                label
                Spacer()
                pill.accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(current.map { DateText.medium($0, calendar: calendar, locale: locale) } ?? "")
        .accessibilityIdentifier("cdp.compactField")
        .modifier(Presenter(isPresented: $isPresented, presentation: presentation) {
            PickerSheet(resolved: resolved, allowsTyping: allowsTyping, adapter: adapter,
                        calendar: calendar, label: label)
        })
    }

    @ViewBuilder private var pill: some View {
        Group {
            if let current {
                Text(DateText.medium(current, calendar: calendar, locale: locale))
                    .padding(.vertical, 7).padding(.horizontal, 12)
            } else {
                Image(systemName: "calendar")
                    .foregroundColor(.accentColor)
                    .frame(width: 48, height: 36)
            }
        }
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemFill)))
    }
}

private struct Presenter<Sheet: View>: ViewModifier {
    @Binding var isPresented: Bool
    let presentation: FieldPresentation
    @ViewBuilder let sheet: () -> Sheet

    func body(content: Content) -> some View {
        switch presentation {
        case .sheet: content.sheet(isPresented: $isPresented, content: sheet)
        case .popover: content.popover(isPresented: $isPresented, content: sheet)
        }
    }
}

struct PickerSheet<Label: View>: View {
    let resolved: ResolvedDateContext
    let allowsTyping: Bool
    let adapter: SelectionAdapter
    let calendar: Calendar
    let label: Label
    @Environment(\.locale) private var locale

    var body: some View {
        SheetHost(resolved: resolved, allowsTyping: allowsTyping, adapter: adapter,
                  calendar: calendar, locale: locale, label: label)
    }
}

private struct SheetHost<Label: View>: View {
    let adapter: SelectionAdapter
    let calendar: Calendar
    let allowsTyping: Bool
    let label: Label
    @StateObject private var model: ContextDatePickerModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    init(resolved: ResolvedDateContext, allowsTyping: Bool, adapter: SelectionAdapter,
         calendar: Calendar, locale: Locale, label: Label) {
        self.adapter = adapter
        self.calendar = calendar
        self.allowsTyping = allowsTyping
        self.label = label
        _model = StateObject(wrappedValue: ContextDatePickerModel(
            resolved: resolved, calendar: calendar, locale: locale, selection: adapter.get(calendar)))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                PickerContent(model: model, allowsTyping: allowsTyping)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
            }
        }
        .background(Color(.systemBackground))
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack {
            Button(SystemStrings.string("Cancel", locale: locale)) { dismiss() }
                .accessibilityIdentifier("cdp.cancel")
            Spacer()
            label.font(.headline).lineLimit(2).multilineTextAlignment(.center)
            Spacer()
            Button {
                if let date = model.state.selectedDate { adapter.set(date, calendar) }
                dismiss()
            } label: {
                Text(SystemStrings.string("Done", locale: locale)).fontWeight(.semibold)
            }
            .disabled(!model.state.isComplete)
            .accessibilityIdentifier("cdp.done")
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 8)
        .frame(minHeight: 44)
    }
}
#endif
