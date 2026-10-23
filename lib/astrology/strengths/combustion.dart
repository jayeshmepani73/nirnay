/// Port of `astrology/strengths/combustion.py`: combustion (Astangata)
/// detection (Surya-Siddhanta, BPHS).
library;

import '../core/constants_data.dart' show combustionOrbs, combustionOrbsRetro;
import '../core/core.dart' show normalize;
import '../core/py_compat.dart';

/// Python `x % 360`, which stays an `int` for an `int`.
num _normalize(num x) => x is int ? pyIntMod(x, 360) : normalize(x.toDouble());

/// Shortest arc between two longitudes (0-180). Python's `min(d, 360.0 - d)`
/// keeps an `int` d when it is not larger.
num minimalAngularSeparation(num a, num b) {
  final na = _normalize(a);
  final nb = _normalize(b);
  final d = na is int && nb is int
      ? (na - nb).abs()
      : (na.toDouble() - nb.toDouble()).abs();
  final other = 360.0 - d.toDouble();
  return other < d ? other : d;
}

/// Python returns the tuple `(is_combust, separation, orb_used)`.
List<Object> isCombust(
  String planet,
  num planetLon,
  num sunLon, {
  bool isRetrograde = false,
}) {
  if (planet == 'Sun') {
    return [false, 0.0, 0.0];
  }
  final sep = minimalAngularSeparation(planetLon, sunLon);
  final orb = isRetrograde && combustionOrbsRetro.containsKey(planet)
      ? combustionOrbsRetro[planet]
      : combustionOrbs[planet];
  if (orb == null) {
    return [false, sep, 0.0];
  }
  if (const {'Mars', 'Jupiter', 'Saturn'}.contains(planet) && isRetrograde) {
    return [false, sep, orb];
  }
  return [sep <= orb, sep, orb];
}

bool checkCombustionSimple(String planet, num planetLon, num sunLon) =>
    isCombust(planet, planetLon, sunLon)[0] as bool;

double? getCombustionOrb(String planet, {bool isRetrograde = false}) =>
    isRetrograde && combustionOrbsRetro.containsKey(planet)
        ? combustionOrbsRetro[planet]
        : combustionOrbs[planet];

Map<String, Map<String, Object>> getAllCombustPlanets(
  Map<String, num> planets, [
  Map<String, bool>? retrogradeStates,
]) {
  final sunLon = planets['Sun'];
  if (sunLon == null) {
    return {};
  }
  final results = <String, Map<String, Object>>{};
  planets.forEach((planet, lon) {
    if (planet == 'Sun') {
      return;
    }
    final isRetro = retrogradeStates != null &&
        retrogradeStates.isNotEmpty &&
        (retrogradeStates[planet] ?? false);
    final r = isCombust(planet, lon, sunLon, isRetrograde: isRetro);
    results[planet] = {
      'is_combust': r[0],
      'separation': r[1],
      'orb_used': r[2],
      'is_retrograde': isRetro,
    };
  });
  return results;
}
