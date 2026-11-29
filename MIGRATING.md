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

<!-- M7: verify every row against the shipped API and add anything the build revealed. -->
