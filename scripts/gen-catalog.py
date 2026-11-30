#!/usr/bin/env python3
"""Generates Sources/ContextDatePicker/Resources/Localizable.xcstrings from docs/LANGUAGES.md.

Machine-drafted translations, all marked needs_review except English. The wording avoids
inflecting the noun after the number ("Minimum age: 18"), so every plural category carries the
same text. The unavailableReason reuses the footer wording; VoiceOver reads it after a comma.
"""
import json, re, pathlib

root = pathlib.Path(__file__).resolve().parent.parent
T = {
 "ar": "الحد الأدنى للعمر: %lld", "ca": "Edat mínima: %lld", "cs": "Minimální věk: %lld",
 "da": "Minimumsalder: %lld", "de": "Mindestalter: %lld", "el": "Ελάχιστη ηλικία: %lld",
 "es": "Edad mínima: %lld", "fi": "Vähimmäisikä: %lld", "fr": "Âge minimum : %lld",
 "he": "גיל מינימום: %lld", "hi": "न्यूनतम आयु: %lld", "hr": "Minimalna dob: %lld",
 "hu": "Minimális életkor: %lld", "id": "Usia minimum: %lld", "it": "Età minima: %lld",
 "ja": "最低年齢：%lld歳", "ko": "최소 연령: %lld세", "ms": "Umur minimum: %lld",
 "nb": "Minimumsalder: %lld", "nl": "Minimumleeftijd: %lld", "pl": "Minimalny wiek: %lld",
 "pt-BR": "Idade mínima: %lld", "pt-PT": "Idade mínima: %lld", "ro": "Vârsta minimă: %lld",
 "ru": "Минимальный возраст: %lld", "sk": "Minimálny vek: %lld", "sv": "Minimiålder: %lld",
 "th": "อายุขั้นต่ำ: %lld ปี", "tr": "Minimum yaş: %lld", "uk": "Мінімальний вік: %lld",
 "vi": "Độ tuổi tối thiểu: %lld", "zh-Hans": "最低年龄：%lld 岁", "zh-Hant": "最低年齡：%lld 歲",
}
EN = {"footer": "You must be %lld or older.", "reason": "must be %lld or older"}

langs = {}
for line in (root / "docs/LANGUAGES.md").read_text().splitlines():
    m = re.match(r"\|\s*([A-Za-z-]+)\s*\|[^|]*\|\s*([a-z, ]+)\|", line)
    if m and m.group(1) != "Code":
        langs[m.group(1)] = [c.strip() for c in m.group(2).split(",")]

def entry(lang, cats, text):
    state = "translated" if lang == "en" else "needs_review"
    return {"variations": {"plural": {c: {"stringUnit": {"state": state, "value": text}} for c in cats}}}

strings = {}
for key, enkey in (("ContextDatePicker.footer", "footer"), ("ContextDatePicker.unavailableReason", "reason")):
    locs = {}
    for lang, cats in langs.items():
        text = EN[enkey] if lang == "en" else T[lang]
        locs[lang] = entry(lang, cats, text)
    strings[key] = {"localizations": locs}

out = {"sourceLanguage": "en", "strings": strings, "version": "1.0"}
path = root / "Sources/ContextDatePicker/Resources/Localizable.xcstrings"
path.write_text(json.dumps(out, ensure_ascii=False, indent=2, sort_keys=True) + "\n")
missing = set(langs) - set(T) - {"en"}
print(f"{len(langs)} languages written; missing translations: {sorted(missing)}")
