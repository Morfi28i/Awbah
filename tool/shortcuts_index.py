#!/usr/bin/env python3
"""Keeps SHORTCUTS.md pointing at the right lines.

python3 -I tool/shortcuts_index.py
 1. moves every «Symbol:line» in SHORTCUTS.md to where the symbol is now
 2. rewrites the generated index at the end (every class and top-level function)
"""
import collections, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOC = os.path.join(ROOT, 'SHORTCUTS.md')
MARK = '<!-- GENERATED INDEX: python3 -I tool/shortcuts_index.py -->'
DART = re.compile(
    r'^(?:(?:abstract |final |sealed |base |interface )*(?:class|mixin|enum|extension)\s+(\w+)'
    r'|(?!return|import|export|part|typedef|final|const|var|late|if|for|while|switch|else)[A-Za-z_][\w<>?,.() \[\]]*?\s(\w+)\((?!.*;\s*$))')
KT = re.compile(r'^(?:\w+ )*?(?:class|object|interface)\s+(\w+)|^(?:\w+ )*?fun\s+(?:\w+\.)?(\w+)\(')

where = collections.defaultdict(list)
files = collections.OrderedDict()
for top, ext, rx in (('lib', '.dart', DART), ('android/app/src/main/kotlin', '.kt', KT), ('android/wear/src/main/kotlin', '.kt', KT)):
    for base, _, names in sorted(os.walk(os.path.join(ROOT, top))):
        for n in sorted(names):
            if not n.endswith(ext):
                continue
            p = os.path.join(base, n)
            rel = os.path.relpath(p, ROOT)
            for i, line in enumerate(open(p, encoding='utf-8'), 1):
                m = rx.match(line)
                sym = m and (m.group(1) or m.group(2))
                if not sym or sym == 'main':
                    continue
                where[sym].append((rel, i))
                if not re.match(r'_\w*State$', sym):
                    files.setdefault(rel, []).append((sym, i))

one = {s: v[0] for s, v in where.items() if len(v) == 1}
text = open(DOC, encoding='utf-8').read().split(MARK)[0].rstrip('\n')
moved = 0


def link(m):
    global moved
    if m[1] not in one:
        return m[0]
    rel, i = one[m[1]]
    moved += 1
    return f'[{m[1]}:{i}]({rel}#L{i})'


def number(m):
    global moved
    if m[1] not in one:
        return m[0]
    moved += 1
    return f'`{m[1]}` (`L{one[m[1]][1]}`'


def named(m):
    global moved
    if m[2] not in one:
        return m[0]
    rel, i = one[m[2]]
    moved += 1
    return f'[{os.path.basename(rel)}:{i}]({rel}#L{i}){m[1]}`{m[2]}`'


text = re.sub(r'\[(\w+):\d+\]\([^)]*\)', link, text)
text = re.sub(r'`(\w+)` \(`L\d+(?:-L\d+)?`', number, text)
text = re.sub(r'\[\w+\.dart:\d+\]\([^)]*\)( — )`(\w+)`', named, text)
out = [text, '', MARK, '', '## فهرس تلقائي: كل كلاس ودالة ومكانها دلوقتي', '',
       '> لو رقم سطر فوق مختلف عن الفهرس ده، الفهرس هو الصح. بيتحدّث بـ `python3 -I tool/shortcuts_index.py`.', '']
for rel, syms in files.items():
    out.append(f'- [{rel}]({rel}): ' + ' · '.join(f'`{s}` {i}' for s, i in syms))
open(DOC, 'w', encoding='utf-8').write('\n'.join(out) + '\n')
print(f'moved {moved} references; indexed {sum(map(len, files.values()))} symbols in {len(files)} files')
