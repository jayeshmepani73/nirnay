// Port of astrology/nadi/timing.py: dates when a slow planet transits a
// natal degree by conjunction or trine.
import '../astronomy/jme_compat.dart' as jme;
import '../core/config.dart' as config;
import '../core/constants_data.dart' show sidmMap;
import '../core/core.dart' show normalize;
import '../core/py_compat.dart';

double _jdFromDatetime(PyDateTime dt) {
  final u = dt.isAware ? dt.toUtc() : dt;
  return jme.jdFromUtcFields(
      u.year, u.month, u.day, u.hour, u.minute, u.second, u.microsecond);
}

/// Hits of [planetName] on [targetDeg] or its trines, scanned from
/// [startDate] for [yearsToScan] years (one hit per month at most).
List<Map<String, Object?>> findNextTransitHits(
  String planetName,
  num targetDeg,
  PyDateTime startDate, [
  int yearsToScan = 5,
]) {
  final mode = sidmMap[pyUpper(config.ayanamsa)];
  if (mode == null) {
    throw PyValueError('Unknown ayanamsa: ${config.ayanamsa}');
  }
  const flags = jme.flgJme | jme.flgSidereal;
  final previous = jme.getSidMode();
  jme.setSidMode(mode);
  try {
    return _findLocked(planetName, targetDeg, startDate, yearsToScan, flags);
  } finally {
    jme.setSidMode(previous.$1, previous.$2, previous.$3);
  }
}

const _pMap = {
  'Sun': jme.sun,
  'Moon': jme.moon,
  'Mars': jme.mars,
  'Mercury': jme.mercury,
  'Jupiter': jme.jupiter,
  'Venus': jme.venus,
  'Saturn': jme.saturn,
  'Rahu': jme.meanNode,
  'Ketu': jme.meanNode,
};

String _first7(String s) => s.length > 7 ? s.substring(0, 7) : s;

List<Map<String, Object?>> _findLocked(String planetName, num targetDeg,
    PyDateTime startDate, int yearsToScan, int flags) {
  final hits = <Map<String, Object?>>[];
  final pid = _pMap[planetName];
  if (pid == null) {
    return [];
  }
  final targets = [
    targetDeg,
    normalize(targetDeg + 120),
    normalize(targetDeg + 240),
  ];
  final endT = startDate.addMicros(365 * yearsToScan * 86400000000);
  final stepDays =
      const ['Saturn', 'Jupiter', 'Rahu', 'Ketu'].contains(planetName) ? 5 : 1;
  var currentJd = _jdFromDatetime(startDate);
  final endJd = _jdFromDatetime(endT);
  while (currentJd < endJd) {
    final lon = jme.calcUt(currentJd, pid, flags).$1[0];
    for (final tgt in targets) {
      var diff = normalize(lon - tgt).abs();
      if (diff > 180) {
        diff = 360 - diff;
      }
      if (diff < 1.0) {
        final (y, m, d, _) = jme.revjul(currentJd);
        final hitDate = '$y-${m.toString().padLeft(2, '0')}-'
            '${d.toString().padLeft(2, '0')}';
        if (hits.isEmpty || hits.last['date'] != hitDate) {
          if (hits.isEmpty ||
              _first7(hits.last['date']! as String) != _first7(hitDate)) {
            hits.add({
              'planet': planetName,
              'aspect': 'Trine/Conjunct',
              'natal_degree': targetDeg,
              'current_degree': lon,
              'date': hitDate,
            });
          }
        }
      }
    }
    currentJd += stepDays;
  }
  return hits;
}

/// Saturn and Jupiter transit hits over the natal Sun, Moon and Jupiter.
Map<String, Object?> calculateNadiTimings(
    Map<String, Object?> natalPlanets, PyDateTime startDate) {
  final report = <String, Object?>{};
  report['Saturn_Trine_Sun'] = findNextTransitHits(
      'Saturn', pyMapGet(natalPlanets, 'Sun')! as num, startDate);
  report['Jupiter_Trine_Moon'] = findNextTransitHits(
      'Jupiter', pyMapGet(natalPlanets, 'Moon')! as num, startDate);
  report['Saturn_Trine_Jupiter'] = findNextTransitHits(
      'Saturn', pyMapGet(natalPlanets, 'Jupiter')! as num, startDate);
  return report;
}
