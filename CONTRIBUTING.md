# Contributing

Thanks for helping. Issues and pull requests are welcome. Maintainer: Chris Lukassen.

## Translations

ContextDatePicker has only two translatable strings, so reviewing a language takes a few minutes.

1. Open `Sources/ContextDatePicker/Resources/Localizable.xcstrings` in Xcode.
2. Pick your language. Entries marked **Needs Review** are machine translations.
3. Check `ContextDatePicker.footer` ("You must be %lld or older.") and `ContextDatePicker.unavailableReason` ("must be %lld or older"), including every plural form Xcode shows. The number is an age in years.
4. Fix what reads wrong, then mark the entries **Reviewed**.
5. Open a pull request titled `Review: <language>`. Say whether you are a native speaker.

Adding a language: add the language to `docs/LANGUAGES.md` and to `scripts/gen-catalog.py` (or edit the catalog by hand), then run `swift test --filter CatalogCompletenessTests`. It fails when a key or plural category is missing for any listed language.

## Code

- Swift 6, strict concurrency, no third-party dependencies in `Package.swift`.
- Run `swift test` (Core and the localization tool), the package's iOS tests (`xcodebuild test -scheme ContextDatePicker-Package -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`) and the Demo tests (`cd Demo && xcodegen && xcodebuild test -scheme Demo -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`) before opening a pull request. Add `-skipPackagePluginValidation` to the Demo build.
- To keep CPU use down on a laptop, prefix with `nice -n 15` and add `-jobs 4 -parallel-testing-enabled NO`.
- Re-record snapshots with `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=all`, then run once more to confirm they match.
- CI (`.github/workflows/ci.yml`) runs the same suites on the oldest and newest iOS runtime the `macos-15` runner ships (currently 18.5 and 26.2). macOS jobs can wait a long time for a runner and get cancelled; re-run them with `gh run rerun <id> --failed`. When a run fails on snapshots, the `snapshot-failures-*` artifact holds the images.
- In UI tests tap grid cells with `tapWhenSettled()`, not `tap()`: a tap during the slide between steps can hit a neighbouring cell.
- Snapshot tests must not depend on the current date; pin it.
- Behaviour changes need a test. UI changes need updated snapshots in light and dark.
- Decisions that change behaviour go in `DECISIONS.md`.
