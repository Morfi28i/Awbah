import 'dart:math' as math;

/// Offline astronomy for AWBAH's living sky: Sun and Moon positions (Meeus,
/// "Astronomical Algorithms" ch. 25 & 47, main periodic terms — Moon ≈ 10–20″),
/// the Moon's phase, and local circumstances of solar / lunar eclipses from
/// NASA's Five Millennium Canon (2026–2040). No network, no server.

const _deg = math.pi / 180;
double _sin(double d) => math.sin(d * _deg);
double _cos(double d) => math.cos(d * _deg);
double _norm(double d) => (d % 360 + 360) % 360;

double julianDay(DateTime t) =>
    t.toUtc().millisecondsSinceEpoch / 86400000.0 + 2440587.5;

class _Ecl {
  const _Ecl(this.lon, this.lat, this.distKm);
  final double lon, lat, distKm;
}

/// Apparent geocentric ecliptic position of the Sun (distance in km).
_Ecl _sun(double t) {
  final l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t;
  final m = 357.52911 + 35999.05029 * t - 0.0001537 * t * t;
  final e = 0.016708634 - 0.000042037 * t;
  final c =
      (1.914602 - 0.004817 * t) * _sin(m) +
      (0.019993 - 0.000101 * t) * _sin(2 * m) +
      0.000289 * _sin(3 * m);
  final om = 125.04 - 1934.136 * t;
  final lon = l0 + c - 0.00569 - 0.00478 * _sin(om);
  final v = m + c;
  final r = 1.000001018 * (1 - e * e) / (1 + e * _cos(v));
  return _Ecl(_norm(lon), 0, r * 149597870.7);
}

// Meeus table 47.A (D, M, M', F, Σl, Σr) and 47.B (D, M, M', F, Σb), main terms.
const _lr = [
  [0, 0, 1, 0, 6288774, -20905355],
  [2, 0, -1, 0, 1274027, -3699111],
  [2, 0, 0, 0, 658314, -2955968],
  [0, 0, 2, 0, 213618, -569925],
  [0, 1, 0, 0, -185116, 48888],
  [0, 0, 0, 2, -114332, -3149],
  [2, 0, -2, 0, 58793, 246158],
  [2, -1, -1, 0, 57066, -152138],
  [2, 0, 1, 0, 53322, -170733],
  [2, -1, 0, 0, 45758, -204586],
  [0, 1, -1, 0, -40923, -129620],
  [1, 0, 0, 0, -34720, 108743],
  [0, 1, 1, 0, -30383, 104755],
  [2, 0, 0, -2, 15327, 10321],
  [0, 0, 1, 2, -12528, 0],
  [0, 0, 1, -2, 10980, 79661],
  [4, 0, -1, 0, 10675, -34782],
  [0, 0, 3, 0, 10034, -23210],
  [4, 0, -2, 0, 8548, -21636],
  [2, 1, -1, 0, -7888, 24208],
  [2, 1, 0, 0, -6766, 30824],
  [1, 0, -1, 0, -5163, -8379],
  [1, 1, 0, 0, 4987, -16675],
  [2, -1, 1, 0, 4036, -12831],
  [2, 0, 2, 0, 3994, -10445],
  [4, 0, 0, 0, 3861, -11650],
  [2, 0, -3, 0, 3665, 14403],
  [0, 1, -2, 0, -2689, -7003],
  [2, 0, -1, 2, -2602, 0],
  [2, -1, -2, 0, 2390, 10056],
  [1, 0, 1, 0, -2348, 6322],
  [2, -2, 0, 0, 2236, -9884],
];
const _b = [
  [0, 0, 0, 1, 5128122],
  [0, 0, 1, 1, 280602],
  [0, 0, 1, -1, 277693],
  [2, 0, 0, -1, 173237],
  [2, 0, -1, 1, 55413],
  [2, 0, -1, -1, 46271],
  [2, 0, 0, 1, 32573],
  [0, 0, 2, 1, 17198],
  [2, 0, 1, -1, 9266],
  [0, 0, 2, -1, 8822],
  [2, -1, 0, -1, 8216],
  [2, 0, -2, -1, 4324],
  [2, 0, 1, 1, 4200],
  [2, 1, 0, -1, -3359],
  [2, -1, -1, 1, 2463],
  [2, -1, 0, 1, 2211],
  [2, -1, -1, -1, 2065],
  [0, 1, -1, -1, -1870],
  [4, 0, -1, -1, 1828],
  [0, 1, 0, 1, -1794],
];

/// Apparent geocentric ecliptic position of the Moon.
_Ecl _moon(double t) {
  final lp = 218.3164477 + 481267.88123421 * t;
  final d = 297.8501921 + 445267.1114034 * t;
  final m = 357.5291092 + 35999.0502909 * t;
  final mp = 134.9633964 + 477198.8675055 * t;
  final f = 93.2720950 + 483202.0175233 * t;
  final e = 1 - 0.002516 * t;
  double sl = 0, sr = 0, sb = 0;
  for (final r in _lr) {
    final arg = r[0] * d + r[1] * m + r[2] * mp + r[3] * f;
    final k = r[1] == 0 ? 1.0 : (r[1].abs() == 1 ? e : e * e);
    sl += r[4] * k * _sin(arg);
    sr += r[5] * k * _cos(arg);
  }
  for (final r in _b) {
    final arg = r[0] * d + r[1] * m + r[2] * mp + r[3] * f;
    final k = r[1] == 0 ? 1.0 : (r[1].abs() == 1 ? e : e * e);
    sb += r[4] * k * _sin(arg);
  }
  final a1 = 119.75 + 131.849 * t,
      a2 = 53.09 + 479264.290 * t,
      a3 = 313.45 + 481266.484 * t;
  sl += 3958 * _sin(a1) + 1962 * _sin(lp - f) + 318 * _sin(a2);
  sb +=
      -2235 * _sin(lp) +
      382 * _sin(a3) +
      175 * _sin(a1 - f) +
      175 * _sin(a1 + f) +
      127 * _sin(lp - mp) -
      115 * _sin(lp + mp);
  final om = 125.04452 - 1934.136261 * t;
  final nut = -0.004778 * _sin(om); // nutation in longitude (deg)
  return _Ecl(_norm(lp + sl / 1e6 + nut), sb / 1e6, 385000.56 + sr / 1000);
}

/// Equatorial coordinates (deg) + hour angle / altitude helpers.
class _Eq {
  const _Eq(this.ra, this.dec);
  final double ra, dec;
}

/// Sine of the Sun's true astronomical noon altitude at latitude [lat] on [when],
/// clamped to [0.15, 1.0]. Higher in local summer, lower in local winter.
double solarNoonSine(DateTime when, double lat) {
  final t = (julianDay(when) - 2451545.0) / 36525;
  final eq = _toEq(_sun(t), t);
  final zen = (lat - eq.dec).abs().clamp(0.0, 90.0);
  return _cos(zen).clamp(0.15, 1.0);
}

_Eq _toEq(_Ecl p, double t) {
  final eps = 23.439291 - 0.0130042 * t + 0.00256 * _cos(125.04 - 1934.136 * t);
  final ra =
      math.atan2(
        _sin(p.lon) * _cos(eps) - math.tan(p.lat * _deg) * _sin(eps),
        _cos(p.lon),
      ) /
      _deg;
  final dec =
      math.asin(
        _sin(p.lat) * _cos(eps) + _cos(p.lat) * _sin(eps) * _sin(p.lon),
      ) /
      _deg;
  return _Eq(_norm(ra), dec);
}

double _lst(double jd, double lng) {
  final t = (jd - 2451545.0) / 36525;
  return _norm(
    280.46061837 +
        360.98564736629 * (jd - 2451545.0) +
        0.000387933 * t * t +
        lng,
  );
}

/// Topocentric RA/Dec (Meeus ch. 40) for a body at [distKm].
_Eq _topo(_Eq g, double distKm, double jd, double lat, double lng) {
  final sinPi = 6378.14 / distKm;
  final u = math.atan(0.99664719 * math.tan(lat * _deg));
  final rs = 0.99664719 * math.sin(u); // ρ sin φ′ (sea level)
  final rc = math.cos(u); // ρ cos φ′
  final h = _lst(jd, lng) - g.ra;
  final dRa =
      math.atan2(-rc * sinPi * _sin(h), _cos(g.dec) - rc * sinPi * _cos(h)) /
      _deg;
  final dec =
      math.atan2(
        (_sin(g.dec) - rs * sinPi) * _cos(dRa),
        _cos(g.dec) - rc * sinPi * _cos(h),
      ) /
      _deg;
  return _Eq(_norm(g.ra + dRa), dec);
}

double _alt(_Eq q, double jd, double lat, double lng) {
  final h = _lst(jd, lng) - q.ra;
  return math.asin(
        _sin(lat) * _sin(q.dec) + _cos(lat) * _cos(q.dec) * _cos(h),
      ) /
      _deg;
}

double _sep(_Eq a, _Eq b) {
  final c =
      _sin(a.dec) * _sin(b.dec) + _cos(a.dec) * _cos(b.dec) * _cos(a.ra - b.ra);
  return math.acos(c.clamp(-1.0, 1.0)) / _deg;
}

/// The Moon's phase right now: illuminated fraction 0..1, waxing or waning,
/// and the elongation from the Sun (0 = new, 180 = full).
class MoonPhase {
  const MoonPhase(this.illumination, this.waxing, this.elongation);
  final double illumination;
  final bool waxing;
  final double elongation;

  static MoonPhase at(DateTime when) {
    final t = (julianDay(when) - 2451545.0) / 36525;
    final s = _sun(t), m = _moon(t);
    final diff = _norm(
      m.lon - s.lon,
    ); // 0..360, <180 = Moon east of Sun = waxing
    final psi =
        math.acos((_cos(m.lat) * _cos(m.lon - s.lon)).clamp(-1.0, 1.0)) / _deg;
    // phase angle (Meeus 48.3) and illuminated fraction
    final i =
        math.atan2(s.distKm * _sin(psi), m.distKm - s.distKm * _cos(psi)) /
        _deg;
    return MoonPhase((1 + _cos(i)) / 2, diff < 180, psi);
  }

  String get nameAr {
    if (illumination < 0.03) return 'محاق';
    if (illumination > 0.97) return 'بدر';
    if ((illumination - 0.5).abs() < 0.06) {
      return waxing ? 'تربيع أول' : 'تربيع ثانٍ';
    }
    if (illumination < 0.5) return waxing ? 'هلال متزايد' : 'هلال متناقص';
    return waxing ? 'أحدب متزايد' : 'أحدب متناقص';
  }
}

enum EclipseKind { solar, lunar }

/// One eclipse from NASA's canon. [greatest] is in UT (NASA's TD − ΔT ≈ 70 s).
class Eclipse {
  const Eclipse(this.kind, this.greatest, this.type, {this.umbralMinutes = 0});
  final EclipseKind kind;
  final DateTime greatest;
  final String type; // Total / Annular / Partial / Hybrid / Penumbral
  final int umbralMinutes; // lunar: duration of the umbral (partial) phase

  String get nameAr {
    if (kind == EclipseKind.lunar) {
      return type == 'Total' ? 'خسوف كلي للقمر' : 'خسوف جزئي للقمر';
    }
    return switch (type) {
      'Total' => 'كسوف كلي للشمس',
      'Annular' => 'كسوف حلقي للشمس',
      'Hybrid' => 'كسوف هجين للشمس',
      _ => 'كسوف جزئي للشمس',
    };
  }

  String get prayerAr =>
      kind == EclipseKind.solar ? 'صلاة الكسوف' : 'صلاة الخسوف';

  String get nameEn {
    if (kind == EclipseKind.lunar) {
      return type == 'Total' ? 'Total lunar eclipse' : 'Partial lunar eclipse';
    }
    return switch (type) {
      'Total' => 'Total solar eclipse',
      'Annular' => 'Annular solar eclipse',
      'Hybrid' => 'Hybrid solar eclipse',
      _ => 'Partial solar eclipse',
    };
  }

  String get prayerEn => kind == EclipseKind.solar
      ? 'The eclipse prayer (Kusuf)'
      : 'The eclipse prayer (Khusuf)';
}

DateTime _ut(String td) =>
    DateTime.parse('${td}Z').subtract(const Duration(seconds: 70));

/// NASA Five Millennium Canon, 2026–2040 (penumbral lunar eclipses omitted:
/// they are barely visible and carry no eclipse prayer).
final eclipses = <Eclipse>[
  Eclipse(EclipseKind.solar, _ut('2026-02-17T12:13:05'), 'Annular'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2026-03-03T11:34:52'),
    'Total',
    umbralMinutes: 207,
  ),
  Eclipse(EclipseKind.solar, _ut('2026-08-12T17:47:05'), 'Total'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2026-08-28T04:14:04'),
    'Partial',
    umbralMinutes: 198,
  ),
  Eclipse(EclipseKind.solar, _ut('2027-02-06T16:00:47'), 'Annular'),
  Eclipse(EclipseKind.solar, _ut('2027-08-02T10:07:49'), 'Total'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2028-01-12T04:14:13'),
    'Partial',
    umbralMinutes: 56,
  ),
  Eclipse(EclipseKind.solar, _ut('2028-01-26T15:08:58'), 'Annular'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2028-07-06T18:20:57'),
    'Partial',
    umbralMinutes: 141,
  ),
  Eclipse(EclipseKind.solar, _ut('2028-07-22T02:56:39'), 'Total'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2028-12-31T16:53:15'),
    'Total',
    umbralMinutes: 209,
  ),
  Eclipse(EclipseKind.solar, _ut('2029-01-14T17:13:47'), 'Partial'),
  Eclipse(EclipseKind.solar, _ut('2029-06-12T04:06:13'), 'Partial'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2029-06-26T03:23:22'),
    'Total',
    umbralMinutes: 220,
  ),
  Eclipse(EclipseKind.solar, _ut('2029-07-11T15:37:18'), 'Partial'),
  Eclipse(EclipseKind.solar, _ut('2029-12-05T15:03:57'), 'Partial'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2029-12-20T22:43:12'),
    'Total',
    umbralMinutes: 213,
  ),
  Eclipse(EclipseKind.solar, _ut('2030-06-01T06:29:13'), 'Annular'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2030-06-15T18:34:34'),
    'Partial',
    umbralMinutes: 144,
  ),
  Eclipse(EclipseKind.solar, _ut('2030-11-25T06:51:37'), 'Total'),
  Eclipse(EclipseKind.solar, _ut('2031-05-21T07:16:04'), 'Annular'),
  Eclipse(EclipseKind.solar, _ut('2031-11-14T21:07:30'), 'Hybrid'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2032-04-25T15:14:51'),
    'Total',
    umbralMinutes: 211,
  ),
  Eclipse(EclipseKind.solar, _ut('2032-05-09T13:26:42'), 'Annular'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2032-10-18T19:03:40'),
    'Total',
    umbralMinutes: 196,
  ),
  Eclipse(EclipseKind.solar, _ut('2032-11-03T05:34:12'), 'Partial'),
  Eclipse(EclipseKind.solar, _ut('2033-03-30T18:02:35'), 'Total'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2033-04-14T19:13:51'),
    'Total',
    umbralMinutes: 215,
  ),
  Eclipse(EclipseKind.solar, _ut('2033-09-23T13:54:31'), 'Partial'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2033-10-08T10:56:23'),
    'Total',
    umbralMinutes: 202,
  ),
  Eclipse(EclipseKind.solar, _ut('2034-03-20T10:18:45'), 'Total'),
  Eclipse(EclipseKind.solar, _ut('2034-09-12T16:19:27'), 'Annular'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2034-09-28T02:47:37'),
    'Partial',
    umbralMinutes: 27,
  ),
  Eclipse(EclipseKind.solar, _ut('2035-03-09T23:05:53'), 'Annular'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2035-08-19T01:12:15'),
    'Partial',
    umbralMinutes: 77,
  ),
  Eclipse(EclipseKind.solar, _ut('2035-09-02T01:56:46'), 'Total'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2036-02-11T22:13:06'),
    'Total',
    umbralMinutes: 202,
  ),
  Eclipse(EclipseKind.solar, _ut('2036-02-27T04:46:49'), 'Partial'),
  Eclipse(EclipseKind.solar, _ut('2036-07-23T10:32:06'), 'Partial'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2036-08-07T02:52:32'),
    'Total',
    umbralMinutes: 231,
  ),
  Eclipse(EclipseKind.solar, _ut('2036-08-21T17:25:45'), 'Partial'),
  Eclipse(EclipseKind.solar, _ut('2037-01-16T09:48:55'), 'Partial'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2037-01-31T14:01:38'),
    'Total',
    umbralMinutes: 197,
  ),
  Eclipse(EclipseKind.solar, _ut('2037-07-13T02:40:35'), 'Total'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2037-07-27T04:09:53'),
    'Partial',
    umbralMinutes: 192,
  ),
  Eclipse(EclipseKind.solar, _ut('2038-01-05T13:47:10'), 'Annular'),
  Eclipse(EclipseKind.solar, _ut('2038-07-02T13:32:54'), 'Annular'),
  Eclipse(EclipseKind.solar, _ut('2038-12-26T01:00:10'), 'Total'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2039-06-06T18:54:25'),
    'Partial',
    umbralMinutes: 179,
  ),
  Eclipse(EclipseKind.solar, _ut('2039-06-21T17:12:53'), 'Annular'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2039-11-30T16:56:28'),
    'Partial',
    umbralMinutes: 206,
  ),
  Eclipse(EclipseKind.solar, _ut('2039-12-15T16:23:46'), 'Total'),
  Eclipse(EclipseKind.solar, _ut('2040-05-11T03:43:02'), 'Partial'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2040-05-26T11:46:22'),
    'Total',
    umbralMinutes: 211,
  ),
  Eclipse(EclipseKind.solar, _ut('2040-11-04T19:09:01'), 'Partial'),
  Eclipse(
    EclipseKind.lunar,
    _ut('2040-11-18T19:04:41'),
    'Total',
    umbralMinutes: 220,
  ),
];

/// What an eclipse looks like from one city: whether it is visible at all,
/// its local start / greatest / end (UT), and the peak obscuration (solar).
class LocalEclipse {
  const LocalEclipse(
    this.eclipse,
    this.start,
    this.peak,
    this.end,
    this.magnitude,
  );
  final Eclipse eclipse;
  final DateTime start, peak, end;
  final double magnitude;

  bool activeAt(DateTime t) => !t.isBefore(start) && !t.isAfter(end);
}

/// Local circumstances of [e] at ([lat], [lng]), or null when it isn't visible there.
LocalEclipse? localEclipse(Eclipse e, double lat, double lng) {
  if (e.kind == EclipseKind.lunar) {
    final half = Duration(minutes: e.umbralMinutes ~/ 2);
    final start = e.greatest.subtract(half), end = e.greatest.add(half);
    // Visible when the Moon is above the horizon during the umbral phase.
    bool up(DateTime w) {
      final jd = julianDay(w), t = (jd - 2451545.0) / 36525;
      return _alt(_toEq(_moon(t), t), jd, lat, lng) > 0;
    }

    for (
      var w = start;
      !w.isAfter(end);
      w = w.add(const Duration(minutes: 10))
    ) {
      if (up(w)) return LocalEclipse(e, start, e.greatest, end, 1);
    }
    return null;
  }
  // Solar: scan ±3 h around greatest eclipse; the Sun must be up and the
  // topocentric discs must overlap.
  DateTime? first, last, peak;
  double best = 0;
  for (var m = -180; m <= 180; m += 2) {
    final w = e.greatest.add(Duration(minutes: m));
    final jd = julianDay(w), t = (jd - 2451545.0) / 36525;
    final s = _sun(t), mo = _moon(t);
    final sEq = _toEq(s, t);
    if (_alt(sEq, jd, lat, lng) < -0.5) continue;
    final mEq = _topo(_toEq(mo, t), mo.distKm, jd, lat, lng);
    final rs =
        959.63 / (s.distKm / 149597870.7) / 3600; // Sun semi-diameter (deg)
    final rm = 358473400 / mo.distKm / 3600 * 1.01; // Moon (≈ topocentric)
    final overlap = rs + rm - _sep(sEq, mEq);
    if (overlap > 0) {
      first ??= w;
      last = w;
      final mag = overlap / (2 * rs);
      if (mag > best) {
        best = mag;
        peak = w;
      }
    }
  }
  if (first == null || peak == null || last == null) return null;
  return LocalEclipse(e, first, peak, last, best.clamp(0.0, 1.0));
}

/// The next eclipses visible from a city, soonest first.
List<LocalEclipse> upcomingEclipses(
  DateTime from,
  double lat,
  double lng, {
  int limit = 3,
}) {
  final out = <LocalEclipse>[];
  for (final e in eclipses) {
    if (e.greatest.isBefore(from.subtract(const Duration(hours: 4)))) continue;
    final l = localEclipse(e, lat, lng);
    if (l != null && l.end.isAfter(from)) out.add(l);
    if (out.length >= limit) break;
  }
  return out;
}
