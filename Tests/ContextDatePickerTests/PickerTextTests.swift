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

    @Test func missingLanguageReturnsNil() {
        #expect(PickerText.string(.footer, age: 18, locale: Locale(identifier: "fy_NL")) == nil)
    }
}
#endif // SwiftPM on macOS does not compile .xcstrings; these run under xcodebuild on a simulator.
