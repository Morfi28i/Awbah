// The scroll bar: a thread of light with a knot for every scene, and one bead that is where you are. The browser still does the scrolling;
// this only replaces the look of its bar, and only for a mouse. Touch, high contrast and no script keep the browser's own.
import { $, $$, clamp, still } from './core.js';
import { caps, LENGTH } from './time.js';
const mq = matchMedia('(hover:hover) and (pointer:fine) and (prefers-contrast:no-preference) and (forced-colors:none)'), doc = document.documentElement;
const rail = Object.assign(document.createElement('div'), { id: 'rail', innerHTML: '<i class="way"></i><i class="past"></i><b><span></span></b>' }); rail.setAttribute('aria-hidden', 'true'); document.body.append(rail);
const [, past, bead] = rail.children, tip = $('span', bead); let H = 1, max = 1, stops = [], knots = [], grab = null, name = '', quiet = 0;
function measure() {
  const film = $('#road').offsetHeight - $('.pin').offsetHeight; max = Math.max(1, doc.scrollHeight - innerHeight); H = rail.clientHeight;
  stops = [...Object.entries(caps).map(([n, [, b]]) => [$(`[data-cap=${n}] :is(h1,h2)`), (Math.max(0, b + 2) / LENGTH) * film]), ...$$('.rest section h2').map((h) => [h, h.closest('section').getBoundingClientRect().top + scrollY - innerHeight * 0.12])].map(([h, y]) => [h.textContent.trim(), clamp(y, 0, max)]);
  while (knots.length < stops.length) { const k = document.createElement('i'); k.className = 'knot'; rail.insertBefore(k, bead); knots.push(k); }
  stops.forEach(([, y], i) => { knots[i].style.transform = `translateY(${(y / max) * H}px)`; }); show();
}
function show() {
  const k = clamp(scrollY / max); bead.style.transform = `translateY(${k * H}px)`; past.style.transform = `scaleY(${k})`; let on = 0; stops.forEach(([, y], i) => { if (scrollY >= y - innerHeight * 0.35) on = i; knots[i].classList.toggle('on', scrollY >= y - 2); });
  if (stops[on] && stops[on][0] !== name) tip.textContent = name = stops[on][0];
}
addEventListener('scroll', () => { show(); rail.classList.add('live'); clearTimeout(quiet); quiet = setTimeout(() => rail.classList.remove('live'), 900); }, { passive: true });
const at = (e) => e.clientY - rail.getBoundingClientRect().top;
rail.addEventListener('pointerdown', (e) => {
  if (e.button) return; e.preventDefault(); const y = at(e), here = clamp(scrollY / max) * H;
  if (Math.abs(y - here) < 16) { grab = y - here; rail.setPointerCapture(e.pointerId); rail.classList.add('held'); return; }
  // a press beside a knot goes to that scene
  const near = stops.reduce((a, s) => (Math.abs((s[1] / max) * H - y) < Math.abs(a - y) ? (s[1] / max) * H : a), -99); scrollTo({ top: ((Math.abs(near - y) < 9 ? near : y) / H) * max, behavior: still ? 'auto' : 'smooth' });
});
rail.addEventListener('pointermove', (e) => { if (grab !== null) scrollTo({ top: clamp((at(e) - grab) / H) * max, behavior: 'instant' }); });
for (const n of ['pointerup', 'pointercancel', 'lostpointercapture']) rail.addEventListener(n, () => { grab = null; rail.classList.remove('held'); });
const fit = () => { doc.classList.toggle('railed', mq.matches); measure(); }; mq.addEventListener('change', fit); new ResizeObserver(measure).observe(document.body); addEventListener('resize', measure); document.fonts.ready.then(measure); fit();
