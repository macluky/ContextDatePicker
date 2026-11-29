// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ContextDatePicker",
    defaultLocalization: "en",
    platforms: [.iOS(.v16), .macOS(.v13)], // macOS only so Core tests and the plugin tool run with `swift test`
    products: [
        .library(name: "ContextDatePicker", targets: ["ContextDatePicker"]),
        .library(name: "ContextDatePickerUIKit", targets: ["ContextDatePickerUIKit"]),
        .plugin(name: "ContextDatePickerLocalizationCheck", targets: ["ContextDatePickerLocalizationCheck"]),
    ],
    targets: [
        // Foundation only: presets, window maths, state machine, typed-input parser.
        .target(name: "ContextDateCore"),

        // SwiftUI picker. Re-exports ContextDateCore.
        .target(
            name: "ContextDatePicker",
            dependencies: ["ContextDateCore"],
            resources: [.process("Resources")]
        ),

        // UIKit control hosting the SwiftUI picker.
        .target(name: "ContextDatePickerUIKit", dependencies: ["ContextDatePicker"]),

        // Build tool plugin + its command-line tool.
        .executableTarget(name: "LocalizationCheckTool"),
        .plugin(
            name: "ContextDatePickerLocalizationCheck",
            capability: .buildTool(),
            dependencies: ["LocalizationCheckTool"]
        ),

        .testTarget(name: "ContextDateCoreTests", dependencies: ["ContextDateCore"]),
        .testTarget(name: "ContextDatePickerTests", dependencies: ["ContextDatePicker"]),
        .testTarget(name: "LocalizationCheckToolTests", dependencies: ["LocalizationCheckTool"]),
    ]
)
