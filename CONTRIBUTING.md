# Contributing

Thanks for helping. Issues and pull requests are welcome. Maintainer: Chris Lukassen.

## Translations

ContextDatePicker has only two translatable strings, so reviewing a language takes a few minutes.

1. Open `Sources/ContextDatePicker/Resources/Localizable.xcstrings` in Xcode.
2. Pick your language. Entries marked **Needs Review** are machine translations.
3. Check `ContextDatePicker.footer` ("You must be %lld or older.") and `ContextDatePicker.unavailableReason` ("must be %lld or older"), including every plural form Xcode shows. The number is an age in years.
4. Fix what reads wrong, then mark the entries **Reviewed**.
5. Open a pull request titled `Review: <language>`. Say whether you are a native speaker.

Adding a language: add both keys with all plural forms Xcode lists, add the language to `docs/LANGUAGES.md`, and run `swift test --filter CatalogCompletenessTests`.

## Code

- Swift 6, strict concurrency, no third-party dependencies in `Package.swift`.
- Run `swift test` (Core and tools) and the Demo scheme tests (`cd Demo && xcodegen && xcodebuild test -scheme Demo …`) before opening a pull request.
- Behaviour changes need a test. UI changes need updated snapshots in light and dark.
- Decisions that change behaviour go in `DECISIONS.md`.
