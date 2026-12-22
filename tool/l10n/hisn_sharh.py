"""T-52 (14): attach the explanation of «شرح حصن المسلم» (Majdi al-Ahmad,
corrected by al-Qahtani; Shamela book 96495) to the app's adhkar.

  python3 -I tool/l10n/hisn_sharh_parse.py PAGES_DIR sharh_raw.json
  python3 -I tool/l10n/hisn_sharh.py sharh_raw.json all.json assets/adhkar/en.json assets/adhkar/sharh.json [REPORT]

all.json = dump of the app adhkar [{c,t,s,v,q}] (see hisn_takhrij_match.py).
A dhikr gets the explanation of the book number its English meaning already
points to (`id` in en.json, set by hisn_meanings.py), checked by text
similarity; otherwise by matching the Arabic text itself. Nothing is written
by hand: paragraphs are the book's own words.
"""
import json, re, sys, difflib
RAW, APP, EN, OUT = sys.argv[1:5]
raw = {int(k): v for k, v in json.load(open(RAW)).items()}
app = json.load(open(APP))
en = json.load(open(EN))
H = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭـ]')
def n(t):
    t = H.sub('', t).replace('ٱ', 'ا'); t = re.sub('[أإآ]', 'ا', t).replace('ى', 'ي').replace('ة', 'ه')
    return ' '.join(re.sub(r'[^ء-ي ]', ' ', t).split())
def key(t):
    h = 0x811c9dc5
    for u in t.encode('utf-16-le').decode('utf-16-le'):
        for c in ([ord(u)] if ord(u) < 0x10000 else [0xD800 + ((ord(u) - 0x10000) >> 10), 0xDC00 + ((ord(u) - 0x10000) & 0x3FF)]):
            h = (h ^ c) & 0xffffffff
            h = (h + (h << 1) + (h << 4) + (h << 7) + (h << 8) + (h << 24)) & 0xffffffff
    return '%08x' % h
def sim(a, b):
    if not a or not b: return 0
    if a in b or b in a: return min(len(a), len(b)) / max(len(a), len(b)) + 0.3
    return difflib.SequenceMatcher(None, a, b).ratio()
bt = {k: n(v['t']) for k, v in raw.items()}
# the book writes the evening wording after the morning one («وإذا أمسى قال: …»)
bv = {k: [b] + [p.strip() for p in re.split(r'واذا امسي (?:فليقل|قال) ?', b) if p.strip()] for k, b in bt.items()}
EVE = [('امسينا', 'اصبحنا'), ('وامسي', 'واصبح'), ('امسيت', 'اصبحت'), ('امسي', 'اصبح'), ('هذه الليله', 'هذا اليوم'), ('الليله', 'اليوم'), ('بعدها', 'بعده')]
def vsim(a, k): return max(sim(a, b) for b in bv[k])
NARR = re.compile(r'^صحابي(?:ة)? الحديث (?:هو |هي )?(.+)$')
def clean(p):
    p = re.sub(r'^-\s*', '', p).strip()
    p = p.replace('صَلَّى اللهُ عَلَيْهِ وَسَلَّمَ', 'ﷺ').replace('صلى الله عليه وسلم', 'ﷺ')
    # the print sets honorifics between dashes: «النبي - ﷺ -», «- رضي الله عنه -»
    p = re.sub(r'\s*-\s*(ﷺ|رضي الله عن[ء-ي]*|رَضِيَ اللهُ عَن[ء-ي\u064b-\u0652]*|عز وجل|تعالى|سبحانه وتعالى|رحمه الله)\s*-', r' \1', p)
    p = ' '.join(p.split())
    return p
out = {}; st = {'items': 0, 'by_id': 0, 'by_text': 0, 'none': 0, 'empty': 0}; rep = []
for x in app:
    if x['q'] or x['c'] == '_short': continue
    st['items'] += 1
    k = key(x['t']); a = n(x['t'])
    if k in out: continue
    num = None
    e = en.get(k)
    if isinstance(e, dict) and e.get('id') in raw and vsim(a, e['id']) >= 0.45:
        num = e['id']; st['by_id'] += 1
    else:
        cands = [a]
        if x['c'] == 'أذكار المساء':
            ev = a
            for p, q in EVE: ev = ev.replace(p, q)
            cands.append(ev)
        best, s = max(((b, max(vsim(c, b) for c in cands)) for b in raw), key=lambda t: t[1])
        if s >= 0.9 and (len(a.split()) >= 4 or a == bt[best]):
            num = best; st['by_text'] += 1
    if num is None:
        st['none'] += 1; rep.append(('NONE', x['c'], x['t'][:50])); continue
    paras = [clean(p) for p in raw[num]['s'] if clean(p)]
    narrator = None
    at = next((i for i, p in enumerate(paras) if NARR.match(p)), None)
    if at is not None:
        m = NARR.match(paras[at])
        if m:
            raw_n = m.group(1).split('؛')[0]
            h = re.search(r'(?:رضي الله|رَضِيَ اللهُ)\s*(ع[ء-ي\u064b-\u0652]+)', m.group(1))
            name = re.sub(r'\s*-?\s*(?:رضي الله|رَضِيَ اللهُ)\s*\S+.*$', '', raw_n).strip(' .،-')
            if name and len(name) < 90:
                narrator = name + (' رضي الله ' + H.sub('', h.group(1)) if h else '')
            paras = paras[:at] + paras[at + 1:]
    if not paras and not narrator:
        st['empty'] += 1; continue
    out[k] = {'n': num, 'p': raw[num]['p'], 's': paras}
    if narrator:
        narrator = narrator.replace(' - رحمه الله - وعنه', ' رضي الله عنها').replace(' رحمه الله وعنه', ' رضي الله عنها').replace('- ﷺ -', 'ﷺ').replace('- ﷺ', 'ﷺ').replace('ﷺ -)', 'ﷺ)')
        narrator = ' '.join(narrator.replace('((', '(').replace('))', ')').split())
        out[k]['r'] = narrator
    rep.append(('OK', num, x['c'], x['t'][:40], raw[num]['t'][:40]))
print(st, 'written', len(out), 'chars', sum(len(''.join(v['s'])) for v in out.values()))
json.dump(out, open(OUT, 'w'), ensure_ascii=False, separators=(',', ':'), sort_keys=True)
if len(sys.argv) > 5: open(sys.argv[5], 'w').write('\n'.join(' | '.join(map(str, r)) for r in rep))
