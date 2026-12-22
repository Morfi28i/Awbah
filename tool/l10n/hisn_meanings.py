#!/usr/bin/env python3
"""T-50: build assets/adhkar/<lang>.json — the meaning of each dhikr in the
app's languages, verbatim from hisnmuslim.com (the book's own site).

Inputs (downloaded once, kept outside the repo):
  SRC/api_en/<chapter>.json     hisnmuslim.com/api/en/<n>.json  (Arabic + English, dua ID)
  SRC/web/<lang>/<page>.html    hisnmuslim.com/i/<lang>/<n>     (translation + note, dua ID via audio/<id>.mp3)
  ADHKAR                        `flutter test tool/l10n/dump_adhkar.dart` output

Matching: each app dhikr's Arabic text is normalised (no harakat, punctuation,
alef/yaa/taa-marbuta forms unified) and matched to the book's Arabic text;
only confident matches are kept (see --min). A dua with several app variants
gets the same meaning. Run with --report to review every match.

Usage: python3 -I tool/l10n/hisn_meanings.py SRC ADHKAR OUT_DIR [--report FILE]
"""
import difflib
import glob
import html
import json
import os
import re
import sys
import unicodedata

HARAKAT = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭـ]')
NON_AR = re.compile('[^ء-ي ]+')


def core(s):
    """The words said: the book wraps them in ((…)) and adds notes like
    (ثلاث مرات) outside; keep only what is inside the double brackets."""
    parts = re.findall(r'\(\((.*?)\)\)', s, flags=re.S)
    return ' '.join(parts) if parts else s


def norm(s):
    s = unicodedata.normalize('NFC', s).replace('ﷺ', ' صلى الله عليه وسلم ')
    s = HARAKAT.sub('', s)
    s = re.sub('[أإآٱ]', 'ا', s)
    s = s.replace('ى', 'ي').replace('ة', 'ه').replace('ؤ', 'و').replace('ئ', 'ي')
    s = NON_AR.sub(' ', s)
    return ' '.join(s.split())


def load_api(src):
    duas = {}
    for f in glob.glob(os.path.join(src, 'api_en', '*.json')):
        raw = open(f, encoding='utf-8-sig').read()
        try:
            d = json.loads(raw, strict=False)
        except ValueError:  # 126.json: the chapter title misses its closing quote
            d = json.loads(re.sub(r'^(\s*"[^"\n]*):\s*$', r'\1":', raw, flags=re.M),
                           strict=False)
        for items in d.values():
            for it in items:
                ar = it.get('ARABIC_TEXT') or it.get('Text') or ''
                duas[it['ID']] = {
                    'ar': ar,
                    'en': ' '.join((it.get('TRANSLATED_TEXT') or '').replace('<<', ' ').split()),
                    'n': norm(core(ar)),
                }
    return duas


THIKR = re.compile(
    r'<div class="thikr">.*?audio/ar/(\d+)\.mp3.*?</span>(.*?)<div class="meaning">',
    re.S)


def clean(t):
    t = re.sub(r'<[^>]+>', '', t)
    t = html.unescape(t).replace('\r', '')
    lines = [' '.join(l.split()) for l in t.split('\n')]
    return '\n'.join(l for l in lines if l).strip()


def load_web(src, lang):
    out = {}
    for f in glob.glob(os.path.join(src, 'web', lang, '*.html')):
        s = open(f, encoding='utf-8').read()
        for m in THIKR.finditer(s):
            body = clean(m.group(2))
            parts = re.split(r'\n-{3,}\n?', body, maxsplit=1)
            text = parts[0].strip()
            note = parts[1].strip() if len(parts) > 1 else ''
            text = re.sub(r'^\d+\s*[-–.]\s*', '', text)  # «1- …» numbering
            text = re.sub(r'^\(\s*[\d০-৯]+\s*\)\s*', '', text)  # «(১) …»
            out[int(m.group(1))] = {'t': text, 'n': note}
    return out


# Reviewed by hand (T-50, 2026-12-16): the same dua as the book's entry, only
# with the book's lead-in words or spelling around it. Key: start of norm(text).
OVERRIDES = {
    'الله لا اله الا هو الحي القيوم لا تاخذه': 100,  # Ayat al-Kursi
    'اللهم اجعل في قلبي نورا وفي لساني نورا': 19,  # going to the mosque
    'اللهم رب هذه الدعوه التامه والصلاه القايمه': 25,  # after the adhan
    'اللهم اهدني فيمن هديت وعافني فيمن عافيت': 116,  # qunut
    'اللهم اني استخيرك بعلمك واستقدرك بقدرتك': 74,  # istikhara
    # T-52 guidance lines (2026-12-17): the app writes the book's instruction
    # in its own words, so the book's translation of that instruction is it.
    # Not 22 / 24: their app text («لا حول…» / the salawat) is shared with
    # other chapters, and meanings are keyed by text.
    'يدعو لنفسه بين الاذان والاقامه': 26,  # dua between adhan and iqama
    'يقرا سوره السجده الم تنزيل': 110,  # As-Sajdah + Al-Mulk before sleep
}
# Never matched: the app's wording means something else than the book's
# nearest dua (2026-12-16: «حسبي» = me, the book's 128 is «حسبنا» = us).
EXCLUDE = {'حسبي الله ونعم الوكيل'}
# Deliberately NOT matched although they look close: the evening wordings of
# 77/78 (the book's English is the morning one), and shortened forms of 83,
# 91, 137, 49 (the book's meaning has words the app's dhikr does not).


def match(app, duas, minimum):
    """app text -> (dua id, score). Accepts the book's words exactly, or a
    near copy (spelling/punctuation): at most 2 differing words and a ratio
    of at least [minimum]. Different duas that share a phrase (morning vs
    evening, a short part of a long dua) never pass the word check."""
    from collections import Counter
    full = {i: norm(d['ar']) for i, d in duas.items()}
    found = {}
    for a in app:
        n, c = norm(a['text']), norm(core(a['text']))
        if not n or n in EXCLUDE:
            continue
        best = (None, 0.0)
        for k, i in OVERRIDES.items():
            if n.startswith(k):
                best = (i, 1.0)
        for i, d in duas.items():
            if best[1] == 1.0:
                break
            if not d['n']:
                continue
            if n == full[i] or c == d['n'] or n == d['n']:
                best = (i, 1.0)
                break
            # an evening wording («أمسيت / أمسى / أمسينا») never takes the
            # book's morning meaning («أصبحت…»): the book has only the morning
            # text, with «وإذا أمسى قال…» — 2026-12-16
            if (re.search(r'(^| )و?امسي', c) and 'اصبح' in d['n']
                    and not re.search(r'(^| )و?امسي', d['n'])):
                continue
            diff = Counter(c.split()) - Counter(d['n'].split())
            diff += Counter(d['n'].split()) - Counter(c.split())
            if sum(diff.values()) > 2:
                continue
            score = difflib.SequenceMatcher(None, c, d['n'], autojunk=False).ratio()
            if score > best[1]:
                best = (i, score)
        if best[0] is not None and best[1] >= minimum:
            found[a['text']] = best
    return found


def main():
    args = sys.argv[1:]
    report = None
    minimum = 0.85
    if '--report' in args:
        k = args.index('--report')
        report = args[k + 1]
        del args[k:k + 2]
    if '--min' in args:
        k = args.index('--min')
        minimum = float(args[k + 1])
        del args[k:k + 2]
    src, adhkar_path, out_dir = args
    duas = load_api(src)
    app = json.load(open(adhkar_path, encoding='utf-8'))
    found = match(app, duas, minimum)
    os.makedirs(out_dir, exist_ok=True)
    langs = sorted(os.listdir(os.path.join(src, 'web')))
    web = {l: load_web(src, l) for l in langs}
    stats = {}
    for lang in langs:
        table = {}
        for a in app:
            hit = found.get(a['text'])
            if not hit:
                continue
            i = hit[0]
            w = web[lang].get(i)
            text = (w or {}).get('t', '')
            if lang == 'en' and duas[i]['en']:
                text = duas[i]['en']  # the API's English is the reference text
            if not text:
                continue
            table[a['key']] = {'t': text, 'n': (w or {}).get('n', ''), 'id': i}
        with open(os.path.join(out_dir, f'{lang}.json'), 'w', encoding='utf-8') as f:
            json.dump(dict(sorted(table.items())), f, ensure_ascii=False, indent=1)
            f.write('\n')
        stats[lang] = len(table)
    uniq = {a['text'] for a in app}
    print(f'app adhkar: {len(uniq)} unique, matched {len(found)}')
    print('per language:', stats)
    if report:
        with open(report, 'w', encoding='utf-8') as f:
            for a in sorted(uniq):
                hit = found.get(a)
                f.write(f"{'%.2f' % hit[1] if hit else 'NONE'}\t{hit[0] if hit else ''}\n  APP: {a[:160]}\n")
                if hit:
                    f.write(f"  BOOK: {duas[hit[0]]['ar'][:160]}\n  EN: {duas[hit[0]]['en'][:160]}\n")
                f.write('\n')


if __name__ == '__main__':
    main()
