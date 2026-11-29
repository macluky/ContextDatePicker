# Decisions

Log every decision made during the build that is not already in CLAUDE.md. Format: date · decision · reason · alternative rejected.

- 2026-11-28 · Breadcrumb shows picked values only, no step words · keeps translated text to two keys · "Pick a day" (canvas) would add three strings in 34 languages.
- 2026-11-28 · No context renders the system picker · makes "behaves natively" true by construction and keeps native styles · re-implementing native behaviour.
- 2026-11-28 · `skipsYearStep` when the window falls inside one calendar year · simple, testable rule · "fewer than 13 months" (ambiguous).
- 2026-11-28 · Children preset uses maximumAge (default 110) instead of a 25-year window · one formula for all birthdates · special-case window.
- 2026-11-28 · Package also declares macOS 13 · lets Core and the plugin tool run under `swift test` on CI without a simulator · iOS-only with xcodebuild for everything.
- 2026-11-29 · M2 style probe: SwiftUI has no public API to read the applied `DatePickerStyle`, so `.contextDatePickerStyle(.compact | .inline | .sheet)` is implemented (default `.sheet`); `.datePickerStyle` is ignored when a context is set · brief forbids private API and reflection · reading the style via SwiftUI internals. `.compact` opens a popover (adapts to a sheet on iPhone), `.sheet` always a sheet.
- 2026-11-29 · Probe ran only on iOS 26.5 (Xcode 26.6; the only runtime installed, about 8.5 GB). No iOS 16 runtime installed, so "oldest available" is 26.5 for now · disk space (about 20 GB free) · downloading an iOS 17 runtime later if space allows.
- 2026-11-29 · Package resource bundle needs real content for iOS codesign; shipped a minimal English `Localizable.xcstrings` at M0 (expanded in M6) · empty bundle fails CodeSign · placeholder file.
