// Under the film every part of the page has a picture that moves by itself or with the page: your day under the sun, pearls that cannot leave, the rest of the app as a
// rosette, the same line in thirteen languages, and the curve that all the motion here is made of. No WebGL, no library: it works without the film too.
import { dayTimes, moon, moonPath } from '../prayer.mjs';
import CITIES from '../cities.json';
const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)], doc = document.documentElement, say = JSON.parse($('#say').textContent), calm = matchMedia('(prefers-reduced-motion: reduce)');
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), lerp = (a, b, t) => a + (b - a) * t, ramp = (x, a, b) => clamp((x - a) / (b - a)), ease = (t) => t * t * t * (t * (6 * t - 15) + 10), num = (n, o) => new Intl.NumberFormat(say.locale, o).format(n);
const NS = 'http://www.w3.org/2000/svg', el = (n, a = {}, up = null) => { const e = document.createElementNS(NS, n); for (const k in a) e.setAttribute(k, a[k]); up?.append(e); return e; };
doc.classList.add('live');
/** Calls once, when it is first well inside the window. */
const met = (e, f, share = 0.35) => { const io = new IntersectionObserver(([x]) => { if (x.isIntersecting) { io.disconnect(); f(); } }, { threshold: share }); io.observe(e); };

/* ---------- the gate that is yours ---------- */
{ const ua = navigator.userAgent, i = /Android/.test(ua) ? 0 : /iPhone|iPad/.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1) ? 2 : 1; $$('.gates li')[i]?.classList.add('yours'); }

/* ---------- your day: the real sun over your city, and the five prayers hung on its way ---------- */
{
  const box = $('#day'), zone = Intl.DateTimeFormat().resolvedOptions().timeZone, c = CITIES.find((x) => x.slice(5).includes(zone)) ?? CITIES[0], tz = c.slice(5).includes(zone) ? zone : c[5], city = { lat: c[2], lng: c[3], method: c[4] };
  const parts = (ms) => Object.fromEntries(new Intl.DateTimeFormat('en-u-nu-latn', { timeZone: tz, year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric', hourCycle: 'h23' }).formatToParts(ms).map((p) => [p.type, +p.value]));
  const clock = new Intl.DateTimeFormat(say.locale, { timeZone: tz, hour: 'numeric', minute: '2-digit' }), DAY = 864e5, two = (n) => num(n, { minimumIntegerDigits: 2 });
  let d, zero, times, five, eve, morrow;
  /** The day that `now` is in, with the Isha before it and the prayers after it. */
  function turnTo(now) { d = parts(now); zero = Math.floor(now / 6e4) * 6e4 - (d.hour * 60 + d.minute) * 6e4; const on = (n) => { const t = dayTimes(city, d.year, d.month, d.day + n); return [0, 2, 3, 4, 5].map((i) => t[i]); }; times = dayTimes(city, d.year, d.month, d.day); five = on(0); eve = on(-1)[4]; morrow = on(1); }
  turnTo(Date.now());
  // the sun's own height, from the latitude and the day of the year
  const R = Math.PI / 180, turn = (Date.UTC(d.year, d.month - 1, d.day) - Date.UTC(d.year, 0, 0)) / DAY, tilt = -23.44 * Math.cos((R * 360 * (turn + 10)) / 365.25), high = (ms) => Math.asin(Math.sin(city.lat * R) * Math.sin(tilt * R) + Math.cos(city.lat * R) * Math.cos(tilt * R) * Math.cos(((ms - times[2]) / DAY) * 2 * Math.PI)) / R;
  const W = 640, SEA = 246, top = Math.max(high(times[2]), 1), up = clamp(172 / top, 1.9, 6), back_ = doc.dir === 'rtl', X = (ms) => { const x = 22 + ((ms - zero) / DAY) * (W - 44); return back_ ? W - x : x; }, // the day goes the way the page is read
    Y = (ms) => { const a = high(ms); return SEA - (a > 0 ? a * up : 96 * Math.tanh((a * up) / 96)); };
  const svg = $('svg', box), sun = $('.orb', svg), glow = $('.glow', svg), road = $('.road', svg), way = $('.way', svg), past = $('.past', svg), calls = $('.calls', svg), big = $('.big', box), small = $('.next', box), count = $('.left', box), btns = $('.five', box);
  const line = (a, b) => { let s = ''; for (let i = 0; i <= 96; i++) { const t = lerp(a, b, i / 96); s += (i ? 'L' : 'M') + X(t).toFixed(1) + ' ' + Y(t).toFixed(1); } return s; }; 
  const stars = $('.stars', svg); for (let i = 0; i < 38; i++) { const h = (n) => (Math.sin(i * 91.7 + n * 47.3) * 43758.5) % 1; el('circle', { cx: Math.abs(h(1)) * W, cy: Math.abs(h(2)) * (SEA - 40) + 6, r: 0.7 + Math.abs(h(3)) * 1.1, opacity: 0.35 + Math.abs(h(4)) * 0.6 }, stars); }
  const spots = five.map((ms, i) => { const g = el('g', {}, calls); el('circle', { r: 6.5, class: 'spot' }, g); const b = document.createElement('div'); b.append(Object.assign(document.createElement('span'), { textContent: say.prayers[i] }), document.createElement('b')); btns.append(b); return [g, b]; });
  const hang = () => { way.setAttribute('d', line(zero, zero + DAY)); spots.forEach(([g], i) => g.setAttribute('transform', `translate(${X(five[i])} ${Y(five[i])})`)); }; hang();
  // from Isha to Fajr the sky is the moon's: it walks its own low way over the sea, in tonight's phase
  const mx = (t) => (back_ ? W - 44 - t * (W - 88) : 44 + t * (W - 88)), my = (t) => SEA - 34 - Math.sin(t * Math.PI) * 128, arc = (to) => { let s = ''; for (let i = 0; i <= 48; i++) { const t = (to * i) / 48; s += (i ? 'L' : 'M') + mx(t).toFixed(1) + ' ' + my(t).toFixed(1); } return s; };
  const nightly = el('g', { class: 'nightly' }, svg); el('path', { class: 'way', d: arc(1) }, nightly); const trod = el('path', { class: 'past' }, nightly); el('circle', { class: 'spot', r: 6.5, cx: mx(1), cy: my(1) }, nightly); const luna = el('g', {}, nightly); el('circle', { class: 'disc', r: 12 }, luna); const lit = el('path', { class: 'lit' }, luna);
  let at = Date.now(), live = true;
  function show(ms) {
    at = clamp(ms, zero, zero + DAY - 6e4); const a = high(at), x = X(at), y = Y(at), day = ramp(a, -6, 12), dusk = Math.exp(-(((a - 1) / 7) ** 2)), morning = at < times[2];
    sun.setAttribute('transform', `translate(${x} ${y})`); sun.style.opacity = 0.35 + 0.65 * ramp(a, -5, 1); glow.setAttribute('transform', `translate(${x} ${Math.min(y, SEA + 6)})`); glow.style.opacity = 0.25 + 0.75 * ramp(a, -10, 3) * (1 - 0.25 * day); road.setAttribute('transform', `translate(${x} 0)`); road.style.opacity = ramp(a, -4, 5) * 0.9;
    $('.noon', svg).style.opacity = day; $('.dusk', svg).style.opacity = dusk; stars.style.opacity = 1 - ramp(a, -14, -3); past.setAttribute('d', line(zero, at)); svg.style.setProperty('--sun', a > 14 ? '#ffe9c4' : morning ? '#ffcf9a' : '#ffb670');
big.textContent = clock.format(at); const dark = at < five[0] || at >= five[4]; spots.forEach(([g], i) => g.classList.toggle('on', !dark && at >= five[i])); svg.classList.toggle('dark', dark);
    // the bead on the thread below: always as near to the next prayer as the time is. After Isha the thread is tomorrow's, and the whole night leads to Fajr
    const night = at >= five[4], row = night ? morrow : five, n = row.findIndex((t) => t > at), from = n ? row[n - 1] : night ? five[4] : eve, near = clamp((at - from) / (row[n] - from)), left = Math.ceil((row[n] - at) / 1000);
    if (dark) { luna.setAttribute('transform', `translate(${mx(near)} ${my(near)})`); lit.setAttribute('d', moonPath(moon(at), 12)); trod.setAttribute('d', arc(near)); }
    btns.style.setProperty('--at', n ? (n - 0.5 + near) / 5 : near / 10); btns.style.setProperty('--near', `${Math.round(near * 100)}%`); small.textContent = `${say.next} ${say.prayers[n]}`; count.textContent = `${num(Math.floor(left / 3600))}:${two(Math.floor(left / 60) % 60)}:${two(left % 60)}`;
    spots.forEach(([, b], i) => { b.lastChild.textContent = clock.format(row[i]); b.classList.toggle('past', i < n); b.classList.toggle('to', i === n); });
  }
  /** From the first light to this moment, along its own way; then it keeps the time. */
  function go(to) { const from = at, t0 = performance.now(), long = 900 + (Math.abs(to - from) / DAY) * 2600; requestAnimationFrame(function f(t) { const k = clamp((t - t0) / long); show(lerp(from, to, ease(k))); if (k < 1) requestAnimationFrame(f); else live = true; }); }
  setInterval(() => { if (!live || document.hidden) return; const now = Date.now(); if (now >= zero + DAY) { turnTo(now); hang(); } show(now); }, 1000);
  $('.where', box).textContent = say.cities[c[0]]; show(at); if (!calm.matches) { live = false; show(Math.min(times[0], at)); met(svg, () => go(Date.now())); }
}

/* ---------- nothing leaves: a niche full of pearls; they fall, and none gets out ---------- */
{
  const cv = $('#niche'), g = cv.getContext('2d'), N = 24, HUES = [['#ffffff', '#dfe9e9', '#6f8486'], ['#fff3dd', '#f2b56b', '#8a5423'], ['#d5e4e4', '#819595', '#33474a']]; let S = 0, edge = [], normals = [], sprites = [], run = 0, last = 0, quiet = 0, hit = [], begun = false;
  // the niche of the mark, as a shape with every corner turned outwards
  const shape = (() => { const P = [[5, 41], [5, 19]], cub = (a, b, c, d) => { for (let i = 1; i <= 22; i++) { const t = i / 22, u = 1 - t; P.push([0, 1].map((k) => u ** 3 * a[k] + 3 * u * u * t * b[k] + 3 * u * t * t * c[k] + t ** 3 * d[k])); } }; cub([5, 19], [5, 11], [13, 5], [20, 3]); cub([20, 3], [27, 5], [35, 11], [35, 19]); P.push([35, 41]); return P.map(([x, y]) => [(x - 20) / 40, (y - 22) / 40]); })();
  const balls = Array.from({ length: N }, (_, i) => { const r = [0.066, 0.05, 0.058, 0.043][i % 4]; return { x: (((i * 7) % 5) - 2) * 0.12, y: -0.26 + Math.floor(i / 5) * 0.1, vx: Math.sin(i * 5) * 0.2, vy: 0, r, c: i % 7 === 3 ? 1 : i % 3 === 2 ? 2 : 0 }; });
  function fit() { const b = cv.clientWidth, d = Math.min(devicePixelRatio, 2); if (!b) return; cv.width = cv.height = Math.round(b * d); S = cv.width; edge = shape; const n = edge.length; normals = edge.map(([x, y], i) => { const [X, Y] = edge[(i + 1) % n], l = Math.hypot(X - x, Y - y); return [-(Y - y) / l, (X - x) / l]; });
    sprites = HUES.map(([a, m, z]) => { const s = 160, c = Object.assign(document.createElement('canvas'), { width: s, height: s }), k = c.getContext('2d'), f = k.createRadialGradient(s * 0.36, s * 0.3, s * 0.02, s * 0.5, s * 0.5, s * 0.5); f.addColorStop(0, a); f.addColorStop(0.35, m); f.addColorStop(0.92, z); f.addColorStop(1, m); k.fillStyle = f; k.beginPath(); k.arc(s / 2, s / 2, s / 2 - 1, 0, 7); k.fill(); return c; }); draw(); }
  const wall = (b, back) => { let any = 0; for (let i = 0; i < edge.length; i++) { const [nx, ny] = normals[i], d = (b.x - edge[i][0]) * nx + (b.y - edge[i][1]) * ny; if (d < b.r) { b.x += nx * (b.r - d); b.y += ny * (b.r - d); const v = b.vx * nx + b.vy * ny; if (v < 0) { b.vx -= v * nx * (1 + back); b.vy -= v * ny * (1 + back); if (v < -0.35 && !any) { any = 1; hit.push({ x: b.x - nx * b.r, y: b.y - ny * b.r, k: Math.min(1, -v / 2.4) }); if (hit.length > 14) hit.shift(); } } } } };
  function step(dt) {
    for (const b of balls) { b.vy += 2.6 * dt; const f = Math.exp(-dt * 0.35); b.vx *= f; b.vy *= f; b.x += b.vx * dt; b.y += b.vy * dt; }
    for (let k = 0; k < 3; k++) { for (let i = 0; i < N; i++) for (let j = i + 1; j < N; j++) { const a = balls[i], b = balls[j], x = b.x - a.x, y = b.y - a.y, d = Math.hypot(x, y) || 1e-4, over = a.r + b.r - d; if (over <= 0) continue; const nx = x / d, ny = y / d, s = over / 2; a.x -= nx * s; a.y -= ny * s; b.x += nx * s; b.y += ny * s; const v = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny; if (v < 0) { const q = -v * (v < -0.25 ? 0.72 : 0.5); a.vx -= nx * q; a.vy -= ny * q; b.vx += nx * q; b.vy += ny * q; } } for (const b of balls) wall(b, k ? 0 : 0.42); }
  }
  function draw() {
    g.clearRect(0, 0, S, S); g.save(); g.translate(S / 2, S / 2); g.scale(S, S); const path = new Path2D(); edge.forEach(([x, y], i) => (i ? path.lineTo(x, y) : path.moveTo(x, y))); path.closePath();
    const f = g.createLinearGradient(0, -0.48, 0, 0.48); f.addColorStop(0, 'rgba(8,16,18,.72)'); f.addColorStop(1, 'rgba(18,30,33,.60)'); g.fillStyle = f; g.fill(path); g.lineJoin = 'round';
    for (const b of balls) { g.fillStyle = 'rgba(0,4,6,.34)'; g.beginPath(); g.ellipse(b.x + b.r * 0.12, b.y + b.r * 0.22, b.r * 1.02, b.r, 0, 0, 7); g.fill(); g.drawImage(sprites[b.c], b.x - b.r, b.y - b.r, b.r * 2, b.r * 2); }
    g.strokeStyle = 'rgba(200,214,214,.55)'; g.lineWidth = 0.007; g.stroke(path);
    // where a pearl meets the wall, the wall answers
    for (const h of hit) { const w = g.createRadialGradient(h.x, h.y, 0, h.x, h.y, 0.1 + 0.2 * h.k); w.addColorStop(0, `rgba(255,205,140,${h.k})`); w.addColorStop(1, 'rgba(242,181,107,0)'); g.strokeStyle = w; g.lineWidth = 0.013; g.stroke(path); } g.restore();
  }
  function frame(t) {
    const dt = Math.min(0.032, (t - last) / 1000 || 0.016); last = t; for (let i = 0; i < 3; i++) step(dt / 3); hit = hit.filter((h) => (h.k *= Math.exp(-dt * 2.6)) > 0.02); draw();
    const e = balls.reduce((s, b) => s + b.vx * b.vx + b.vy * b.vy, 0); quiet = e < 0.012 && !hit.length ? quiet + 1 : 0; run = quiet < 24 && seen ? requestAnimationFrame(frame) : 0;
  }
  let seen = false; const wake = () => { if (!run && begun && seen) { quiet = 0; last = performance.now(); run = requestAnimationFrame(frame); } };
  new ResizeObserver(fit).observe(cv); fit(); new IntersectionObserver(([x]) => { seen = x.isIntersecting; wake(); }).observe(cv);
  if (calm.matches) { for (let i = 0; i < 1500; i++) step(0.008); hit = []; begun = true; draw(); quiet = 99; } else met(cv, () => { begun = true; wake(); });
}

/* ---------- the rest of the app: twelve petals ---------- */
{
  const box = $('#rosette'), svg = $('svg', box), mid = $('b', box), items = $$('.flow li'), n = items.length;
  // qibla, khatma, memorising, the Names, ruqyah, calendar, made-up prayers, zakat, inheritance, umrah, khushoo, travel
  const ICON = ['M12 3v18M12 3l-3.500 5M12 3l3.500 5M5 21h14', 'M12 6c-2-1.600-5-2-9-2v14c4 0 7 .4 9 2 2-1.600 5-2 9-2V4c-4 0-7 .4-9 2ZM12 6v14', 'M4 20h5v-5h5v-5h5V5', 'M12 3l2.600 3.600L19 6l-.6 4.400L22 12l-3.600 1.600L19 18l-4.400-.6L12 21l-2.600-3.600L5 18l.6-4.400L2 12l3.600-1.600L5 6l4.400.6Z', 'M12 3 5 6v5c0 4.500 3 8 7 10 4-2 7-5.500 7-10V6ZM9 12l2 2 4-4', 'M17 15.500A7.500 7.500 0 0 1 9 5a8 8 0 1 0 8 10.500Z', 'M20 12a8 8 0 1 1-2.600-5.900M20 3v4.500h-4.500', 'M12 9c4.400 0 8-1.300 8-3s-3.600-3-8-3-8 1.300-8 3 3.600 3 8 3ZM4 6v6c0 1.700 3.600 3 8 3s8-1.300 8-3V6M4 12v6c0 1.700 3.600 3 8 3s8-1.300 8-3v-6', 'M12 4v6M12 10H5v5M12 10h7v5M12 10v5M12 4.010V4M5 18v.01M12 18v.01M19 18v.01', 'M4 7l8-3 8 3v11l-8 3-8-3ZM4 11l8 3 8-3M12 14v7', 'M5 21V11c0-4 3-6.500 7-8 4 1.500 7 4 7 8v10M9 21v-7a3 3 0 0 1 6 0v7', 'M5 20c6 0 3-7 8-8s3-6 6-8M5 20v.01M19 4v.01'];
  const ring = $('.ring', svg); for (const [k, r0, r1] of [[24, 196, 214], [24, 214, 196]]) { let s = ''; for (let i = 0; i <= k; i++) { const a = (i / k) * Math.PI * 2, r = i % 2 ? r1 : r0; s += (i ? 'L' : 'M') + (Math.sin(a) * r).toFixed(1) + ' ' + (-Math.cos(a) * r).toFixed(1); } el('path', { d: s + 'Z' }, ring); } el('circle', { r: 224 }, ring);
  const petals = items.map((li, i) => { const g = el('g', { class: 'petal', transform: `rotate(${(i / n) * 360})` }, $('.petals', svg)), k = el('g', { class: 'open' }, g); k.style.transitionDelay = `${i * 55}ms`; el('path', { d: 'M0 -78C-13 -92 -39 -118 -39 -146C-39 -166 -17 -178 0 -190C17 -178 39 -166 39 -146C39 -118 13 -92 0 -78Z' }, k); el('path', { d: ICON[i], class: 'glyph', transform: `translate(0 -139) rotate(${(-i / n) * 360}) scale(1.35) translate(-12 -12)` }, k); return g; });
  let on = -1; const pick = (i) => { if (i === on || i < 0) return; petals[on]?.classList.remove('on'); items[on]?.classList.remove('on'); on = i; petals[i].classList.add('on'); items[i].classList.add('on'); mid.textContent = items[i].textContent; if (!calm.matches) mid.animate([{ opacity: 0, translate: '0 .5rem' }, { opacity: 1, translate: '0 0' }], { duration: 420, easing: 'cubic-bezier(.16,1,.3,1)' }); };
  pick(0); met(box, () => box.classList.add('bloom'), 0.25);
  // the strapwork turns with the page, and only with it, and the petals light up one after another
  { let near = false; const spin = () => { const r = box.getBoundingClientRect(), k = (innerHeight - r.top) / (innerHeight + r.height); if (!calm.matches) ring.style.rotate = `${k * 60}deg`; pick(Math.min(n - 1, Math.floor(ramp(k, 0.3, 0.72) * n))); }; new IntersectionObserver(([x]) => { near = x.isIntersecting; }).observe(box); addEventListener('scroll', () => { if (near) requestAnimationFrame(spin); }, { passive: true }); }
}

/* ---------- one line, thirteen hands: it changes as the page moves ---------- */
{
  const said = $('#said'), links = $$('.langs a'), sec = $('.tongues'); let on = -1;
  const speak = (i) => { if (i === on) return; on = i; const a = links[i]; said.textContent = a.dataset.say; said.lang = a.lang; said.dir = ['ar', 'ur', 'fa'].includes(a.lang) ? 'rtl' : 'ltr'; links.forEach((x, k) => x.classList.toggle('on', k === i)); if (!calm.matches) said.animate([{ opacity: 0, translate: '0 .45em' }, { opacity: 1, translate: '0 0' }], { duration: 460, easing: 'cubic-bezier(.16,1,.3,1)' }); };
  const read = () => { const r = said.getBoundingClientRect(), k = ramp(innerHeight - r.top, innerHeight * 0.12, innerHeight * 0.95), mine = links.findIndex((a) => a.hasAttribute('aria-current')); speak((mine + Math.min(links.length - 1, Math.floor(k * links.length))) % links.length); };
  let near = false; new IntersectionObserver(([x]) => { near = x.isIntersecting; if (near) read(); }).observe(sec); addEventListener('scroll', () => { if (near) requestAnimationFrame(read); }, { passive: true }); read();
}

/* ---------- the maker's own tool: an easing curve, and a sun that moves by it ---------- */
{
  const box = $('#curve'), svg = $('svg', box), out = $('code', box), P = [0.16, 1, 0.3, 1], x = (v) => 40 + v * 240, y = (v) => 250 - v * 180, path = $('.bend', svg), arms = $$('.arm', svg), dots = $$('.dot', svg), run = $('.runner', svg), sun = $('.mover', svg); let raf = 0;
  const bez = (t, a, b) => 3 * (1 - t) ** 2 * t * a + 3 * (1 - t) * t * t * b + t ** 3, solve = (k) => { let lo = 0, hi = 1; for (let i = 0; i < 26; i++) { const m = (lo + hi) / 2; if (bez(m, P[0], P[2]) < k) lo = m; else hi = m; } return bez(lo, P[1], P[3]); };
  const place = (k) => { const v = solve(k); run.setAttribute('transform', `translate(${x(k)} ${y(v)})`); sun.setAttribute('transform', `translate(${lerp(48, 272, v)} 322)`); };
  const show = () => { path.setAttribute('d', `M${x(0)} ${y(0)}C${x(P[0])} ${y(P[1])} ${x(P[2])} ${y(P[3])} ${x(1)} ${y(1)}`); [[0, 0], [1, 1]].forEach((e, i) => { arms[i].setAttribute('d', `M${x(e[0])} ${y(e[1])}L${x(P[i * 2])} ${y(P[i * 2 + 1])}`); dots[i].setAttribute('transform', `translate(${x(P[i * 2])} ${y(P[i * 2 + 1])})`); }); out.textContent = `cubic-bezier(${P.map((v) => +v.toFixed(2)).join(', ')})`; };
  const play = () => { cancelAnimationFrame(raf); const t0 = performance.now(); raf = requestAnimationFrame(function f(t) { const k = clamp((t - t0) / 1300); place(k); if (k < 1) raf = requestAnimationFrame(f); }); };
  show(); place(calm.matches ? 1 : 0); // again every time it comes into view
  if (!calm.matches) new IntersectionObserver(([x]) => { if (x.isIntersecting) play(); }, { threshold: 0.5 }).observe(box);
}
