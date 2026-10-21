/// Port of `astronomy/sun_service.py`.
library;

import '../core/py_compat.dart';
import '../core/py_tz.dart';
import 'jme_compat.dart' as jme;
import 'service.dart' show pyIntOf;
import 'sun_times.dart' show astimezone, pyDateTimeCompare;

double _geoAltitude(Map<String, Object> b) => pyFloatOf(
      b.containsKey('altitude')
          ? b['altitude']
          : (b.containsKey('elevation') ? b['elevation'] : 0.0),
    );

List<double> _geo(Map<String, Object> b) => [
      pyFloatOf(pyMapGet(b, 'longitude')),
      pyFloatOf(pyMapGet(b, 'latitude')),
      _geoAltitude(b),
    ];

/// Sun Service - Handles high-precision sunrise, sunset, and solar events.
/// Ported 1:1 from PHP panchang-core.
class SunService {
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
      cache
        ..clear()
        ..addEntries(items.sublist(items.length - cacheTrimTo));
    }
  }

  (PyDateTime, PyDateTime) getSunriseSunset(Map<String, Object> birth) {
    final cacheKey = dateLocationCacheKey(birth);
    final cached = sunriseSunsetCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    final jd = _localDateStartJulianDay(birth);
    final geo = _geo(birth);
    final tz = pyMapGet(birth, 'timezone') as String;
    final res = (
      _runRiseTransit(jd, geo, jme.sun, jme.calcRise, tz)!,
      _runRiseTransit(jd, geo, jme.sun, jme.calcSet, tz)!,
    );
    _trimCache(sunriseSunsetCache);
    sunriseSunsetCache[cacheKey] = res;
    return res;
  }

  (PyDateTime?, PyDateTime?) getMoonriseMoonset(Map<String, Object> birth) {
    final cacheKey = dateLocationCacheKey(birth);
    final cached = moonriseMoonsetCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    final dayStart = _localDateStart(birth);
    final jd = _toJulianDay(dayStart);
    final geo = _geo(birth);
    final tz = pyMapGet(birth, 'timezone') as String;
    final moonrise =
        _runRiseTransit(jd, geo, jme.moon, jme.calcRise, tz, strict: false);
    if (moonrise == null ||
        pyDateTimeCompare(
              moonrise,
              dayStart.addMicros(pyTimedeltaMicros(days: 1)),
            ) >=
            0) {
      return (null, null);
    }
    final moonset = _runRiseTransit(
      _toJulianDay(moonrise.addMicros(pyTimedeltaMicros(seconds: 1))),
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

  Map<String, PyDateTime> getSolarTransits(Map<String, Object> birth) {
    final jd = _localDateStartJulianDay(birth);
    final geo = _geo(birth);
    final tz = pyMapGet(birth, 'timezone') as String;
    return {
      'solar_noon': _runRiseTransit(jd, geo, jme.sun, jme.calcMtransit, tz)!,
      'solar_midnight':
          _runRiseTransit(jd, geo, jme.sun, jme.calcItransit, tz)!,
    };
  }

  Map<String, Map<String, PyDateTime>> getTwilightTimes(
    Map<String, Object> birth,
  ) {
    final jd = _localDateStartJulianDay(birth);
    final geo = _geo(birth);
    PyDateTime run(int flag) => _runRiseTransit(
          jd,
          geo,
          jme.sun,
          flag,
          pyMapGet(birth, 'timezone') as String,
        )!;
    return {
      'civil': {
        'dawn': run(jme.calcRise | jme.bitCivilTwilight),
        'dusk': run(jme.calcSet | jme.bitCivilTwilight),
      },
      'nautical': {
        'dawn': run(jme.calcRise | jme.bitNauticTwilight),
        'dusk': run(jme.calcSet | jme.bitNauticTwilight),
      },
      'astronomical': {
        'dawn': run(jme.calcRise | jme.bitAstroTwilight),
        'dusk': run(jme.calcSet | jme.bitAstroTwilight),
      },
    };
  }

  PyDateTime getBirthDatetime(Map<String, Object> birth) {
    final dt = PyDateTime(
      pyIntOf(pyMapGet(birth, 'year')),
      pyIntOf(pyMapGet(birth, 'month')),
      pyIntOf(pyMapGet(birth, 'day')),
      pyIntOf(pyMapGet(birth, 'hour')),
      pyIntOf(pyMapGet(birth, 'minute')),
      pyIntOf(pyMapGet(birth, 'second')),
    );
    return PyTzZone(pyMapGet(birth, 'timezone') as String).localize(dt);
  }

  bool _within(PyDateTime sr, PyDateTime t, PyDateTime ss) =>
      pyDateTimeCompare(sr, t) <= 0 && pyDateTimeCompare(t, ss) < 0;

  bool isDayBirth(Map<String, Object> birth) {
    final (sr, ss) = getSunriseSunset(birth);
    return _within(sr, getBirthDatetime(birth), ss);
  }

  (double, PyDateTime, bool) getIntervalAndStart(Map<String, Object> birth) {
    final (sr, ss) = getSunriseSunset(birth);
    final isDay = _within(sr, getBirthDatetime(birth), ss);
    if (isDay) {
      return (pyTotalSeconds(ss.differenceMicros(sr)), sr, true);
    }
    final (nextSr, _) = getSunriseSunset({
      ...birth,
      'day': _localDateStart(birth).addMicros(pyTimedeltaMicros(days: 1)).day,
    });
    return (pyTotalSeconds(nextSr.differenceMicros(ss)), ss, false);
  }

  PyDateTime jdToDatetimePublic(double jd, String tz) => _jdToDatetime(jd, tz);

  double toJulianDay(PyDateTime dt) => _toJulianDay(dt);

  double _localDateStartJulianDay(Map<String, Object> b) =>
      _toJulianDay(_localDateStart(b));

  PyDateTime _localDateStart(Map<String, Object> b) =>
      PyTzZone(pyMapGet(b, 'timezone') as String).localize(
        PyDateTime(
          pyIntOf(pyMapGet(b, 'year')),
          pyIntOf(pyMapGet(b, 'month')),
          pyIntOf(pyMapGet(b, 'day')),
        ),
      );

  double _toJulianDay(PyDateTime dt) {
    final u = dt.toUtc();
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
    final (ret, tret) = jme.riseTrans(
      jd,
      body,
      flag,
      geo,
      atpress: 1013.25,
      attemp: 15,
      flags: riseTransFlags,
    );
    if (ret < 0) {
      if (!strict) {
        return null;
      }
      throw jme.JmeRuntimeError('jme_rise_trans failed with code $ret');
    }
    return _jdToDatetime(tret[0], tz);
  }

  PyDateTime _jdToDatetime(double jd, String tz) {
    final (y, m, d, h, mi, sDec) = jme.jdToUtc(jd);
    final s = pyInt(sDec);
    final micro = pyInt((sDec - pyInt(sDec)) * 1e6);
    return astimezone(
      PyDateTime(y, m, d, h, mi, s, micro, 0, 'UTC'),
      PyTzZone(tz),
    );
  }

  String dateLocationCacheKey(Map<String, Object> b) => [
        for (final k in ['year', 'month', 'day', 'timezone'])
          pyStrOf(b[k] ?? ''),
        for (final k in ['latitude', 'longitude'])
          pyFormatF(pyFloatOf(b[k] ?? 0), 6),
      ].join('|');
}
