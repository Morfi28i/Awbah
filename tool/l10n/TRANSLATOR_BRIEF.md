# AWBAH UI translation brief (T-50)

AWBAH (أَوْبَة) is a calm, ad-free Muslim app: prayer times, adhan, the Mushaf, adhkar (Hisn al-Muslim), Qibla, widgets.

Input: `tool/l10n/keys.json` → `keys` (plain strings) + `templates` (strings with `{0}`, `{1}` … placeholders).
Output: `assets/l10n/<lang>.json` — ONE flat JSON object `{ "<English source>": "<translation>", ... }` covering EVERY key and template, keys copied byte-for-byte (including leading/trailing spaces, `\n`, curly quotes ’ “ ”, `·`, emoji).

Rules
1. Keep every `{n}` placeholder exactly once (order may move to fit grammar). Keep `{{` / `}}` as-is.
2. Keep leading/trailing spaces, line breaks, emoji, bullets `·`, arrows, «» quotes style may become the target language's quotes.
3. Never translate: `AWBAH`, `أَوْبَة`, any Arabic-script text inside a string, `ﷺ`, URLs, file names, `QuranEnc.com`, `Hisn al-Muslim` (may add a local equivalent in parentheses only if natural), app/feature brand names that are clearly names (e.g. reciter and muezzin personal names, surah names like Al-Baqarah).
4. Islamic terms: use the established term in the target language's Muslim community (e.g. French «prière du Fajr», «invocations», Turkish «ezan», «zikir», «namaz», Indonesian/Malay «azan», «zikir», «salat», Urdu/Persian proper Islamic vocabulary in their own script, Russian «намаз», «азан», «зикр», Bengali «আযান», «নামাজ»). Prayer names stay recognizable (Fajr / Dhuhr / Asr / Maghrib / Isha in the local spelling).
5. Hadith / virtue / proof sentences: translate the meaning faithfully and soberly. Do NOT add, remove or embellish religious content, numbers or sources. Source names (Bukhari, Muslim, Tirmidhi…) use the local spelling.
6. Country names: the standard name of that country in the target language.
7. UI tone: short, warm, calm. Buttons stay short. Do not exceed roughly 1.4× the English length for short labels (≤ 3 words).
8. Units/time words translate (`min`, `h`, `AM/PM` may stay if the locale uses them).
9. Strings that are only a name (e.g. `Mishary Alafasy`) or already language-neutral may be copied unchanged.

Workflow: write the translation in several batches (e.g. 4–6 python scripts that each load the partial dict, add ~300 entries, and `json.dump(..., ensure_ascii=False, indent=0)`), then run
`python3 -I tool/l10n/check.py <lang>` and fix until it prints `OK` (0 missing, 0 empty, 0 placeholder-mismatch). Do not edit any other file.
