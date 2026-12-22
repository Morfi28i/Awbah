import sys, os, json, random
H = sys.argv[1]; sys.path.insert(0, H); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import imam, qt_compat  # noqa
from quran_transcript import Aya
d = json.load(open(sys.argv[2])); K, R = d['kinds'], d['rules']
def compose(s, a, i, j):
    ay = d['surahs'][s - 1][a - 1]; n = len(ay['w']); v = ay.get('v', {})
    ph, units = '', []
    for k in range(i, j):
        f = ay['w'][k]; vk = v.get(str(k), {})
        if j - i == 1 and n > 1: f = vk.get('A', f) if not (i == 0 or j == n) else (vk.get('S', f) if j == n and i > 0 else vk.get('E', f) if i == 0 and j < n else f)
        elif k == i and i > 0: f = vk.get('S', f)
        elif k == j - 1 and j < n: f = vk.get('E', f)
        o = len(ph); ph += f[0]
        units += [(u[0] + o, u[1] + o, K[u[2]], k - i, u[3], u[5] and R[u[5]] or '') for u in f[1]]
    return ph, sorted(units)
random.seed(3); bad = 0; tot = 0
for _ in range(int(sys.argv[3])):
    s = random.randint(1, 114); a = random.randint(1, len(d['surahs'][s - 1]))
    w = Aya(s, a).get().uthmani.split(' '); n = len(w)
    i = random.randint(0, n - 1); j = random.randint(i + 1, n)
    r = imam.expected(w[i:j])
    want = (r.phonemes, sorted((u.s, u.e, u.kind, u.word, u.golden, u.rule) for u in r.units))
    got = compose(s, a, i, j); tot += 1
    if got != want:
        bad += 1
        if bad <= 4: print('BAD', s, a, i, j, n, '\n want', want[0], '\n got ', got[0], [x for x in want[1] if x not in got[1]][:3], [x for x in got[1] if x not in want[1]][:3])
print('checked', tot, 'bad', bad)
