#if os(iOS)
import Foundation
import Testing
@testable import ContextDatePicker

@Suite("PickerText", .serialized)
struct PickerTextTests {
    @Test func englishFooterAndReason() {
        #expect(PickerText.string(.footer, age: 18, locale: Locale(identifier: "en_US")) == "You must be 18 or older.")
        #expect(PickerText.string(.unavailableReason, age: 21, locale: Locale(identifier: "en_GB")) == "must be 21 or older")
    }

    @Test func everyShippedLanguageResolves() {
        for id in ["nl_NL", "ar", "de_DE", "ja_JP", "pt_BR", "pt_PT", "zh-Hans", "zh-Hant", "ru_RU", "nb_NO", "he_IL"] {
            let footer = PickerText.string(.footer, age: 18, locale: Locale(identifier: id))
            #expect(footer?.contains("18") == true, "\(id): \(footer ?? "nil")")
        }
        #expect(PickerText.string(.footer, age: 18, locale: Locale(identifier: "nl_NL")) == "Minimumleeftijd: 18")
    }

    @Test func missingLanguageReturnsNil() {
        #expect(PickerText.string(.footer, age: 18, locale: Locale(identifier: "fy_NL")) == nil)
    }
}
#endif // SwiftPM on macOS does not compile .xcstrings; these run under xcodebuild on a simulator.
