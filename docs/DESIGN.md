# Design reference

Distilled from the approved canvas (https://claude.ai/artifact/W9sbak54oDqUQcoZLEcWKD). Sizes in points at default Dynamic Type; use system text styles so they scale.

## Field (compact presentation, default with a context)

- A row: the app's label on the left, a value pill on the right. Pill: `secondarySystemFill`, corner radius 8, padding 7×12, body text.
- Empty value (only with `Binding<Date?>` / `Binding<DateComponents?>`): pill shows SF Symbol `calendar` in tint, 48×36, no text.
- Filled value: medium date style in the user's locale (e.g. "14 Mar 1987").
- Tapping opens the sheet. Accessibility label = the app's label; value = the date or nothing.

## Sheet

- `.presentationDetents([.medium, .large])`; `.large` only at accessibility Dynamic Type sizes. Grabber visible. Background `systemBackground` (light pure white).
- Header row: Cancel (system label, tint) · the app's label (headline) · Done (system label, semibold, tint; disabled until year, month and day are set, or up to the context's precision).
- Optional typed field (only if `allowsTyping`): label "Type a date" is **not** shown; use the placeholder from `DateFormatter.dateFormat(fromTemplate: "ddMMyyyy", options: 0, locale:)`, number pad, `secondarySystemFill`, radius 10, height 44.
- Breadcrumb line (subheadline, 15 pt, min height 32): picked values before the current step as tint-coloured buttons ("1987 › March ›"), separators "›" in `tertiaryLabel`. No step words such as "Pick a day": they would need translation, and the grid already shows the step. Empty at the year step.
- VoiceOver for each step: one adjustable element, label = the app's label (e.g. "Date of birth"), value = the partial date formatted by the system ("1987", "March 1987", "14 March 1987"). No new strings.
- Leap-day notice: caption, warning colour (`systemOrange` darkened for contrast), shown under the breadcrumb when the day moved from 29 to 28 February. Text is built from system date formatting: "29 Feb → 28 Feb" (no translation needed).
- Footer (only for `.birthDate` with `minimumAge > 0`): footnote, `secondaryLabel`, pinned to the bottom: `ContextDatePicker.footer`.

## Year step

- Header: previous-decade button (chevron.left, 44×44) · decade label "1990 – 1999" (title3 bold, locale numbers, no grouping) · next-decade button. Buttons disabled (tertiaryLabel) at the window edges.
- Grid: 4 columns, gap 8, 12 cells (decade − 1 … decade + 10). Cell height 52, radius 12, title3.
  - Normal: `secondarySystemFill`, `label`.
  - Edge years (outside the decade): `secondaryLabel`.
  - Anchor year (not selected): 2 pt tint ring.
  - Selected: `ContextSelection` fill, white text, semibold.
  - Outside the window: no fill, `tertiaryLabel`, strikethrough, not tappable.
- Horizontal swipe on the grid (> 40 pt) pages one decade; vertical scroll unaffected. Animate with a horizontal slide unless Reduce Motion.

## Month step

- 4×3 grid of abbreviated standalone month names (`calendar.shortStandaloneMonthSymbols`), cell height 56, radius 12, body. States as the year grid (no edge/anchor states).

## Day step

- Weekday header row from `calendar.veryShortStandaloneWeekdaySymbols` (or short), starting at `calendar.firstWeekday`, footnote semibold `secondaryLabel`.
- 7-column grid, gap 4, cells 44×44 circles, body. Leading blanks for the first weekday. States as above.

## Flow

- Picking a year → month step; month → day step; day selects (stays on day step); Done confirms and closes.
- Precision `.month` ends after the month step; `.year` after the year step.
- Opening with an existing value → day step, decade of that year, breadcrumb filled.
- `skipsYearStep` → open at month step.

## Inline presentation

Same content as the sheet body (breadcrumb, step header, grid, footer) without the field, header row or sheet; selection commits immediately on day tap.

## Colours

All system semantic colours except `ContextSelection` (asset): light `#0066CC`, dark `#0A6CDB`, text white. Do not hard-code any other colour.

## Reference screens (light, iPhone 390×844)

- Year step: sheet ~600 pt, decade header, 12-cell grid, footer "You must be 18 or older."
- Month step after picking 1987: breadcrumb "1987 › …", Jan–Dec grid.
- Day step: "1987 › March ›", March 1987 calendar starting Monday (nl/en-GB) with 14 selected.
- Dark row: same three screens with dark system colours.
