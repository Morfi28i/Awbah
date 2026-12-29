"""The site's sounds, cut from Morfi's own library (skill sound-selection). Nothing is generated.
   ~/motion-stack/venv/bin/python site/web/sfx.py   → sfx/*.m4a (never in git: paid libraries) and sfx.json (where each one hits)
   Every role has a few candidates; the one the site plays is `cast` in sound.js (picked by the owner on listen.html, 2026-12-29)."""
import glob, json, os, subprocess, numpy as np
from scipy.signal import butter, sosfilt
SR, HERE = 48000, os.path.dirname(os.path.abspath(__file__)); LIB = os.path.expanduser('~/Desktop/Video/Sound Library/'); OUT = HERE + '/sfx'
A, U, M, F, T = '02 Whooshes/', '06 Computer & UI/', '07 Machines & Switches/', '11 First Folder/', '12 Third Folder/'
# name: (file, from, to, lead before the hit, tail after it, loudness by ear in dB)
AIR, CLICK = -20, -30
PICK = {
    'far': (A + 'Whoosh - Long Soft Air', 0, None, .55, .9, AIR), 'far2': (A + 'Whoosh - Medium Deep', 0, None, .5, .8, AIR), 'far3': (F + 'SFX- Fire3', 0, None, .5, .7, AIR),
    'near': (A + 'Whoosh - Short Soft Wind', 0, None, .3, .5, AIR - 3), 'near2': (F + 'SFX- Swoosh02', 0, None, .3, .4, AIR - 3), 'near3': (F + 'Eytan Krief - Short Deep Whoosh Dry', 0, None, .3, .4, AIR - 3),
    'tap': (T + 'ui_select', 0, .4, .02, .15, CLICK), 'tap2': (F + 'ES_Button, Press', 0, None, .02, .15, CLICK), 'tap3': (F + 'Keyboard 2', 0, .33, .02, .15, CLICK),
    'page': (F + 'micro-air-swoosh', 0, None, .35, .3, AIR - 6), 'page2': (F + 'SFX- Swoosh05', 0, None, .25, .3, AIR - 6), 'page3': (F + 'woosh', 0, None, .3, .4, AIR - 6),
    'swipe': (F + 'SFX- Swoosh16', 0, None, .15, .25, AIR - 6), 'swipe2': (F + 'SFX- Swoosh14', 0, .42, .15, .2, AIR - 6), 'swipe3': (F + 'SFX- Swoosh05', 0, None, .2, .25, AIR - 6),
    'bead': (F + 'Keyboard 2', 0, .33, .015, .12, CLICK + 3), 'bead2': (F + 'Click 05', 0, None, .015, .2, CLICK + 3), 'bead3': (F + 'ES_Classic, Airy', 0, None, .015, .15, CLICK + 3),
    'light': (F + 'InspectorJ', 0, None, .02, .15, CLICK), 'light2': (M + 'Switch - Mechanical', 1.1, 1.6, .02, .2, CLICK), 'light3': (F + 'ES_Button, Press', 0, None, .02, .15, CLICK),
    'grains': (F + 'SFX- Fire3', 0, None, .6, .7, AIR - 3), 'grains2': (T + 'shimmer', 0, None, .6, 1.8, AIR - 10), 'grains3': (A + 'Whoosh - Long Soft Air', 0, None, .6, .9, AIR - 3),
}
hp = lambda x, f, n=2: sosfilt(butter(n, f, 'hp', fs=SR, output='sos'), x, 0)
def loud(x):  # the loudest 50 ms, weighted the way an ear does
    k = hp(x.mean(1), 90); k = k + .58 * hp(k, 1700, 1); h = 2400; k = np.pad(k, (0, max(0, h - len(k)))); return 20 * np.log10(max(np.sqrt(np.convolve(k ** 2, np.ones(h) / h, 'valid')).max(), 1e-6))
os.makedirs(OUT, exist_ok=True); info = {}
for name, (f, a, b, lead, tail, want) in PICK.items():
    p = sorted(x for x in glob.glob(glob.escape(LIB + os.path.dirname(f)) + '/*') if os.path.basename(x).startswith(os.path.basename(f)))[0]
    x = np.frombuffer(subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-i', p, '-vn', '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2).astype(float)
    x = hp(x[int(a * SR):int(b * SR) if b else None], 90); e = np.convolve((x ** 2).mean(1), np.ones(480) / 480, 'same'); h = int(e.argmax())
    s, t = max(0, h - int(lead * SR)), min(len(x), h + int(tail * SR)); y = x[s:t].copy(); i, o = min(h - s, int(.6 * lead * SR)) or 1, max(1, int((t - h) * .7)); y[:i] *= (np.linspace(0, 1, i) ** 1.5)[:, None]; y[-o:] *= (np.linspace(1, 0, o) ** 1.5)[:, None]
    g = min(10 ** ((want - loud(y)) / 20), .7 / np.abs(y).max()); y *= g
    subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-map_metadata', '-1', '-c:a', 'aac', '-b:a', '96k', f'{OUT}/{name}.m4a'], input=y.astype(np.float32).tobytes(), check=True)
    info[name] = dict(hit=round((h - s) / SR, 3), len=round(len(y) / SR, 2), file=os.path.splitext(os.path.basename(p))[0]); print(name, info[name], 'loud', round(loud(y), 1), 'peak', round(float(np.abs(y).max()), 2), os.path.getsize(f'{OUT}/{name}.m4a'))
json.dump(info, open(HERE + '/sfx.json', 'w'), ensure_ascii=False, indent=1)
