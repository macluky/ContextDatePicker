# Languages shipped in the catalog

Both keys (`ContextDatePicker.footer`, `ContextDatePicker.unavailableReason`) for each language below. Regional variants not listed (en-GB, en-AU, es-419, fr-CA, zh-HK, …) fall back to their base language automatically.

| Code | Language | CLDR plural categories to provide |
| --- | --- | --- |
| en | English (source) | one, other |
| ar | Arabic | zero, one, two, few, many, other |
| ca | Catalan | one, many, other |
| cs | Czech | one, few, many, other |
| da | Danish | one, other |
| de | German | one, other |
| el | Greek | one, other |
| es | Spanish | one, many, other |
| fi | Finnish | one, other |
| fr | French | one, many, other |
| he | Hebrew | one, two, other |
| hi | Hindi | one, other |
| hr | Croatian | one, few, other |
| hu | Hungarian | one, other |
| id | Indonesian | other |
| it | Italian | one, many, other |
| ja | Japanese | other |
| ko | Korean | other |
| ms | Malay | other |
| nb | Norwegian Bokmål | one, other |
| nl | Dutch | one, other |
| pl | Polish | one, few, many, other |
| pt-BR | Portuguese (Brazil) | one, many, other |
| pt-PT | Portuguese (Portugal) | one, many, other |
| ro | Romanian | one, few, other |
| ru | Russian | one, few, many, other |
| sk | Slovak | one, few, many, other |
| sv | Swedish | one, other |
| th | Thai | other |
| tr | Turkish | one, other |
| uk | Ukrainian | one, few, many, other |
| vi | Vietnamese | other |
| zh-Hans | Chinese (Simplified) | other |
| zh-Hant | Chinese (Traditional) | other |

If Xcode's String Catalog editor lists different categories for a language, follow Xcode and log it in `DECISIONS.md`.

English source strings:

- `ContextDatePicker.footer` = "You must be %lld or older." (one: "You must be %lld or older." — same text; the number is an age)
- `ContextDatePicker.unavailableReason` = "must be %lld or older" (appended to the date's VoiceOver label after a comma)

Translation notes for the machine drafts: polite/neutral register, no gendered address where the language allows, the number is an age in years. Mark every non-English entry `needs_review`.
