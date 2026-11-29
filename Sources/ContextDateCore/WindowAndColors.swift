import Foundation

extension ResolvedDateContext {
    /// Intersects the context window with an app-supplied range. When the intersection is empty
    /// the context window wins and `rangeWasIgnored` is true (the UI logs a debug fault).
    public func intersecting(_ range: ClosedRange<Date>, calendar: Calendar)
        -> (context: ResolvedDateContext, rangeWasIgnored: Bool) {
        let lower = max(window.lowerBound, calendar.startOfDay(for: range.lowerBound))
        let upper = min(window.upperBound, calendar.startOfDay(for: range.upperBound))
        guard lower <= upper else { return (self, true) }
        let anchor = min(max(self.anchor, lower), upper)
        let skips = calendar.component(.year, from: lower) == calendar.component(.year, from: upper)
        return (ResolvedDateContext(window: lower...upper, anchor: anchor, precision: precision,
                                    minimumAge: minimumAge, skipsYearStep: skips,
                                    usesSystemFallback: usesSystemFallback), false)
    }
}

/// The `ContextSelection` asset colour, as hex, so contrast can be tested without a UI.
public enum SelectionColors {
    public static let lightHex: UInt32 = 0x0066CC
    public static let darkHex: UInt32 = 0x0A6CDB

    /// WCAG contrast ratio of white text on the given colour.
    public static func contrastWithWhite(hex: UInt32) -> Double {
        func lin(_ v: UInt32) -> Double {
            let c = Double(v) / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        let l = 0.2126 * lin((hex >> 16) & 0xFF) + 0.7152 * lin((hex >> 8) & 0xFF) + 0.0722 * lin(hex & 0xFF)
        return 1.05 / (l + 0.05)
    }
}
