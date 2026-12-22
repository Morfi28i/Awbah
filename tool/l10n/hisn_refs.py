"""T-52 (phase 2): the real reference («رواه البخاري ومسلم») for every
Hisn al-Muslim dhikr that only says «حصن المسلم» in lib/data/hisn_more.dart.

Source: the book's own takhrij footnotes, as two independent translations of
it carry them on hisnmuslim.com — Spanish (es) and Indonesian (id). A
collection is written only when BOTH notes name it; otherwise the dhikr keeps
«حصن المسلم». Hadith numbers are left out on purpose: the two notes count by
different editions (4/317 vs 5071).

Usage:
  python3 -I tool/l10n/hisn_refs.py SRC [--apply] [--report FILE]
SRC is the folder with web/<lang>/*.html (see hisn_meanings.py).
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hisn_meanings import load_web  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# (Arabic name, pattern) in the order they are written. The two special books
# come first and are cut out of the note, so «Bukhari … Adab al-Mufrad» is not
# counted as Sahih al-Bukhari.
SPECIAL = [
    ('البخاري في الأدب المفرد', r'adab\s*(al|ul)?[\s-]*mufrad'),
    ('النسائي في عمل اليوم والليلة', r"'?amal(ul)?[\s-]*(al[\s-]*)?yaum"),
]
BOOKS = [
    ('البخاري', r'bu[jk]h?[aâā]r[iīy]|fath\s*(al|ul)?[\s-]*b[aā]ri'),
    ('مسلم', r'\bmuslim\b(?=\s*(\(|\d|:|,|\.|;|y\b|dan\b|e\b|$))|(hr\.?|riwayat|y|dan|,)\s*muslim\b'),
    ('أبو داود', r'abu\s*da(w[uú]|u)d'),
    ('الترمذي', r'tirmi(dh|dz|z|d)[iī]'),
    ('النسائي', r"nas[aā]['ʾ]?[iī]"),
    ('ابن ماجه', r'ibn[ue]?\s*ma[jy]ah'),
    ('أحمد', r'\bahmad\b'),
    ('مالك في الموطأ', r'mu(w|a)a?t?t(h)?a'),
    ('البيهقي', r'ba[iy]haq'),
    ('الحاكم', r'\bal[\s-]*h[aā]kim\b|\bh[aā]kim\b'),
    ('ابن السني', r'ibn[ue]?\s*(as|al)?[\s-]*sunn[iy]'),
    ('الطبراني', r'[tţ]h?abr[aā]n[iī]'),
    ('ابن حبان', r'ibn[ue]?\s*hibb[aā]n'),
    ('ابن خزيمة', r'ibn[ue]?\s*khuza[iy]mah'),
    ('الدارمي', r'd[aā]rim[iī]'),
    ('ابن أبي شيبة', r'ibn[ue]?\s*ab[iī]\s*sha[iy]bah'),
]


# Entries where «both notes name it» is not the whole story, written by hand
# from the two notes together.
OVERRIDES = {
    # es: «Al Hakim 1/218 y Al Baihaqi 2/442»; id: «HR. Al-Hakim … tambahan pada
    # riwayat Ibnu Majah (… lindungilah aku dari setan …)»
    21: 'رواه الحاكم والبيهقي، وزيادة «اللهم اعصمني من الشيطان الرجيم» لابن ماجه',
}


# (chapter, start of the text) → reference, for the entries the rule above
# cannot settle: the same words in several chapters, instruction lines with no
# book id, or notes that name the books in other words («all the Sunan except
# al-Nasa'i»). Each was read in at least two footnotes (es / id on
# hisnmuslim.com, and the French or Malay IslamHouse edition) — 2026-12-17.
BY_CHAPTER = {
    ('الذكر قبل الوضوء', '(بِسْمِ اللَّهِ)'): 'رواه أبو داود وابن ماجه وأحمد',
    ('ما يقول إذا وضع ثوبه', '(بِسْمِ اللَّهِ)'): 'رواه الترمذي',
    ('دعاء لُبْس الثوب', '(الْحَمْدُ للَّهِ الَّذِي كَسَانِي'): 'رواه أبو داود والترمذي وابن ماجه',
    ('دعاء الركوع', '((سُبْحَانَكَ اللَّهُمَّ رَبَّنَا'): 'رواه البخاري ومسلم',
    ('دعاء الركوع', '((سُبْحَانَ ذِي الْجَبَرُوتِ'): 'رواه أبو داود والنسائي وأحمد',
    ('دعاء السجود', '((سُبْحَانَكَ اللَّهُمَّ رَبَّنَا'): 'رواه البخاري ومسلم',
    ('دعاء السجود', '((سُبْحَانَ ذِي الْجَبَرُوتِ'): 'رواه أبو داود والنسائي وأحمد',
    # Aisha's hadith (Muslim 486), not the witr/qunut one of the Sunan
    ('دعاء السجود', '((اللَّهُمَّ إِنِّي أَعُوذُ بِرِضَاكَ'): 'رواه مسلم',
    ('دعاء الجلسة بين السجدتين', '((اللَّهُمَّ اغْفِرْ لِي، وَارْحَمْنِي'): 'رواه أبو داود والترمذي وابن ماجه',
    ('الدعاء بعد التشهد الأخير قبل السلام', '((اللَّهُمَّ إِنِّي أَسْأَلُكَ بِأَنَّ لَكَ الْحَمْدَ'): 'رواه أبو داود والترمذي والنسائي وابن ماجه',
    ('ما يفعل من رأى الرؤيا أو الحلم', '[ (يَنْفُثُ عَنْ يَسَارِهِ'): 'رواه مسلم',
    ('الذكر عقب السلام من الوتر', '((سُبْحَانَ المَلِكِ القُدُّوسِ))'): 'رواه النسائي والدارقطني',
    ('دعاء من أصابه وسوسة في الإيمان', '((يَسْتَعِيذُ بِاللَّهِ'): 'رواه البخاري ومسلم',
    ('تهنئة المولود له وجوابه', '((بَارَكَ اللَّهُ لَكَ فِي الْمَوْهُوبِ'): 'من قول الحسن البصري (تحفة المودود لابن القيم)',
    ('دعاء المريض الذي يئس من حياته', '((لاَ إِلَهَ إِلاَّ اللَّهُ وَاللَّهُ أَكْبَرُ'): 'رواه الترمذي وابن ماجه',
    ('الدعاء للفرط في الصلاة عليه', '((اللَّهُمَّ أَعِذْهُ مِنْ عَذَابِ القَبْرِ))'): 'رواه مالك في الموطأ وابن أبي شيبة والبيهقي (موقوف على أبي هريرة رضي الله عنه)',
    ('الدعاء للفرط في الصلاة عليه', '((اللَّهُمَّ اجْعَلْهُ لَنَا فَرَطاً'): 'من قول الحسن البصري، رواه عبد الرزاق والبغوي، وعلّقه البخاري',
    ('دعاء الصائم إذا حضر الطعام ولم يفطر', '((إِذَا دُعِيَ أَحَدُكُمْ فَلْيُجِبْ'): 'رواه مسلم',
    ('دعاء من رأى مبتلى', '((الْحَمْدُ لِلَّهِ الَّذِي عَافَانِي مِمَّا ابْتَلاَكَ'): 'رواه الترمذي',
    ('الدعاء لمن أقرض عند القضاء', '((بارَكَ اللَّهُ لَكَ فِي أَهْلِكَ'): 'رواه النسائي في عمل اليوم والليلة وابن ماجه',
    ('فضل الصلاة على النبي صلى الله عليه وسلم', 'وَقَالَ صلى الله عليه وسلم:((إِنَّ لِلَّهِ مَلاَئِكَةً سَيَّاحِينَ'): 'رواه النسائي والحاكم',
}


def _plain(t):
    """Text without diacritics or spaces, so harakat order does not matter."""
    return re.sub(r'[\u064B-\u065F\u0670\u0640\s]', '', t)


def books(note):
    """The collections a footnote names, in [SPECIAL]+[BOOKS] order."""
    n = note.lower()
    # Albani's grading books («Shahih Ibnu Majah», «Shahih al-Jami'») name a
    # grading work, not a narration: drop them before matching
    n = re.sub(r"\b(sha?hih|da'?if)\s+(al[\s-]*|at[\s-]*|an[\s-]*|ibn[ue]?\s*)?"
               r"(jami|targh|tirmi|abi|abu|nasa|majah|adab|kalim|sunan)[^,.;)]*"
               r"|\b(silsilah|irwa)[^,.;)]*", ' ', n)
    found = []
    for name, pat in SPECIAL:
        if re.search(pat, n):
            found.append(name)
            n = re.sub(r'[^,.;]*' + pat + r'[^,.;]*', ' ', n)
    for name, pat in BOOKS:
        if re.search(pat, n):
            found.append(name)
    return found


def source(names):
    if not names:
        return None
    if len(names) == 1:
        return 'رواه ' + names[0]
    return 'رواه ' + ' و'.join(names)


def dhikr_key(text):
    """FNV-1a 32 over UTF-16 code units (lib/data/adhkar_meanings.dart)."""
    h = 0x811c9dc5
    b = text.encode('utf-16-le')
    for i in range(0, len(b), 2):
        h ^= b[i] | (b[i + 1] << 8)
        h = (h * 0x01000193) & 0xffffffff
    return format(h, '08x')


def main():
    args = sys.argv[1:]
    apply = '--apply' in args
    report = None
    if '--report' in args:
        report = args[args.index('--report') + 1]
    src = args[0]
    es, idn = load_web(src, 'es'), load_web(src, 'id')
    refs = {}
    lines = []
    for i in sorted(set(es) | set(idn)):
        a = books(es.get(i, {}).get('n', ''))
        b = books(idn.get(i, {}).get('n', ''))
        both = [x for x in a if x in b]
        refs[i] = OVERRIDES.get(i) or source(both)
        lines.append(f'{i}\t{refs[i] or "-"}\n  es: {a}  {es.get(i, {}).get("n", "")[-140:]!r}\n'
                     f'  id: {b}  {idn.get(i, {}).get("n", "")[-140:]!r}')
    en = json.load(open(os.path.join(ROOT, 'assets/adhkar/en.json'), encoding='utf-8'))
    p = os.path.join(ROOT, 'lib/data/hisn_more.dart')
    dart = open(p, encoding='utf-8').read()
    pat = re.compile(r"(Dhikr\(\s*'((?:[^'\\]|\\.)*)',\s*(\d+),\s*)'حصن المسلم'")
    done = kept = 0
    # the same words in several chapters («بسم الله» before wudu, on
    # undressing, when the mount stumbles) are different entries of the book
    # with different references: the text alone cannot tell which, so keep them
    texts = re.findall(r"Dhikr\(\s*'((?:[^'\\]|\\.)*)'", dart)
    shared = {t for t in texts if texts.count(t) > 1}

    def fix(m):
        nonlocal done, kept
        if m.group(2) in shared:
            kept += 1
            return m.group(0)
        e = en.get(dhikr_key(m.group(2)))
        r = refs.get(e['id']) if e else None
        if not r:
            kept += 1
            return m.group(0)
        done += 1
        return f"{m.group(1)}'{r}'"

    out = pat.sub(fix, dart)
    # second pass: the hand-read entries, chapter by chapter
    parts = re.split(r"(Chapter\('[^']+')", out)
    for k in range(1, len(parts), 2):
        title = parts[k][len("Chapter('"):-1]
        for (ch, start), ref in BY_CHAPTER.items():
            if ch != title:
                continue
            body = parts[k + 1]
            m = next((m for m in re.finditer(
                r"(Dhikr\(\s*'((?:[^'\\]|\\.)*)',\s*\d+,\s*)'حصن المسلم'", body)
                if _plain(m.group(2)).startswith(_plain(start))), None)
            if m:
                body = body[:m.start()] + m.group(1) + f"'{ref}'" + body[m.end():]
                parts[k + 1] = body
                done += 1
                kept -= 1
    out = ''.join(parts)
    print(f'books with an agreed reference: {sum(1 for v in refs.values() if v)}/{len(refs)}; '
          f'hisn_more: {done} sourced, {kept} kept «حصن المسلم»')
    if report:
        open(report, 'w', encoding='utf-8').write('\n'.join(lines))
    if apply:
        open(p, 'w', encoding='utf-8').write(out)


if __name__ == '__main__':
    main()
