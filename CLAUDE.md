# Build brief: ContextDatePicker

You are building ContextDatePicker, an open source Swift package: a drop-in replacement for SwiftUI's `DatePicker` (and a source-compatible `UIDatePicker` alternative) that opens on the likely date for a declared context, such as a date of birth for someone 18 or older.

**This file is authoritative.** Where it differs from the spec, the README or the canvas, this file wins. Read it fully before writing code.

## Ground rules for this session

1. **Do not ask the user questions.** Every decision you need is below. If something is still open, pick the option closest to this brief, write it in `DECISIONS.md` (date, decision, reason, alternative rejected) and continue.
2. **Work milestone by milestone** (see "Build order"). Commit at the end of each milestone with message `M<n>: <summary>`. Never leave the build red at a commit.
3. **Publish automatically at the end (M8), not before.** Only after every automated test is green: create the public GitHub repository under the authenticated `gh` account, push, tag and create a release (exact steps in M8). Never publish a red build.
4. **No third-party dependencies in `Package.swift`.** Test-only tools that need packages (snapshot testing) live in the Demo project, not in the package.
5. **Run the tests you write.** `swift build` / `swift test` for Core; `xcodebuild test` on simulators for UI. A milestone is done only when its tests pass.
6. **At the end**, if memory tools are available, save a short status summary (status, decisions, open items) for the user's voice chats. Local files stay the source of truth.

Background (read-only, may not be reachable): spec https://claude.ai/artifact/RgN56foYcsXpycuTXgVrp2, design canvas https://claude.ai/artifact/W9sbak54oDqUQcoZLEcWKD. Everything you need from them is in this repo: `docs/API.md`, `docs/DESIGN.md`, `docs/LANGUAGES.md`.

## Locked decisions

| Topic | Decision |
| --- | --- |
| Name | `ContextDatePicker` (final for 1.0). Import as `import ContextDatePicker`. |
| Platforms | iOS 16+, Swift 6 language mode, strict concurrency. Xcode 16+. |
| Licence and maintainer | MIT, "Copyright (c) 2026 Chris Lukassen". Chris Lukassen is the maintainer and the contact in README and CONTRIBUTING. |
| Distribution | Swift Package Manager only. No CocoaPods, no Carthage. |
| v1.0 scope | SwiftUI **and** UIKit, presets, localization catalog, build plugin, Demo app, DocC, README. |
| Inference | **None.** The picker never guesses a context from the date range. No context = native behaviour. |
| No-context behaviour | Render the system `DatePicker` (SwiftUI) / embed a `UIDatePicker` (UIKit). This makes "behaves exactly like native" true by construction, and native styles keep working. |
| Fallbacks to the system picker | (a) no context set; (b) `Calendar` identifier isn't `.gregorian`; (c) `displayedComponents` contains `.hourAndMinute`. |
| Selection types | Primary initialisers take `Binding<Date>` exactly like `DatePicker`. Extra overloads: `Binding<Date?>` (empty field possible) and `Binding<DateComponents?>` (time-zone free). |
| Dates | A picked date is stored as start of day in the picker's `calendar.timeZone`. |
| Window maths | Calendar arithmetic only (`calendar.date(byAdding:)`). No legal rules. See `docs/API.md` for exact formulas and test vectors. |
| Anchor | `anchorAge` parameter on `.birthDate`, default 35 when `minimumAge >= 18`, else 5. No `.median(of:)` in 1.0. |
| Decade navigation | Swipe left/right on the year grid plus two 44 pt arrow buttons. No decade strip, no second level. |
| Breadcrumb | One compact text line of picked values as tappable links ("1987 › March ›"). The canvas also showed step words ("Pick a day"); they are dropped because they would add translated strings. |
| Typed entry | Optional, `allowsTyping`, default `false`. |
| Text | Only two translated keys: `ContextDatePicker.footer` and `ContextDatePicker.unavailableReason`, both `%lld` with plural variants. Shown only for `.birthDate` with `minimumAge > 0`. Title = the app's own label. Cancel/Done = system-provided labels. Decade label = locale-formatted numbers "1990 – 1999" (no grouping separator). Empty field = SF Symbol `calendar`, no text. |
| Languages | Ship both keys for every language in `docs/LANGUAGES.md`, machine-translated, catalog state `needs_review`. |
| Missing translation at runtime | Hide the footer; VoiceOver falls back to the system "dimmed" trait. Debug builds log one `Logger` fault per language per launch. Release builds log nothing. |
| App overrides | Apps override by adding the same two keys to their own `Localizable.xcstrings`; the picker looks up `Bundle.main` first, then its own bundle. `.datePickerText(footer:unavailableReason:)` also exists for code overrides. |
| Build plugin | `ContextDatePickerLocalizationCheck` (build tool plugin, Xcode + SwiftPM). Reads the app target's `.xcstrings` and `.lproj` languages, compares with the package catalog plus the app's own two keys, warns once per missing language. Honors `ContextDatePicker.json` (`ignore`, `treatMissingAsError`). |
| Style handling | Decided by the M2 simulator test (see M2). |
| Selection colour | Package asset colour `ContextSelection`: light `#0066CC`, dark `#0A6CDB`, white text on it (both ≥ 4.5:1). Override with `.contextDatePickerSelectionColor(_:)`. Links/arrows use `.tint`. |
| Analytics hooks | Not in 1.0. |
| Spec items superseded | `ContextDatePickerController` (use `ContextDatePickerView`), `init(…, context:)` (use `.datePickerContext`), `.compactField` style name, "decade strip", "typed entry in 0.5", children preset window of 25 years (use `maximumAge`). |

## Build order

Each milestone lists its exit criteria. Do them in order.

### M0 Skeleton
- `git init`, add `.gitignore` (Xcode, SwiftPM, DerivedData, `.DS_Store`).
- `Package.swift` is provided; make every target compile with placeholder files.
- The package also declares macOS 13 only so `swift test` can run Core and the plugin tool without a simulator. Guard all SwiftUI/UIKit code in `ContextDatePicker` and `ContextDatePickerUIKit` with `#if os(iOS)` so `swift build` on macOS still succeeds; do not ship macOS UI.
- Exit: `swift build` succeeds (Core at least); `xcodebuild -scheme ContextDatePicker -destination 'generic/platform=iOS Simulator' build` succeeds.

### M1 Core (`ContextDateCore`, Foundation only)
- Implement `DatePickerContext`, `DatePrecision`, `ResolvedContext` (window, anchor, precision, footer age), the picker state machine (`year → month → day → confirmed`, back-navigation, leap-day clamp with notice flag), decade paging (clamped to the window), and the optional typed-input parser.
- Write the unit tests from `docs/API.md` "Test vectors" first, then make them pass. Use Swift Testing (`import Testing`).
- Exit: `swift test --filter ContextDateCoreTests` green; every vector covered.

### M2 Style probe (test-first, before any real UI)
- Generate the Demo app (`Demo/project.yml`, `brew install xcodegen` if needed, then `xcodegen`).
- Write an XCUITest `StyleProbeTests` that shows `ContextDatePicker` **with a context** under `.datePickerStyle(.compact)`, `.graphical` and `.wheel`, and asserts which presentation appears via accessibility identifiers (`cdp.compactField`, `cdp.inlineGrid`).
- Try to read the applied style from the environment. If there is no public way, implement `.contextDatePickerStyle(.compact | .inline | .sheet)` and make the probe assert that instead. Do not use private API or reflection on SwiftUI internals.
- Record the outcome in `DECISIONS.md` and update the README "Styles" section to match.
- Exit: probe test green on the oldest and newest installed iOS simulator runtimes (target iOS 16; if no iOS 16 runtime is installed, use the oldest available and log it).

### M3 SwiftUI picker (`ContextDatePicker` target)
- Public API exactly as `docs/API.md`.
- Visuals and behaviour exactly as `docs/DESIGN.md` (compact field + sheet as default with a context; inline grid style).
- Fallback paths from "Locked decisions".
- Exit: Demo shows every preset; UI tests cover: open on anchor decade, swipe and arrows change decade and stop at window edges, pick year/month/day/Done, back via breadcrumb, disabled dates not tappable, existing value opens at day level, Japanese calendar shows the system picker, `.hourAndMinute` shows the system picker.

### M4 Accessibility, Dynamic Type, dark mode
- VoiceOver: each step has one adjustable element first in order (year/month/day), increment/decrement by one; a custom rotor "Decade" (year step). Grid cells stay accessible for Switch and Voice Control. Disabled dates: label + `unavailableReason` (or the dimmed trait if missing).
- Dynamic Type up to AX5: grids reflow 4×3 → 3×4 → 2×6; targets ≥ 44×44 pt; sheet uses `.large` detent at accessibility sizes and scrolls.
- Reduce Motion: no slide transitions between steps. Increase Contrast: use higher-contrast system colours.
- Snapshot tests (Demo project, swift-snapshot-testing): each preset × light/dark × `en`, `nl`, `ar` (RTL) × default and AX5.
- Exit: all green; an automated VoiceOver-style test (accessibility API) picks a date using only adjustable elements.

### M5 UIKit (`ContextDatePickerUIKit`)
- `ContextDatePickerView: UIControl`, API in `docs/API.md`; hosts the SwiftUI view; embeds `UIDatePicker` on fallback paths. Sends `.valueChanged`.
- Exit: UIKit demo screen + UI test mirroring the SwiftUI happy path.

### M6 Localization and build plugin
- `Sources/ContextDatePicker/Resources/Localizable.xcstrings` with both keys for every language in `docs/LANGUAGES.md`, plural variants per CLDR category for each language, state `needs_review` for all except `en` (state `translated`).
- `LocalizationCheckTool` (executable) + plugin; unit-test the tool with fixture app folders (no gap, gap, gap covered by app keys, ignored, treatMissingAsError).
- `CatalogCompletenessTests` in `LocalizationCheckToolTests`: parses the package catalog and `docs/LANGUAGES.md` and fails when a key or a plural category is missing for a listed language (CI runs it with `swift test --filter CatalogCompletenessTests`).
- Exit: tool tests green; adding the plugin to the Demo app with an extra Frisian (`fy`) localization produces exactly one warning.

### M7 Docs
- DocC catalog for `ContextDatePicker` with Getting Started, Presets, Localization, Migrating from UIDatePicker.
- `README.md`: replace `<owner>` with the GitHub login from `gh api user --jq .login` (if `gh` isn't authenticated, leave it and note it for M8); generate `docs/images/hero.png`, `steps-light.png`, `steps-dark.png` from UI-test screenshots (iPhone 16-class simulator, light and dark), composed side by side on a pure white background for light and black for dark.
- Fill `MIGRATING.md` and `CONTRIBUTING.md` (drafts provided).
- Exit: `xcodebuild docbuild` succeeds; README images exist and match the current UI.

### M8 CI and final check
- `.github/workflows/ci.yml` (draft provided): Core tests on every push; UI + snapshot + style probe on oldest and newest simulators.
- Walk the acceptance checklist below; tick each with the test that proves it.
- Write `HANDOFF.md`: what was built, test results, every `DECISIONS.md` entry summarised, and what is left for humans (usability test with 5 participants aged 50+, native-speaker translation reviews).
- Publish, only if every automated test is green:
  1. `gh auth status` must succeed. If it doesn't, stop here, add the commands below to `HANDOFF.md` and say so at the top of the file.
  2. `gh repo create ContextDatePicker --public --source . --push --description "Drop-in replacement for the iOS date picker that opens where the answer probably is"`
  3. Topics: `gh repo edit --add-topic swift,swiftui,ios,datepicker,accessibility,localization`
  4. Tag `1.0.0-rc.1` (not 1.0.0: the usability test and translation reviews are still open), push the tag, and `gh release create 1.0.0-rc.1 --prerelease --notes-file HANDOFF.md`.
  5. Put the repository URL at the top of `HANDOFF.md`, commit, push.
- Exit: all tests green; repository public with the release candidate; `HANDOFF.md` committed and pushed.

## Acceptance checklist (prove each with a test)

- [ ] Replacing `DatePicker` with `ContextDatePicker` in an existing SwiftUI form compiles and behaves natively (no context).
- [ ] With `.birthDate(minimumAge: 18)` and `now` = 2026-11-28: opens on the 1990s, 1991 ringed; latest selectable date 2008-11-28; 2008-11-29 disabled; earliest 1915-11-29.
- [ ] Any valid birthdate reachable in ≤ 4 taps (year, month, day, Done) plus one swipe per decade from the anchor.
- [ ] 29 February handled by calendar arithmetic, with tests (see vectors).
- [ ] With `allowsTyping`, "14-03-1987" (nl) and "03/14/1987" (en_US) both select 1987-03-14; without it no text field exists.
- [ ] Japanese calendar device setting → system picker. `.hourAndMinute` → system picker.
- [ ] VoiceOver path picks a date without the grid.
- [ ] AX5: no truncation, no target under 44×44 pt.
- [ ] Dark mode snapshots pass; selection contrast ≥ 4.5:1 in both modes.
- [ ] Style probe green on oldest and newest simulators.
- [ ] Missing language → exactly one build warning; none once covered or ignored; error with `treatMissingAsError`.
- [ ] Every language in `docs/LANGUAGES.md` has both keys.
- [ ] README, MIGRATING, CONTRIBUTING, LICENSE, DocC present and consistent with the code.

Not for this session (humans): usability test with 5 participants aged 50+ (pass: faster than the native wheel for at least 4 of 5); native-speaker translation reviews.
