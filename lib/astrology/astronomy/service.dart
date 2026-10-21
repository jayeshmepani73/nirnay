/// Port of `astronomy/service.py`.
library;

import '../core/constants.dart' show combustionOrbs, combustionOrbsRetro;
import '../core/core.dart' show minimalAngularSeparation, normalize;
import '../core/py_compat.dart';
import '../core/py_tz.dart';
import 'jme_compat.dart' as jme;

/// Python `int(x)` for the numeric and text values a birth map carries.
int pyIntOf(Object v) {
  if (v is bool) {
    return v ? 1 : 0;
  }
  if (v is int) {
    return v;
  }
  if (v is double) {
    return pyInt(v);
  }
  if (v is String) {
    final s = pyAsciiDigits(pyStrip(v));
    if (RegExp(r'^[+-]?[0-9]+(_[0-9]+)*$').hasMatch(s)) {
      return int.parse(s.replaceAll('_', ''));
    }
    throw PyValueError(
      'invalid literal for int() with base 10: ${pyReprStr(v)}',
    );
  }
  throw PyTypeError(
    'int() argument must be a string, a bytes-like object or a real number, '
    "not '${v.runtimeType}'",
  );
}

/// Python `str(x)` for the values a birth map carries.
String pyStrOf(Object v) {
  if (v is bool) {
    return v ? 'True' : 'False';
  }
  if (v is double) {
    return pyReprFloat(v);
  }
  return '$v';
}

/// Astronomy Service - Provides astronomical calculations using JME.
/// Ported 1:1 from PHP panchang-core.
class AstronomyService {
  static const int cacheMax = 2000;
  static const int cacheTrimTo = 1000;

  Map<String, double> julianDayCache = {};
  Map<String, Map<String, double>> planetLongitudeCache = {};
  Map<String, Map<String, Map<String, Object?>>> planetaryStateCache = {};
  Map<String, double> ascendantCache = {};
  Map<String, double> ayanamsaCache = {};

  void clearCaches() {
    julianDayCache = {};
    planetLongitudeCache = {};
    planetaryStateCache = {};
    ascendantCache = {};
    ayanamsaCache = {};
  }

  void _trimCache<V>(Map<String, V> cache) {
    if (cache.length >= cacheMax) {
      final items = cache.entries.toList();
      cache
        ..clear()
        ..addEntries(items.sublist(items.length - cacheTrimTo));
    }
  }

  double toJulianDayUtc(Map<String, Object> birth) {
    final cacheKey = birthCacheKey(birth);
    final cached = julianDayCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    var localDt = PyDateTime(
      pyIntOf(pyMapGet(birth, 'year')),
      pyIntOf(pyMapGet(birth, 'month')),
      pyIntOf(pyMapGet(birth, 'day')),
      pyIntOf(pyMapGet(birth, 'hour')),
      pyIntOf(pyMapGet(birth, 'minute')),
      pyIntOf(pyMapGet(birth, 'second')),
    );
    final tz = PyTzZone(pyMapGet(birth, 'timezone') as String);
    localDt = tz.localize(localDt);
    final utcDt = localDt.toUtc();
    final h = utcDt.hour +
        utcDt.minute / 60.0 +
        (utcDt.second + utcDt.microsecond / 1e6) / 3600.0;
    final jd = jme.julday(utcDt.year, utcDt.month, utcDt.day, h);
    _trimCache(julianDayCache);
    julianDayCache[cacheKey] = jd;
    return jd;
  }

  void setAyanamsa(double jd) {
    jme.setSidMode(jme.sidmTrueCitra);
  }

  Map<String, double> getPlanets(Map<String, Object> birth) {
    final cacheKey = birthCacheKey(birth);
    final cached = planetLongitudeCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    final jd = toJulianDayUtc(birth);
    setAyanamsa(jd);
    const flags = jme.flgJme | jme.flgSidereal;
    const m = {
      'Sun': jme.sun,
      'Moon': jme.moon,
      'Mars': jme.mars,
      'Mercury': jme.mercury,
      'Jupiter': jme.jupiter,
      'Venus': jme.venus,
      'Saturn': jme.saturn,
      'Rahu': jme.meanNode,
    };
    final out = <String, double>{
      for (final MapEntry(key: name, value: pid) in m.entries)
        name: normalize(jme.calcUt(jd, pid, flags).$1[0]),
    };
    out['Ketu'] = normalize(out['Rahu']! + 180.0);
    _trimCache(planetLongitudeCache);
    planetLongitudeCache[cacheKey] = out;
    return out;
  }

  Map<String, Map<String, Object?>> getPlanetaryStates(
    Map<String, Object> birth, {
    String nodeMode = 'mean',
    double stationTolerance = 1e-6,
  }) {
    final cacheKey = '${birthCacheKey(birth)}|node=${nodeMode.toUpperCase()}'
        '|tol=${pyFormatG(stationTolerance, 12)}';
    final cached = planetaryStateCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    final jd = toJulianDayUtc(birth);
    setAyanamsa(jd);
    const flags = jme.flgJme | jme.flgSidereal | jme.flgSpeed;
    final rId = nodeMode.toUpperCase() == 'TRUE' ? jme.trueNode : jme.meanNode;
    final m = {
      'Sun': jme.sun,
      'Moon': jme.moon,
      'Mars': jme.mars,
      'Mercury': jme.mercury,
      'Jupiter': jme.jupiter,
      'Venus': jme.venus,
      'Saturn': jme.saturn,
      'Rahu': rId,
    };
    final sunLon = normalize(jme.calcUt(jd, jme.sun, flags).$1[0]);

    final states = <String, Map<String, Object?>>{};
    for (final MapEntry(key: name, value: pid) in m.entries) {
      final (res, _) = jme.calcUt(jd, pid, flags);
      final lon = normalize(res[0]);
      final speed = res[3];
      final isRetro = name != 'Moon' &&
          ((name == 'Rahu' && nodeMode.toUpperCase() == 'MEAN') || speed < 0.0);
      final sep = minimalAngularSeparation(lon, sunLon);
      final orb = name != 'Sun'
          ? (isRetro && combustionOrbsRetro.containsKey(name)
              ? combustionOrbsRetro[name]
              : combustionOrbs[name])
          : null;
      var isCombust = false;
      // Python truthiness of a float orb: non-zero (NaN is truthy).
      if (!['Sun', 'Rahu'].contains(name) && orb != null && orb != 0.0) {
        isCombust =
            !(['Mars', 'Jupiter', 'Saturn'].contains(name) && isRetro) &&
                sep <= orb;
      }
      states[name] = {
        'lon': lon,
        'speed_deg_per_day': speed,
        'is_retrograde': isRetro,
        'is_stationary': speed.abs() <= stationTolerance,
        'is_combust': isCombust,
        'separation_from_sun': sep,
        'orb_used': orb,
      };
    }
    final rahu = states['Rahu']!;
    states['Ketu'] = {
      'lon': normalize((rahu['lon']! as double) + 180.0),
      'speed_deg_per_day': rahu['speed_deg_per_day'],
      'is_retrograde': rahu['is_retrograde'],
      'is_stationary': rahu['is_stationary'],
      'is_combust': false,
      'separation_from_sun': minimalAngularSeparation(
        normalize((rahu['lon']! as double) + 180.0),
        sunLon,
      ),
      'orb_used': null,
    };
    _trimCache(planetaryStateCache);
    planetaryStateCache[cacheKey] = states;
    return states;
  }

  double getAscendant(Map<String, Object> birth) {
    final cacheKey = birthCacheKey(birth);
    final cached = ascendantCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    final jd = toJulianDayUtc(birth);
    setAyanamsa(jd);
    final ayan = getAyanamsa(jd);
    final (_, ascmc) = jme.houses(
      jd,
      pyFloatOf(pyMapGet(birth, 'latitude')),
      pyFloatOf(pyMapGet(birth, 'longitude')),
    );
    final asc = normalize(ascmc[0] - ayan);
    _trimCache(ascendantCache);
    ascendantCache[cacheKey] = asc;
    return asc;
  }

  double getAyanamsa(double jd) {
    setAyanamsa(jd);
    final cacheKey = pyFormatG(jd, 17);
    final cached = ayanamsaCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    final ayan = jme.getAyanamsaUt(jd, model: jme.sidmTrueCitra);
    _trimCache(ayanamsaCache);
    ayanamsaCache[cacheKey] = ayan;
    return ayan;
  }

  String birthCacheKey(Map<String, Object> b) => [
        for (final k in [
          'year',
          'month',
          'day',
          'hour',
          'minute',
          'second',
          'timezone',
        ])
          pyStrOf(b[k] ?? ''),
        for (final k in ['latitude', 'longitude'])
          pyFormatF(pyFloatOf(b[k] ?? 0), 12),
      ].join('|');
}
