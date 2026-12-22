"""T-69: list what still needs a named grading, for a lookup in Qaf's books.

Usage: python3 tool/l10n/qaf_queue.py <all.json> <out.json>
all.json comes from tool/l10n/dump_adhkar.dart. Kinds:
  none     outside al-Bukhari/Muslim and no grading anywhere
  pointer  the footnote only points («انظر صحيح الترمذي …»)
  unnamed  a source line states a grading without saying whose it is
"""
import glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def key(x):  # dhikrKey in lib/data/adhkar.dart
    h = 0x811C9DC5
    for c in x:
        h = (h ^ ord(c)) & 0xFFFFFFFF
        h = (h + (h << 1) + (h << 4) + (h << 7) + (h << 8) + (h << 24)) & 0xFFFFFFFF
    return '%08x' % h


SAHIHAYN = re.compile('البخاري(?! في الأدب)|مسلم|متفق')
QURAN = re.compile('سورة|: ?[٠-٩]|القرآن')
GRADE = re.compile('صحح|حسّنه|حسنه|حسن')
UNNAMED = re.compile(r"'([^'\n]*\([^)'\n]*(?:صحيح|حسن)\)[^'\n]*)'")

rows = json.load(open(sys.argv[1], encoding='utf-8'))
tak = json.load(open(os.path.join(ROOT, 'assets/adhkar/takhrij.json'), encoding='utf-8'))
out, seen = [], set()
for a in rows:
    k = key(a['t'])
    if k in seen:
        continue
    seen.add(k)
    t = tak.get(k, {})
    kind = None
    if 'j' in t and 'g' not in t:
        kind = 'pointer'
    elif 'j' not in t and not SAHIHAYN.search(a['s']) and not QURAN.search(a['s']) and not GRADE.search(a['s']):
        kind = 'none'
    if kind:
        out.append({'kind': kind, 'key': k, 'chapter': a['c'], 'text': a['t'],
                    'source': a['s'], 'ref': t.get('r'), 'note': t.get('j')})
for f in ('lib/data/sunnah_data.dart', 'lib/data/hijri_virtues.dart', 'lib/data/short_adhkar.dart', 'lib/screens/sunnah_hub.dart'):
    lines = open(os.path.join(ROOT, f), encoding='utf-8').read().split('\n')
    for n, l in enumerate(lines, 1):
        for m in UNNAMED.finditer(l):
            out.append({'kind': 'unnamed', 'file': f, 'line': n, 'source': m.group(1),
                        'context': ' '.join(x.strip() for x in lines[max(0, n - 7):n - 1])})
json.dump(out, open(sys.argv[2], 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for kind in ('none', 'pointer', 'unnamed'):
    print(kind, sum(x['kind'] == kind for x in out))
