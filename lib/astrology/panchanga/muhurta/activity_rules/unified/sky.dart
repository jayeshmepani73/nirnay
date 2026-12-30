/// Element timelines over a time range, with exact transition instants.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/unified/sky.py`.
/// Every element index is computed from the exact rational value of the
/// ephemeris doubles ([PyFraction]); a transition is the first double JD at
/// which the new index holds (bisection until no double lies between the
/// old and the new side). The arithmetic is the Python module's, operation
/// for operation, so the instants agree to the bit.
library;

import 'dart:typed_data';

import '../../../../../src/engine/hindu_month.dart';
import '../../../../../src/engine/sun.dart';
import '../../../../astronomy/ephemeris.dart' show getTzinfo, setAyanamsaForJd;
import '../../../../astronomy/jme_compat.dart' as jme;
import '../../../../astronomy/sun_times.dart'
    show jdUtToDatetime, localMidnightJd, pyDateAddDays;
import '../../../../core/core.dart' show normalize;
import '../../../../core/py_compat.dart' show pyMin, pyMod;
import '../../../../core/py_fraction.dart';
import '../../../../core/py_tz.dart' show PyTzZone;
import 'exact.dart';

final PyFraction _c360 = PyFraction.fromInt(360);
const double hour = 1.0 / 24.0;
const double lagnaStep = 10.0 / 1440.0;
const double padDays = 2;
const int _flags = jme.flgJme | jme.flgSidereal;

/// Longitudes already computed at exact instants. The karana, pada and yoga
/// timelines sample the same instants, and neighbouring sky spans overlap.
/// Each isolate has its own caches.
final Map<int, Map<double, double>> _lonCache = {};
(int, double, double)? _lonMode;
int _lonEngine = -1;
const int _lonLimit = 60000;

double _lon(double jd, int body) {
  setAyanamsaForJd(jd);
  final mode = jme.getSidMode();
  final engine = jme.engineGeneration;
  if (mode != _lonMode || engine != _lonEngine) {
    _lonCache.clear();
    _lonMode = mode;
    _lonEngine = engine;
  }
  final cache = _lonCache.putIfAbsent(body, () => <double, double>{});
  var v = cache[jd];
  if (v == null) {
    v = normalize(jme.calcUt(jd, body, _flags).$1[0]);
    if (cache.length >= _lonLimit) {
      cache.clear();
    }
    cache[jd] = v;
  }
  return v;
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

double _signed(double x) => pyMod(x + 180, 360) - 180;

double _karanaAngle(double jd) =>
    pyMod(_lon(jd, jme.moon) - _lon(jd, jme.sun), 360);

double _moonAngle(double jd) => _lon(jd, jme.moon);

double _yogaAngle(double jd) =>
    pyMod(_lon(jd, jme.sun) + _lon(jd, jme.moon), 360);

double _sunAngle(double jd) => _lon(jd, jme.sun);

double _jupAngle(double jd) => _lon(jd, jme.jupiter);

/// 1..30 tithi of the karana at [jd].
int tithiNum(double jd) => (karanaNum(jd) + 1) ~/ 2;

/// Unit in the last place of [x] (Python's math.ulp).
double _ulp(double x) {
  final a = x.abs();
  if (a == 0) {
    return 4.9406564584124654e-324;
  }
  if (a.isNaN) {
    return a;
  }
  final b = ByteData(8)..setFloat64(0, a);
  final bits = b.getInt64(0);
  final exp = (bits >> 52) & 0x7ff;
  if (exp == 2047) {
    return a;
  }
  if (exp == 0) {
    return 4.9406564584124654e-324;
  }
  if (exp - 52 >= 1) {
    b.setInt64(0, (exp - 52) << 52);
  } else {
    b.setInt64(0, 1 << (exp - 1));
  }
  return b.getFloat64(0);
}

/// An element index together with the continuous angle it divides.
///
/// The angle only guides the search for a transition; every transition is
/// confirmed with the exact index function.
class SkyElement {
  const SkyElement(
    this.index,
    this.angle,
    this.divisions, [
    this.offset = 0,
    this.maxSpeed = 0.0,
    this.forwardSpeed = 0.0,
  ]);

  final int Function(double) index;
  final double Function(double) angle;
  final int divisions;
  final int offset;
  final double maxSpeed;
  final double forwardSpeed;
}

/// First double in (lo, hi] where the index differs from [vLo].
///
/// Secant steps narrow the same bracket as bisection. The returned instant
/// is accepted only when the exact index at it differs and the exact index
/// at the preceding double does not.
double _interpolatedChange(SkyElement fn, double lo, double hi, int vLo) {
  final angle = fn.angle;
  final a0 = angle(lo);
  final a1 = angle(hi);
  final direction = _signed(a1 - a0);
  if (direction == 0.0 || !direction.isFinite) {
    return firstChange(fn.index, lo, hi, vLo);
  }
  final base = vLo - fn.offset;
  final double target;
  if (direction > 0) {
    target = (base + 1) * 360.0 / fn.divisions;
  } else {
    target = base * 360.0 / fn.divisions;
  }
  var f0 = _signed(a0 - target);
  var f1 = _signed(a1 - target);
  if ((direction > 0 && !(f0 <= 0.0 && f1 >= 0.0)) ||
      (direction < 0 && !(f0 >= 0.0 && f1 <= 0.0))) {
    return firstChange(fn.index, lo, hi, vLo);
  }
  var x0 = lo;
  var x1 = hi;
  for (var i = 0; i < 12; i++) {
    double x;
    if (f1 != f0) {
      x = x1 - f1 * (x1 - x0) / (f1 - f0);
    } else {
      x = (lo + hi) / 2;
    }
    if (!(lo < x && x < hi)) {
      x = (lo + hi) / 2;
    }
    if (x <= lo || x >= hi) {
      return hi;
    }
    final changed = fn.index(x) != vLo;
    if (changed) {
      hi = x;
    } else {
      lo = x;
    }
    final fx = _signed(angle(x) - target);
    if ((x - x1).abs() <= 2 * _ulp(x) || hi - lo <= 4 * _ulp(x)) {
      if (changed) {
        final prev = nextAfter(x, false);
        if (prev == lo || fn.index(prev) == vLo) {
          return x;
        }
        hi = prev;
      } else {
        final nxt = nextAfter(x, true);
        if (nxt == hi || fn.index(nxt) != vLo) {
          return nxt;
        }
        lo = nxt;
      }
      return firstChange(fn.index, lo, hi, vLo);
    }
    x0 = x1;
    f0 = f1;
    x1 = x;
    f1 = fx;
  }
  return firstChange(fn.index, lo, hi, vLo);
}

/// [(start_jd, value)] of a monotone cyclic index over [a, b].
List<(double, int)> timeline(
        int Function(double) fn, double a, double b, double step) =>
    _timeline(fn, null, a, b, step);

/// [(start_jd, value)] of an element whose angle guides the exact search.
List<(double, int)> elementTimeline(
        SkyElement fn, double a, double b, double step) =>
    _timeline(fn.index, fn, a, b, step);

List<(double, int)> _timeline(int Function(double) fn, SkyElement? element,
    double a, double b, double step) {
  final out = <(double, int)>[(a, fn(a))];
  var lo = a;
  var vLo = out[0].$2;
  var n = 1;
  while (true) {
    if (element != null && element.maxSpeed > 0.0) {
      // Skip grid samples that cannot reach either boundary of the
      // current element, given a conservative upper bound on the
      // element's angular speed. The remaining samples stay on the
      // original grid.
      final base = vLo - element.offset;
      final width = 360.0 / element.divisions;
      final ang = element.angle(lo);
      final dlow = pyMod(ang - base * width, 360);
      final dhigh = pyMod((base + 1) * width - ang, 360);
      if (dlow <= width && dhigh <= width) {
        final safe = lo + pyMin(dlow, dhigh) / element.maxSpeed;
        var m = ((safe - a) / step).truncate();
        while (m > n && a + m * step > safe) {
          m -= 1;
        }
        if (m > n) {
          n = m;
        }
      }
      if (element.forwardSpeed > 0.0 && dhigh <= width) {
        // Always-forward lunar elements: go straight to the grid
        // sample near the predicted next boundary. The jump is
        // limited so the angle cannot pass through a whole cycle;
        // the transition itself is still found exactly.
        var predicted = lo + dhigh / element.forwardSpeed;
        final limit = lo + 90.0 / element.maxSpeed;
        predicted = pyMin(predicted, limit);
        var m = ((predicted - a) / step).ceil();
        while (m > n && a + m * step > limit) {
          m -= 1;
        }
        if (m > n) {
          n = m;
        }
      }
    }
    var hi = a + n * step;
    if (hi > b) {
      hi = b;
    }
    final vHi = fn(hi);
    while (vHi != vLo) {
      final t = element != null
          ? _interpolatedChange(element, lo, hi, vLo)
          : firstChange(fn, lo, hi, vLo);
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

const SkyElement karanaElement =
    SkyElement(karanaNum, _karanaAngle, 60, 1, 32, 12.19);
const SkyElement tithiElement =
    SkyElement(tithiNum, _karanaAngle, 30, 1, 32, 12.19);
const SkyElement padaElement =
    SkyElement(padaIndex, _moonAngle, 108, 0, 32, 13.18);
const SkyElement yogaElement =
    SkyElement(yogaIndex, _yogaAngle, 27, 0, 32, 14.16);

int _sunSignAt(double j) => signOf(j, jme.sun);
int _jupSignAt(double j) => signOf(j, jme.jupiter);
int _sunNakAt(double j) => nakOf(j, jme.sun);
int _jupPadaAt(double j) => padaOf(j, jme.jupiter);

const SkyElement sunSignElement = SkyElement(_sunSignAt, _sunAngle, 12, 0, 2);
const SkyElement jupSignElement = SkyElement(_jupSignAt, _jupAngle, 12, 0, 1);
const SkyElement sunNakElement = SkyElement(_sunNakAt, _sunAngle, 27, 0, 2);
const SkyElement jupPadaElement = SkyElement(_jupPadaAt, _jupAngle, 108, 0, 1);

List<(double, int)> _ascTimeline(double lat, double lon, double a, double b) {
  final cache = <double, double>{};

  double angle(double jd) {
    var v = cache[jd];
    if (v == null) {
      if (cache.length >= 4096) {
        cache.clear();
      }
      v = cache[jd] = ascendant(jd, lat, lon);
    }
    return v;
  }

  int index(double jd) => _segExact(angle(jd), 0, 0, 108);

  return elementTimeline(SkyElement(index, angle, 108), a, b, lagnaStep);
}

typedef Ymd = (int, int, int);

Ymd _localDate(double jd, Object tz) {
  final d = jdUtToDatetime(jd, tz);
  return (d.year, d.month, d.day);
}

/// One sunrise or sunset: (jd, 'rise'|'set', local date).
typedef SunEvent = (double, String, Ymd);

final Map<(Object, double, double, double, Ymd, double), List<SunEvent>>
    _sunEvents = {};
int _sunEngine = -1;

/// Sorted unique sun events for local dates d0 .. d0+days-1.
List<SunEvent> sunEvents(
    Object tz, double lat, double lon, double alt, Ymd d0, int days) {
  final geopos = [lon, lat, alt];
  final seen = <double, SunEvent>{};
  final engine = jme.engineGeneration;
  if (engine != _sunEngine) {
    _sunEvents.clear();
    _sunEngine = engine;
  }
  final zone = tz is PyTzZone ? tz.zone : tz;
  for (var i = 0; i < days; i++) {
    final date = pyDateAddDays(d0, i);
    final start = localMidnightJd(date, tz);
    final key = (zone, lat, lon, alt, date, start);
    var cached = _sunEvents[key];
    if (cached == null) {
      final dayEvents = <SunEvent>[];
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
          dayEvents.add((j, kind, date));
        }
      }
      cached = List<SunEvent>.unmodifiable(dayEvents);
      if (_sunEvents.length >= 4096) {
        _sunEvents.clear();
      }
      _sunEvents[key] = cached;
    }
    for (final event in cached) {
      seen[event.$1] = event;
    }
  }
  final keys = seen.keys.toList()..sort();
  return [for (final k in keys) seen[k]!];
}

/// `get_true_hindu_month(jd)` -> (amanta index, purnimanta index, adhika).
typedef MonthFn = (int, int, bool) Function(double jd);

final Expando<HinduMonthService> _defaultMonths = Expando<HinduMonthService>();

/// nirnay's true Hindu month (the port of get_true_hindu_month).
MonthFn defaultMonthFn() {
  final svc = HinduMonthService(SunService(jme.jmeInstance));
  (int, int, bool) month(double jd) {
    final m = svc.getTrueHinduMonth(jd);
    return (
      m['Amanta_Index'] as int,
      m['Purnimanta_Index'] as int,
      m['Is_Adhika'] == true
    );
  }

  _defaultMonths[month] = svc;
  return month;
}

/// Lunar months already computed: (start, end, Amanta index, adhika).
final List<(double, double, int, bool)> _monthCache = [];
(int, double, double)? _monthMode;
int _monthEngine = -1;

/// (start, (Amanta, Purnimanta, adhika)) for every tithi.
///
/// One month lookup per tithi for a caller-supplied service. The default
/// service is asked once per lunar month; the fortnight decides the
/// Purnimanta index exactly as the service does.
List<(double, (int, int, bool))> monthValues(
    List<(double, int)> tithi, double end,
    [MonthFn? month]) {
  final fn = month ?? defaultMonthFn();
  final svc = _defaultMonths[fn];
  final out = <(double, (int, int, bool))>[];
  for (var i = 0; i < tithi.length; i++) {
    final (jd, t) = tithi[i];
    final nxt = i + 1 < tithi.length ? tithi[i + 1].$1 : end;
    final mid = (jd + nxt) / 2;
    (int, int, bool)? found;
    if (svc != null) {
      final mode = jme.getSidMode();
      final engine = jme.engineGeneration;
      if (mode != _monthMode || engine != _monthEngine) {
        _monthCache.clear();
        _monthMode = mode;
        _monthEngine = engine;
      }
      for (var k = _monthCache.length - 1; k >= 0; k--) {
        final (ms, me, am, adhika) = _monthCache[k];
        if (ms + 0.001 < mid && mid < me - 0.001) {
          // Tithi midpoints are far from the new and full moon,
          // except possibly a partial tithi at either end of a span.
          if (1 <= t && t <= 30 && 0 < i && i < tithi.length - 1) {
            final pm = t <= 15 ? am : (am + 1) % 12;
            found = (am, pm, adhika);
          }
          break;
        }
      }
    }
    if (found == null) {
      if (svc == null) {
        found = fn(mid);
      } else {
        final m = svc.getTrueHinduMonth(mid);
        final am = m['Amanta_Index'] as int;
        final adhika = m['Is_Adhika'] == true;
        found = (am, m['Purnimanta_Index'] as int, adhika);
        final ms = m['Amanta_Start_JD'] as num?;
        final me = m['Amanta_End_JD'] as num?;
        final pm = t <= 15 ? am : (am + 1) % 12;
        if (ms != null &&
            me != null &&
            ms < mid &&
            mid < me &&
            m['Purnimanta_Index'] == pm) {
          if (_monthCache.length >= 256) {
            _monthCache.removeAt(0);
          }
          _monthCache.add((ms.toDouble(), me.toDouble(), am, adhika));
        }
      }
    }
    out.add((jd, found));
  }
  return out;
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
    karana = elementTimeline(karanaElement, a, b, hour);
    pada = elementTimeline(padaElement, a, b, hour);
    yoga = elementTimeline(yogaElement, a, b, hour);
    sunSign = elementTimeline(sunSignElement, a, b, 1);
    jupSign = elementTimeline(jupSignElement, a, b, 1);
    asc = needLagna ? _ascTimeline(latitude, longitude, a, b) : null;
    // supplement: the Sun's nakshatra and Jupiter's pada (navamsha, quarter)
    sunNak = elementTimeline(sunNakElement, a, b, 1);
    jupPada = elementTimeline(jupPadaElement, a, b, 1);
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
    months = monthValues(tithi, pad.$2, month);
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

  /// Data of this sky shared by every activity scanned over it.
  final Map<(double, double?, double?, Ymd), Map<String, Object?>>
      almanacCache = {};
  final Map<(double, String), Map<String, Object?>> scanFacts = {};
  final Map<(double, String), Map<String, Object?>> scanAuto = {};
  final Map<String, List<double>> cutsCache = {};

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
