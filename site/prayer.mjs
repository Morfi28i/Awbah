// The app's own rules (lib/data/prayer.dart), on the same Adhan library.
import { CalculationMethod as M, Coordinates, HighLatitudeRule, PrayerTimes } from 'adhan';

const methods = {
  egyptian: M.Egyptian, umm_al_qura: M.UmmAlQura, dubai: M.Dubai, kuwait: M.Kuwait, qatar: M.Qatar,
  turkey: M.Turkey, tehran: M.Tehran, karachi: M.Karachi, singapore: M.Singapore,
  north_america: M.NorthAmerica, muslim_world_league: M.MuslimWorldLeague,
};

/** Fajr, sunrise, Dhuhr, Asr, Maghrib and Isha (ms) for a calendar day in the city. */
export function dayTimes(city, y, m, d) {
  const p = methods[city.method]();
  p.rounding = 'nearest'; // the Dart library rounds this way for every method; JS rounds Singapore up
  if (city.method === 'egyptian') {
    p.fajrAngle = 20;
    p.ishaAngle = 17.5;
    p.methodAdjustments = { fajr: 0, sunrise: 0, dhuhr: 0, asr: 0, maghrib: 0, isha: 0 };
  }
  p.highLatitudeRule = Math.abs(city.lat) > 48 ? HighLatitudeRule.SeventhOfTheNight : HighLatitudeRule.MiddleOfTheNight;
  if (city.method === 'umm_al_qura' && hijriMonth(new Date(Date.UTC(y, m - 1, d, 12))) === 9) p.ishaInterval = 120;
  const t = new PrayerTimes(new Coordinates(city.lat, city.lng), new Date(y, m - 1, d), p);
  return [t.fajr, t.sunrise, t.dhuhr, t.asr, t.maghrib, t.isha].map(Number);
}

function hijriMonth(date) {
  try {
    return +new Intl.DateTimeFormat('en-u-ca-islamic-umalqura', { month: 'numeric', timeZone: 'UTC' }).format(date).replace(/\D/g, '');
  } catch { return 0; }
}

/** Lit part of the moon (0..1) and whether it is growing (Meeus, low precision). */
export function moon(ms) {
  const T = (ms / 86400000 + 2440587.5 - 2451545) / 36525, r = Math.PI / 180, s = (x) => Math.sin(x * r);
  const D = 297.8501921 + 445267.1114034 * T, S = 357.5291092 + 35999.0502909 * T, L = 134.9633964 + 477198.8675055 * T;
  const i = 180 - D - 6.289 * s(L) + 2.1 * s(S) - 1.274 * s(2 * D - L) - 0.658 * s(2 * D) - 0.214 * s(2 * L) - 0.11 * s(D);
  return { lit: (1 + Math.cos(i * r)) / 2, waxing: ((D % 360) + 360) % 360 < 180 };
}

/** SVG path of the lit part, in a circle of radius r around 0,0. */
export function moonPath({ lit, waxing }, r) {
  const k = (1 - 2 * lit) * r, side = waxing ? 1 : 0;
  return `M0 ${-r}A${r} ${r} 0 0 ${side} 0 ${r}A${Math.abs(k).toFixed(2)} ${r} 0 0 ${(k > 0) === waxing ? 0 : 1} 0 ${-r}Z`;
}
