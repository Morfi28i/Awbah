// AWBAH's page: one shot, from an eclipse over the sea to a dome of light, and everything the app holds on the way.
import { T, U, $, $$, gl, view, mouse, stageP, camP, phone, solidity, su, halo, glass, map, PH, lerp, clamp, ramp, ease, out, run, wake, size, A, lens, fu, screen, side, still, num, say, tex, canvas, filmTop } from './core.js';
import { world, cam, envs, moonUp } from './world.js';
import { far, u as gr, between, domeForm } from './grains.js';
import * as X from './things.js';
import { sound } from './sound.js';
import './rail.js';
import { film, acts, act, caps, cues, LENGTH, HAND } from './time.js';
const WB = act.widgets.b, WC = act.widgets.c;
const v = new T.Vector3(), sq = new T.Quaternion(), dir = new T.Vector3(), e1 = new T.Euler(), qA = new T.Quaternion(), qB = new T.Quaternion(), T17 = Math.tan((17 * Math.PI) / 180), $cap = Object.entries(caps).map(([n, t]) => [$(`[data-cap=${n}]`), t]);
let vw = 0, vh = 0, loaded = false;
// on a tall screen the words stand above the thing: where they end decides how much room it has. [its usual top, its bottom] of the screen → [scale, move down]
const words = {}, ends = (n) => (words[n] ??= (() => { const c = $(`[data-cap=${n}]`), q = [...c.children].filter((x) => x.tagName === 'P' && !x.classList.contains('data')).pop(), d = c.querySelector('.data,#count'), h = view.h; return [(c.offsetTop + q.offsetTop + q.offsetHeight) / h + 0.025, d ? (c.offsetTop + d.offsetTop) / h - 0.015 : 1]; })());
const room = (list, top, bottom) => { const { tall, half } = view; if (!tall) return [1, 0]; const e = list.map(ends), t = Math.max(top, ...e.map((x) => x[0])), b = Math.min(bottom, 0.95, ...e.map((x) => x[1])); return [Math.max(0.3, (b - t) / (bottom - top)), (top + bottom - t - b) * half]; };
 const mix3 = (list, f) => list.reduce((s, [n, x]) => s + x * f(n), 0);

/* The camera's path over the phone. Each stop: [from u, how far the lens is, x and y of the screen it holds, how tall the phone is there, which height of the phone it looks at, tilt, turn, roll]. */
const WIDE = () => [[240, 4.6, 0.44, 0.02, 1.75, 0.10, -0.52, 0.42, 0.10], [304, 4.6, 0.45, 0.06, 1.85, 0.05, -0.46, 0.30, 0.08], [362, 4.4, 0.46, -0.16, 1.75, -0.33, -0.34, -0.40, -0.09], [408, 4.4, 0.46, -0.16, 1.80, -0.34, -0.30, -0.32, -0.07], [502, 7.5, 0.42, -0.04, 0.80, 0, -0.08, -0.46, 0.02], [574, 7.5, 0.42, -0.04, 0.83, 0, -0.08, -0.38, 0], [616, 7, 0.44, -0.02, 1.30, 0.16, -0.18, -0.42, -0.05], [act.recite.c, 7, 0.44, -0.02, 1.34, -0.17, -0.12, -0.50, -0.03], ...HOMEWARD()];
const shot = (u) => {
  let list; if (view.tall) { const [k, y] = room(['near', 'open', 'page', 'recite'], 0.37, 0.95), m = y / view.half - 0.32, h = k * 0.58; list = [[240, 5, 0, m - h * 0.32, h * 1.5, 0.02, -0.42, 0.30, 0.05], [304, 5, 0, m - h * 0.30, h * 1.5, 0.02, -0.36, 0.2, 0.04], [362, 6, 0, m, h * 1.04, 0, -0.30, -0.42, -0.08], [408, 6, 0, m, h * 1.06, 0, -0.26, -0.34, -0.06], [502, 8, 0, m, h, 0, -0.08, -0.42, 0.01], [574, 8, 0, m, h, 0, -0.08, -0.34, 0], [616, 8, 0, m, h, 0, -0.16, -0.38, -0.03], [act.recite.c, 8, 0, m, h, 0, -0.10, -0.46, -0.02], ...HOMEWARD()]; } else list = WIDE();
  return along(list, u); };
const along = (list, u) => { let i = 1; while (i < list.length - 1 && u > list[i][0]) i++; const a = list[i - 1], b = list[i], r = ramp(u, a[0], b[0]), k = i % 2 ? r : ease(r); return a.slice(1).map((x, j) => lerp(x, b[j + 1], k)); };

/* And on over its home screen, once the app is closed: the whole of it, close along the first page, the swipe, then the day. */
function HOMEWARD() { const m = X.LAST_AT - 0.44; if (view.tall) { const [k, y] = room(['widgets'], 0.37, 0.95), c = y / view.half - 0.32, h = k * 0.58; return [[WB, 8, 0, c, h, 0, -0.08, -0.36, 0.02], [WB + 60, 6, 0, c - h * 0.28, h * 1.6, 0.18, -0.16, -0.26, -0.03], [WB + 104, 6, 0, c, h * 1.02, 0, -0.10, -0.34, 0], [WB + 132, 6, 0, c, h * 1.02, 0, -0.10, 0.26, 0.02], [WC, 6, 0, c - h * 0.10, h * 1.24, 0.06, -0.14, 0.32, 0.03]]; }
  return [[WB, 7.5, 0.42, -0.02, 0.86, 0, -0.08, -0.42, 0.02], [WB + 62, 5.5, 0.43, -0.02, 1.42, 0.18, -0.20, -0.34, -0.06], [WB + 104, 6.5, 0.42, 0, 0.98, 0, -0.10, -0.40, 0], [WB + 132, 6.5, 0.42, 0, 0.98, 0, -0.10, 0.34, 0], [WC, 6, 0.43, 0, 1.34, m, -0.16, 0.40, 0.05]]; }

/* How the phone first comes into the picture: the sun we are looking at was in its glass all along. The app draws itself over the sea in light, the lens draws back
   and round in one move, and by the time the edge of the glass shows, night has come outside: the only sun left is the one in the phone. */
const SHOW = [92, 236], EDGE = 0.17, SUN = PH * (0.5 - 0.121), eye = { x: 0, y: 0 }, a0 = new T.Vector3(), a1 = new T.Vector3();
const revealAt = (u) => ramp(u, ...SHOW);
/** from: the pose the camera's path starts with, in phone.position, scale and quaternion. */
function reveal(e, k1) {
  const { half } = view, wide = half * camP.aspect, k = ease(e), g = Math.max((wide * 2) / 0.8, (half - eye.y) / (PH / 2 - SUN) / 0.86), kr = ease(ramp(e, 0.1, 0.96));
  // the app's sun lies exactly over the sun in the sky; the first picture is the sky itself, so nothing jumps
  a1.set(0, SUN * k1, 0).applyQuaternion(phone.quaternion).add(phone.position); const d0 = (10 * k1) / g, d1 = 10 - a1.z, d = Math.exp(lerp(Math.log(d0), Math.log(d1), k));
  a1.set(lerp(eye.x, (a1.x * 10) / d1, k) * d / 10, lerp(eye.y, (a1.y * 10) / d1, k) * d / 10, 10 - d); phone.quaternion.copy(qA.identity().slerp(sq.copy(phone.quaternion), kr)); phone.position.copy(a1).sub(a0.set(0, SUN * k1, 0).applyQuaternion(phone.quaternion));
  su.uSkyM.value.set(g / (2 * wide), (PH * g) / (2 * half), 0.5 + (eye.x - g / 2) / (2 * wide), 0.5 + (eye.y - (PH / 2 + SUN) * g) / (2 * half));
}

/** 0→1 while the light flies into this act, and how far it is through the hold. */
const into = (n, u) => ramp(u, act[n].a, act[n].b), held = (n, u) => ramp(u, act[n].b, act[n].c);
/** How much the page is in this act now: rises over its flight, falls over the next one. */
const here = (n, u) => { const i = acts.indexOf(act[n]), nx = acts[i + 1]; return (act[n].go ? ease(into(n, u)) : +(u >= act[n].a)) * (nx ? 1 - (nx.go ? ease(into(nx.n, u)) : +(u >= nx.a)) : 1); };

/** The phone as one stop of a path has it. leave: how far it has gone by, beside the camera. */
function pose(q, t, leave) {
  const { half } = view, asp = camP.aspect, near = q[0] / 10; e1.set(q[5] + mouse.y * 0.05, side * (q[6] - (still ? 0 : leave * 0.42)) + mouse.x * 0.08 + Math.sin(t * 0.4) * 0.012, side * q[7]); phone.quaternion.setFromEuler(e1); const k = (q[3] * half * 2 * near) / PH;
    v.set(0, -q[4] * PH * k, 0).applyQuaternion(phone.quaternion); v.x += side * q[1] * half * asp * near; v.y += q[2] * half * near; v.z += 10 - q[0]; if (!still) { v.x = lerp(v.x, side * (half * asp * 0.42 + k * 0.95), leave); v.z += leave * 3.4; } phone.position.copy(v); phone.scale.setScalar(k);
}

/** 0→1 while we come up to the moon. */
const nearer = (u) => ease(ramp(into('moon', u), 0.24, 1));
function draw(u, t, intro, r = 0, only = false) {
  // arriving in the middle of the reveal (a jump, or coming back up): first look at the sky it begins with
  const e = revealAt(u); if (!only && e > EDGE && e < 0.9 && !still && !glass.held) draw(lerp(...SHOW, EDGE), t, 1, 0, true); if (e === 0 || e >= 0.9) glass.held = false;
  const p = film(u), s = (a, b) => ease(ramp(p, a, b)), { half, tall, w, h } = view, i = out(intro), asp = camP.aspect, last = u > HAND;
  if (w !== vw || h !== vh) { vw = w; vh = h; for (const n in words) delete words[n]; cam.aspect = w / h; }
  const wide = s(0.085, tall ? 0.205 : 0.27), near = s(0.1, 0.6), dusk = Math.max(s(0.44, 0.64), only ? 0 : ease(ramp(e, EDGE + 0.02, 0.5))), walk = ease(ramp(u, HAND + 4, HAND + 100)), away = s(0.53, 0.63) * (1 - walk), f = (n) => here(n, u);
  // the moon lets go of the sun, and that light is the morning
  const off = lerp(-1.25, -0.012, i) + ease(ramp(p, 0.012, 0.13)) * 5.2, hid = Math.hypot(off, off * 0.8), total = ease(1 - ramp(hid, 0.02, 0.9)); U.uOff.value.set(off, off * 0.8); U.uCor.value = total; U.uFade.value = +(off < 5);
  // after the film the same sky stays behind the page, and the night comes round to a new morning
  const home = ease(ramp(r, 0.42, 1)), sky = last ? mix3([['earth', 1], ['radio', 1], ['moon', 1], ['dome', 0.7]], f) : 0, glow = (1 - 0.45 * ramp(u, HAND, act.beads.b)) * (1 - ease(ramp(into('earth', u), 0.1, 0.8))) * 0.30, dawn = home * 0.62;
  U.uDay.value = (1 - total) * lerp(0.45, 1, s(0.05, 0.24)) * lerp(1, glow, dusk) + dawn; U.uTele.value = 1 - s(0.09, 0.25); U.uStars.value = walk * 0.5; U.uUp.value = walk * (0.35 + sky * 0.65) * (1 - dawn) * (1 - ramp(glow, 0.1, 0.3) * 0.8);
  // one lens: it opens from the sun alone to the whole sea, while we come down to it
  const th = Math.exp(lerp(Math.log(tall ? 0.1 : 0.075), Math.log(T17), wide)); cam.fov = (Math.atan(th) * 360) / Math.PI;
  const y = lerp(lerp(1.7, 1.35, wide), 1.75, near), z = lerp(tall ? 22 : 16, tall ? 17 : 10.2, near), on = ramp(u, HAND + 100, LENGTH); cam.position.set(mouse.x * 0.5 * wide * (1 - walk * 0.4), y - mouse.y * 0.12 * wide + walk * 0.35 + on * 0.5, z - walk * (z + 2) - on * 10); // past the phone, and on
  const sunY = lerp(0.064, Math.max((2.35 - y) / z, (2.35 - 1.6) / z), wide) - dusk * 0.112; U.uSun.value.set((-cam.position.x * 0.35) / z, last ? lerp(sunY, -0.062, walk) + home * 0.125 : sunY, -1).normalize();
  // the sun never leaves the frame: its place on the screen is what moves, and the lens follows it
  const end = Math.atan((lerp(0.95, tall ? 2.1 : 2.2, near) - y) / z), at1 = Math.tan(Math.atan((2.35 - y) / z) - end) / T17, pitch = wide === 1 ? end : Math.atan(sunY) - Math.atan(lerp(tall ? (view.low ? 0.47 : 0.43) : view.low ? 0.08 : 0.26, at1, wide) * th);
  U.uDisc.value = tall ? 1 - 0.42 * home - (view.low ? 0.3 * (1 - wide) : 0) : 1;
  const tilt = last ? mix3([['page', 0.06], ['recite', 0.06], ['beads', 0.03], ['earth', 0.42], ['radio', 0.42], ['widgets', 0.05], ['moon', 0.42], ['dome', (tall ? 0.26 : 0.2) * (1 - home * 0.8)]], f) : 0; if (last && !still) { const up = into('earth', u); cam.position.y += 5 * ease(ramp(up, 0, 0.6)) * (1 - ease(into('dome', u))); } cam.rotation.set(pitch + tilt, (Math.atan((mouse.x * 0.5) / z) * wide - (1 - wide) * mouse.x * 0.003) * (1 - walk) - mouse.x * 0.02 * walk, 0, 'YXZ');
  cam.setViewOffset(w, h, tall ? 0 : -side * (away * 0.21 + (view.low ? (1 - wide) * 0.24 : 0)) * w, tall ? -away * 0.13 * h : 0, w, h); cam.updateMatrixWorld();
  // one phone from here to the end of the recitation; the camera travels over it, then goes on past it
  const off1 = into('beads', u), leave = still ? ramp(off1, 0, 0.4) : ease(ramp(off1, 0, 0.8)); phone.visible = !only && e > 0 && leave < 1;
  if (phone.visible) {
    pose(shot(u), t, leave);
    if (e < 1 && !still) reveal(e, phone.scale.x); 
    solidity(still ? ramp(e, 0.4, 0.9) * (1 - leave) : 1, still && leave > 0); phone.userData.gloss.value *= ease(ramp(e, 0.4, 0.8)); { const o = phone.userData.eye, k = Math.max(0.001, still ? 1 : ease(ramp(e, 0.3, 0.44))); o.scale.setScalar(k); o.position.y = (PH / 2 - 0.062) * (1 - k); }
  }
  su.uSkyA.value = still || e >= 0.9 ? 0 : 1 - ease(ramp(e, 0.40, 0.82)); su.uFlat.value = ease(ramp(e, 0.04, 0.26)); halo.value = still ? 0 : ease(ramp(e, 0.2, 0.5)) * (1 - ease(ramp(e, 0.62, 1)) * 0.8) * (1 - ease(ramp(u, 310, 360)));
  su.uK.value = still ? 1 : ease(ramp(e, 0.27, 0.70)); su.uTap.value = ramp(u, 394, 412); su.uW.value = loaded ? ease(ramp(u, 402, 438)) : 0; { const r = held('recite', u); su.uHide.value = last ? ramp(r, 0, 0.12) : 0; su.uRead.value = ramp(r, 0.14, 0.9); }
  su.uHome.value = last && loaded ? into('widgets', u) : 0; su.uSwipe.value = ease(ramp(u, WB + 90, WB + 118)); if (last && loaded) things(u, t);
  const flight = last && loaded && u > act.dome.a && u < act.dome.b ? act.dome : null, k = flight ? ramp(u, flight.a, flight.b) : 0, spread = u > act.dome.a && loaded;
  const calm = last ? ease(ramp(u, HAND + 20, HAND + 70)) : 0; fu.uK.value = Math.max(s(0.53, 0.63) * 0.45, only ? 0 : ease(ramp(e, EDGE, 0.4)) * 0.8 * (1 - ease(ramp(e, 0.7, 1)))) * (1 - calm) + 0.92 * ease(ramp(r, 0.01, 0.1)) * (1 - ease(ramp(home, 0.15, 0.8))); fu.uDim.value = (tall ? 0.5 : 0.28) * ramp(u, 44, 62) * (1 - ramp(u, 98, 114)) + Math.max(s(0.53, 0.63) * 0.3, only ? 0 : ease(ramp(e, EDGE, 0.42)) * (still ? 0.4 : 1.25) * (1 - ease(ramp(e, 0.66, 1)))) * (1 - calm) + ease(ramp(r, 0, 0.12)) * (tall ? 1.32 + home * 0.2 : 1.12); fu.uFoot.value = Math.max(1.8 * (1 - s(0.34, 0.4)) * (1 - 0.3 * ramp(u, 36, 44) * (1 - ramp(u, 46, 62))), last ? 1.8 * f('dome') * (1 - ease(ramp(r, 0, 0.1))) : 0); { const words = s(0.55, 0.65) * (1 - (last ? f('dome') : 0)); fu.uSide.value = tall ? 2 + words : -side * words; }
  gl.toneMapping = T.NoToneMapping; gl.setRenderTarget(A); gl.clear(); gl.render(world, cam);
  if (flight || (spread && home < 0.6)) { gr.uA.value = spread ? ramp(k || 1, 0, 0.1) * (1 - ease(ramp(r, 0, 0.1)) * 0.5) * (1 - ease(ramp(home, 0, 0.55))) : ramp(k, 0, 0.1) * (1 - ease(ramp(k, 0.88, 1))); gr.uK.value = spread && !flight ? 1 : ramp(k, 0.03, 0.96); gr.uHi.value = half; gr.uM.value.set(mouse.x || 9, -mouse.y); gr.uSpin.value = t * 0.022 + r * 1.4 + (1 - k) * 0.8 * +!!flight; gl.render(far, camP); }
  // until its edge comes into view the glass follows the live sky; from there it keeps it
  const look = only || (!still && e > 0 && e <= EDGE); if (look) { v.copy(U.uSun.value).multiplyScalar(50).add(cam.position).project(cam); glass.held = true; Object.assign(eye, { x: v.x * half * asp, y: v.y * half }); }
  lens(look); if (only) return; gl.clearDepth(); gl.toneMapping = T.ACESFilmicToneMapping; gl.render(stageP, camP); gl.toneMapping = T.NoToneMapping;
  for (const [el, [a, b, c, d]] of $cap) { const k = ease(ramp(u, a, b)) * (1 - ease(ramp(u, c, d))); if (k === el.k) continue; el.k = k; el.style.opacity = k; el.style.transform = `translateY(${(u > b ? -34 : 26) * (1 - k)}px)`; el.classList.toggle('on', k > 0.5); }
  document.documentElement.classList.toggle('after', r > 0.004 || (last && f('dome') > 0.6) || (!tall && phone.visible && ((u > 172 && u < 476) || (u > 594 && leave < 0.7))));
  if (!only) sound.at(u, cues);
}

/* Every change is a move a camera could make, and it never goes back. It passes the phone, and the beads were hanging behind it; it climbs from the sea until the horizon bends
   and the whole Earth hangs in front of it; it passes the Earth, and tonight's moon was behind that. Only the dome is made of grains. */
const NAMES = { beads: X.beads, earth: X.earth, moon: X.luna }, edge = new T.Vector3(), DOME = new T.Matrix4(), HOLD = 10, slide = (a, b, k) => Math.exp(lerp(Math.log(a), Math.log(b), k));
/** The Earth from just above the sea (g = 0) to whole and held (g = 1): one planet, and an eye that climbs away from it. top: the height of the horizon on the screen, -1…1. */
function orbit(g, x, y, r, top) {
  const { half } = view, n = Math.hypot(x, y, HOLD) / r, far = 1 + slide(0.004, n - 1, g), big = slide(36, 1, ramp(g, 0, 0.9)) * r, end = Math.atan(y / HOLD) + Math.asin(1 / n), rim = lerp(Math.atan((top * half) / HOLD), end, ease(ramp(g, 0, 0.92))), c = rim - Math.asin(1 / far), d = far * big;
  X.earth.position.set((x / HOLD) * d * ease(g), Math.sin(c) * d, HOLD - Math.cos(c) * d).lerp(edge.set(x, y, 0), ramp(g, 0.92, 1)); X.earth.scale.setScalar(lerp(big, r, ramp(g, 0.92, 1))); X.earth.rotation.x = -2.7 * (1 - ease(ramp(g, 0.08, 0.96))); X.airFrom(far); return (Math.tan(rim) * HOLD) / half;
}
function things(u, t) {
  const { half, tall } = view, asp = camP.aspect, x = tall ? 0 : side * half * asp * 0.42, low = tall ? -half * 0.3 : 0, R = tall ? Math.min(half * 0.56, half * asp * 0.84) : Math.min(half * 0.8, half * asp * 0.46), idle = still ? 0 : 1;
  const nextOf = (n) => acts.slice(acts.indexOf(act[n]) + 1).find((a) => a.go).n, seen = (n) => u > act[n].a && u < act[nextOf(n)].b, fades = (n) => ramp(into(n, u), 0.6, 1) * (1 - ramp(into(nextOf(n), u), 0, 0.4));
  // the same place on the screen, seen from d away
  const put = (o, r, y, d = HOLD, px = x) => { o.position.set((px * d) / HOLD, (y * d) / HOLD, HOLD - d); o.scale.setScalar(r); };
  if (seen('beads')) {
    // climbing: what was in front of us goes down out of the picture
    const k = into('beads', u), q = into('earth', u), g = R / half, [bk, by] = room(['beads'], 0.65 - g * 0.53, 0.65 + g * 0.6), near = ease(ramp(k, 0.05, 1)), sink = ramp(q, 0, 0.36) ** 2 * idle, a = still ? fades('beads') : 1;
    put(X.beads, bk * R * 0.86, (tall ? low + by : 0) + bk * R * 0.13, still || q > 0 ? HOLD : slide(19, HOLD, near)); X.beads.position.y -= sink * half * 3.4;
    X.beads.rotation.set(-0.26 + mouse.y * 0.08 + sink * 0.5, side * (0.34 + (1 - near) * 0.35 * idle) + mouse.x * 0.14, Math.sin(t * 0.45) * 0.025 * idle); X.beads.visible = a > 0.002 && sink < 1; if (X.beads.visible) X.drawBeads(a, t);
    // the beads are told as the page moves, all thirty-three
    const n = Math.floor(33 * ramp(u, act.beads.b + 4, act.beads.c - 12) + 1e-6); if (n !== X.tally.n) { if (Math.abs(n - X.tally.n) < 9) sound.tick('bead'); X.tally.n = n; n33.textContent = num(n); } }
  if (seen('earth')) {
    const k = into('earth', u), q = into('moon', u), eg = R * 0.5 / half, [ek, ey] = room(['earth', 'radio'], 0.65 - eg, 0.65 + eg), g = still ? 1 : ramp(k, 0.24, 1);
    v.copy(cam.position).add(dir.set(0, 0, -900)).project(cam); const rim = orbit(g, x, tall ? low + ey : 0, ek * R, v.y);
    X.drawEarth(t, still ? ramp(k, 0.6, 1) : ramp(k, 0.33, 0.36), ramp(k, 0.94, 1), ease(ramp(held('earth', u), 0.12, 0.72)), u > act.radio.a ? held('radio', u) || 1e-4 : 0, still ? ramp(q, 0, 0.4) : +(q > 0.9), ramp(q, 0, 0.1), g);
    // we go on past it: it slides aside and by, and what it was hiding stays where it is
    if (!still && q > 0) { const d = lerp(1, -0.25, ease(ramp(q, 0, 0.95))), o = ease(ramp(q, 0, 0.72)) * R; X.earth.position.set(X.earth.position.x * d + side * o * (tall ? 0.9 : 1.5), X.earth.position.y * d - o * (tall ? 2.3 : 1.9), HOLD - (HOLD - X.earth.position.z) * d); }
    X.drawBank(still ? 0 : ease(ramp(k, 0.14, 0.32)) * (1 - ease(ramp(k, 0.38, 0.62))), rim, k * 0.6); }
  if (seen('moon')) {
    // it was behind the Earth all along, small with distance
    const q = into('moon', u), g = R * 0.46 / half, [mk, my] = room(['moon'], 0.65 - g, 0.65 + g), r1 = mk * R * 0.92, y1 = tall ? low + my : 0, z = still ? 1 : nearer(u); put(X.luna, slide(r1 * 0.11, r1, z), y1); X.luna.rotation.set(0.1, mouse.x * 0.05, -0.12);
    X.lunaA.value = still ? ramp(q, 0.6, 1) * (1 - ramp(into('dome', u), 0, 0.4)) : +(q > 0) * (1 - ease(ramp(into('dome', u), 0, 0.2))); X.luna.visible = X.lunaA.value > 0.002; }
  for (const n in NAMES) if (!seen(n)) NAMES[n].visible = false;
  if (!seen('earth')) X.drawBank(0, 0, 0), X.drawEarth(t, 0, 0, 0, 0, 1, 1, 1);
  if (u > act.dome.a) { X.luna.updateMatrixWorld(true); gr.uFrom.value.copy(X.luna.matrixWorld); gr.uTo.value.copy(DOME); }
}

/* ---------- opening: the sky first, the rest while it plays ---------- */
const n33 = $('#n33'); n33.textContent = num(0);
// the keyboard reaches a hidden scene by bringing it on
for (const [el, [, b]] of $cap) el.addEventListener('focusin', () => { if (!el.classList.contains('on')) { scrollTo({ top: ((Math.max(0, b) + 4) / LENGTH) * filmTop() }); } });
const io = new IntersectionObserver((es) => es.forEach((x) => { if (x.isIntersecting) { x.target.classList.add('in'); io.unobserve(x.target); } }), { rootMargin: '0px 0px -10% 0px' }); $$('.rise').forEach((x) => io.observe(x));
canvas.addEventListener('webglcontextlost', () => document.documentElement.classList.remove('film'));
(async () => {
  const nap = (ms = 8) => new Promise((ok) => setTimeout(ok, ms));
  await nap(); envs(); await nap(); await Promise.all([moonUp, gl.compileAsync(world, cam)]); await nap(); draw(0, 20, 0); await nap(); document.documentElement.classList.add('ready'); run(draw, LENGTH);
  const [today] = await Promise.all([tex(say.lang + '/today.webp'), document.fonts.ready]); for (const n in words) delete words[n]; map.value = today; gl.initTexture(today);
  const pics = await X.ready(); for (const p of pics) { gl.initTexture(p); await new Promise((ok) => setTimeout(ok, 16)); }
  domeForm(); loaded = true;
  // every shader is built before it is needed
  lens(true);
  // everything is shown to the graphics chip and hidden again in the same breath: the page keeps drawing while this waits
  const shown = (work) => { const vis = []; stageP.traverse((o) => { vis.push([o, o.visible]); o.visible = true; }); gl.setRenderTarget(null); gl.toneMapping = T.ACESFilmicToneMapping; const done = work(); gl.toneMapping = T.NoToneMapping; vis.forEach(([o, x]) => { o.visible = x; }); return done; };
  await Promise.race([shown(() => gl.compileAsync(stageP, camP)), nap(4000)]);
  const each = [...stageP.children, ...phone.children]; for (const c of each) { shown(() => { each.forEach((o) => { o.visible = o === c || (o === phone && c.parent === phone); }); gl.setScissor(0, 0, 1, 1); gl.setScissorTest(true); gl.render(stageP, camP); gl.setScissorTest(false); }); await nap(); }
  between('moon', 'dome'); gl.setRenderTarget(A); gl.render(far, camP); gl.setRenderTarget(null); document.documentElement.classList.add('loaded'); wake();
})().catch((e) => { console.error(e); document.documentElement.classList.remove('film', 'ready', 'railed', 'after'); });
