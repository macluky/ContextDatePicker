# Getting started

Add the package, swap one word, and say what the date is for.

## Add the package

In Xcode choose **File › Add Package Dependencies…** and paste `https://github.com/macluky/ContextDatePicker`, or add it to `Package.swift`:

```swift
.package(url: "https://github.com/macluky/ContextDatePicker", from: "1.0.0")
```

## Swap one word

```swift
import ContextDatePicker

ContextDatePicker("Date of birth", selection: $birthDate,
                  in: ...eighteenYearsAgo, displayedComponents: .date)
```

Without a context this is the system `DatePicker`, including its styles.

## Say what the date is for

```swift
ContextDatePicker("Date of birth", selection: $birthDate, displayedComponents: .date)
    .datePickerContext(.birthDate(minimumAge: 18))
```

The picker now shows a field that opens a sheet on the 1990s. Pick a year, a month and a day, then Done. Dates after the cut-off are struck through and cannot be picked.

Use `.contextDatePickerStyle(.inline)` to show the grid in your layout instead. SwiftUI has no public way to read `.datePickerStyle(_:)`, so that modifier has no effect on a picker with a context.

## Optional selections

The initialisers also accept `Binding<Date?>` (an empty field is possible) and `Binding<DateComponents?>` (no time zone). A picked date is stored as the start of that day in the picker's calendar time zone.

## Typed entry

`.datePickerContext(.birthDate(minimumAge: 18).allowingTyping())` adds a text field above the grid that accepts the locale's date order, for example `14-03-1987` in Dutch and `03/14/1987` in US English.
