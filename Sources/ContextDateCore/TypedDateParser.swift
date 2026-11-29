import Foundation

/// Parses typed dates in the order the locale uses ("14-03-1987" for nl, "03/14/1987" for en_US).
public enum TypedDateParser {
    public enum Result: Sendable, Hashable {
        case year(Int)
        case full(year: Int, month: Int, day: Int)
    }

    private enum Part { case day, month, year }

    /// Component order of the locale's numeric short date, e.g. [.day, .month, .year].
    private static func order(for locale: Locale) -> [Part] {
        let format = DateFormatter.dateFormat(fromTemplate: "yMd", options: 0, locale: locale) ?? "dMy"
        var order: [Part] = []
        for ch in format {
            let part: Part?
            switch ch {
            case "d": part = .day
            case "M", "L": part = .month
            case "y", "u": part = .year
            default: part = nil
            }
            if let part, !order.contains(part) { order.append(part) }
        }
        for p in [Part.day, .month, .year] where !order.contains(p) { order.append(p) }
        return order
    }

    public static func parse(_ text: String, locale: Locale) -> Result? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Accept any Unicode decimal digits; everything else separates groups.
        var groups: [String] = []
        var current = ""
        for scalar in trimmed.unicodeScalars {
            if let v = scalar.properties.numericType == .decimal ? scalar.properties.numericValue : nil {
                current.append(String(Int(v)))
            } else {
                if !current.isEmpty { groups.append(current); current = "" }
                if !CharacterSet.punctuationCharacters.union(.whitespaces).union(.symbols).contains(scalar) { return nil }
            }
        }
        if !current.isEmpty { groups.append(current) }

        let order = order(for: locale)

        if groups.count == 1, let only = groups.first {
            if only.count == 4, let y = Int(only) { return .year(y) }
            if only.count == 8 {
                // Same order as the locale, without separators.
                var values: [Part: String] = [:]
                var idx = only.startIndex
                for part in order {
                    let len = part == .year ? 4 : 2
                    let end = only.index(idx, offsetBy: len)
                    values[part] = String(only[idx..<end])
                    idx = end
                }
                return build(values)
            }
            return nil
        }

        guard groups.count == 3 else { return nil }
        var values: [Part: String] = [:]
        for (i, part) in order.enumerated() { values[part] = groups[i] }
        return build(values)
    }

    private static func build(_ values: [Part: String]) -> Result? {
        guard let ys = values[.year], ys.count == 4,
              let y = Int(ys), let m = values[.month].flatMap({ Int($0) }), let d = values[.day].flatMap({ Int($0) }),
              (1...12).contains(m), d >= 1 else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        guard let first = cal.date(from: DateComponents(year: y, month: m, day: 1)),
              let range = cal.range(of: .day, in: .month, for: first), range.contains(d) else { return nil }
        return .full(year: y, month: m, day: d)
    }
}
