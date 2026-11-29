import Foundation
import OSLog

/// Looks up the two translated strings. The app's own bundle wins over the package's.
/// Returns nil when no bundle has the key in the locale's language: the UI then hides the footer.
public enum PickerText {
    public enum Key: String, Sendable {
        case footer = "ContextDatePicker.footer"
        case unavailableReason = "ContextDatePicker.unavailableReason"
    }

    private static let sentinel = "\u{1}missing"

    /// Bundles to search, in order. Tests replace this.
    nonisolated(unsafe) static var bundles: [Bundle] = [Bundle.main, Bundle.module]

    private static func languageCode(_ id: String) -> String {
        id.replacingOccurrences(of: "_", with: "-").split(separator: "-").first.map(String.init)?.lowercased() ?? id
    }

    /// The `.lproj` bundle of `bundle` that best matches `locale`, if it is the same language.
    private static func localizedBundle(_ bundle: Bundle, locale: Locale) -> Bundle? {
        let wanted = locale.identifier.replacingOccurrences(of: "_", with: "-")
        let match = Bundle.preferredLocalizations(from: bundle.localizations, forPreferences: [wanted]).first
        guard let match, languageCode(match) == languageCode(wanted),
              let path = bundle.path(forResource: match, ofType: "lproj") else { return nil }
        return Bundle(path: path)
    }

    public static func string(_ key: Key, age: Int, locale: Locale) -> String? {
        for bundle in bundles {
            guard let lproj = localizedBundle(bundle, locale: locale) else { continue }
            let format = lproj.localizedString(forKey: key.rawValue, value: sentinel, table: nil)
            if format != sentinel { return String(format: format, locale: locale, age) }
        }
        reportMissing(locale: locale)
        return nil
    }

    #if DEBUG
    private static let reported = ReportedLanguages()
    private final class ReportedLanguages: @unchecked Sendable {
        private let lock = NSLock()
        private var seen = Set<String>()
        func firstTime(_ code: String) -> Bool {
            lock.lock(); defer { lock.unlock() }
            return seen.insert(code).inserted
        }
    }
    #endif

    private static func reportMissing(locale: Locale) {
        #if DEBUG
        let code = languageCode(locale.identifier)
        if reported.firstTime(code) {
            Logger(subsystem: "ContextDatePicker", category: "localization")
                .fault("Missing ContextDatePicker translation for language '\(code, privacy: .public)'. The footer is hidden.")
        }
        #endif
    }
}
