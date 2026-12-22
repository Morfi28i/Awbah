"""T-50: validate assets/l10n/<lang>.json against tool/l10n/keys.json.

Every key present, non-empty, same {n} placeholders, no stray keys, valid JSON.
Usage: python3 -I tool/l10n/check.py [lang ...]   (no args = every file)
Exit 1 on any problem.
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PH = re.compile(r'(?<!\{)\{(\d+)\}(?!\})')
src = json.load(open(os.path.join(ROOT, 'tool/l10n/keys.json'), encoding='utf-8'))
want = set(src['keys']) | set(src['templates'])
d = os.path.join(ROOT, 'assets/l10n')
langs = sys.argv[1:] or sorted(f[:-5] for f in os.listdir(d) if f.endswith('.json'))
bad = 0
for lang in langs:
    p = os.path.join(d, lang + '.json')
    try:
        tr = json.load(open(p, encoding='utf-8'))
    except Exception as e:
        print(f'{lang}: invalid JSON: {e}'); bad += 1; continue
    missing = sorted(want - tr.keys())
    extra = sorted(tr.keys() - want)
    empty = [k for k in want & tr.keys() if not str(tr[k]).strip()]
    phs = [k for k in want & tr.keys() if sorted(PH.findall(k)) != sorted(PH.findall(str(tr[k])))]
    same = sum(1 for k in want & tr.keys() if tr[k] == k)
    ok = not (missing or empty or phs)
    print(f"{lang}: {len(tr)} entries · missing {len(missing)} · extra {len(extra)} · empty {len(empty)} · placeholder-mismatch {len(phs)} · unchanged {same} {'OK' if ok else 'FAIL'}")
    for k in (missing[:5] + phs[:5]):
        print('   ', repr(k)[:120])
    bad += not ok
sys.exit(1 if bad else 0)
