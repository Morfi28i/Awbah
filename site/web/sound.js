// Real sounds from Morfi's library (sfx.py), one for each thing that is seen to move or to be touched. Off until asked for.
import info from './sfx.json';
export const cast = { far: 'far', near: 'near', tap: 'tap2', page: 'page3', swipe: 'swipe', bead: 'bead', light: 'light2', grains: 'grains' };
const root = document.documentElement.dataset.root, btn = document.querySelector('#sound'), files = {}, seen = {};
let ctx = window.awbahAudio ?? null, master = null, on = false, old = null, air = null, n = 0;
const load = (f) => (files[f] ??= fetch(`${root}sfx/${f}.m4a`).then((r) => { if (!r.ok) throw Error(f); return r.arrayBuffer(); }).then((b) => ctx.decodeAudioData(b)).catch(() => null));
const wakeUp = () => { ctx ??= new (window.AudioContext || window.webkitAudioContext)(); if (!master) { master = ctx.createGain(); master.gain.value = 0; master.connect(ctx.destination); } ctx.resume(); };
/** Plays a file now. The same file never comes twice at the same speed. */
export async function play(f, pan = 0) {
  if (!f) return; const b = await load(f); if (!b) return;
  const s = ctx.createBufferSource(), g = ctx.createGain(), p = ctx.createStereoPanner(), moves = /^(far|near|grains)/.test(f); s.buffer = b; s.playbackRate.value = [1, 0.94, 1.06, 0.97, 1.03][n++ % 5]; p.pan.value = pan; s.connect(g).connect(p).connect(master); s.start();
  if (moves) { air?.gain.setTargetAtTime(0, ctx.currentTime, 0.08); air = g; } // one camera, so one move at a time
}
const go = (want) => { on = want; if (on) { wakeUp(); Object.values(cast).forEach((f) => f && load(f)); } btn.setAttribute('aria-pressed', on); master?.gain.setTargetAtTime(on ? 1 : 0, ctx.currentTime, on ? 0.05 : 0.08); if (!on) setTimeout(() => { if (!on) ctx?.suspend(); }, 600); };
if (btn) { if (window.AudioContext || window.webkitAudioContext) btn.onclick = () => go(!on); else btn.hidden = true; document.addEventListener('visibilitychange', () => { if (ctx && on) document.hidden ? ctx.suspend() : ctx.resume(); }); if (ctx) go(true); }
export const sound = { quiet: false, cast, info, play, go,
  /** One of many alike, such as a bead: at most ten in a second, so a fast scroll stays gentle. */
  tick(r) { if (on && !sound.quiet && ctx.currentTime - (seen[r] ?? -9) >= 0.1) { seen[r] = ctx.currentTime; play(cast[r]); } },
  /** u: the clock of the page. A cue is heard when it is scrolled past, either way; a jump over many is silent. */
  at(u, cues) { if (on && !sound.quiet && old !== null && Math.abs(u - old) < 60) for (const k in cues) { const c = cues[k]; if ((old < c) !== (u < c) && ctx.currentTime - (seen[k] ?? -9) > 1.2) { seen[k] = ctx.currentTime; play(cast[k.replace(/\d+$/, '')]); } } old = u; } };
window.sound = sound;
