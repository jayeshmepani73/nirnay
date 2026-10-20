/// Port of `astronomy/ephemeris.py`.
library;

import '../core/config.dart' as config;
import '../core/constants.dart' show JME_PLANET_IDS, SIDM_MAP;
import '../core/core.dart' show normalize;
import '../core/py_compat.dart';
import '../core/py_tz.dart';
import 'jme_compat.dart' as jme;

/// Python `get_tzinfo`: a fixed offset when a historical LMT offset is
/// configured, otherwise the pytz zone.
Object getTzinfo(Map<String, Object> birth) {
  if (birth.containsKey('utc_offset_seconds')) {
    final offset = pyTimedeltaMicros(
      seconds: (birth['utc_offset_seconds']! as num).toDouble(),
    );
    return (offset, (birth['time_system'] ?? 'LMT') as String);
  }
  return PyTzZone(birth['timezone']! as String);
}

/// Convert a birth-time map to Julian Day in UTC.
(double, int) toJdUtc(Map<String, Object> birth) {
  var localDt = PyDateTime(
    birth['year']! as int,
    birth['month']! as int,
    birth['day']! as int,
    birth['hour']! as int,
    birth['minute']! as int,
    birth['second']! as int,
    pyIntOf(birth['microsecond'] ?? 0),
  );
  final tz = getTzinfo(birth);
  if (tz is PyTzZone) {
    localDt = tz.localize(localDt);
  } else {
    final (offset, name) = tz as (int, String);
    localDt = localDt.withWallOffset(offset, name);
  }
  final utcDt = localDt.toUtc();
  final hourDecimal = utcDt.hour +
      utcDt.minute / 60.0 +
      (utcDt.second + utcDt.microsecond / 1000000.0) / 3600.0;
  return (jme.julday(utcDt.year, utcDt.month, utcDt.day, hourDecimal), 0);
}

/// Python `int(x)` on an int or float value from a map.
int pyIntOf(Object v) => v is int ? v : pyInt(v as double);

void _setAyanamsa(double jd) {
  // USER keeps a fixed degree. Named modes, including True Citra, are computed.
  if (config.AYANAMSA.toUpperCase() == 'USER') {
    jme.setSidMode(jme.SIDM_USER, jd, config.AYANAMSA_DEG);
    return;
  }
  final mode = SIDM_MAP[config.AYANAMSA.toUpperCase()];
  if (mode == null) {
    throw PyValueError('Unknown ayanamsa: ${config.AYANAMSA}');
  }
  jme.setSidMode(mode);
}

Map<String, double> getPlanets(Map<String, Object> birth) {
  final (jd, _) = toJdUtc(birth);
  _setAyanamsa(jd);
  final out = <String, double>{};
  const flags = jme.FLG_JME | jme.FLG_SIDEREAL;
  for (final MapEntry(key: p, value: pid) in JME_PLANET_IDS.entries) {
    final (res, _) = jme.calcUt(jd, pid, flags);
    out[p] = normalize(res[0]);
  }
  out['Ketu'] = normalize(out['Rahu']! + 180);
  return out;
}

/// Longitudes, latitudes and speeds for all planets (Samhita, Graha Yuddha).
(Map<String, double>, Map<String, double>, Map<String, double>)
    getFullOrbitalData(Map<String, Object> birth) {
  final (jd, _) = toJdUtc(birth);
  _setAyanamsa(jd);
  final longs = <String, double>{};
  final lats = <String, double>{};
  final speeds = <String, double>{};
  const flags = jme.FLG_JME | jme.FLG_SIDEREAL;
  for (final MapEntry(key: p, value: pid) in JME_PLANET_IDS.entries) {
    final (res, _) = jme.calcUt(jd, pid, flags);
    longs[p] = normalize(res[0]);
    lats[p] = res[1];
    speeds[p] = res[3];
  }

  // Ketu is Rahu + 180
  longs['Ketu'] = normalize(longs['Rahu']! + 180);
  lats['Ketu'] = -lats['Rahu']!; // Mirror node
  // Ketu and Rahu move together, so the speed is shared.
  speeds['Ketu'] = speeds['Rahu']!;

  return (longs, lats, speeds);
}

double getAscendant(Map<String, Object> birth) {
  final (jd, _) = toJdUtc(birth);
  _setAyanamsa(jd);
  final ayanamsa = jme.getAyanamsaUt(jd, model: jme.SIDM_TRUE_CITRA);
  final (_, ascmc) = jme.houses(
    jd,
    (birth['latitude']! as num).toDouble(),
    (birth['longitude']! as num).toDouble(),
  );
  return normalize(ascmc[0] - ayanamsa);
}

double getJulianDay(Map<String, Object> birth) {
  final (jd, _) = toJdUtc(birth);
  return jd;
}

double getAyanamsa(double jd) {
  _setAyanamsa(jd);
  return jme.getAyanamsaUt(jd, model: jme.SIDM_TRUE_CITRA);
}

double _jdFromDatetime(PyDateTime dt) {
  final u = dt.isAware ? dt.toUtc() : dt;
  return jme.jdFromUtcFields(
    u.year,
    u.month,
    u.day,
    u.hour,
    u.minute,
    u.second,
    u.microsecond,
  );
}

/// Bridge for generic calls (Lal Kitab/Varshphal).
Map<String, double> calculatePlanets(PyDateTime dt, double lat, double lon) {
  final jd = _jdFromDatetime(dt);
  _setAyanamsa(jd);
  final out = <String, double>{};
  const flags = jme.FLG_JME | jme.FLG_SIDEREAL;
  for (final MapEntry(key: p, value: pid) in JME_PLANET_IDS.entries) {
    out[p] = normalize(jme.calcUt(jd, pid, flags).$1[0]);
  }
  out['Ketu'] = normalize(out['Rahu']! + 180);
  return out;
}

/// Bridge for generic calls.
(List<double>, List<double>) calculateHouses(
  PyDateTime dt,
  double lat,
  double lon,
) {
  final jd = _jdFromDatetime(dt);
  _setAyanamsa(jd);
  final ayan = jme.getAyanamsaUt(jd, model: jme.SIDM_TRUE_CITRA);
  final (cusps, ascmc) = jme.houses(jd, lat, lon);
  return (
    [for (final c in cusps) normalize(c - ayan)],
    [for (final a in ascmc) normalize(a - ayan)],
  );
}
