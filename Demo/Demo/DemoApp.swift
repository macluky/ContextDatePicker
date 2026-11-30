import SwiftUI
import ContextDatePicker
import ContextDatePickerUIKit

@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup { DemoRoot() }
    }
}

/// `-screen <name>` (launch argument) opens one screen directly. UI tests use this.
/// `-fixedNow YES` pins "now" to 2026-11-28 12:00 Europe/Amsterdam, as in docs/API.md.
struct DemoRoot: View {
    var body: some View {
        if let name = UserDefaults.standard.string(forKey: "screen") {
            ScreenView(name: name)
        } else {
            NavigationStack {
                List {
                    ForEach(Screens.all, id: \.self) { name in
                        NavigationLink(name) { ScreenView(name: name) }
                    }
                }
                .navigationTitle("ContextDatePicker")
            }
        }
    }
}

enum Screens {
    static let all = [
        "birth18", "birth0", "birth18-inline", "birth18-typed", "birth18-existing", "birth18-optional",
        "birth18-components", "uikit", "uikit-inline", "uikit-native", "document", "card", "historical", "native", "japanese", "hour-minute",
        "probe-compact", "probe-graphical", "probe-wheel", "probe-native",
        "probe-ctx-inline", "probe-ctx-compact", "probe-ctx-sheet",
    ]

    static var fixedNow: Bool { UserDefaults.standard.bool(forKey: "fixedNow") }

    static var amsterdam: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        return c
    }

    static var now: Date? {
        fixedNow ? amsterdam.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 12)) : nil
    }
}

struct ScreenView: View {
    let name: String
    @State private var date = Date()
    @State private var optionalDate: Date?
    @State private var components: DateComponents?

    private var calendar: Calendar { Screens.fixedNow ? Screens.amsterdam : .current }

    init(name: String) {
        self.name = name
        if name == "birth18-existing" {
            _date = State(initialValue: Screens.amsterdam.date(from: DateComponents(year: 1987, month: 3, day: 14))!)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if name.hasPrefix("uikit") {
                VStack { picker.environment(\.calendar, calendar).padding(); Spacer() }
            } else {
                Form { picker.environment(\.calendar, calendar) }
            }
            Text(valueText)
                .font(.footnote)
                .padding()
                .accessibilityIdentifier("demo.value")
        }
        .id(name)
    }

    private var valueText: String {
        let f = DateFormatter()
        f.calendar = Screens.amsterdam
        f.timeZone = Screens.amsterdam.timeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        switch name {
        case "birth18-optional": return optionalDate.map(f.string) ?? "none"
        case "birth18-components":
            return components.flatMap { Screens.amsterdam.date(from: $0) }.map(f.string) ?? "none"
        default: return f.string(from: date)
        }
    }

    @ViewBuilder private var picker: some View {
        let now = Screens.now
        let label = Text("Date of birth")
        switch name {
        case "birth18":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 18, now: now))
        case "birth0":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 0, now: now))
        case "birth18-inline":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 18, now: now))
                .contextDatePickerStyle(.inline)
        case "birth18-typed":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 18, now: now).allowingTyping())
        case "birth18-existing":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 18, now: now))
        case "birth18-optional":
            ContextDatePicker("Date of birth", selection: $optionalDate, displayedComponents: .date)
                .datePickerContext(.birthDate(minimumAge: 18, now: now))
        case "birth18-components":
            ContextDatePicker("Date of birth", selection: $components, displayedComponents: .date)
                .datePickerContext(.birthDate(minimumAge: 18, now: now))
        case "uikit", "uikit-inline", "uikit-native":
            UIKitPicker(date: $date, inline: name == "uikit-inline", native: name == "uikit-native", now: now)
                .frame(maxWidth: .infinity)
        case "document":
            ContextDatePicker("Expiry date", selection: $date, displayedComponents: .date)
                .datePickerContext(.documentExpiry(years: 10, now: now))
        case "card":
            ContextDatePicker("Card expiry", selection: $date, displayedComponents: .date)
                .datePickerContext(.cardExpiry(now: now))
        case "historical":
            ContextDatePicker("Founded", selection: $date, displayedComponents: .date)
                .datePickerContext(.historical(
                    from: Screens.amsterdam.date(from: DateComponents(year: 1800, month: 1, day: 1))!,
                    to: Screens.amsterdam.date(from: DateComponents(year: 2000, month: 12, day: 31))!))
        case "native":
            ContextDatePicker("Date", selection: $date, displayedComponents: .date)
        case "japanese":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 18, now: now))
                .environment(\.calendar, Calendar(identifier: .japanese))
        case "hour-minute":
            ContextDatePicker(selection: $date, displayedComponents: [.date, .hourAndMinute]) { label }
                .datePickerContext(.birthDate(minimumAge: 18, now: now))
        case "probe-compact":
            probe(.compact)
        case "probe-graphical":
            probe(.graphical)
        case "probe-wheel":
            probe(.wheel)
        case "probe-native":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }.datePickerStyle(.compact)
        case "probe-ctx-inline":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 18)).contextDatePickerStyle(.inline)
        case "probe-ctx-compact":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 18)).contextDatePickerStyle(.compact)
        case "probe-ctx-sheet":
            ContextDatePicker(selection: $date, displayedComponents: .date) { label }
                .datePickerContext(.birthDate(minimumAge: 18)).contextDatePickerStyle(.sheet)
        default:
            Text("Unknown screen \(name)")
        }
    }

    @ViewBuilder private func probe<S: DatePickerStyle>(_ style: S) -> some View {
        ContextDatePicker(selection: $date, displayedComponents: .date) { Text("Date of birth") }
            .datePickerContext(.birthDate(minimumAge: 18))
            .datePickerStyle(style)
    }
}

/// The UIKit control, hosted in SwiftUI so the same screens and value label work for UI tests.
struct UIKitPicker: UIViewRepresentable {
    @Binding var date: Date
    let inline: Bool
    let native: Bool
    let now: Date?

    func makeUIView(context: Context) -> ContextDatePickerView {
        let view = ContextDatePickerView()
        view.calendar = Screens.fixedNow ? Screens.amsterdam : .current
        view.datePickerMode = .date
        if !native { view.context = .birthDate(minimumAge: 18, now: now) }
        if inline { view.preferredDatePickerStyle = .inline }
        view.date = date
        view.addAction(UIAction { [weak view] _ in if let view { date = view.date } }, for: .valueChanged)
        view.accessibilityIdentifier = "uikit.picker"
        return view
    }

    func updateUIView(_ view: ContextDatePickerView, context: Context) {}

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: ContextDatePickerView, context: Context) -> CGSize? {
        let width = proposal.width ?? 340
        let fitted = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width, height: max(fitted.height, 44))
    }
}
