# ``ContextDatePicker``

A drop-in replacement for SwiftUI's `DatePicker` that opens on the likely date for a declared context.

## Overview

Replace `DatePicker` with ``ContextDatePicker`` and nothing changes. Add `.datePickerContext(_:)` and the picker opens where the answer probably is: a date of birth for an adult opens on the 1990s, a document expiry opens five years from now.

The picker never guesses a context from the date range. Without a context, with a non-Gregorian calendar, or when it shows the hour and minute, it renders the system `DatePicker`.

## Topics

### Essentials

- <doc:GettingStarted>
- ``ContextDatePicker``
- ``DatePickerContext``

### Presets and windows

- <doc:Presets>
- ``ResolvedDateContext``
- ``DatePrecision``

### Styling and text

- ``ContextDatePickerStyle``
- <doc:Localization>
- ``PickerText``

### UIKit

- <doc:MigratingFromUIDatePicker>
