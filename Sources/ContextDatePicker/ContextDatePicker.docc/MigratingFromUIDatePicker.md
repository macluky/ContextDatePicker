# Migrating from UIDatePicker

`ContextDatePickerView` (module `ContextDatePickerUIKit`) is a `UIControl` with the same properties as `UIDatePicker`.

```swift
let picker = ContextDatePickerView()      // was: UIDatePicker()
picker.datePickerMode = .date
picker.context = .birthDate(minimumAge: 18)
picker.addTarget(self, action: #selector(changed), for: .valueChanged)
```

Without a context the view embeds a real `UIDatePicker`, so behaviour is unchanged until you opt in. It also embeds one for a non-Gregorian calendar and for any mode except `.date`.

Storyboard outlets, `as? UIDatePicker` casts and extensions on `UIDatePicker` need a manual change; the full table is in `MIGRATING.md` in the repository.
