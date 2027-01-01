#!/usr/bin/env python3
"""T-101: the pairs of ayat memorizers mix up, as ayah numbers only.

    python3 -I tool/build_mutashabihat.py <mutashabiha_data.json>

Source: github.com/Waqar144/Quran_Mutashabihat_Data (CC0 1.0), commit 7b259fc7,
sha256 cc8b33473db519c007cd26ce1d319b65e414cc6761a449696992be44fca50c97.
Its numbers count from 0 (its README says otherwise): shifted by one, four pairs
in five share three words or more in a row with AWBAH's own text; unshifted,
one in fifteen does. Every pair is checked against that text, and one that does
not share three words in a row and then part is dropped. No Qur'an text is taken
from it. Writes assets/quran/mutashabihat.json: [[a, b], …], 1..6236, a < b.
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MARKS = re.compile('[\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08D0-\u08FF]')


def letters(w):
    return re.sub('[أإآٱ]', 'ا', MARKS.sub('', w))


def ayat():
    with open(os.path.join(ROOT, 'assets/quran/quran.json'), encoding='utf-8') as f:
        for s in json.load(f):
            for v in s['v']:
                yield [x for x in map(letters, v.split()) if x]


def parts(a, b, least=3):
    """They share [least] words in a row, then go on differently."""
    for i in range(least, len(a)):
        for j in range(least, len(b)):
            if a[i] != b[j] and a[i - least:i] == b[j - least:j]:
                return True
    return False


def many(x):
    return x if isinstance(x, list) else [x]


def main(path):
    text = list(ayat())
    assert len(text) == 6236
    with open(path, encoding='utf-8') as f:
        data = json.load(f)
    out, seen = set(), 0
    for part in data.values():
        for e in part:
            for m in e['muts']:
                for a, b in zip(many(e['src']['ayah']), many(m['ayah'])):
                    seen += 1
                    if a != b and 0 <= min(a, b) and max(a, b) < 6236 and (
                            parts(text[a], text[b])):
                        out.add((min(a, b) + 1, max(a, b) + 1))
    dest = os.path.join(ROOT, 'assets/quran/mutashabihat.json')
    with open(dest, 'w', encoding='utf-8') as f:
        json.dump(sorted(out), f, separators=(',', ':'))
    print(f'{seen} read, {len(out)} pairs kept, {os.path.getsize(dest)} bytes')


main(sys.argv[1])
