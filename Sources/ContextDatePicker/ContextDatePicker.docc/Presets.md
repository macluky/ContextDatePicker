# Presets

A ``DatePickerContext`` decides the selectable window, where the picker opens and how precise the answer is.

## Built-in presets

| Preset | Window | Opens on | Precision |
| --- | --- | --- | --- |
| `.birthDate(minimumAge:maximumAge:anchorAge:)` | `maximumAge` to `minimumAge` years ago | `anchorAge` years ago (35 when `minimumAge` is 18 or more, else 5) | day |
| `.documentExpiry(years:)` | today to `years` ahead | halfway | day |
| `.cardExpiry` | this month to 15 years ahead | 3 years ahead | month |
| `.historical(from:to:)` | your range | middle of the range | day |
| `.custom(window:anchor:precision:)` | anything | anything | anything |

Every preset takes `now:` so tests can pin the date.

## Window maths

Windows use calendar arithmetic only (`Calendar.date(byAdding:)`), with no legal rules. For `.birthDate`, the latest date is today minus `minimumAge` years and the earliest is today minus `maximumAge + 1` years, plus one day. Someone born on 29 February reaches an age on 28 February in non-leap years, which is what the calendar gives.

The picker enforces the window on the device. It does not verify anyone's age, so keep validating on your server.

## Resolving a context

``DatePickerContext/resolve(calendar:now:)`` returns a ``ResolvedDateContext`` with the window, anchor, precision and, for `.birthDate` with a minimum age above zero, the age shown in the footer.
