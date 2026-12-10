# ContextDatePicker 1.0.0-rc.4: handoff

Repository: https://github.com/macluky/ContextDatePicker
Release: https://github.com/macluky/ContextDatePicker/releases/tag/1.0.0-rc.4

Release candidate, not 1.0.0: the usability test and the native-speaker translation reviews are still open (see "Left for humans").

## Changes since rc.1

- **rc.4** (after rc.3): CI now runs and is green (see "Known limits"); the flaky Demo UI taps are fixed. No library changes.
- **rc.3** adds no library changes over rc.2: the snapshot host date is pinned, the 24 stale snapshot images are re-recorded, and `HANDOFF.md` records the Demo re-run.
- **VoiceOver adjustment:** the adjustable element never announces or commits a disabled date (it starts at the nearest enabled value), and typing a date clears a stale VoiceOver value from the previous step. Two new tests in `AdjustmentTests`.
- **Build plugin (SwiftPM):** the app target's `.xcstrings`, `.lproj` folders and `ContextDatePicker.json` are now plugin inputs, so the check re-runs when they change. Checked on a fixture package: warning appears, disappears when the keys are added, returns when removed.
- Demo suites re-run on 2026-12-09 (iOS 26.5, iPhone 17 Pro): UI tests 26 of 27 passed on the full run; the one failure, `AccessibilityTests.testAdjustableElementPerStep` (sheet did not appear in time), passed when re-run alone, so it was flaky; the wait for the adjustable element after the sheet opens was raised from 5 s to 15 s and the accessibility suite then passed 3 repeated runs in a row. Snapshot tests first showed 24 of 60 mismatches because the snapshot host started from `Date()`; it now starts from the pinned date 2026-11-28, the 24 affected images were re-recorded, and the suite passes (60 images, 0 failures).

## What was built

- **ContextDateCore** (Foundation only): `DatePickerContext` presets, `ResolvedDateContext`, the year → month → day state machine with leap-day clamping, decade paging, and the typed-input parser.
- **ContextDatePicker** (SwiftUI): drop-in `DatePicker` replacement with `Date`, `Date?` and `DateComponents?` selections. A field that opens a sheet (default), a popover style, and an inline grid. Falls back to the system `DatePicker` with no context, a non-Gregorian calendar or `.hourAndMinute`.
- **ContextDatePickerUIKit**: `ContextDatePickerView: UIControl`, embeds `UIDatePicker` on the same fallback paths and for non-date modes.
- **Accessibility:** one adjustable element per step first in reading order, a "Decade" rotor, reasons on unavailable dates, Dynamic Type to AX5, Reduce Motion, Increase Contrast.
- **Localization:** 34-language catalog (two keys, CLDR plural categories, `needs_review` except English), `LocalizationCheckTool` and the `ContextDatePickerLocalizationCheck` build tool plugin (SwiftPM and Xcode).
- **Demo app, DocC catalog, README, MIGRATING, CONTRIBUTING, CI workflow.**

## Test results (iOS 26.5 simulator, iPhone 17 Pro, Xcode 26.6)

| Suite | Result |
| --- | --- |
| `swift test` Core + localization tool + catalog completeness | 42 tests pass |
| Package iOS tests (`ContextDatePicker-Package`): text lookup in 11 languages, VoiceOver adjustment | 9 tests pass (rc.2) |
| Demo UI tests (flow 14, style probe 4, accessibility 4, UIKit 3, screenshots 2) | 27 tests pass (one flake fixed after the re-run, see above) |
| Demo snapshot tests (5 presets × light/dark × en/nl/ar × default/AX5) | 5 tests, 60 images, pass (re-recorded 24 on 2026-12-09) |
| `xcodebuild docbuild` | succeeds |
| Demo build with the plugin and a `fy` localization | exactly 1 warning |

Test runs were throttled (`nice`, 4 jobs, one simulator) at the maintainer's request.

## Acceptance checklist

- [x] `DatePicker` → `ContextDatePicker` compiles and behaves natively with no context: `PickerFlowTests.testNoContextShowsSystemPicker`, `StyleProbeTests.testNoContextShowsSystemPicker`.
- [x] `.birthDate(minimumAge: 18)` with `now` = 2026-11-28: Core vectors 1–5 (window 1915-11-29 … 2008-11-28, 2008-11-29 disabled); `testOpensOnAnchorDecade` (opens on the 1990s, 1991 is the anchor); `testDisabledDatesAreNotTappable`.
- [x] Any date in ≤ 4 taps plus one swipe per decade: `testPickYearMonthDayDone` (year, month, day, Done) and `testArrowsAndSwipeStopAtWindowEdges`.
- [x] 29 February: Core vectors 7, 8, 9 and 14.
- [x] Typed entry: Core vectors 16–19 (nl `14-03-1987`, en_US `03/14/1987`); `testTypedEntryOnlyWhenAllowed` (no text field without `allowsTyping`).
- [x] Japanese calendar and `.hourAndMinute` show the system picker: `testJapaneseCalendarShowsSystemPicker`, `testHourAndMinuteShowsSystemPicker`.
- [x] VoiceOver path without the grid: `AdjustmentTests.picksADateUsingOnlyAdjustments` (model level; see limits below).
- [x] AX5: no target under 44 × 44 pt, grids reflow to two columns: `AccessibilityTests.testAX5GridsReflowAndTargetsAre44pt`, `testDefaultSizeTargetsAre44pt`. No truncation is checked in the AX5 snapshots (the decade label wraps).
- [x] Dark mode snapshots pass and selection contrast ≥ 4.5:1 in both modes: `PresetSnapshotTests`, `WindowAndColorsTests` (contrast of `#0066CC` and `#0A6CDB` against white).
- [~] **Style probe green on the oldest and newest simulators:** green in CI on iOS 18.5 and 26.2 (the oldest and newest runtimes the `macos-15` runner ships) and locally on 26.5. Not proven on iOS 16, because neither the runner nor this machine has an iOS 16 runtime.
- [x] Missing language → exactly one warning; none once covered or ignored; error with `treatMissingAsError`: `CheckerTests` (all five fixtures) and the Demo build (one `fy` warning).
- [x] Every language in `docs/LANGUAGES.md` has both keys with every plural category: `CatalogCompletenessTests`.
- [x] README, MIGRATING, CONTRIBUTING, LICENSE, DocC present and checked against the code.

## Known limits and things not proven

- **CI** (`.github/workflows/ci.yml`) is green on `main`: core, catalog, package-ios, and the Demo UI, snapshot and style-probe suites on iOS 18.5 and 26.2 (run 48410621258). It needed fixes: `@MainActor` on the UI test classes for the runner's Xcode 16.4, a matrix of runtimes the runner has, more tolerance for AX5 snapshots across iOS releases (precision 0.95, perceptual 0.9), and UI taps that wait for the grid to settle. macOS jobs sometimes wait a long time for a runner and are cancelled; re-run them. Snapshot images were recorded on iOS 26.5.
- **The Decade rotor** is declared but has no automated test. Check it with VoiceOver on a device.
- **XCUITest cannot drive custom adjustable elements,** so the VoiceOver path is tested at model level, and the UI tests check the element's label and value.
- **The inline style does not follow later external changes to its binding.** It reads the selection once when it appears.
- The Demo's initial value is today, which is outside the birth window, so screenshots show "Nov 30, 2026" behind the sheet.
- The plugin uses `Path`-based PackagePlugin APIs (deprecated warnings on Xcode 26) because the package is on swift-tools-version 6.0.
- Screenshots come from an iPhone 17 Pro, not an iPhone 16-class device.

## Decisions

Every entry is in [DECISIONS.md](DECISIONS.md). In short:

- **Behaviour:** no context renders the system picker; breadcrumb shows values only; `skipsYearStep` when the window is inside one calendar year; children preset uses `maximumAge`.
- **M2 style probe:** no public way to read `.datePickerStyle`, so `.contextDatePickerStyle(.compact | .inline | .sheet)` is the picker's own modifier (default `.sheet`).
- **Accessibility (M4):** one 1 pt adjustable element per step; the rotor name is a literal English string; disabled cells get the reason only when the date is too recent; decade arrows have a 44 pt button frame; the AX5 decade label wraps; snapshots use a `ScrollView` host.
- **UIKit (M5):** child `UIHostingController` instead of `UIHostingConfiguration`; only `.inline` shows the grid inline; the whole field row is tappable.
- **Localization (M6):** number-neutral machine wording so every plural category is correct; `unavailableReason` reuses the footer wording; the plugin finds the catalog relative to its own file; the Demo keeps its `fy` warning on purpose.
- **Environment:** one iOS runtime (26.5), a placeholder catalog at M0 for codesign, test runs throttled.

## Left for humans

1. **Usability test** with 5 participants aged 50+. Pass: faster than the native wheel for at least 4 of 5.
2. **Native-speaker translation reviews** for the 33 non-English languages (see CONTRIBUTING.md). All are `needs_review`.
3. Check the **Decade rotor** and the full VoiceOver flow on a real device.
4. Add an iOS 16 runtime locally (about 8 GB) and run the style probe and UI tests on it.
