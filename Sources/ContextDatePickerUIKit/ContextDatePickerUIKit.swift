#if os(iOS)
import SwiftUI
import UIKit
import ContextDatePicker

/// Code overrides for the two translated strings (UIKit counterpart of `.datePickerText`).
public struct ContextDatePickerText {
    public var footer: LocalizedStringResource?
    public var unavailableReason: LocalizedStringResource?

    public init(footer: LocalizedStringResource? = nil, unavailableReason: LocalizedStringResource? = nil) {
        self.footer = footer
        self.unavailableReason = unavailableReason
    }
}

/// Source-compatible alternative to `UIDatePicker` that opens on the likely date for a context.
///
/// Without a context, with a non-Gregorian calendar, or with a time mode it embeds a real
/// `UIDatePicker`, so it behaves exactly like the system control. Sends `.valueChanged` when the
/// user confirms a date.
@MainActor
open class ContextDatePickerView: UIControl {
    // MARK: Public API (mirrors UIDatePicker)

    open var date: Date = Date() { didSet { if date != oldValue { refresh() } } }
    open var minimumDate: Date? { didSet { rebuild() } }
    open var maximumDate: Date? { didSet { rebuild() } }
    open var datePickerMode: UIDatePicker.Mode = .date { didSet { rebuild() } }
    /// `.inline` shows the grid in the layout; every other style shows a field that opens a sheet.
    open var preferredDatePickerStyle: UIDatePickerStyle = .automatic { didSet { rebuild() } }
    open var locale: Locale? { didSet { rebuild() } }
    open var calendar: Calendar! = .current { didSet { rebuild() } }
    open var timeZone: TimeZone? { didSet { rebuild() } }
    open var context: DatePickerContext? { didSet { rebuild() } }
    open var text = ContextDatePickerText() { didSet { rebuild() } }
    open var selectionColor: UIColor? { didSet { rebuild() } }

    open func setDate(_ date: Date, animated: Bool) {
        self.date = date
        (embeddedSystemPicker)?.setDate(date, animated: animated)
    }

    // MARK: Internals

    private let model = Model()
    private var contentView: UIView?
    private var hosting: UIHostingController<HostedPicker>?
    private var embeddedSystemPicker: UIDatePicker?

    @MainActor
    final class Model: ObservableObject {
        @Published var date = Date()
        var onUserChange: (Date) -> Void = { _ in }
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        model.date = date
        model.onUserChange = { [weak self] new in
            guard let self else { return }
            self.date = new
            self.sendActions(for: .valueChanged)
        }
        rebuild()
    }

    private var effectiveCalendar: Calendar {
        var cal: Calendar = calendar ?? .current
        if let timeZone { cal.timeZone = timeZone }
        if let locale { cal.locale = locale }
        return cal
    }

    private var usesSystemPicker: Bool {
        context == nil || effectiveCalendar.identifier != .gregorian || datePickerMode != .date
    }

    private func refresh() {
        if model.date != date { model.date = date }
        embeddedSystemPicker?.date = date
    }

    open override func sizeThatFits(_ size: CGSize) -> CGSize {
        if let hosting { return hosting.sizeThatFits(in: size) }
        return contentView?.sizeThatFits(size) ?? super.sizeThatFits(size)
    }

    private func detachHosting() {
        guard let hosting else { return }
        hosting.willMove(toParent: nil)
        hosting.view.removeFromSuperview()
        hosting.removeFromParent()
        self.hosting = nil
    }

    private var parentViewController: UIViewController? {
        var responder: UIResponder? = next
        while let r = responder {
            if let vc = r as? UIViewController { return vc }
            responder = r.next
        }
        return nil
    }

    open override func didMoveToWindow() {
        super.didMoveToWindow()
        installHostingIfNeeded()
    }

    /// Standard containment order (addChild, add the view, didMove) so the sheet can be presented
    /// from the hosting controller. Needs a window to find the parent view controller.
    private func installHostingIfNeeded() {
        guard window != nil, let hosting, hosting.parent == nil, let parent = parentViewController else { return }
        parent.addChild(hosting)
        embed(hosting.view)
        hosting.didMove(toParent: parent)
    }

    private func embed(_ view: UIView) {
        view.translatesAutoresizingMaskIntoConstraints = false
        addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: leadingAnchor),
            view.trailingAnchor.constraint(equalTo: trailingAnchor),
            view.topAnchor.constraint(equalTo: topAnchor),
            view.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        contentView = view
        invalidateIntrinsicContentSize()
    }

    private func rebuild() {
        detachHosting()
        contentView?.removeFromSuperview()
        embeddedSystemPicker = nil
        let view: UIView
        if usesSystemPicker {
            let picker = UIDatePicker()
            picker.datePickerMode = datePickerMode
            picker.preferredDatePickerStyle = preferredDatePickerStyle
            picker.calendar = effectiveCalendar
            picker.locale = locale
            picker.timeZone = timeZone
            picker.minimumDate = minimumDate
            picker.maximumDate = maximumDate
            picker.date = date
            picker.addAction(UIAction { [weak self, weak picker] _ in
                guard let self, let picker else { return }
                self.date = picker.date
                self.sendActions(for: .valueChanged)
            }, for: .valueChanged)
            embeddedSystemPicker = picker
            view = picker
        } else {
            model.date = date
            let controller = UIHostingController(rootView: HostedPicker(owner: self))
            controller.sizingOptions = .intrinsicContentSize
            controller.view.backgroundColor = .clear
            hosting = controller
            view = controller.view
        }
        if hosting == nil {
            embed(view)
        } else {
            contentView = nil
            installHostingIfNeeded()
        }
    }

    /// Settings read by the hosted SwiftUI view when it renders.
    fileprivate var hostedSettings: (context: DatePickerContext?, style: ContextDatePickerStyle,
                                     calendar: Calendar, locale: Locale, color: Color?,
                                     min: Date?, max: Date?, text: ContextDatePickerText) {
        (context, preferredDatePickerStyle == .inline ? .inline : .sheet, effectiveCalendar,
         locale ?? .current, selectionColor.map { Color(uiColor: $0) }, minimumDate, maximumDate, text)
    }
}

// MARK: - Hosted SwiftUI

@MainActor
private struct HostedPicker: View {
    let owner: ContextDatePickerView
    @ObservedObject private var model: ContextDatePickerView.Model

    init(owner: ContextDatePickerView) {
        self.owner = owner
        model = owner.modelForHosting
    }

    var body: some View {
        let s = owner.hostedSettings
        let binding = Binding<Date>(get: { model.date }, set: { model.date = $0; model.onUserChange($0) })
        picker(binding, min: s.min, max: s.max)
            .datePickerContext(s.context)
            .contextDatePickerStyle(s.style)
            .datePickerText(footer: s.text.footer, unavailableReason: s.text.unavailableReason)
            .environment(\.calendar, s.calendar)
            .environment(\.locale, s.locale)
            .modifier(ColorModifier(color: s.color))
    }

    @ViewBuilder private func picker(_ binding: Binding<Date>, min: Date?, max: Date?) -> some View {
        switch (min, max) {
        case let (lo?, hi?) where lo <= hi:
            ContextDatePicker(selection: binding, in: lo...hi, displayedComponents: .date) { Text("") }
        case let (lo?, nil):
            ContextDatePicker(selection: binding, in: lo..., displayedComponents: .date) { Text("") }
        case let (nil, hi?):
            ContextDatePicker(selection: binding, in: ...hi, displayedComponents: .date) { Text("") }
        default:
            ContextDatePicker(selection: binding, displayedComponents: .date) { Text("") }
        }
    }
}

private struct ColorModifier: ViewModifier {
    let color: Color?
    func body(content: Content) -> some View {
        if let color { content.contextDatePickerSelectionColor(color) } else { content }
    }
}

extension ContextDatePickerView {
    fileprivate var modelForHosting: Model { model }
}
#endif
