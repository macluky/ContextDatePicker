# Localization

Only two strings need translating.

## The two keys

| Key | English |
| --- | --- |
| `ContextDatePicker.footer` | You must be %lld or older. |
| `ContextDatePicker.unavailableReason` | must be %lld or older |

They are shown only for `.birthDate` with a minimum age above zero. Month and weekday names, date order, Cancel and Done come from the system. The title is your own label.

## Shipped languages

The package ships both keys for the 34 languages in `docs/LANGUAGES.md`. They are machine translations marked `needs_review`. Regional variants fall back to their base language.

## Your own wording

Add the same two keys to your app's `Localizable.xcstrings`. ``PickerText`` looks in the app bundle first, then the package. In code, use `.datePickerText(footer:unavailableReason:)`. In UIKit, set `ContextDatePickerView.text`.

## Missing languages

If neither bundle has a key for the user's language, the footer is hidden and VoiceOver falls back to the system "dimmed" trait. Debug builds log one fault per language per launch; release builds log nothing.

Add the `ContextDatePickerLocalizationCheck` build tool plugin to your app target to get one warning per missing language. Configure it with `ContextDatePicker.json`:

```json
{ "ignore": ["fy"], "treatMissingAsError": false }
```
