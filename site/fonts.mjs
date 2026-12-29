// node fonts.mjs: cuts the app's fonts down to the characters the site can use (web/fonts/*.woff2).
import subset from 'subset-font';
import { copyFileSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
process.chdir(import.meta.dirname);
mkdirSync('web/fonts', { recursive: true });
const A = '../assets/fonts/', range = (a, b) => Array.from({ length: b - a + 1 }, (_, i) => String.fromCodePoint(a + i)).join('');
const used = [...new Set(readdirSync('content').map((f) => readFileSync('content/' + f, 'utf8')).join('') + JSON.stringify(readdirSync('../assets/l10n').flatMap((f) => { const d = JSON.parse(readFileSync('../assets/l10n/' + f)); return ['Cairo', 'Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha', 'Jerusalem', 'Kuala Lumpur'].map((k) => d[k]); })))].join('');
const ar = range(0x600, 0x6ff) + range(0x200c, 0x200f) + 'ﷲ' + used, la = range(0x20, 0x17f) + '–—‘’“”…•‹›€' + used.replace(/[\u0600-\u06ff]/g, '');
const cut = async (src, out, text) => { const b = await subset(readFileSync(src), text, { targetFormat: 'woff2' }); writeFileSync('web/fonts/' + out, b); console.log(out, b.length); };
for (const w of ['Light', 'Regular', 'Bold']) {
  await cut(`${A}ThmanyahSans-${w}.otf`, `thmanyah-${w.toLowerCase()}-ar.woff2`, range(0x600, 0x6ff));
  await cut(`${A}ThmanyahSans-${w}.otf`, `thmanyah-${w.toLowerCase()}-la.woff2`, la);
}
for (const [f, o] of [['Light', 'light'], ['Regular', 'regular'], ['SemiBold', 'bold']]) await cut(`${A}IBMPlexSansArabic-${f}.ttf`, `plexar-${o}.woff2`, ar.replace(/[^\u0600-\u06ff\u200c-\u200f]/g, ''));
for (const s of ['latin', 'latin-ext', 'cyrillic']) for (const w of [400, 600]) copyFileSync(`node_modules/@fontsource/ibm-plex-sans/files/ibm-plex-sans-${s}-${w}-normal.woff2`, `web/fonts/plex-${s}-${w}.woff2`);
for (const w of [400, 600]) copyFileSync(`node_modules/@fontsource/noto-sans-bengali/files/noto-sans-bengali-bengali-${w}-normal.woff2`, `web/fonts/bengali-${w}.woff2`);
