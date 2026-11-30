import Foundation
import Testing

/// Fails when a key or a plural category is missing for a language listed in docs/LANGUAGES.md.
/// CI runs it with `swift test --filter CatalogCompletenessTests`.
struct CatalogCompletenessTests {
    private let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    /// code -> required plural categories, parsed from the table in docs/LANGUAGES.md.
    private func listedLanguages() throws -> [String: [String]] {
        let text = try String(contentsOf: root.appendingPathComponent("docs/LANGUAGES.md"), encoding: .utf8)
        var out: [String: [String]] = [:]
        for line in text.split(separator: "\n") where line.hasPrefix("|") {
            let cells = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard cells.count >= 4, cells[1] != "Code", !cells[1].hasPrefix("---"), !cells[1].isEmpty else { continue }
            out[cells[1]] = cells[3].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        }
        return out
    }

    private func catalogStrings() throws -> [String: Any] {
        let data = try Data(contentsOf: packageCatalogURL())
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        return try #require(json?["strings"] as? [String: Any])
    }

    @Test func tableIsParsed() throws {
        let langs = try listedLanguages()
        #expect(langs.count == 34)
        #expect(langs["ar"]?.count == 6)
        #expect(langs["ja"] == ["other"])
    }

    @Test func everyListedLanguageHasBothKeysWithEveryPluralCategory() throws {
        let langs = try listedLanguages()
        let strings = try catalogStrings()
        for key in ["ContextDatePicker.footer", "ContextDatePicker.unavailableReason"] {
            let locs = try #require((strings[key] as? [String: Any])?["localizations"] as? [String: Any], "missing key \(key)")
            for (lang, categories) in langs {
                let entry = try #require(locs[lang] as? [String: Any], "\(key) missing for \(lang)")
                let plural = try #require(((entry["variations"] as? [String: Any])?["plural"]) as? [String: Any],
                                          "\(key) has no plural variations for \(lang)")
                for c in categories {
                    let unit = (plural[c] as? [String: Any])?["stringUnit"] as? [String: Any]
                    #expect((unit?["value"] as? String)?.contains("%lld") == true, "\(key) \(lang) missing category \(c)")
                    let state = unit?["state"] as? String
                    #expect(state == (lang == "en" ? "translated" : "needs_review"), "\(key) \(lang) state \(state ?? "nil")")
                }
            }
        }
    }

    @Test func catalogHasNoUnlistedLanguages() throws {
        let langs = Set(try listedLanguages().keys)
        let strings = try catalogStrings()
        for (key, value) in strings {
            let locs = ((value as? [String: Any])?["localizations"] as? [String: Any]) ?? [:]
            #expect(Set(locs.keys) == langs, "\(key) languages differ from docs/LANGUAGES.md")
        }
    }
}
