/// Element timelines over a time range, with exact transition instants.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/unified/sky.py`.
/// Every element index is computed from the exact rational value of the
/// ephemeris doubles ([PyFraction]); a transition is the first double JD at
/// which the new index holds (bisection until no double lies between the
/// old and the new side). The arithmetic is the Python module's, operation
/// for operation, so the instants agree to the bit.
library;

import '../../../../../src/engine/hindu_month.dart';
import '../../../../../src/engine/sun.dart';
import '../../../../astronomy/ephemeris.dart' show getTzinfo, setAyanamsaForJd;
import '../../../../astronomy/jme_compat.dart' as jme;
import '../../../../astronomy/sun_times.dart'
    show jdUtToDatetime, localMidnightJd, pyDateAddDays;
import '../../../../core/core.dart' show normalize;
import '../../../../core/py_fraction.dart';
import 'exact.dart';

final PyFraction _c360 = PyFraction.fromInt(360);
const double hour = 1.0 / 24.0;
const double lagnaStep = 10.0 / 1440.0;
const double padDays = 2;
const int _flags = jme.flgJme | jme.flgSidereal;

double _lon(double jd, int body) {
  setAyanamsaForJd(jd);
  return normalize(jme.calcUt(jd, body, _flags).$1[0]);
}

int _seg(PyFraction x, int n) =>
    ((x % _c360) * PyFraction.fromInt(n)).floorDiv(_c360).toInt();

/// `floor(((x + sign * y) mod 360) * n / 360)` with exact rational
/// arithmetic, as the Python reference computes it with `Fraction`.
///
/// Fast path: the double estimate of `(x + sign * y) * n / 360` is within
/// about 1e-12 of the exact value, so when it is farther than 1e-7 from an
/// integer its floor (mod n) is the exact answer. Only instants within a
/// hair of a boundary (the last bisection steps) take the rational path.
int _segExact(double x, double y, int sign, int n) {
  final t = (sign >= 0 ? x + y : x - y) * n / 360;
  final f = t.floorToDouble();
  if (t - f > 1e-7 && f + 1 - t > 1e-7) {
    return f.toInt() % n;
  }
  final fx = PyFraction.fromDouble(x);
  if (sign == 0) {
    return _seg(fx, n);
  }
  final fy = PyFraction.fromDouble(y);
  return _seg(sign > 0 ? fx + fy : fx - fy, n);
}

/// 1..60 (karana 2k-1, 2k make tithi k).
int karanaNum(double jd) {
  final s = _lon(jd, jme.sun);
  final m = _lon(jd, jme.moon);
  return _segExact(m, s, -1, 60) + 1;
}

/// 0..107 nakshatra pada of the Moon.
int padaIndex(double jd) => _segExact(_lon(jd, jme.moon), 0, 0, 108);

int yogaIndex(double jd) {
  final s = _lon(jd, jme.sun);
  final m = _lon(jd, jme.moon);
  return _segExact(s, m, 1, 27);
}

int signOf(double jd, int body) => _segExact(_lon(jd, body), 0, 0, 12);

/// 0..26 nakshatra of a body (supplement: the Sun's nakshatra).
int nakOf(double jd, int body) => _segExact(_lon(jd, body), 0, 0, 27);

/// 0..107 nakshatra pada of a body (supplement: Jupiter).
int padaOf(double jd, int body) => _segExact(_lon(jd, body), 0, 0, 108);

double ascendant(double jd, double lat, double lon) {
  setAyanamsaForJd(jd);
  final ayanamsa = jme.getAyanamsaUt(jd, model: jme.sidmTrueCitra);
  final (_, ascmc) = jme.houses(jd, lat, lon);
  return normalize(ascmc[0] - ayanamsa);
}

int ascNavamsha(double jd, double lat, double lon) =>
    _segExact(ascendant(jd, lat, lon), 0, 0, 108);

/// Smallest double in (lo, hi] where [fn] differs from [vLo].
double firstChange(
    Object Function(double) fn, double lo, double hi, Object vLo) {
  while (true) {
    final mid = (lo + hi) / 2;
    if (mid <= lo || mid >= hi) {
      return hi;
    }
    if (fn(mid) != vLo) {
      hi = mid;
    } else {
      lo = mid;
    }
  }
}

/// [(start_jd, value)] of a monotone cyclic index over [a, b].
List<(double, int)> timeline(
    int Function(double) fn, double a, double b, double step) {
  final out = <(double, int)>[(a, fn(a))];
  var lo = a;
  var vLo = out[0].$2;
  var n = 1;
  while (true) {
    var hi = a + n * step;
    if (hi > b) {
      hi = b;
    }
    final vHi = fn(hi);
    while (vHi != vLo) {
      final t = firstChange(fn, lo, hi, vLo);
      final vT = fn(t);
      out.add((t, vT));
      lo = t;
      vLo = vT;
    }
    lo = hi;
    vLo = vHi;
    if (hi >= b) {
      return out;
    }
    n += 1;
  }
}

typedef Ymd = (int, int, int);

Ymd _localDate(double jd, Object tz) {
  final d = jdUtToDatetime(jd, tz);
  return (d.year, d.month, d.day);
}

/// One sunrise or sunset: (jd, 'rise'|'set', local date).
typedef SunEvent = (double, String, Ymd);

/// Sorted unique sun events for local dates d0 .. d0+days-1.
List<SunEvent> sunEvents(
    Object tz, double lat, double lon, double alt, Ymd d0, int days) {
  final geopos = [lon, lat, alt];
  final seen = <double, SunEvent>{};
  for (var i = 0; i < days; i++) {
    final date = pyDateAddDays(d0, i);
    final start = localMidnightJd(date, tz);
    for (final (kind, flag) in const [
      ('rise', jme.calcRise),
      ('set', jme.calcSet)
    ]) {
      final cands = <double>[];
      for (final off in const [-0.5, 0.0, 0.5]) {
        final (rf, tret) = jme.riseTrans(start + off, jme.sun, flag, geopos,
            atpress: 0, attemp: 0, flags: jme.flgJme);
        if (rf < 0) {
          continue;
        }
        cands.add(tret[0]);
      }
      final same = [
        for (final j in cands)
          if (_localDate(j, tz) == date) j,
      ];
      if (same.isNotEmpty) {
        var j = same.first;
        for (final x in same.skip(1)) {
          if (x < j) {
            j = x;
          }
        }
        seen[j] = (j, kind, date);
      }
    }
  }
  final keys = seen.keys.toList()..sort();
  return [for (final k in keys) seen[k]!];
}

/// `get_true_hindu_month(jd)` -> (amanta index, purnimanta index, adhika).
typedef MonthFn = (int, int, bool) Function(double jd);

/// nirnay's true Hindu month (the port of `get_true_hindu_month`).
MonthFn defaultMonthFn() {
  final svc = HinduMonthService(SunService(jme.jmeInstance));
  return (jd) {
    final m = svc.getTrueHinduMonth(jd);
    return (
      m['Amanta_Index'] as int,
      m['Purnimanta_Index'] as int,
      m['Is_Adhika'] == true
    );
  };
}

int _bisect<T>(List<(double, T)> tl, double jd) {
  var lo = 0;
  var hi = tl.length;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (tl[mid].$1 <= jd) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo - 1;
}

int bisectFloats(List<double> xs, double x) {
  var lo = 0;
  var hi = xs.length;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (xs[mid] <= x) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo - 1;
}

/// All element timelines for one place over [startJd, endJd).
class Sky {
  Sky({
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.startDate,
    required this.days,
    required MonthFn month,
    this.altitude = 0.0,
    bool needLagna = true,
  }) : tz = getTzinfo({'timezone': timezone}) {
    startJd = localMidnightJd(startDate, tz);
    endJd = localMidnightJd(pyDateAddDays(startDate, days), tz);
    final a = startJd - padDays;
    final b = endJd + padDays;
    pad = (a, b);
    karana = timeline(karanaNum, a, b, hour);
    pada = timeline(padaIndex, a, b, hour);
    yoga = timeline(yogaIndex, a, b, hour);
    sunSign = timeline((j) => signOf(j, jme.sun), a, b, 1);
    jupSign = timeline((j) => signOf(j, jme.jupiter), a, b, 1);
    asc = needLagna
        ? timeline((j) => ascNavamsha(j, latitude, longitude), a, b, lagnaStep)
        : null;
    // supplement: the Sun's nakshatra and Jupiter's pada (navamsha, quarter)
    sunNak = timeline((j) => nakOf(j, jme.sun), a, b, 1);
    jupPada = timeline((j) => padaOf(j, jme.jupiter), a, b, 1);
    events = sunEvents(tz, latitude, longitude, altitude,
        pyDateAddDays(startDate, -3), days + 6);
    eventJds = [for (final e in events) e.$1];
    tithi = [];
    for (final (jd, k) in karana) {
      final t = (k + 1) ~/ 2;
      if (tithi.isEmpty || tithi.last.$2 != t) {
        tithi.add((jd, t));
      }
    }
    months = [];
    for (var i = 0; i < tithi.length; i++) {
      final jd = tithi[i].$1;
      final nxt = i + 1 < tithi.length ? tithi[i + 1].$1 : pad.$2;
      final mid = (jd + nxt) / 2;
      months.add((jd, month(mid)));
    }
  }

  final double latitude;
  final double longitude;
  final String timezone;
  final double altitude;
  final Ymd startDate;
  final int days;
  final Object tz;
  late final double startJd;
  late final double endJd;
  late final (double, double) pad;
  late final List<(double, int)> karana;
  late final List<(double, int)> pada;
  late final List<(double, int)> yoga;
  late final List<(double, int)> sunSign;
  late final List<(double, int)> jupSign;
  late final List<(double, int)>? asc;
  late final List<(double, int)> sunNak;
  late final List<(double, int)> jupPada;
  late final List<SunEvent> events;
  late final List<double> eventJds;
  late final List<(double, int)> tithi;
  late final List<(double, (int, int, bool))> months;

  static T at<T>(List<(double, T)> tl, double jd) => tl[_bisect(tl, jd)].$2;

  static int index<T>(List<(double, T)> tl, double jd) => _bisect(tl, jd);

  /// Sorted unique transition instants inside (startJd, endJd).
  ///
  /// Cuts inside an element (`yoga_parts`: the first [yghat] ghatikas and
  /// the [yfrac] fractions of every yoga; `tithi_parts`: the first [tghat]
  /// ghatikas of every tithi; `day_parts`: the half and the Abhijit
  /// eighth-fifteenths of the daytime) are the smallest doubles at or after
  /// the exact rational boundary ([cutSum], [cutPart]).
  List<double> boundaries(
    Set<String> kinds, {
    List<int> yghat = const [3, 5, 6, 7, 9],
    List<(int, int)> yfrac = const [(1, 2)],
    List<int> tghat = const [],
    List<List<Object>> frac = const [],
  }) {
    final pts = <double>{};
    void addTl<T>(List<(double, T)> tl) {
      for (final e in tl.skip(1)) {
        pts.add(e.$1);
      }
    }

    if (kinds.contains('karana') || kinds.contains('tithi')) {
      if (kinds.contains('karana')) {
        addTl(karana);
      } else {
        addTl(tithi);
      }
    }
    if (kinds.contains('pada')) {
      addTl(pada);
    }
    if (kinds.contains('yoga')) {
      addTl(yoga);
    }
    if (kinds.contains('yoga_parts')) {
      for (var i = 0; i < yoga.length; i++) {
        final jd = yoga[i].$1;
        if (i + 1 < yoga.length) {
          final end = yoga[i + 1].$1;
          for (final (n, d) in yfrac) {
            pts.add(cutPart(jd, end, n, d));
          }
        }
        for (final g in yghat) {
          pts.add(cutSum(jd, g, 60));
        }
      }
    }
    if (kinds.contains('tithi_parts')) {
      for (final (jd, _) in tithi) {
        for (final g in tghat) {
          pts.add(cutSum(jd, g, 60));
        }
      }
    }
    final a = asc;
    if (kinds.contains('lagna') && a != null) {
      for (var i = 1; i < a.length; i++) {
        if (a[i].$2 ~/ 9 != a[i - 1].$2 ~/ 9) {
          pts.add(a[i].$1);
        }
      }
    }
    if (kinds.contains('navamsha') && a != null) {
      addTl(a);
    }
    if (kinds.contains('sun')) {
      addTl(sunSign);
    }
    if (kinds.contains('jup')) {
      addTl(jupSign);
    }
    if (kinds.contains('sun_nak')) {
      addTl(sunNak);
    }
    if (kinds.contains('jup_pada')) {
      addTl(jupPada);
    }
    if (kinds.contains('month')) {
      for (var i = 1; i < months.length; i++) {
        if (months[i].$2 != months[i - 1].$2) {
          pts.add(months[i].$1);
        }
      }
    }
    if (kinds.contains('sun_events')) {
      pts.addAll(eventJds);
    }
    if (kinds.contains('day_parts')) {
      for (var i = 0; i < events.length; i++) {
        final (jd, kind, _) = events[i];
        pts.add(jd);
        if (kind == 'rise' &&
            i + 1 < events.length &&
            events[i + 1].$2 == 'set') {
          final s = events[i + 1].$1;
          pts
            ..add(cutPart(jd, s, 1, 2))
            ..add(cutPart(jd, s, 7, 15))
            ..add(cutPart(jd, s, 8, 15));
        }
      }
    }
    if (frac.isNotEmpty) {
      pts.addAll(fracCuts(frac));
    }
    final out = [
      for (final p in pts)
        if (startJd < p && p < endJd) p,
    ]..sort();
    return out;
  }

  /// RULES cut points of `dfrac` / `dpart` / `nfrac` nodes.
  ///
  /// `['dfrac', n, d]`: sunrise + (sunset - sunrise) * n/d;
  /// `['dpart', side, a, b, d]`: a/d and b/d of the day (rise to set) or the
  /// night (set to next rise); `['nfrac', nakIndex, a, b]`: a/60 and b/60 of
  /// that nakshatra's span (nakshatra by index 0..26). Each is the smallest
  /// double at or after the exact rational boundary.
  Set<double> fracCuts(List<List<Object>> frac) {
    final pts = <double>{};
    final day = [
      for (final x in frac)
        if (x[0] == 'dfrac' || x[0] == 'dpart') x,
    ];
    if (day.isNotEmpty) {
      for (final (jd, kind, _) in events) {
        if (kind != 'rise') {
          continue;
        }
        final (r, st, nx, _) = dayOf(jd);
        if (st == null) {
          continue;
        }
        for (final nd in day) {
          if (nd[0] == 'dfrac') {
            pts.add(cutPart(r, st, nd[1] as int, nd[2] as int));
            continue;
          }
          final a0 = nd[1] == 'day' ? r : st;
          final b0 = nd[1] == 'day' ? st : nx;
          if (b0 == null) {
            continue;
          }
          pts
            ..add(cutPart(a0, b0, nd[2] as int, nd[4] as int))
            ..add(cutPart(a0, b0, nd[3] as int, nd[4] as int));
        }
      }
    }
    final nak = [
      for (final x in frac)
        if (x[0] == 'nfrac') x,
    ];
    if (nak.isNotEmpty) {
      for (final (ns, ne, nk) in nakBounds()) {
        for (final nd in nak) {
          if (nd[1] == nk) {
            pts
              ..add(cutPart(ns, ne, nd[2] as int, 60))
              ..add(cutPart(ns, ne, nd[3] as int, 60));
          }
        }
      }
    }
    return pts;
  }

  List<(double, double, int)>? _nakBounds;

  /// (start, end, nakshatra index) of every nakshatra in the padded range.
  ///
  /// The first start is the pad start and the last end the pad end (as the
  /// reference scan); both lie outside [startJd, endJd).
  List<(double, double, int)> nakBounds() {
    final have = _nakBounds;
    if (have != null) {
      return have;
    }
    final pd = pada;
    final starts = [
      for (var k = 0; k < pd.length; k++)
        if (k == 0 || pd[k].$2 ~/ 4 != pd[k - 1].$2 ~/ 4) k,
    ];
    final nb = <(double, double, int)>[
      for (var j = 0; j < starts.length; j++)
        (
          pd[starts[j]].$1,
          j + 1 < starts.length ? pd[starts[j + 1]].$1 : pad.$2,
          pd[starts[j]].$2 ~/ 4,
        ),
    ];
    return _nakBounds = nb;
  }

  /// (start, end) of the nakshatra holding [jd], or null.
  (double, double)? nakSpan(double jd) {
    final nb = nakBounds();
    var lo = 0;
    var hi = nb.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (nb[mid].$1 <= jd) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    final i = lo - 1;
    if (i >= 0 && nb[i].$1 <= jd && jd < nb[i].$2) {
      return (nb[i].$1, nb[i].$2);
    }
    return null;
  }

  /// (sunrise, sunset, next sunrise, local date) of the sunrise-day of [jd].
  (double, double?, double?, Ymd) dayOf(double jd) {
    var i = bisectFloats(eventJds, jd);
    while (i >= 0 && events[i].$2 != 'rise') {
      i -= 1;
    }
    final rise = events[i];
    var j = i + 1;
    double? sset;
    while (j < events.length) {
      if (events[j].$2 == 'set' && sset == null) {
        sset = events[j].$1;
      }
      if (events[j].$2 == 'rise') {
        break;
      }
      j += 1;
    }
    final nxt = j < events.length ? events[j].$1 : null;
    return (rise.$1, sset, nxt, rise.$3);
  }
}
