// npm run build  →  dist/ for review (kept out of search engines, with the sound-picking page). npm run release  →  dist/ as it is published. OUT=<dir> writes elsewhere, SITE_URL=<url> sets the address.
import { build } from 'esbuild';
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { words } from './film-words.mjs';
import { LENGTH } from './time.js';
import { more } from './words.mjs';
import { cities } from '../cities.mjs';
import { cityNames } from '../city-names.mjs';
process.chdir(import.meta.dirname);
const out = process.env.OUT ?? '../dist'; if (!process.env.OUT) rmSync(out, { recursive: true, force: true }); // nothing from an earlier build is ever published
const base = process.env.SITE_URL ?? 'https://awbah-site.pages.dev', json = (f) => JSON.parse(readFileSync(f, 'utf8'));
const L = [['ar', 'العربية', 'ar-EG-u-nu-latn'], ['en', 'English', 'en'], ['fr', 'Français', 'fr'], ['es', 'Español', 'es'], ['de', 'Deutsch', 'de'], ['tr', 'Türkçe', 'tr'], ['ru', 'Русский', 'ru'], ['id', 'Indonesia', 'id'], ['ms', 'Melayu', 'ms'], ['ur', 'اردو', 'ur-u-nu-latn'], ['fa', 'فارسی', 'fa'], ['bn', 'বাংলা', 'bn'], ['sw', 'Kiswahili', 'sw']];
const RTL = ['ar', 'ur', 'fa'], FONT = { ar: 'thmanyah-bold-ar', ur: 'plexar-bold', fa: 'plexar-bold', ru: 'plex-cyrillic-600', bn: 'bengali-600', tr: 'plex-latin-600' };
const stations = [...readFileSync('../../lib/data/quran_radio.dart', 'utf8').matchAll(/^  RadioStation\(\s*'\w+',\s*'(\w\w)',\s*'([^']+)',\s*'([^']+)',\s*'([^']+)',\s*'([^']+)',\s*(-?[\d.]+),\s*(-?[\d.]+)/gm)].map((m) => m.slice(1));
const order = [...readFileSync('things.js', 'utf8').match(/STATIONS = \[(.*?)\]\.map/)[1].matchAll(/\[(-?[\d.]+), (-?[\d.]+)\]/g)].map((m) => stations.find((s) => +s[5] === +m[1] && +s[6] === +m[2]) ?? (() => { throw new Error('no station at ' + m[0]); })());
const tpl = readFileSync('index.html', 'utf8'), missing = [], esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;'), first = (s) => s.match(/^.*?[.।۔](?=\s|$)/)[0], path = (l) => (l === 'ar' ? '/' : `/${l}/`);
for (const [l, name, locale] of L) {
  const c = json(`../content/${l}.json`), app = l === 'ar' || l === 'en' ? {} : json(`../../assets/l10n/${l}.json`), root = l === 'ar' ? '' : '../';
  const tr = (en, ar) => (l === 'ar' ? ar : l === 'en' ? en : app[en] ?? cityNames[l]?.[en] ?? (missing.push(l + ':' + en), en)), place = new Intl.DisplayNames(l, { type: 'region' });
  const t = { ...c, ...words[l], ...more[l], l, name, root, base, dir: RTL.includes(l) ? 'rtl' : 'ltr', brand: l === 'ar' ? 'أَوْبَة' : 'AWBAH', font: (FONT[l] ?? 'thmanyah-bold-la') + '.woff2', stop: l === 'bn' ? '।' : l === 'ur' ? '۔' : '.', apk: 'https://github.com/Morfi28i/Awbah/releases/latest/download/AWBAH-Android.apk', android: l === 'ar' ? 'أندرويد' : 'Android', iphone: l === 'ar' ? 'آيفون وآيباد' : 'iPhone, iPad', credit: l === 'ar' ? 'تصميم وتطوير مورفي' : 'Designed & developed by Morfi', sky_p: first(c.sky_p) };
  t.at = path(l); t.bug = tr('Report a bug', 'أبلغ عن مشكلة'); t.idea = tr('Suggest an idea', 'اقترح فكرة');
  const html = {
    ld: JSON.stringify({ '@context': 'https://schema.org', '@type': 'MobileApplication', name: 'AWBAH', alternateName: 'أَوْبَة', url: base + path(l), inLanguage: l, description: t.desc ?? '', operatingSystem: 'Android 8+, iOS 16+, Wear OS 3+, Web', applicationCategory: 'LifestyleApplication', isAccessibleForFree: true, license: 'https://www.gnu.org/licenses/gpl-3.0.html', offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' }, author: { '@type': 'Person', name: 'Morfi', url: 'https://morfi28i.github.io/portfolio/' } }).replace(/</g, '\\u003c'),
    links: L.map(([k, n]) => `<a href="${root}${k === 'ar' ? (root ? '' : './') : k + '/'}" lang="${k}" hreflang="${k}" data-lang data-say="${esc(json(`../content/${k}.json`).hero_h)}"${k === l ? ' aria-current="page"' : ''}>${n}</a>`).join(' '),
    alternates: `<link rel="canonical" href="${base}${path(l)}">` + L.map(([k]) => `<link rel="alternate" hreflang="${k}" href="${base}${path(k)}">`).join('') + `<link rel="alternate" hreflang="x-default" href="${base}/">`,
    robots: process.env.INDEX ? '' : '<meta name="robots" content="noindex">', langs: l === 'ar' ? ` data-langs="${L.map((x) => x[0]).join(' ')}"` : '', rest: c.rest.map((x) => `<li>${esc(x)}</li>`).join(' '),
    say: JSON.stringify({ lang: l, locale, hijri: locale.split('-u-')[0] + '-u-ca-islamic-umalqura' + (locale.includes('latn') ? '-nu-latn' : ''), tonight: t.tonight, comma: RTL.includes(l) ? '،' : ',', next: t.next + ':', prayers: [['Fajr', 'الفجر'], ['Dhuhr', 'الظهر'], ['Asr', 'العصر'], ['Maghrib', 'المغرب'], ['Isha', 'العشاء']].map((x) => tr(...x)), brand: t.brand, stations: order.map((s) => [tr(s[2], s[1]), l === 'ar' ? s[3] : place.of(s[0])]), cities: Object.fromEntries(cities.map(([en, ar]) => [en, tr(en, ar)])) }).replace(/</g, '\\u003c'),
  };
  const dir = l === 'ar' ? out : `${out}/${l}`; mkdirSync(dir, { recursive: true });
  writeFileSync(dir + '/index.html', tpl.replace(/\{\{(\w+)\}\}/g, (_, k) => html[k] ?? (k in t ? esc(t[k]) : (() => { throw new Error(`${l}: ${k}`); })())));
}
if (missing.length) console.warn('shown in English:', missing.join(' '));
mkdirSync(out + '/font', { recursive: true }); mkdirSync(out + '/img', { recursive: true });
writeFileSync(out + '/web.css', readFileSync('web.css', 'utf8').replaceAll('ROAD', LENGTH + 100));
for (const f of ['lang.js', 'icon.svg', 'icon-180.png', 'og.jpg', 'still.webp', 'first.webp', 'first-tall.webp']) cpSync(f, `${out}/${f}`);
// the sounds come from paid libraries, so they live on disk only (sfx.py makes them): a review build goes on without them, a release stops
const cast = [...readFileSync('sound.js', 'utf8').match(/cast = \{([^}]*)\}/)[1].matchAll(/: '(\w+)'/g)].map((m) => m[1]), sounds = cast.length > 0 && cast.every((f) => existsSync(`sfx/${f}.m4a`)); if (!sounds) { const m = 'no sounds in site/web/sfx: see docs/languages-and-sound.md'; if (process.env.INDEX) throw new Error(m); console.warn(m); }
mkdirSync(out + '/sfx', { recursive: true }); if (sounds) for (const f of readdirSync('sfx')) if (!process.env.INDEX || cast.includes(f.slice(0, -4))) cpSync('sfx/' + f, `${out}/sfx/${f}`);
cpSync('cities.bin', out + '/cities.bin'); cpSync('img', out + '/img', { recursive: true });
for (const f of readdirSync('fonts')) if (/^(thmanyah|plex|bengali)/.test(f)) cpSync('fonts/' + f, `${out}/font/${f}`);
writeFileSync(out + '/robots.txt', process.env.INDEX ? `User-agent: *\nAllow: /\nSitemap: ${base}/sitemap.xml\n` : 'User-agent: *\nDisallow: /\n');
writeFileSync(out + '/sitemap.xml', `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${L.map(([l]) => `<url><loc>${base}${path(l)}</loc></url>`).join('')}</urlset>\n`);
writeFileSync(out + '/_redirects', '/ar / 301\n/ar/* / 301\n/android https://github.com/Morfi28i/Awbah/releases/latest/download/AWBAH-Android.apk 302\n/iphone https://github.com/Morfi28i/Awbah/releases/latest/download/AWBAH-iPhone.ipa 302\n/watch https://github.com/Morfi28i/Awbah/releases/latest/download/AWBAH-Watch.apk 302\n/app https://awbah.pages.dev/ 302\n');
writeFileSync(out + '/404.html', '<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>أَوْبَة</title><link rel="stylesheet" href="/web.css"><main class="lost"><h1>هذه الصفحة غير موجودة</h1><p lang="en" dir="ltr">This page does not exist.</p><a href="/">العودة إلى أوبة <span lang="en" dir="ltr">AWBAH</span></a></main></html>');
writeFileSync(out + '/_headers', `/*\n  Content-Security-Policy: default-src 'none'; media-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data: blob:; font-src 'self'; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'\n  Strict-Transport-Security: max-age=31536000; includeSubDomains\n  X-Frame-Options: DENY\n  X-Content-Type-Options: nosniff\n  Referrer-Policy: no-referrer\n  Permissions-Policy: camera=(), microphone=(), geolocation=()\n/font/*\n  Cache-Control: public, max-age=31536000, immutable\n/img/*\n  Cache-Control: public, max-age=604800\n/sfx/*\n  Cache-Control: public, max-age=604800\n`);
const r = await build({ absWorkingDir: process.cwd(), nodePaths: (process.env.NODE_PATH ?? '').split(':').filter(Boolean), entryPoints: ['./main.js'], bundle: true, minify: true, format: 'esm', outfile: out + '/web.min.js', logLevel: 'warning', metafile: true }); console.log('web', Object.values(r.metafile.outputs)[0].bytes);
const r2 = await build({ absWorkingDir: process.cwd(), entryPoints: ['./rest.js'], bundle: true, minify: true, format: 'esm', outfile: out + '/rest.min.js', logLevel: 'warning', metafile: true }); console.log('rest', Object.values(r2.metafile.outputs)[0].bytes);
// the listening page, for choosing sounds by ear over the picture: only in review builds
if (!process.env.INDEX) { await build({ absWorkingDir: process.cwd(), entryPoints: ['./listen.js'], bundle: true, minify: true, format: 'esm', outfile: out + '/listen.js', logLevel: 'warning' }); writeFileSync(out + '/listen.html', readFileSync(out + '/index.html', 'utf8').replace(/ data-langs="[^"]*"/, '').replace('</body>', '<script type="module" src="listen.js"></script></body>')); }
