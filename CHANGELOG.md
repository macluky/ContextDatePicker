# Changelog

## [Unreleased]

## [1.0.0-rc.4] - 2026-12-10
- No library changes. CI runs and is green on iOS 18.5 and 26.2 (workflow fixed for the runner's Xcode 16.4), Demo UI tests no longer flake on slide transitions, docs updated.

## [1.0.0-rc.3] - 2026-12-09
- No library changes. Snapshot host date pinned, 24 stale snapshot images re-recorded, `HANDOFF.md` records the Demo re-run.

## [1.0.0-rc.2] - 2026-12-09
- VoiceOver: the adjustable element never announces or commits a disabled date; it starts at the nearest enabled value.
- VoiceOver: typing a date clears a stale adjustment from the previous step.
- Build plugin (SwiftPM): the app target's `.xcstrings`, `.lproj` folders and `ContextDatePicker.json` are inputs, so the localization check re-runs when they change.

## [1.0.0-rc.1] - 2026-11-30
- First release candidate: SwiftUI and UIKit pickers, presets, 34-language catalog, localization check plugin, Demo app, DocC, README.
