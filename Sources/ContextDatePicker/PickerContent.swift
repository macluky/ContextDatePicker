#if os(iOS)
import SwiftUI
import ContextDateCore

// MARK: - Cell

struct PickerCell: View {
    enum Kind { case normal, edge, anchor, selected, disabled }

    let title: String
    let kind: Kind
    var height: CGFloat = 52
    var circle = false
    var font: Font = .title3
    var id: String
    var accessibilityLabel: String?
    let action: () -> Void

    @Environment(\.cdpSelectionColor) private var overrideColor
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    private var selectionColor: Color { overrideColor ?? Color("ContextSelection", bundle: .module) }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(font)
                .fontWeight(kind == .selected ? .semibold : .regular)
                .strikethrough(kind == .disabled)
                .foregroundColor(textColor)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(background)
                .overlay(ring)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .disabled(kind == .disabled)
        .accessibilityLabel(accessibilityLabel ?? title)
        .accessibilityAddTraits(kind == .selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private var textColor: Color {
        switch kind {
        case .selected: return .white
        case .edge: return contrast == .increased ? Color(.label) : Color(.secondaryLabel)
        case .disabled: return contrast == .increased ? Color(.secondaryLabel) : Color(.tertiaryLabel)
        default: return Color(.label)
        }
    }

    private var shape: AnyShape { circle ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: 12)) }

    @ViewBuilder private var background: some View {
        switch kind {
        case .selected: shape.fill(selectionColor)
        case .disabled: Color.clear
        default: shape.fill(Color(contrast == .increased ? .tertiarySystemFill : .secondarySystemFill))
        }
    }

    @ViewBuilder private var ring: some View {
        // A 4 pt stroke clipped to the shape leaves a 2 pt inner ring.
        if kind == .anchor { shape.stroke(Color.accentColor, lineWidth: 4).clipShape(shape) }
    }
}

// MARK: - Content

/// Breadcrumb, step header, grid, footer. Shared by the sheet and the inline presentation.
struct PickerContent: View {
    @ObservedObject var model: ContextDatePickerModel
    let allowsTyping: Bool
    /// Called after each user pick, so the inline presentation can commit.
    var onPick: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.cdpText) private var textOverrides
    /// True while a horizontal swipe is in progress, so the touch-up doesn't also tap a cell.
    @State private var isSwiping = false
    @Namespace private var rotorSpace

    private var state: PickerState { model.state }

    private var columns: [GridItem] {
        let count = typeSize >= .accessibility3 ? 2 : (typeSize.isAccessibilitySize ? 3 : 4)
        return Array(repeating: GridItem(.flexible(), spacing: 8), count: count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            adjustableElement
            if allowsTyping { typedField }
            breadcrumb
            if state.leapDayMoved { leapNotice }
            stepContent
                .id(state.step)
                .transition(reduceMotion ? .identity
                            : .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                          removal: .opacity))
            footer
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: state.step)
    }

    // MARK: VoiceOver

    /// One adjustable element per step, first in reading order. Swipe up/down changes the value,
    /// double-tap takes it and moves on. The grid cells stay reachable for Switch and Voice Control.
    private var adjustableElement: some View {
        let value: String
        let label: String
        switch state.step {
        case .year:
            value = number(model.adjustableValue)
            label = "\(number(state.decade)) – \(number(state.decade + 9))"
        case .month:
            value = model.calendar.standaloneMonthSymbols[model.adjustableValue - 1]
            label = number(state.year ?? state.anchorYear)
        default:
            value = number(model.adjustableValue)
            label = "\(model.calendar.standaloneMonthSymbols[(state.month ?? state.anchorMonth) - 1]) \(number(state.year ?? state.anchorYear))"
        }
        return Color.clear
            .frame(height: 1)
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityAddTraits(.isButton)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: model.adjust(by: 1)
                case .decrement: model.adjust(by: -1)
                @unknown default: break
                }
            }
            .accessibilityAction { model.commitAdjustment(); onPick() }
            .accessibilitySortPriority(10)
            .accessibilityIdentifier("cdp.adjustable")
    }

    /// Label for a disabled cell: the title plus the localized reason, when the date is too recent.
    private func disabledLabel(_ title: String, tooRecent: Bool) -> String {
        guard tooRecent, let age = state.resolved.minimumAge, age > 0,
              let reason = textOverrides.unavailableReason.map({ String(localized: $0) })
                ?? PickerText.string(.unavailableReason, age: age, locale: model.locale)
        else { return title } // SwiftUI adds the "dimmed" trait to disabled buttons.
        return "\(title), \(reason)"
    }

    private func isAfterWindow(year y: Int, month m: Int = 1, day d: Int = 1) -> Bool {
        guard let date = model.calendar.date(from: DateComponents(year: y, month: m, day: d)) else { return false }
        return date > state.resolved.window.upperBound
    }

    // MARK: Pieces

    private var numberFormatter: NumberFormatter {
        let f = NumberFormatter()
        f.locale = model.locale
        f.usesGroupingSeparator = false
        return f
    }

    private func number(_ n: Int) -> String { numberFormatter.string(from: NSNumber(value: n)) ?? String(n) }

    private var typedField: some View {
        let format = DateFormatter.dateFormat(fromTemplate: "ddMMyyyy", options: 0, locale: model.locale) ?? ""
        return TextField(format, text: $model.typedText)
            .keyboardType(.numberPad)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(.secondarySystemFill)))
            .accessibilityIdentifier("cdp.typedField")
            .onChange(of: model.typedText) { _ in model.typedTextChanged() }
    }

    private var breadcrumb: some View {
        HStack(spacing: 4) {
            ForEach(state.breadcrumb, id: \.self) { step in
                Button(crumbTitle(step)) { model.goBack(to: step) }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier(step == .year ? "cdp.breadcrumb.year" : "cdp.breadcrumb.month")
                Text(layoutDirection == .rightToLeft ? "‹" : "›")
                    .foregroundColor(Color(.tertiaryLabel))
                    .accessibilityHidden(true)
            }
            Spacer(minLength: 0)
        }
        .font(.subheadline)
        .frame(minHeight: 32)
    }

    private func crumbTitle(_ step: PickerStep) -> String {
        switch step {
        case .year: return number(state.year ?? 0)
        case .month: return model.calendar.standaloneMonthSymbols[(state.month ?? 1) - 1]
        default: return ""
        }
    }

    private var leapNotice: some View {
        let f = DateFormatter()
        f.locale = model.locale
        f.calendar = model.calendar
        f.setLocalizedDateFormatFromTemplate("dMMM")
        let cal = model.calendar
        let a = cal.date(from: DateComponents(year: 2000, month: 2, day: 29)).map(f.string) ?? ""
        let b = cal.date(from: DateComponents(year: 2000, month: 2, day: 28)).map(f.string) ?? ""
        return Text("\(a) → \(b)")
            .font(.caption)
            .foregroundColor(Color(.systemOrange).opacity(1))
            .accessibilityIdentifier("cdp.leapNotice")
    }

    @ViewBuilder private var stepContent: some View {
        switch state.step {
        case .year: yearStep
        case .month: monthStep
        case .day, .confirmed: dayStep
        }
    }

    // MARK: Year

    private var yearStep: some View {
        VStack(spacing: 8) {
            HStack {
                decadeButton("chevron.backward", enabled: state.canGoToPreviousDecade,
                             id: "cdp.prevDecade") { model.previousDecade() }
                Spacer()
                Text("\(number(state.decade)) – \(number(state.decade + 9))")
                    .font(.title3.bold())
                    .accessibilityIdentifier("cdp.decadeLabel")
                Spacer()
                decadeButton("chevron.forward", enabled: state.canGoToNextDecade,
                             id: "cdp.nextDecade") { model.nextDecade() }
            }
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(state.yearCells) { cell in
                    PickerCell(title: number(cell.year), kind: kind(for: cell), id: "cdp.year.\(cell.year)",
                               accessibilityLabel: cell.isEnabled ? nil
                                   : disabledLabel(number(cell.year), tooRecent: isAfterWindow(year: cell.year))) {
                        guard !isSwiping else { return }
                        model.selectYear(cell.year)
                        onPick()
                    }
                    .accessibilityRotorEntry(id: cell.year, in: rotorSpace)
                }
            }
            .accessibilityRotor("Decade") {
                ForEach(decades, id: \.self) { decade in
                    AccessibilityRotorEntry("\(number(decade)) – \(number(decade + 9))",
                                            id: max(decade, firstEnabledYear), in: rotorSpace) {
                        model.showDecade(of: decade)
                    }
                }
            }
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 40)
                .onChanged { value in
                    guard !isSwiping, abs(value.translation.width) > abs(value.translation.height) else { return }
                    isSwiping = true
                    // In LTR, dragging right reveals the previous decade; RTL mirrors that.
                    let draggedRight = value.translation.width > 0
                    if draggedRight == (layoutDirection == .leftToRight) { model.previousDecade() } else { model.nextDecade() }
                }
                .onEnded { _ in
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 300_000_000)
                        isSwiping = false
                    }
                })
        }
    }

    private var decades: [Int] {
        let lo = state.resolved.window.lowerBound, hi = state.resolved.window.upperBound
        let first = model.calendar.component(.year, from: lo) / 10 * 10
        let last = model.calendar.component(.year, from: hi) / 10 * 10
        return Array(stride(from: first, through: last, by: 10))
    }

    private var firstEnabledYear: Int { model.calendar.component(.year, from: state.resolved.window.lowerBound) }

    private func kind(for cell: YearCell) -> PickerCell.Kind {
        if !cell.isEnabled { return .disabled }
        if cell.year == state.year { return .selected }
        if cell.isAnchor { return .anchor }
        return cell.isEdge ? .edge : .normal
    }

    private func decadeButton(_ symbol: String, enabled: Bool, id: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .frame(minWidth: 44, minHeight: 44)
        .disabled(!enabled)
        .foregroundColor(enabled ? .accentColor : Color(.tertiaryLabel))
        .accessibilityIdentifier(id)
    }

    // MARK: Month

    private var monthStep: some View {
        let y = state.year ?? state.anchorYear
        let names = model.calendar.shortStandaloneMonthSymbols
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(1...12, id: \.self) { m in
                PickerCell(title: names[m - 1],
                           kind: !state.isMonthEnabled(year: y, month: m) ? .disabled
                                : (state.month == m ? .selected : .normal),
                           height: 56, font: .body, id: "cdp.month.\(m)",
                           accessibilityLabel: state.isMonthEnabled(year: y, month: m)
                               ? model.calendar.standaloneMonthSymbols[m - 1]
                               : disabledLabel(model.calendar.standaloneMonthSymbols[m - 1],
                                               tooRecent: isAfterWindow(year: y, month: m))) {
                    model.selectMonth(m)
                    onPick()
                }
            }
        }
    }

    // MARK: Day

    private var dayStep: some View {
        let y = state.year ?? state.anchorYear
        let m = state.month ?? state.anchorMonth
        let cal = model.calendar
        let symbols = cal.veryShortStandaloneWeekdaySymbols
        let first = cal.firstWeekday - 1
        let seven = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        return VStack(spacing: 4) {
            LazyVGrid(columns: seven, spacing: 4) {
                ForEach(0..<7, id: \.self) { i in
                    Text(symbols[(first + i) % 7])
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(Color(.secondaryLabel))
                        .accessibilityHidden(true)
                }
            }
            LazyVGrid(columns: seven, spacing: 4) {
                ForEach(0..<state.leadingBlanks(year: y, month: m), id: \.self) { _ in Color.clear.frame(height: 44) }
                ForEach(1...state.daysInMonth(year: y, month: m), id: \.self) { d in
                    PickerCell(title: number(d),
                               kind: !state.isDayEnabled(year: y, month: m, day: d) ? .disabled
                                    : (state.day == d ? .selected : .normal),
                               height: 44, circle: true, font: .body, id: "cdp.day.\(d)",
                               accessibilityLabel: state.isDayEnabled(year: y, month: m, day: d) ? nil
                                   : disabledLabel(number(d), tooRecent: isAfterWindow(year: y, month: m, day: d))) {
                        model.selectDay(d)
                        onPick()
                    }
                }
            }
        }
    }

    // MARK: Footer

    @ViewBuilder private var footer: some View {
        if let age = state.resolved.minimumAge {
            if let override = textOverrides.footer {
                Text(String(localized: override)).footnoteStyle()
            } else if let text = PickerText.string(.footer, age: age, locale: model.locale) {
                Text(text).footnoteStyle()
            }
        }
    }
}

private extension View {
    func footnoteStyle() -> some View {
        font(.footnote)
            .foregroundColor(Color(.secondaryLabel))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("cdp.footer")
    }
}
#endif
