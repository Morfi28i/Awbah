# -*- coding: utf-8 -*-
"""Builds assets/places/places.tsv for the city picker (T-27.1).

Source: GeoNames (https://www.geonames.org/), licensed CC BY 4.0 — an open
dataset, NOT Sakina's GPL data. Download first (into any folder):
  https://download.geonames.org/export/dump/cities1000.zip   (unzip)
  https://download.geonames.org/export/dump/cities15000.zip  (unzip)
  https://download.geonames.org/export/dump/countryInfo.txt
Then:
  python3 -I tool/build_places.py <folder-with-the-txt-files>

Rows: arabic name, english name, country code, lat, lng, IANA time zone.
Arab League countries come from cities1000 (towns of 1,000+ people), the
rest of the world from cities15000 (15,000+). Neighbourhoods (PPLX) are
skipped: they share their city's prayer times.
"""
import os
import re
import sys

ARAB = set('EG SA AE KW QA BH OM YE JO PS LB SY IQ SD LY TN DZ MA MR SO DJ KM'.split())
ARABIC = re.compile(r'[ء-ي]')
PERSIAN = re.compile(r'[پچژکگیھہےٹڈڑ]')
TASHKEEL = re.compile(r'[ً-ْٰـ]')


def arabic_name(alts, cc):
    names = [a.strip() for a in alts.split(',') if ARABIC.search(a)]
    names = [TASHKEEL.sub('', n) for n in names if '،' not in n and len(n) <= 40]
    clean = [n for n in names if not PERSIAN.search(n) and not re.search(r'[A-Za-z0-9]', n)]
    clean = [n for n in clean if 'استان' not in n] or clean
    # Uyghur-script spellings (ە, or ى inside a word) are not Arabic
    clean = [n for n in clean if '\u06D5' not in n and not re.search(r'ى\S', n)]
    clean = [re.sub(r'^(محافظة|مدينة) ', '', n) for n in clean]
    if clean:
        # prefer the careful spelling (ة / أ / إ / آ) over the loose one
        def score(n):
            good = len(re.findall(r'ة(?=\s|$)', n)) + len(re.findall(r'(?:^|\s|ال)[أإآ]', n))
            bad = len(re.findall(r'(?<![\sال])(?<!^)[أإآ]', n)) + len(re.findall(r'ة(?!\s|$)', n))
            return good - 2 * bad
        return max(clean, key=score)
    # Persian / Urdu spelling is still better than Latin for non-Arab lands
    if names and cc not in ARAB:
        return names[0]
    return ''


def rows(path, keep):
    with open(path, encoding='utf-8') as f:
        for line in f:
            c = line.rstrip('\n').split('\t')
            if len(c) < 18 or c[7] == 'PPLX' or not keep(c[8]):
                continue
            yield c


def main(src):
    out, seen = [], set()
    for name, keep in (
        ('cities1000.txt', lambda cc: cc in ARAB),
        ('cities15000.txt', lambda cc: cc not in ARAB),
    ):
        for c in rows(os.path.join(src, name), keep):
            en, cc = c[2] or c[1], c[8]
            lat, lng, tz = float(c[4]), float(c[5]), c[17]
            if not tz:
                continue
            key = (en.lower(), cc, round(lat, 1), round(lng, 1))
            if key in seen:
                continue
            seen.add(key)
            ar = arabic_name(c[3], cc)
            pop = int(c[14] or 0)
            out.append((pop, ar, en, cc, f'{lat:.3f}', f'{lng:.3f}', tz))
    out.sort(key=lambda r: -r[0])  # biggest first: search shows them first
    dst = os.path.join(os.path.dirname(__file__), '..', 'assets', 'places', 'places.tsv')
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, 'w', encoding='utf-8') as f:
        f.write('# GeoNames (geonames.org), CC BY 4.0 — ar\ten\tcc\tlat\tlng\ttz\n')
        for r in out:
            f.write('\t'.join(r[1:]) + '\n')
    used = {r[3] for r in out}
    with open(os.path.join(src, 'countryInfo.txt'), encoding='utf-8') as f, \
            open(os.path.join(os.path.dirname(dst), 'countries.tsv'), 'w', encoding='utf-8') as o:
        o.write('# GeoNames countryInfo, CC BY 4.0 — cc\ten\n')
        for line in f:
            if line.startswith('#'):
                continue
            c = line.split('\t')
            if len(c) > 4 and c[0] in used:
                o.write(f'{c[0]}\t{c[4]}\n')
    print(len(out), 'places,', sum(1 for r in out if r[1]), 'with an Arabic name ->', dst)


if __name__ == '__main__':
    main(sys.argv[1])
