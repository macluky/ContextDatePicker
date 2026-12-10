<p align="center">
  <img src="docs/images/hero.png" alt="ContextDatePicker: the closed field, then a date of birth sheet opening on the 1990s, then the day step" width="720">
</p>

<h1 align="center">ContextDatePicker</h1>

<p align="center">
  <strong>A drop-in replacement for iOS's date picker that opens where the answer probably is.</strong><br>
  Birthdates in four taps instead of fifty notches on a wheel.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-16%2B-0066CC" alt="iOS 16+">
  <img src="https://img.shields.io/badge/Swift-6-F05138" alt="Swift 6">
  <img src="https://img.shields.io/badge/SPM-compatible-brightgreen" alt="Swift Package Manager">
  <img src="https://img.shields.io/badge/SwiftUI%20%2B%20UIKit-supported-1C1C1E" alt="SwiftUI and UIKit">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT licence">
</p>

---

## Why

Ask a 58-year-old for their date of birth on iOS and the picker opens on **today**. They then scroll a year wheel back 58 notches, one year at a time. Most apps never set a starting date, and even when they do, the wheel stays the bottleneck.

The question already tells you a lot. "Date of birth, 18 or older" has a known window, a likely answer and a natural order: year, then month, then day. ContextDatePicker uses that.

| | Native wheel | ContextDatePicker |
| --- | --- | --- |
| Opens on | Today | The likely decade (today − 35 years for adults) |
| Getting to 1968 | Scroll 58 notches | 3 swipes, then tap the year |
| Then | Scroll month and day wheels | Tap month, tap day, Done |
| Dates you can't pick | Hidden or silently clamped | Visible and struck through |

## How it works

```mermaid
flowchart LR
    A[Opens on the 1990s] -->|swipe ± decade| A
    A -->|tap year| B[Month grid]
    B -->|tap month| C[Day calendar]
    C -->|tap day| D[Done]
```

<p align="center">
  <img src="docs/images/steps-light.png" alt="Year, month and day steps in light mode" width="720"><br>
  <img src="docs/images/steps-dark.png" alt="Year, month and day steps in dark mode" width="720">
</p>

- **Year:** a grid of one decade. Swipe left or right to move a decade; small arrows do the same for people who can't swipe.
- **Month and day:** big tap targets, months and days outside the window struck through.
- **Going back:** the line above the grid (`1987 › March ›`) lets you tap any earlier step.

## Quick start

### 1. Add the package

In Xcode: **File › Add Package Dependencies…** and paste:

```
https://github.com/macluky/ContextDatePicker
```

Or in `Package.swift`:

```swift
.package(url: "https://github.com/macluky/ContextDatePicker", from: "1.0.0")
```

### 2. Swap one word (SwiftUI)

```diff
  import ContextDatePicker

- DatePicker("Date of birth", selection: $birthDate,
+ ContextDatePicker("Date of birth", selection: $birthDate,
             in: ...eighteenYearsAgo,
             displayedComponents: .date)
```

That's it. It compiles, and without further setup it behaves exactly like the native picker.

### 3. Say what the date is for

```swift
ContextDatePicker("Date of birth", selection: $birthDate,
                  in: ...eighteenYearsAgo, displayedComponents: .date)
    .datePickerContext(.birthDate(minimumAge: 18))
```

Now it opens on the likely decade, strikes out everything after the cut-off and adds a short "You must be 18 or older." under the grid.

> **Why the extra line?** The picker never guesses from the date range. Guessing gets it wrong for school apps, pension apps and anything in between, so you decide.

### UIKit

```swift
let picker = ContextDatePickerView()            // was: UIDatePicker()
picker.datePickerMode = .date
picker.maximumDate = eighteenYearsAgo
picker.context = .birthDate(minimumAge: 18)
picker.addTarget(self, action: #selector(changed), for: .valueChanged)
```

`ContextDatePickerView` is a `UIControl` with the same properties as `UIDatePicker`, so code that creates a picker keeps working. Storyboard outlets typed `UIDatePicker`, `as? UIDatePicker` casts and extensions on `UIDatePicker` need a manual change; see [MIGRATING.md](MIGRATING.md).

## Presets

| Preset | Allowed dates | Opens on | Stops at |
| --- | --- | --- | --- |
| `.birthDate(minimumAge: 18, maximumAge: 110, anchorAge: 35)` | 110 to 18 years ago | today − 35 years | day |
| `.birthDate(minimumAge: 0)` | 110 years ago to today | today − 5 years | day |
| `.documentExpiry(years: 10)` | today to +10 years | +5 years | day |
| `.cardExpiry` | this month to +15 years | +3 years | month |
| `.historical(from:to:)` | your range | middle of the range | day |
| `.custom(window:anchor:precision:)` | anything | anything | anything |

Every preset takes `now:` so tests can pin the date. The picker enforces a window on the device; it does **not** verify anyone's age, so keep validating on your server.

## Styles

SwiftUI offers no public way for a view to read the `.datePickerStyle(_:)` you applied, so `.datePickerStyle` has **no effect** on a `ContextDatePicker` that has a context (a UI test pins this). Use the picker's own modifier:

```swift
.contextDatePickerStyle(.sheet)    // default: a field that opens a sheet
.contextDatePickerStyle(.compact)  // a field that opens a popover (a sheet on iPhone)
.contextDatePickerStyle(.inline)   // the grid, inline in your layout
```

Without a context, or on the fallback paths, the system `DatePicker` is shown and `.datePickerStyle(_:)` works as usual. The style probe runs in CI on iOS 18.5 and 26.2, the oldest and newest simulators the runner ships. It has not been run on iOS 16.

## Localization

Only **two** strings need translating: the footer ("You must be 18 or older.") and the reason VoiceOver gives for dates you can't pick. Everything else comes from your own label, iOS itself or the user's locale: month and weekday names, the first day of the week, date order, and Cancel and Done.

Both strings ship for the 34 languages in [docs/LANGUAGES.md](docs/LANGUAGES.md). They are machine translations, marked **needs review** until a native speaker approves them; [help us review yours](CONTRIBUTING.md#translations).

**Your own wording:** add these keys to your app's String Catalog and the picker uses them:

| Key | Default (English) |
| --- | --- |
| `ContextDatePicker.footer` | You must be %lld or older. |
| `ContextDatePicker.unavailableReason` | must be %lld or older |

### A build warning for missing languages

Add the `ContextDatePickerLocalizationCheck` plugin to your app target. On every build it compares the languages in your app's String Catalogs and `.lproj` folders with the picker's (plus your own two keys) and warns once per missing language:

```
warning: ContextDatePicker has no translation for 'fy'. Add the keys ContextDatePicker.footer and ContextDatePicker.unavailableReason to your Localizable.xcstrings, or add "fy" to "ignore" in ContextDatePicker.json.
```

Silence a known gap or make it fail release builds with `ContextDatePicker.json` in your app target:

```json
{ "ignore": ["fy"], "treatMissingAsError": true }
```

If a language is still missing at runtime, the footer is hidden rather than shown in English.

## Accessibility and dark mode

- **VoiceOver:** each step is one adjustable element. Swipe up or down to change by one and double-tap to take it. A "Decade" rotor pages the year grid (the rotor is not yet verified on a device). Dates you can't pick are announced with the reason.
- **Dynamic Type up to AX5:** grids reflow, tap targets stay at least 44 × 44 pt, and the sheet scrolls at large sizes.
- **Reduce Motion and Increase Contrast** are respected.
- **Dark mode:** it follows the device. Selected dates use a package colour (`ContextSelection`, override with `.contextDatePickerSelectionColor(_:)`) with white text at 4.5:1 or better in both modes; everything else is a system colour.

## FAQ

**Does it support Japanese, Buddhist or other calendars?**
No. On a device set to a non-Gregorian calendar the system picker appears instead, so those users see what they see today.

**What about time?**
`.hourAndMinute` falls through to the system picker unchanged.

**What happens to someone born on 29 February?**
The window uses standard calendar arithmetic, documented and tested. Legal age rules differ by country, so they stay in your app: pass your own range if you need a different rule.

**Why not just set a start date on `UIDatePicker`?**
Do that today if you can't adopt a package; it already helps. The wheel still moves one year per notch, though, and the user still has to scroll there.

## Requirements

- iOS 16 or later
- Swift 6, Xcode 16 or later
- No third-party dependencies

## Contributing

Issues and pull requests are welcome. Translation reviews are the most valuable contribution right now; see [CONTRIBUTING.md](CONTRIBUTING.md).

Maintained by Chris Lukassen.

## License

MIT © 2026 Chris Lukassen. See [LICENSE](LICENSE).
