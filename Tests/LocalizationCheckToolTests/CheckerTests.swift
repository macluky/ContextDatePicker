import Foundation
import Testing
@testable import LocalizationCheckTool

/// Fixture app folders: no gap, gap, gap covered by the app's own keys, ignored, treatMissingAsError.
struct CheckerTests {
    private let packageCatalog = packageCatalogURL()

    /// Writes a fixture app folder with a catalog (languages for a dummy string), optional own keys,
    /// extra `.lproj` folders and an optional config.
    private func makeApp(catalogLanguages: [String], ownKeysIn: [String] = [], lprojs: [String] = [],
                         config: String? = nil) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("cdp-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        func locs(_ langs: [String]) -> String {
            langs.map { "\"\($0)\": {\"stringUnit\": {\"state\": \"translated\", \"value\": \"x\"}}" }.joined(separator: ",")
        }
        var strings = "\"Hello\": {\"localizations\": {\(locs(catalogLanguages))}}"
        if !ownKeysIn.isEmpty {
            strings += ",\"ContextDatePicker.footer\": {\"localizations\": {\(locs(ownKeysIn))}}"
            strings += ",\"ContextDatePicker.unavailableReason\": {\"localizations\": {\(locs(ownKeysIn))}}"
        }
        let json = "{\"sourceLanguage\": \"en\", \"strings\": {\(strings)}, \"version\": \"1.0\"}"
        try json.write(to: dir.appendingPathComponent("Localizable.xcstrings"), atomically: true, encoding: .utf8)
        for l in lprojs {
            let lp = dir.appendingPathComponent("\(l).lproj")
            try FileManager.default.createDirectory(at: lp, withIntermediateDirectories: true)
            try "\"a\" = \"b\";".write(to: lp.appendingPathComponent("Localizable.strings"), atomically: true, encoding: .utf8)
        }
        if let config { try config.write(to: dir.appendingPathComponent("ContextDatePicker.json"), atomically: true, encoding: .utf8) }
        return dir
    }

    private func report(_ app: URL) -> CheckReport {
        Checker.run(appFiles: Checker.files(under: app), appDir: app, packageCatalog: packageCatalog)
    }

    @Test func noGap() throws {
        let app = try makeApp(catalogLanguages: ["en", "nl", "de", "pt-BR", "fr-CA"], lprojs: ["en", "Base"])
        let r = report(app)
        #expect(r.missing.isEmpty)
        #expect(r.diagnostics.isEmpty)
    }

    @Test func gapWarnsOncePerLanguage() throws {
        // The language is in the catalog and again as an .lproj folder: still one warning.
        let app = try makeApp(catalogLanguages: ["en", "nl", "fy"], lprojs: ["fy"])
        let r = report(app)
        #expect(r.missing == ["fy"])
        #expect(r.diagnostics.count == 1)
        #expect(r.diagnostics[0].hasPrefix("warning: "))
        #expect(!r.isError)
    }

    @Test func gapCoveredByAppKeys() throws {
        let app = try makeApp(catalogLanguages: ["en", "fy"], ownKeysIn: ["fy"])
        #expect(report(app).missing.isEmpty)
    }

    @Test func appKeysForOnlyOneKeyDoNotCover() throws {
        let dir = try makeApp(catalogLanguages: ["en", "fy"])
        let json = """
        {"sourceLanguage":"en","strings":{"ContextDatePicker.footer":{"localizations":{"fy":{"stringUnit":{"state":"translated","value":"x"}}}}},"version":"1.0"}
        """
        try json.write(to: dir.appendingPathComponent("Other.xcstrings"), atomically: true, encoding: .utf8)
        #expect(report(dir).missing == ["fy"])
    }

    @Test func ignoredLanguageIsSilent() throws {
        let app = try makeApp(catalogLanguages: ["en", "fy", "gd"], config: #"{"ignore": ["fy"]}"#)
        #expect(report(app).missing == ["gd"])
        let all = try makeApp(catalogLanguages: ["en", "fy"], config: #"{"ignore": ["fy"]}"#)
        #expect(report(all).diagnostics.isEmpty)
    }

    @Test func treatMissingAsErrorTurnsWarningsIntoErrors() throws {
        let app = try makeApp(catalogLanguages: ["en", "fy"], config: #"{"treatMissingAsError": true}"#)
        let r = report(app)
        #expect(r.isError)
        #expect(r.diagnostics.count == 1)
        #expect(r.diagnostics[0].hasPrefix("error: "))
        // Nothing missing: no error even with the flag.
        let ok = try makeApp(catalogLanguages: ["en", "nl"], config: #"{"treatMissingAsError": true}"#)
        #expect(!report(ok).isError)
    }

    @Test func regionalVariantsAreCoveredByTheirBaseLanguage() {
        #expect(Checker.isCovered("en-GB", by: ["en"]))
        #expect(Checker.isCovered("es-419", by: ["es"]))
        #expect(Checker.isCovered("zh-Hans-CN", by: ["zh-Hans"]))
        #expect(Checker.isCovered("pt", by: ["pt-BR", "pt-PT"]))
        #expect(!Checker.isCovered("zh-Hant", by: ["zh-Hans"]))
        #expect(!Checker.isCovered("fy", by: ["nl"]))
    }
}

func packageCatalogURL() -> URL {
    URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Sources/ContextDatePicker/Resources/Localizable.xcstrings")
}
