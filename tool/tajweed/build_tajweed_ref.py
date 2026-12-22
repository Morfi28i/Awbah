"""Builds AWBAH's tajweed reference (T-51): for every ayah, the phonetic script a correct
Hafs recitation must sound like (HisnLabs imam.expected over quran-transcript, both
Apache-2.0/MIT), with per-word spans and the rule units, plus the forms a word takes
when a breath starts on it (S), ends on it (E) or holds it alone (A).
Output: one compact JSON, list of surahs → list of ayat."""
import json, sys
sys.path.insert(0, sys.argv[1])
import imam
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qt_compat  # noqa: F401  madd/qalqalah tags of quran-transcript >= 0.7
from quran_transcript import Aya

KINDS = ['madd', 'qalqalah', 'ikhfa', 'iqlab', 'ghunnah', 'idgham_ghunnah', 'shadda', 'idgham']
RULES = [''] + list(imam.MADD)

def units_of(ref, k):
    a = ref.spans[k][0]
    return [[u.s - a, u.e - a, KINDS.index(u.kind), u.golden, sum(1 << n for n in u.allowed),
             RULES.index(u.rule), u.char] for u in ref.units if u.word == k]

def form(ref, k):
    a, b = ref.spans[k]
    return [ref.phonemes[a:b], units_of(ref, k)]

out = []
a = Aya(1, 1)
cur = None
for i in range(6236):
    g = a.get()
    s, n = g.sura_idx, g.aya_idx
    if s != cur:
        out.append([]); cur = s
    w = g.uthmani.split(' ')
    full = imam.expected(w)
    rec = {'w': [form(full, k) for k in range(len(w))]}
    var = {}
    for k in range(len(w)):
        f = form(full, k); v = {}
        if k > 0:
            r = imam.expected(w[k:k + 2]); x = form(r, 0)
            if x != f: v['S'] = x
        if k < len(w) - 1:
            r = imam.expected(w[max(0, k - 1):k + 1]); x = form(r, len(r.words) - 1)
            if x != f: v['E'] = x
        if len(w) > 1:
            r = imam.expected([w[k]]); x = form(r, 0)
            if x != f: v['A'] = x
        if v: var[str(k)] = v
    if var: rec['v'] = var
    out[-1].append(rec)
    if i < 6235: a = a.step(1)
json.dump({'v': 1, 'source': 'HisnLabs/tajweed-v2@b3b0503d imam.expected + quran-transcript',
           'kinds': KINDS, 'rules': RULES, 'surahs': out}, open(sys.argv[2], 'w'), ensure_ascii=False, separators=(',', ':'))
print('ayat', sum(len(x) for x in out))
