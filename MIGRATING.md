# Migrating from UIDatePicker (UIKit)

`ContextDatePickerView` is a `UIControl` with the same properties as `UIDatePicker`, but it is not a subclass of it. Code that creates a picker and sets its properties keeps working after changing the type. These need a manual change:

| You have | Change to |
| --- | --- |
| `let picker = UIDatePicker()` | `let picker = ContextDatePickerView()` |
| `@IBOutlet var picker: UIDatePicker!` | `@IBOutlet var picker: ContextDatePickerView!`, and in the storyboard set the view's class to `ContextDatePickerView`, module `ContextDatePickerUIKit` |
| `if let p = sender as? UIDatePicker` | `if let p = sender as? ContextDatePickerView` |
| `extension UIDatePicker { … }` | Copy the extension to `ContextDatePickerView`, or write it against a shared protocol |
| `picker.countDownDuration`, `.countDownTimer` mode | Not supported; keep `UIDatePicker` for timers |

Without `picker.context`, the view embeds a real `UIDatePicker`, so behaviour is unchanged until you opt in:

```swift
picker.context = .birthDate(minimumAge: 18)
```

## What carries over

`date`, `minimumDate`, `maximumDate`, `datePickerMode`, `preferredDatePickerStyle`, `locale`, `calendar`, `timeZone` and `setDate(_:animated:)` exist with the same types. Target-action works: the control sends `.valueChanged` when the user confirms a date.

## What behaves differently

- **Only `.date` mode uses the context picker.** `.time`, `.dateAndTime` and `.countDownTimer` embed a real `UIDatePicker`, as does a non-Gregorian `calendar`.
- **`preferredDatePickerStyle`:** with a context, `.inline` shows the grid in your layout and every other style shows a field that opens a sheet. Without a context the style goes to the embedded `UIDatePicker`.
- **`.valueChanged` fires on confirmation,** not on every notch: after Done in the sheet, or after the day tap in the inline grid.
- **It is not a `UIDatePicker`,** so it cannot be passed where a `UIDatePicker` is required.

## New properties

```swift
picker.context = .birthDate(minimumAge: 18)
picker.text = ContextDatePickerText(footer: "…", unavailableReason: "…")   // optional wording overrides
picker.selectionColor = .systemIndigo                                      // optional
```

Set `minimumDate` and `maximumDate` as before; the picker intersects them with the context window. If they do not overlap, the context window wins.
