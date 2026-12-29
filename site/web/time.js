// The clock of the whole page, in screens of scroll (1 = 1lvh ÷ 100). Both the page and its build read it.
/** Part one is one camera move; its own progress p (0→.862) is laid over the scroll here. */
const MOVE = [[0, 0], [25, 0.02], [45, 0.055], [92, 0.085], [150, 0.29], [236, 0.6], [290, 0.665], [355, 0.735], [435, 0.79], [510, 0.862]];
export const HAND = 510;
/** One evening, one way: the phone is held until its home screen, and each next thing was behind the one before. go: the move, stay: the hold. */
export const acts = [['page', 0, 80], ['recite', 0, 120], ['widgets', 56, 205], ['beads', 85, 85], ['earth', 90, 105], ['radio', 0, 250], ['moon', 100, 95], ['dome', 100, 45]].map(([n, go, stay]) => ({ n, go, stay }));
{ let u = HAND; for (const a of acts) { a.a = u; a.b = u + a.go; a.c = u = a.b + a.stay; } }
export const LENGTH = acts.at(-1).c, act = Object.fromEntries(acts.map((a) => [a.n, a]));
/** The radio's share of its scene before the first station; and the moment it reaches each one. */
export const STOP = 0.09, stops = Array.from({ length: 12 }, (_, i) => act.radio.a + act.radio.stay * (STOP + ((1 - STOP) * i) / 12));
export const film = (u) => { let i = 1; while (i < MOVE.length - 1 && u > MOVE[i][0]) i++; const [a, x] = MOVE[i - 1], [b, y] = MOVE[i]; return Math.min(0.862, x + ((y - x) * (u - a)) / (b - a)); };
/** When each caption comes in and leaves. */
export const caps = { hero: [-9, -8, 26, 42], sun: [48, 64, 98, 112], near: [204, 232, 274, 292], open: [330, 358, 418, 440], ...Object.fromEntries(acts.map((a, i) => { const from = a.go ? a.b - (a.n === 'earth' ? 10 : 24) : i ? a.b + 6 : a.b - 58, n = acts[i + 1]; return [a.n, [from, from + 20, n ? a.c - (n.go ? 4 : 14) : 9e3, n ? a.c + (n.go ? 14 : 4) : 9e3 + 1]]; })) };
/** The moments that have a sound, each a little before the fastest frame of what is seen. A name without its number is a role in sound.js. */
export const cues = { far1: 128, near1: 318, tap1: 395, page1: 404, swipe2: act.widgets.a + 8, near2: act.beads.a + 12, far2: act.earth.a + 14, ...Object.fromEntries(stops.map((u, i) => ['light' + (i + 1), u])), swipe1: act.widgets.b + 92, near4: act.moon.a + 16, grains1: act.dome.a + 8 };
