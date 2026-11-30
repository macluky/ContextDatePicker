import Foundation

/// Optional `ContextDatePicker.json` next to the app target's sources.
struct CheckConfig: Decodable, Equatable {
    var ignore: [String] = []
    var treatMissingAsError = false

    enum CodingKeys: String, CodingKey { case ignore, treatMissingAsError }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ignore = try c.decodeIfPresent([String].self, forKey: .ignore) ?? []
        treatMissingAsError = try c.decodeIfPresent(Bool.self, forKey: .treatMissingAsError) ?? false
    }
}

struct CheckReport: Equatable {
    /// Languages the app ships that neither the package, the app's own keys nor the config cover.
    var missing: [String] = []
    var isError = false

    /// One Xcode-style diagnostic per missing language.
    var diagnostics: [String] {
        missing.map {
            "\(isError ? "error" : "warning"): ContextDatePicker has no translation for '\($0)'. "
            + "Add the keys ContextDatePicker.footer and ContextDatePicker.unavailableReason to your "
            + "Localizable.xcstrings, or add \"\($0)\" to \"ignore\" in ContextDatePicker.json."
        }
    }
}

enum Checker {
    static let footerKey = "ContextDatePicker.footer"
    static let reasonKey = "ContextDatePicker.unavailableReason"
    static let configName = "ContextDatePicker.json"

    // MARK: Languages

    /// Languages of one `.xcstrings` file: its source language plus every language used by a string.
    static func catalogLanguages(_ url: URL) -> Set<String> {
        guard let json = readJSON(url) else { return [] }
        var langs = Set<String>()
        if let source = json["sourceLanguage"] as? String { langs.insert(source) }
        for (_, value) in (json["strings"] as? [String: Any]) ?? [:] {
            if let locs = (value as? [String: Any])?["localizations"] as? [String: Any] { langs.formUnion(locs.keys) }
        }
        return langs
    }

    /// Languages for which this catalog has both ContextDatePicker keys.
    static func languagesWithBothKeys(_ url: URL) -> Set<String> {
        guard let strings = readJSON(url)?["strings"] as? [String: Any] else { return [] }
        func langs(_ key: String) -> Set<String> {
            Set((((strings[key] as? [String: Any])?["localizations"]) as? [String: Any])?.keys.map { $0 } ?? [])
        }
        return langs(footerKey).intersection(langs(reasonKey))
    }

    /// Language of an `.lproj` directory name, ignoring `Base`.
    static func lprojLanguage(_ url: URL) -> String? {
        guard url.pathExtension == "lproj" else { return nil }
        let name = url.deletingPathExtension().lastPathComponent
        return name == "Base" ? nil : name
    }

    // MARK: Matching

    private static func base(_ code: String) -> String {
        code.replacingOccurrences(of: "_", with: "-").split(separator: "-").first.map { $0.lowercased() } ?? code.lowercased()
    }

    private static func normalized(_ code: String) -> String { code.replacingOccurrences(of: "_", with: "-").lowercased() }

    /// `fr-CA` is covered by `fr`; `pt` by `pt-BR`/`pt-PT`; `zh-Hans-CN` by `zh-Hans`.
    static func isCovered(_ language: String, by provided: Set<String>) -> Bool {
        let lang = normalized(language)
        let have = Set(provided.map(normalized))
        if have.contains(lang) { return true }
        // Walk up: zh-hans-cn -> zh-hans -> zh.
        var parts = lang.split(separator: "-").map(String.init)
        while parts.count > 1 {
            parts.removeLast()
            if have.contains(parts.joined(separator: "-")) { return true }
        }
        // A bare language is covered by any regional variant of it (pt by pt-BR).
        if !lang.contains("-") { return have.contains { base($0) == lang } }
        // zh-Hant-TW style handled above; script-less region (zh-TW) is not guessed.
        return false
    }

    // MARK: Check

    static func check(appLanguages: Set<String>, packageLanguages: Set<String>,
                      appOwnLanguages: Set<String>, config: CheckConfig) -> CheckReport {
        let provided = packageLanguages.union(appOwnLanguages)
        let ignored = Set(config.ignore.map(normalized))
        let missing = appLanguages
            .filter { !isCovered($0, by: provided) && !ignored.contains(normalized($0)) && !ignored.contains(base($0)) }
            .sorted()
        return CheckReport(missing: missing, isError: config.treatMissingAsError && !missing.isEmpty)
    }

    /// Scans files (catalogs and anything inside `.lproj` directories) the way the plugin hands them over.
    static func run(appFiles: [URL], appDir: URL?, packageCatalog: URL) -> CheckReport {
        var appLanguages = Set<String>()
        var own = Set<String>()
        for file in appFiles {
            if file.pathExtension == "xcstrings" {
                appLanguages.formUnion(catalogLanguages(file))
                own.formUnion(languagesWithBothKeys(file))
            } else if let lang = lprojLanguage(file.deletingLastPathComponent()) ?? lprojLanguage(file) {
                appLanguages.insert(lang)
            }
        }
        return check(appLanguages: appLanguages,
                     packageLanguages: languagesWithBothKeys(packageCatalog),
                     appOwnLanguages: own,
                     config: loadConfig(appDir: appDir, appFiles: appFiles))
    }

    static func loadConfig(appDir: URL?, appFiles: [URL]) -> CheckConfig {
        var candidates = appFiles.filter { $0.lastPathComponent == configName }
        if let appDir { candidates.append(appDir.appendingPathComponent(configName)) }
        for url in candidates {
            if let data = try? Data(contentsOf: url), let config = try? JSONDecoder().decode(CheckConfig.self, from: data) {
                return config
            }
        }
        return CheckConfig()
    }

    /// Recursively lists catalogs, `.lproj` contents and the config file under a directory.
    static func files(under dir: URL) -> [URL] {
        guard let e = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil,
                                                     options: [.skipsHiddenFiles]) else { return [] }
        var out: [URL] = []
        for case let url as URL in e {
            let skip = url.pathComponents.contains { $0 == ".build" || $0 == "DerivedData" || $0.hasSuffix(".xcodeproj") }
            if skip { continue }
            if url.pathExtension == "xcstrings" || url.lastPathComponent == configName
                || lprojLanguage(url.deletingLastPathComponent()) != nil { out.append(url) }
        }
        return out
    }

    private static func readJSON(_ url: URL) -> [String: Any]? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }
}
