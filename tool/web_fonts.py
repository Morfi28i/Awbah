"""T-107: which fonts the web engine loads before the first frame.

usage: python3 -I tool/web_fonts.py <web build dir> <Roboto-Regular.ttf>

Keeps the interface font and the icons in FontManifest.json, moves the other
families to LazyFonts.json (loaded by lib/services/web_fonts.dart), and serves
Flutter's default font from AWBAH instead of fonts.gstatic.com.
"""
import json
import shutil
import sys
from pathlib import Path

FIRST = {'ThmanyahSans', 'MaterialIcons', 'packages/cupertino_icons/CupertinoIcons'}


def main(build, roboto):
    assets = Path(build) / 'assets'
    path = assets / 'FontManifest.json'
    fonts = json.loads(path.read_text('utf8'))
    names = {f['family'] for f in fonts}
    if 'Roboto' in names:
        sys.exit('already split: build the web app again first')
    if 'ThmanyahSans' not in names or 'Hafs' not in names:
        sys.exit(f'unexpected fonts in {path}: {sorted(names)}')
    first = [f for f in fonts if f['family'] in FIRST]
    later = [f for f in fonts if f['family'] not in FIRST]
    for f in later:
        for a in f['fonts']:
            if not (assets / a['asset']).is_file():
                sys.exit(f"missing font file: {a['asset']}")
    (assets / 'fonts').mkdir(exist_ok=True)
    shutil.copyfile(roboto, assets / 'fonts' / 'Roboto-Regular.ttf')
    first.append({'family': 'Roboto', 'fonts': [{'asset': 'fonts/Roboto-Regular.ttf'}]})
    (assets / 'LazyFonts.json').write_text(json.dumps(later), 'utf8')
    path.write_text(json.dumps(first), 'utf8')
    print('first frame:', ', '.join(f['family'] for f in first))
    print('later:', ', '.join(f['family'] for f in later))


main(*sys.argv[1:3])
