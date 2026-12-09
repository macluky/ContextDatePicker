import SnapshotTesting
import SwiftUI
import XCTest
import ContextDatePicker

/// Each preset × light/dark × en, nl, ar (RTL) × default and AX5, on the inline year step.
/// Reference images are recorded on the first run (`.missing`) into `__Snapshots__`.
/// Note: nl and ar have no footer text until M6 adds the translations; re-record after M6.
@MainActor
final class PresetSnapshotTests: XCTestCase {
    private let amsterdam: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        return c
    }()

    private var now: Date { amsterdam.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 12))! }

    private func context(_ name: String) -> (title: String, context: DatePickerContext) {
        switch name {
        case "birth18": return ("Date of birth", .birthDate(minimumAge: 18, now: now))
        case "birth0": return ("Date of birth", .birthDate(minimumAge: 0, now: now))
        case "document": return ("Expiry date", .documentExpiry(years: 10, now: now))
        case "card": return ("Card expiry", .cardExpiry(now: now))
        default:
            return ("Founded", .historical(
                from: amsterdam.date(from: DateComponents(year: 1800, month: 1, day: 1))!,
                to: amsterdam.date(from: DateComponents(year: 2000, month: 12, day: 31))!))
        }
    }

    private struct Host: View {
        let title: String
        let context: DatePickerContext
        let calendar: Calendar
        let now: Date
        @State private var date: Date
        init(title: String, context: DatePickerContext, calendar: Calendar, now: Date) {
            self.title = title; self.context = context; self.calendar = calendar; self.now = now
            _date = State(initialValue: now) // pinned: Date() would change the images every day
        }
        var body: some View {
            // A ScrollView, not a Form: Form's list loops in layout at AX5 inside a snapshot host.
            ScrollView {
                ContextDatePicker(selection: $date, displayedComponents: .date) { Text(title) }
                    .datePickerContext(context)
                    .contextDatePickerStyle(.inline)
                    .padding()
            }
            .background(Color(.systemGroupedBackground))
            .environment(\.calendar, calendar)
        }
    }

    func testBirth18() { snapshots("birth18") }
    func testBirth0() { snapshots("birth0") }
    func testDocument() { snapshots("document") }
    func testCard() { snapshots("card") }
    func testHistorical() { snapshots("historical") }

    private func snapshots(_ preset: String, testName: String = #function) {
        let languages = [("en", "en_US"), ("nl", "nl_NL"), ("ar", "ar")]
        let (title, ctx) = context(preset)
        for (lang, localeID) in languages {
            for dark in [false, true] {
                for ax5 in [false, true] {
                    let rtl = lang == "ar"
                    let view = Host(title: title, context: ctx, calendar: amsterdam, now: now)
                        .environment(\.locale, Locale(identifier: localeID))
                        .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
                    let vc = UIHostingController(rootView: view)
                    let traits = UITraitCollection(traitsFrom: [
                        UITraitCollection(userInterfaceStyle: dark ? .dark : .light),
                        UITraitCollection(preferredContentSizeCategory: ax5 ? .accessibilityExtraExtraExtraLarge : .large),
                        UITraitCollection(layoutDirection: rtl ? .rightToLeft : .leftToRight),
                    ])
                    let name = "\(lang)-\(dark ? "dark" : "light")-\(ax5 ? "ax5" : "default")"
                    // AX5 text wraps a little differently between iOS point releases, so those images get more slack.
                    let precision: Float = ax5 ? 0.95 : 0.99
                    let perceptual: Float = ax5 ? 0.9 : 0.97
                    assertSnapshot(of: vc, as: .image(on: .iPhone13, precision: precision, perceptualPrecision: perceptual, traits: traits), named: name, testName: testName)
                }
            }
        }
    }
}
