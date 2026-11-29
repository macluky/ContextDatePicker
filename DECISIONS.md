# Decisions

Log every decision made during the build that is not already in CLAUDE.md. Format: date · decision · reason · alternative rejected.

- 2026-11-28 · Breadcrumb shows picked values only, no step words · keeps translated text to two keys · "Pick a day" (canvas) would add three strings in 34 languages.
- 2026-11-28 · No context renders the system picker · makes "behaves natively" true by construction and keeps native styles · re-implementing native behaviour.
- 2026-11-28 · `skipsYearStep` when the window falls inside one calendar year · simple, testable rule · "fewer than 13 months" (ambiguous).
- 2026-11-28 · Children preset uses maximumAge (default 110) instead of a 25-year window · one formula for all birthdates · special-case window.
- 2026-11-28 · Package also declares macOS 13 · lets Core and the plugin tool run under `swift test` on CI without a simulator · iOS-only with xcodebuild for everything.
