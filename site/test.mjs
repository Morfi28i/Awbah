// node test.mjs [app.json] : prayer times against the app's own (made by test/site_prayers_test.dart).
import assert from 'node:assert/strict';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { cities } from './cities.mjs';
import { dayTimes, moon } from './prayer.mjs';
process.chdir(import.meta.dirname);
const keys = Object.keys(JSON.parse(readFileSync('content/en.json')));
for (const f of readdirSync('content')) { const t = JSON.parse(readFileSync('content/' + f)); assert.deepEqual(Object.keys(t), keys, f); assert(keys.every((k) => t[k].length), f); assert(t.adhan_at.includes('{t}') && !t.dl_p.includes('{v}'), f); }
let n = 0, off = [];
for (const [key, want] of Object.entries(JSON.parse(readFileSync('prayers.golden.json')))) {
  const [name, y, m, d] = key.split('|'), c = cities.find((x) => x[0] === name);
  const got = dayTimes({ lat: c[2], lng: c[3], method: c[4] }, +y, +m, +d);
  want.forEach((w, i) => { n++; if (Math.abs(got[i] - w) > 1000) off.push(`${key} #${i} ${(got[i] - w) / 60000} min`); });
}
assert.deepEqual(off, [], off.slice(0, 20).join('\n'));
assert(moon(Date.UTC(2026, 11, 24, 1, 28)).lit > 0.99 && moon(Date.UTC(2026, 11, 9, 0, 52)).lit < 0.01);
console.log('ok', n, 'times match the app');
