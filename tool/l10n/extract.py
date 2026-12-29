"""T-50: collect every English source string passed to L10n.tr(ar, en) / L10n.t(en).

Writes tool/l10n/keys.json: {"keys": [...plain strings...], "templates": [...strings with {0},{1}...]}.
Dart interpolation `$x` / `${expr}` becomes a numbered placeholder; the runtime matches it back.
Usage: python3 -I tool/l10n/extract.py
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CALL = re.compile(r'L10n\.(tr|t)\(')


def skip_ws(s, i):
    while i < len(s):
        if s[i].isspace():
            i += 1
        elif s.startswith('//', i):
            i = s.index('\n', i) if '\n' in s[i:] else len(s)
        elif s.startswith('/*', i):
            i = s.index('*/', i) + 2
        else:
            break
    return i


def parse_literal(s, i):
    """Parse one Dart string literal at s[i]; return (parts, end) where parts is a list
    of ('t', text) / ('x', expr). Returns None if not a literal."""
    raw = False
    if s[i] == 'r' and i + 1 < len(s) and s[i + 1] in '\'"':
        raw = True
        i += 1
    if i >= len(s) or s[i] not in '\'"':
        return None
    q = s[i:i + 3] if s[i:i + 3] in ("'''", '"""') else s[i]
    i += len(q)
    parts, buf = [], []
    while True:
        if s.startswith(q, i):
            i += len(q)
            break
        c = s[i]
        if c == '\\' and not raw:
            n = s[i + 1]
            buf.append({'n': '\n', 't': '\t', "'": "'", '"': '"', '\\': '\\', '$': '$'}.get(n, '\\' + n))
            if n == 'u':
                if s[i + 2] == '{':
                    j = s.index('}', i)
                    buf[-1] = chr(int(s[i + 3:j], 16)); i = j + 1; continue
                buf[-1] = chr(int(s[i + 2:i + 6], 16)); i += 6; continue
            i += 2
        elif c == '$' and not raw:
            if buf:
                parts.append(('t', ''.join(buf))); buf = []
            if s[i + 1] == '{':
                depth, j = 1, i + 2
                while depth:
                    if s[j] == '{': depth += 1
                    elif s[j] == '}': depth -= 1
                    elif s[j] in '\'"':
                        lit = parse_literal(s, j)
                        if lit: j = lit[1]; continue
                    j += 1
                parts.append(('x', s[i + 2:j - 1])); i = j
            else:
                m = re.match(r'[A-Za-z_]\w*', s[i + 1:])
                parts.append(('x', m.group(0))); i += 1 + len(m.group(0))
        else:
            buf.append(c); i += 1
    if buf:
        parts.append(('t', ''.join(buf)))
    return parts, i


def parse_arg(s, i):
    """Adjacent literals concatenate. Returns (parts, end) or (None, end_of_arg)."""
    i = skip_ws(s, i)
    parts, any_ = [], False
    while True:
        lit = parse_literal(s, i) if i < len(s) else None
        if not lit:
            break
        any_ = True
        parts += lit[0]
        i = skip_ws(s, lit[1])
    if not any_:
        return None, i
    return parts, i


def render(parts):
    out, n = [], 0
    for k, v in parts:
        if k == 't':
            out.append(v.replace('{', '{{').replace('}', '}}'))
        else:
            out.append('{%d}' % n); n += 1
    return ''.join(out), n


def main():
    keys, templates, where = set(), set(), {}
    # T-68: the tour and the coming release's cards are const tables, not tr() calls
    show = open(os.path.join(ROOT, 'lib/screens/showcase.dart'), encoding='utf-8').read()
    def table(src, i, end):
        while i < end:
            if src.startswith('//', i):
                i = src.index('\n', i)
            elif src[i] in '\'"':
                parts, i = parse_literal(src, i)
                text, _ = render(parts)
                if re.search('[A-Za-z]{3}', text) and not re.search('[\u0600-\u06FF]', text) and not re.fullmatch('[a-z_]+|https:.*', text):
                    keys.add(text)
            else:
                i += 1

    table(show, show.index('const fullTour'), show.index("'1.2.6.6': ["))
    # T-75: the radio stations' names and countries
    radio = open(os.path.join(ROOT, 'lib/data/quran_radio.dart'), encoding='utf-8').read()
    table(radio, radio.index('const radioStations'), radio.index('RadioStation? radioById'))
    for base, _, files in os.walk(os.path.join(ROOT, 'lib')):
        for f in files:
            if not f.endswith('.dart'):
                continue
            path = os.path.join(base, f)
            s = open(path, encoding='utf-8').read()
            for m in CALL.finditer(s):
                i = m.end()
                if m.group(1) == 'tr':
                    ar, i = parse_arg(s, i)
                    depth = 0
                    while i < len(s):  # an Arabic expression (`a ? 'مكية' : 'مدنية'`) → its end
                        c = s[i]
                        if c in '\'"':
                            lit = parse_literal(s, i)
                            if lit: i = lit[1]; continue
                        if c in '([{': depth += 1
                        elif c in ')]}':
                            if depth == 0: break
                            depth -= 1
                        elif c == ',' and depth == 0: break
                        i += 1
                    if i >= len(s) or s[i] != ',':
                        continue
                    i += 1
                en, j = parse_arg(s, i)
                if not en:
                    # not a plain literal (`cond ? 'Meccan' : 'Medinan'`): take every literal
                    # inside the argument expression
                    depth, k = 0, j
                    while k < len(s):
                        c = s[k]
                        if c in '\'"':
                            lit = parse_literal(s, k)
                            if lit:
                                text, n = render(lit[0])
                                if re.search('[A-Za-z]{2}', text) and not re.search('[\u0600-\u06FF]', text):
                                    (templates if n else keys).add(text)
                                k = lit[1]; continue
                        if c in '([{': depth += 1
                        elif c in ')]}':
                            if depth == 0: break
                            depth -= 1
                        elif c == ',' and depth == 0: break
                        k += 1
                    continue
                i = j
                text, n = render(en)
                if not text.strip():
                    continue
                (templates if n else keys).add(text)
                where.setdefault(text, os.path.relpath(path, ROOT))
    # English values stored as data (not literal tr() args): named `xxxEn:` fields and
    # the English lookup tables below; Arabic literals inside those blocks are skipped.
    arabic = re.compile('[\u0600-\u06FF]')
    named = re.compile(r'\b[a-z][A-Za-z]*En:\s*')
    blocks = ['_enPrayerNames', '_enCities', '_chapterEn', 'hisnMoreEn', '_deedsEn',
              'groupLabel', '_enGMonths', '_enWd', '_enHMonths', 'streakTargets']
    for base, _, files in os.walk(os.path.join(ROOT, 'lib')):
        for f in files:
            if not f.endswith('.dart'):
                continue
            s = open(os.path.join(base, f), encoding='utf-8').read()
            for m in named.finditer(s):
                en, k = parse_arg(s, m.end())
                if en:
                    text, n = render(en)
                    if text.strip() and not arabic.search(text):
                        (templates if n else keys).add(text)
                    continue
                # `xxxEn: cond ? 'this' : 'that'`: every literal up to the comma
                depth, k = 0, m.end()
                while k < len(s):
                    c = s[k]
                    if c in '\'"':
                        lit = parse_literal(s, k)
                        if lit:
                            text, n = render(lit[0])
                            if ' ' in text and re.search('[A-Za-z]{2}', text) and not arabic.search(text):
                                (templates if n else keys).add(text)
                            k = lit[1]
                            continue
                    if c in '([{':
                        depth += 1
                    elif c in ')]}':
                        if depth == 0:
                            break
                        depth -= 1
                    elif c in ',;' and depth == 0:
                        break
                    k += 1
            for name in blocks:
                for m in re.finditer(r'\b' + re.escape(name) + r'\b[^{\[;]*?([{\[])', s):
                    i, depth = m.end(), 1
                    while depth and i < len(s):
                        c = s[i]
                        if c in '\'"' or (c == 'r' and s[i + 1:i + 2] in ('"', "'")):
                            lit = parse_literal(s, i)
                            if lit:
                                text, n = render(lit[0])
                                if text.strip() and not n and not arabic.search(text):
                                    keys.add(text)
                                i = lit[1]; continue
                        depth += c in '{[' and 1 or 0
                        depth -= c in '}]' and 1 or 0
                        i += 1
    for line in open(os.path.join(ROOT, 'assets/places/countries.tsv'), encoding='utf-8'):
        if line.strip() and not line.startswith('#'):
            keys.add(line.rstrip('\n').split('\t')[1])
    keys -= {k for k in keys if not re.search('[A-Za-z]', k)}  # digits / symbols only
    # a template needs real words around its placeholders, or it would match any text
    templates = {t for t in templates if re.search('[A-Za-z]{2}', re.sub(r'\{\d+\}', '', t))}
    data = {'keys': sorted(keys), 'templates': sorted(templates)}
    out = os.path.join(ROOT, 'tool/l10n/keys.json')
    if '--check' in sys.argv:  # used by test/l10n_test.dart: keys.json must match the code
        old = json.load(open(out, encoding='utf-8'))
        new = set(data['keys']) | set(data['templates'])
        miss = sorted(new - set(old['keys']) - set(old['templates']))
        print('NEW', len(miss)); [print('  ', repr(k)[:100]) for k in miss[:20]]
        sys.exit(1 if miss else 0)
    json.dump(data, open(out, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(len(keys), 'keys,', len(templates), 'templates,', sum(len(k) for k in keys | templates), 'chars')


main()
