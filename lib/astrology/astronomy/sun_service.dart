/// Port of `astronomy/sun_service.py` (the pytz-datetime sun/moon rise
/// service used by `astronomy/eclipse_service.py`).
library;

import '../core/py_compat.dart';
import '../core/py_tz.dart';
import 'jme_compat.dart' as jme;

/// `SunService`.
class SunService {
  SunService();

  static const int riseTransFlags = jme.flgTruePosition;
  static const int cacheMax = 2000;
  static const int cacheTrimTo = 1000;

  Map<String, (PyDateTime, PyDateTime)> sunriseSunsetCache = {};
  Map<String, (PyDateTime?, PyDateTime?)> moonriseMoonsetCache = {};

  void clearCaches() {
    sunriseSunsetCache = {};
    moonriseMoonsetCache = {};
  }

  void _trimCache<V>(Map<String, V> cache) {
    if (cache.length >= cacheMax) {
      final items = cache.entries.toList();
      cache.clear();
      cache.addEntries(items.sublist(items.length - cacheTrimTo));
    }
  }

  static List<double> _geo(Map<String, Object?> birth) => [
        pyFloatOf(birth['longitude']),
        pyFloatOf(birth['latitude']),
        pyFloatOf(birth.containsKey('altitude')
            ? birth['altitude']!
            : (birth.containsKey('elevation') ? birth['elevation']! : 0.0)),
      ];

  (PyDateTime, PyDateTime) getSunriseSunset(Map<String, Object?> birth) {
    final cacheKey = _dateLocationCacheKey(birth);
    final hit = sunriseSunsetCache[cacheKey];
    if (hit != null) {
      return hit;
    }
    final jd = _localDateStartJulianDay(birth);
    final geo = _geo(birth);
    final tz = birth['timezone']! as String;
    final res = (
      _runRiseTransit(jd, geo, jme.sun, jme.calcRise, tz)!,
      _runRiseTransit(jd, geo, jme.sun, jme.calcSet, tz)!,
    );
    _trimCache(sunriseSunsetCache);
    sunriseSunsetCache[cacheKey] = res;
    return res;
  }

  (PyDateTime?, PyDateTime?) getMoonriseMoonset(Map<String, Object?> birth) {
    final cacheKey = _dateLocationCacheKey(birth);
    if (moonriseMoonsetCache.containsKey(cacheKey)) {
      return moonriseMoonsetCache[cacheKey]!;
    }
    final dayStart = _localDateStart(birth);
    final jd = _toJulianDay(dayStart);
    final geo = _geo(birth);
    final tz = birth['timezone']! as String;
    final moonrise =
        _runRiseTransit(jd, geo, jme.moon, jme.calcRise, tz, strict: false);
    // Python: `if not moonrise or moonrise >= day_start + 1 day` - the
    // uncached early return is kept.
    if (moonrise == null ||
        moonrise.compareTo(dayStart.addMicros(86400000000)) >= 0) {
      return (null, null);
    }
    final moonset = _runRiseTransit(
      _toJulianDay(moonrise.addMicros(1000000)),
      geo,
      jme.moon,
      jme.calcSet,
      tz,
      strict: false,
    );
    final res = (moonrise, moonset);
    _trimCache(moonriseMoonsetCache);
    moonriseMoonsetCache[cacheKey] = res;
    return res;
  }

  Map<String, PyDateTime?> getSolarTransits(Map<String, Object?> birth) {
    final jd = _localDateStartJulianDay(birth);
    final geo = _geo(birth);
    final tz = birth['timezone']! as String;
    return {
      'solar_noon': _runRiseTransit(jd, geo, jme.sun, jme.calcMtransit, tz),
      'solar_midnight': _runRiseTransit(jd, geo, jme.sun, jme.calcItransit, tz),
    };
  }

  Map<String, Map<String, PyDateTime?>> getTwilightTimes(
      Map<String, Object?> birth) {
    final jd = _localDateStartJulianDay(birth);
    final geo = _geo(birth);
    final tz = birth['timezone']! as String;
    Map<String, PyDateTime?> pair(int bit) => {
          'dawn': _runRiseTransit(jd, geo, jme.sun, jme.calcRise | bit, tz),
          'dusk': _runRiseTransit(jd, geo, jme.sun, jme.calcSet | bit, tz),
        };
    return {
      'civil': pair(jme.bitCivilTwilight),
      'nautical': pair(jme.bitNauticTwilight),
      'astronomical': pair(jme.bitAstroTwilight),
    };
  }

  PyDateTime getBirthDatetime(Map<String, Object?> birth) {
    final dt = PyDateTime(
      pyIntAny(birth['year']),
      pyIntAny(birth['month']),
      pyIntAny(birth['day']),
      pyIntAny(birth['hour']),
      pyIntAny(birth['minute']),
      pyIntAny(birth['second']),
    );
    return PyTzZone(birth['timezone']! as String).localize(dt);
  }

  bool isDayBirth(Map<String, Object?> birth) {
    final (sr, ss) = getSunriseSunset(birth);
    final b = getBirthDatetime(birth);
    return sr.compareTo(b) <= 0 && b.compareTo(ss) < 0;
  }

  (double, PyDateTime, bool) getIntervalAndStart(Map<String, Object?> birth) {
    final (sr, ss) = getSunriseSunset(birth);
    final b = getBirthDatetime(birth);
    final isDay = sr.compareTo(b) <= 0 && b.compareTo(ss) < 0;
    if (isDay) {
      return (pyTotalSeconds(ss.differenceMicros(sr)), sr, true);
    }
    // Python quirk: only `day` is replaced (month/year kept).
    final (nextSr, _) = getSunriseSunset({
      ...birth,
      'day': _localDateStart(birth).addMicros(86400000000).day,
    });
    return (pyTotalSeconds(nextSr.differenceMicros(ss)), ss, false);
  }

  PyDateTime jdToDatetimePublic(double jd, String tz) => jdToDatetime(jd, tz);

  double toJulianDayPublic(PyDateTime dt) => _toJulianDay(dt);

  double _localDateStartJulianDay(Map<String, Object?> b) =>
      _toJulianDay(_localDateStart(b));

  PyDateTime _localDateStart(Map<String, Object?> b) =>
      PyTzZone(b['timezone']! as String).localize(PyDateTime(
          pyIntAny(b['year']), pyIntAny(b['month']), pyIntAny(b['day'])));

  double _toJulianDay(PyDateTime dt) {
    final u = dt.astimezoneUtc();
    final h =
        u.hour + u.minute / 60.0 + (u.second + u.microsecond / 1e6) / 3600.0;
    return jme.julday(u.year, u.month, u.day, h);
  }

  PyDateTime? _runRiseTransit(
    double jd,
    List<double> geo,
    int body,
    int flag,
    String tz, {
    bool strict = true,
  }) {
    final (ret, tret) = jme.riseTrans(jd, body, flag, geo,
        atpress: 1013.25, attemp: 15, flags: riseTransFlags);
    if (ret < 0) {
      if (!strict) {
        return null;
      }
      throw jme.JmeRuntimeError('jme_rise_trans failed with code $ret');
    }
    return jdToDatetime(tret[0], tz);
  }

  /// `_jd_to_datetime`.
  PyDateTime jdToDatetime(double jd, String tz) {
    final (y, m, d, h, mi, sDec) = jme.jdToUtc(jd);
    final s = pyInt(sDec);
    final micro = pyInt((sDec - s) * 1e6);
    final utc = PyDateTime(y, m, d, h, mi, s, micro, 0, 'UTC');
    return PyTzZone(tz).fromUtcMicros(utc.utcMicros);
  }

  String _dateLocationCacheKey(Map<String, Object?> b) => [
        for (final k in const ['year', 'month', 'day', 'timezone'])
          pyStr(b.containsKey(k) ? b[k] : ''),
        for (final k in const ['latitude', 'longitude'])
          pyFormatF(pyFloatOf(b.containsKey(k) ? b[k]! : 0), 6),
      ].join('|');
}
