#!/usr/bin/env python3
"""T-50 (part 2): meanings of the adhkar for fr, de, tr, ru, ur and ms, taken
verbatim from the printed «Hisn al-Muslim» translations published on
IslamHouse (hisnmuslim.com has no translation in these languages).

Inputs (downloaded once, kept outside the repo):
  SRC                      the hisnmuslim.com folder used by hisn_meanings.py
                           (api_en/: Arabic + dua ID, web/es/: notes with refs)
  TXT/<lang>.txt           text of the book (PDF -> text with macOS PDFKit,
                           pages separated by «=====PAGE n»)
  EN                       assets/adhkar/en.json (app dhikr key -> dua ID)

Finding each dua in a book:
  * de: the book numbers every dua «(55)-1 "…"» with the same numbers as
    hisnmuslim.com, so the number is the ID.
  * the others: every Arabic block is matched to the hisnmuslim Arabic by
    letter 3-grams (the PDFs split words and reorder pieces of lines, so
    exact text cannot be compared); the quoted text that follows it is the
    translation.
Every pairing is then checked against the hadith reference: the numbers in
the footnote of that dua must share numbers with the reference hisnmuslim.com
gives for the same ID. Pairs that fail the check are dropped.

Usage: python3 -I tool/l10n/islamhouse_meanings.py SRC TXT EN OUT_DIR [--report FILE]
"""
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hisn_meanings import load_api, load_web, HARAKAT  # noqa: E402

LANGS = ['fr', 'de', 'tr', 'ru', 'ms']  # ur: no clean text (see PROJECT_STATUS T-50)
AR_LETTERS = re.compile('[ء-ي]')
URDU_ONLY = re.compile('[ٹڈڑںےۓہھیگکپچژ]')
OPEN = {'fr': '«', 'tr': '«', 'ru': '«', 'ms': '“', 'ur': '’’', 'de': '"'}
CLOSE = {'fr': '»', 'tr': '»', 'ru': '»', 'ms': '”', 'ur': '‘‘', 'de': '"'}


def letters(s):
    s = HARAKAT.sub('', s)
    s = re.sub('[أإآٱ]', 'ا', s)
    s = s.replace('ى', 'ي').replace('ة', 'ه').replace('ؤ', 'و').replace('ئ', 'ي')
    return ''.join(AR_LETTERS.findall(s))


def grams(s, n=3):
    return {s[i:i + n] for i in range(len(s) - n + 1)}


def is_arabic_line(line, lang):
    ar = len(AR_LETTERS.findall(line))
    if ar < 4 or ar + len(HARAKAT.findall(line)) < 0.5 * len(re.sub(r'\s', '', line)):
        return False
    if lang == 'ur':  # Urdu is Arabic script too: Arabic has harakat, Urdu has its own letters
        har = len(HARAKAT.findall(line))
        return har > 0.25 * ar and len(URDU_ONLY.findall(line)) <= 0.08 * ar
    return True


def numbers(s):
    s = s.translate(str.maketrans('٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789'))
    return {int(x) for x in re.findall(r'\d+', s) if 1 < int(x) < 100000}


def split_pages(text):
    return [p for p in re.split(r'\n=====PAGE \d+\n', text) if p.strip()]


def page_body_and_notes(page, lang):
    """Split a page into body lines and footnotes {marker: text}."""
    lines = [l.strip() for l in page.split('\n')]
    lines = [l for l in lines if l and not re.fullmatch(r'[\d.\s]+', l)]
    if lang == 'de':  # this PDF's text layer repeats pieces of lines
        lines = [l for k, l in enumerate(lines)
                 if not (k + 1 < len(lines) and lines[k + 1].startswith(l))
                 and not (k > 0 and lines[k - 1].endswith(l))]
    marks = sorted({int(m) for m in re.findall(r'[»”"‘’)]\s*\(?\s*(\d{1,2})\b', page)}
                   | {int(m) for m in re.findall(r'[^\W\d_](\d{1,2})(?=[\s,.;:]|$)', page)})
    notes, body = {}, lines
    if lang == 'ur':
        # «(\n)1\n<ref…>»: footnote marker lines «)n»
        for i, l in enumerate(lines):
            if re.fullmatch(r'\)\s*\d{1,2}', l) and i > 0 and lines[i - 1] == '(':
                if any(re.fullmatch(r'\)\s*\d{1,2}', x) for x in lines[i + 1:]) or True:
                    pass
        idx = [i for i, l in enumerate(lines) if re.fullmatch(r'\)\s*\d{1,2}', l)
               and i > 0 and lines[i - 1] == '(']
        if idx:
            # first of the footnote markers that is followed by reference text
            start = idx[0] - 1
            body = lines[:start]
            cur = None
            for l in lines[start:]:
                m = re.fullmatch(r'\)\s*(\d{1,2})', l)
                if m:
                    cur = int(m.group(1))
                    notes[cur] = ''
                elif cur is not None and l != '(':
                    notes[cur] += ' ' + l
        return body, notes
    for i, l in enumerate(lines):
        m = re.match(r'(\d{1,2})\s+\S', l)
        if m and int(m.group(1)) in marks and i > 0:
            body = lines[:i]
            cur = None
            for x in lines[i:]:
                m2 = re.match(r'(\d{1,2})\s+(.*)', x)
                if m2 and int(m2.group(1)) in marks:
                    cur = int(m2.group(1))
                    notes[cur] = m2.group(2)
                elif cur is not None:
                    notes[cur] += ' ' + x
            break
    return body, notes


PB = '\n\x00PB\x00\n'  # page break inside a block's text


def quoted(text, lang):
    """The first quoted passage in [text] (nesting-aware), the footnote
    marker right after its closing quote, and how many page breaks come
    before that closing quote."""
    o, c = OPEN[lang], CLOSE[lang]
    if lang == 'de':
        m = re.search(r'[„"](.*?)[“"]\s*(\d{1,2})?(?=\s|$|\.)', text, re.S)
        if not m:
            return None, None, 0
        return (m.group(1).replace(PB, '\n'), int(m.group(2)) if m.group(2) else None,
                text[:m.end(1)].count(PB))
    i = text.find(o)
    if i < 0:
        return None, None, 0
    depth, j = 0, i
    while j < len(text):
        if text.startswith(o, j):
            depth += 1
            j += len(o)
            continue
        if text.startswith(c, j):
            depth -= 1
            if depth == 0:
                inner = text[i + len(o):j].replace(PB, '\n')
                m = re.match(r'\s*\(?\s*\)?\s*(\d{1,2})', text[j + len(c):])
                return inner, int(m.group(1)) if m else None, text[:j].count(PB)
            j += len(c)
            continue
        j += 1
    return None, None, 0


def tidy(t, lang):
    t = re.sub(r'(\w)-\s*\n\s*(\w)', r'\1\2', t) if lang != 'ur' else t
    t = ' '.join(t.split())
    t = re.sub(r'(?<=[^\W\d_])[\d١-٩۱-۹]{1,2}(?=[\s,.;:!?)\]]|$)', '', t)
    t = re.sub(r'\s+([,.;:!?،۔])', r'\1', t)
    t = re.sub(r'([.!?])(?=[A-ZÄÖÜÇĞİŞА-ЯЁ])', r'\1 ', t)
    return t.strip(' .')


def blocks(text, lang):
    """[{ar, after, notes}] for every Arabic block of the book; [after] runs
    across page breaks (PB) and [notes] holds the footnotes of each page."""
    out = []
    for page in split_pages(text):
        body, notes = page_body_and_notes(page, lang)
        cur = None
        for l in body:
            if is_arabic_line(l, lang):
                if cur is None and out and not out[-1]['after'].replace(PB, '').strip() \
                        and out[-1]['notes'][-1] is not notes:
                    cur = out.pop()  # the Arabic runs on from the previous page
                    cur['notes'].append(notes)
                elif cur is not None and cur['after'].strip():
                    out.append(cur)
                    cur = None
                if cur is None:
                    cur = {'ar': '', 'after': '', 'notes': [notes]}
                cur['ar'] += ' ' + l
            elif cur is not None:
                cur['after'] += '\n' + l
            elif out:  # the translation runs on from the previous page
                last = out[-1]
                if last['notes'][-1] is not notes:
                    last['after'] += PB
                    last['notes'].append(notes)
                last['after'] += '\n' + l
        if cur is not None:
            out.append(cur)
    return out


def find_note(notes, page, marker):
    if marker is None:
        return ''
    return notes[min(page, len(notes) - 1)].get(marker, '')


# Letters some PDFs print in place of a shadda (tr: ذ, ur: ه); dropped on both sides.
NOISE = {'tr': 'ذ', 'ur': 'ه'}


def align(B, ids, score, floor=0.3):
    """Monotonic alignment of book blocks to dua IDs (the book keeps the
    hisnmuslim order): maximise the sum of (score - floor) over pairs that
    keep both orders. Returns [(block index, id, score)]."""
    n, m = len(B), len(ids)
    best = [[0.0] * (m + 1) for _ in range(n + 1)]
    move = [[0] * (m + 1) for _ in range(n + 1)]
    for a in range(1, n + 1):
        row = score[a - 1]
        for b in range(1, m + 1):
            v, mv = best[a - 1][b], 1
            if best[a][b - 1] > v:
                v, mv = best[a][b - 1], 2
            f = row.get(ids[b - 1], 0.0)
            if f > floor and best[a - 1][b - 1] + f - floor > v:
                v, mv = best[a - 1][b - 1] + f - floor, 3
            best[a][b], move[a][b] = v, mv
    out, a, b = [], n, m
    while a and b:
        mv = move[a][b]
        if mv == 3:
            out.append((a - 1, ids[b - 1], score[a - 1][ids[b - 1]]))
            a, b = a - 1, b - 1
        elif mv == 1:
            a -= 1
        else:
            b -= 1
    return out[::-1]


def from_arabic_book(text, lang, duas, need):
    noise = NOISE.get(lang, '')
    def L(s):
        x = letters(s)
        return x.translate({ord(c): None for c in noise}) if noise else x
    ids = sorted(duas)
    g = {i: grams(L(duas[i]['ar'])) for i in ids}
    # duas the book repeats word for word (e.g. in rukuʿ and in sujud):
    # a block that fits both is still a sure match
    same = {i: {j for j in ids if g[i] and g[j] and
                len(g[i] & g[j]) >= 0.9 * max(len(g[i]), len(g[j]))} for i in ids}
    morning = {i for i in ids if 'اصبح' in L(duas[i]['ar']) and 'امسي' not in L(duas[i]['ar'])}
    B = blocks(text, lang)
    score = []
    for blk in B:
        gb = grams(L(blk['ar']))
        row = {}
        evening = 'امسي' in L(blk['ar']) and 'اصبح' not in L(blk['ar'])
        if len(gb) >= 6:
            for i in ids:
                inter = len(gb & g[i])
                if inter:
                    s1, s2 = inter / len(g[i]), inter / len(gb)
                    row[i] = 2 * s1 * s2 / (s1 + s2)
                    if evening and i in morning:
                        row[i] *= 0.5  # the evening wording of a morning dua
        score.append(row)
    res = {}
    pairs = align(B, ids, score)
    numbered = {}
    for k, blk in enumerate(B):  # ms numbers every dua «30-(4) «…»» with the hisnmuslim ID
        m = re.match(r'\s*(\d{1,3})\s*-\s*\(\d+\)', blk['ar'])
        if m and int(m.group(1)) in duas:
            numbered[k] = int(m.group(1))
    if numbered:
        pairs = [(k, i, 1.0) for k, i in numbered.items()] + \
                [(k, i, f) for k, i, f in pairs if k not in numbered and i not in numbered.values()]
    for k, i, f in pairs:
        if i not in need:
            continue
        q, marker, page = quoted(B[k]['after'], lang)
        if not q:
            continue
        t = tidy(q, lang)
        if len(t) < 3:
            continue
        others = [0.0] if k in numbered else \
            sorted((v for j, v in score[k].items() if j not in same[i]), reverse=True)
        if i in res and res[i]['score'] >= f:
            continue
        res[i] = {'t': t, 'ref': tidy(find_note(B[k]['notes'], page, marker), lang), 'score': f,
                  'margin': f - (others[0] if others else 0.0)}
    return res


def from_numbered_book(text, need):
    """de (text from OCR of the rendered pages, the PDF's own text layer is
    broken): «(55)-1 "…"1» — the number is the hisnmuslim ID."""
    pages = [page_body_and_notes(p, 'de') for p in split_pages(text)]
    joined = PB.join('\n'.join(body) for body, _ in pages)
    notes = [n for _, n in pages]
    res = {}
    head = re.compile(r'^\((\d{1,3})\)(?:\s*-\s*\d+)?\s*(?:Man sagt\s*:\s*)?'
                      r'(?:[„"\'‚“”]|[iI](?=\s?[A-ZÄÖÜ]))?\s*', re.M)
    for m in head.finditer(joined):
        i = int(m.group(1))
        if i not in need or i in res:
            continue
        if re.match(r'(Man|Er|Der|Die|Das|Wenn|Wer|Zwischen|Bei|Ein|Wahrlich|Abdullah)\b',
                    joined[m.end():]):
            continue  # an instruction or a hadith, not the words of the dua
        rest = joined[m.end():]
        close = re.search(r'["“”]\s*(\d{1,2})?', rest)
        if not close:
            continue
        q = rest[:close.start()].replace(PB, '\n')
        if '((' in q or re.search(r'\(\d{1,3}\)\s*-\s*\d', q):
            continue  # ran into the next dua: the closing quote was lost
        page = joined[:m.end() + close.start()].count(PB)
        marker = int(close.group(1)) if close.group(1) else None
        res[i] = {'t': tidy(q, 'de'), 'ref': tidy(find_note(notes, page, marker), 'de'),
                  'score': 1.0, 'margin': 1.0}
    return res


def ref_ok(ref, known):
    """The footnote cites the same hadith: shares a number of 3+ digits, or
    at least two numbers, with what the other sources cite for this dua."""
    common = numbers(ref) & known
    return any(x >= 100 for x in common) or len(common) >= 2


def note_text(n):
    """The footnote as shown under the meaning: without the transliteration
    some books put in ((…)), and without an OCR «i» read for an opening quote."""
    n = re.sub(r'\(\(.*?\)\)', '', n)
    n = re.sub(r'(?<=:)\s*[iI](?=[A-ZÄÖÜ])', ' ', n)
    return ' '.join(n.split()).strip(' .')


def clean_text(t):
    """No footnote text pulled into the translation, no lost bracket."""
    if re.search(r'(^|\s)\d{1,2}\s+[A-ZÄÖÜÇĞİŞА-ЯЁ«"]', t):
        return False
    return t.count('(') == t.count(')') and t.count('[') == t.count(']')


def load_alt(path, lang):
    """Second IslamHouse translation, numbered with the hisnmuslim IDs:
    tr  «5- (4/1) "…"»   (tr_Hisnul_Muslim.doc, Ismail Yaşa)
    ru  «27. …» … «Перевод: …»   (ru_Dua_iz_korana_i_sunny.docx)"""
    if not path or not os.path.exists(path):
        return {}
    out, cur = {}, None
    for line in open(path, encoding='utf-8'):
        line = line.strip()
        if lang == 'tr':
            m = re.match(r'(\d{1,3})\s*[-.]\s*(?:\(\d+/\d+\)\s*)?"(.+)"\s*$', line)
            if m and int(m.group(1)) not in out:
                out[int(m.group(1))] = tidy(m.group(2), lang)
        else:
            m = re.match(r'(\d{1,3})\.\s', line)
            if m:
                cur = int(m.group(1))
            elif cur and line.startswith('Перевод:') and cur not in out:
                t = tidy(line[len('Перевод:'):], lang)
                out[cur] = re.sub(r'^"([^"]+)"(\s*\(.*\))?$', r'\1\2', t)
    return out


def words(t):
    return {w[:5] for w in re.findall(r'[^\W\d_]{4,}', t.lower())}


def agrees(t, i, alt):
    """[t] (book 1) reads like the other translation of the same dua (book 2)
    more than like any other dua's."""
    a = words(t)
    def sim(x):
        b = words(x)
        return 2 * len(a & b) / max(1, len(a) + len(b))
    own = sim(alt[i])
    best_other = max((sim(x) for j, x in alt.items() if j != i), default=0.0)
    return own >= 0.25 and own >= best_other, own, best_other


def main():
    args = sys.argv[1:]
    report = None
    if '--report' in args:
        k = args.index('--report')
        report = args[k + 1]
        del args[k:k + 2]
    src, txt_dir, en_path, out_dir = args
    alts = {'tr': load_alt(os.path.join(txt_dir, 'tr_doc.txt'), 'tr'),
            'ru': load_alt(os.path.join(txt_dir, 'ru_docx.txt'), 'ru')}
    duas = load_api(src)
    refs = load_web(src, 'es')  # notes with the hadith references (Latin digits)
    # the book's own translation of each dua (es) is the length yardstick:
    # hisnmuslim's English adds explanations that the printed books do not
    yard = {i: len(r['t']) for i, r in refs.items() if r.get('t')}
    en = json.load(open(en_path, encoding='utf-8'))
    need = {v['id'] for v in en.values()}
    rep = []
    known = {i: numbers((refs.get(i) or {}).get('n', '')) for i in duas}
    for lang in LANGS:  # fr first: its footnotes give both volume/page and hadith numbers
        name = 'de_ocr' if lang == 'de' else lang
        text = open(os.path.join(txt_dir, f'{name}.txt'), encoding='utf-8').read()
        found = from_numbered_book(text, need) if lang == 'de' else from_arabic_book(text, lang, duas, need)
        kept = {}
        for i, r in sorted(found.items()):
            ok_ref = ref_ok(r['ref'], known[i])
            ratio = len(r['t']) / max(1, yard.get(i) or len(duas[i]['en']))
            sure = r['score'] >= 0.6 and r['margin'] >= 0.15
            ok = (ok_ref or sure) and 0.35 <= ratio <= 2.8 and clean_text(r['t'])
            tag = 'OK-REF' if ok_ref else ('OK-AR' if sure else 'DROP')
            alt = alts.get(lang) or {}
            if ok and i in alt:  # a second translation exists: they must agree
                good, own, other = agrees(r['t'], i, alt)
                tag += f' alt {own:.2f}/{other:.2f}'
                if not good:
                    ok, tag = False, 'DROP-ALT ' + tag
            if ok and not (0.35 <= ratio <= 2.8):
                tag = 'DROP-LEN'
            rep.append(f"{lang}\t{i}\t{tag if ok or tag.startswith('DROP') else 'DROP ' + tag}\t{r['score']:.2f}/{r['margin']:.2f} len {ratio:.2f}\n"
                       f"  EN: {duas[i]['en'][:150]}\n  {lang.upper()}: {r['t'][:150]}\n"
                       f"  REF: {r['ref'][:110]} | BOOK: {(refs.get(i) or {}).get('n', '')[-90:]}\n")
            if ok:
                kept[i] = {'t': r['t'], 'n': note_text(r['ref']) if ok_ref else ''}
                if ok_ref:
                    known[i] |= numbers(r['ref'])
        alt = alts.get(lang) or {}
        filled = 0
        for i in sorted(need - set(kept)):  # gaps: the second, numbered translation
            if i in alt and clean_text(alt[i]) and 0.35 <= len(alt[i]) / max(1, yard.get(i) or len(duas[i]['en'])) <= 2.8:
                kept[i] = {'t': alt[i], 'n': ''}
                filled += 1
                rep.append(f"{lang}\t{i}\tALT-FILL\n  EN: {duas[i]['en'][:150]}\n  {lang.upper()}: {alt[i][:150]}\n")
        table = {}
        for key, v in en.items():
            r = kept.get(v['id'])
            if r:
                table[key] = {'t': r['t'], 'n': r['n'], 'id': v['id']}
        os.makedirs(out_dir, exist_ok=True)
        with open(os.path.join(out_dir, f'{lang}.json'), 'w', encoding='utf-8') as f:
            json.dump(dict(sorted(table.items())), f, ensure_ascii=False, indent=1)
            f.write('\n')
        print(f'{lang}: found {len(found)}/{len(need)} duas, kept {len(kept)} ({filled} from the 2nd book), '
              f'app entries {len(table)}/{len(en)}')
    if report:
        open(report, 'w', encoding='utf-8').write('\n'.join(rep))


if __name__ == '__main__':
    main()
