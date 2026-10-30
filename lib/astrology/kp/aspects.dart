/// KP aspects: planet-to-planet and planet-to-cusp western aspects.
library;

import '../core/core.dart';
import '../core/py_compat.dart';
import '../horoscope/aspects.dart';

/// The aspect name and orb when within [maxOrb]; delegates to
/// [getWesternAspectType].
(String?, num?) getAspectType(double diff, [double maxOrb = 8.0]) =>
    getWesternAspectType(diff, maxOrb);

List<String> _sortedKeys(Map<String, double> m) {
  final k = m.keys.toList();
  pyListSortLt<String>(k, (x, y) => pyStrCompare(x, y) < 0);
  return k;
}

/// Aspects between every ordered pair of planets, sorted by planet name.
List<Map<String, Object?>> calculatePlanetaryAspects(
  Map<String, double> planets, [
  double maxOrb = 6.0,
]) {
  final aspects = <Map<String, Object?>>[];
  final names = _sortedKeys(planets);
  for (final p1 in names) {
    final lon1 = planets[p1]!;
    for (final p2 in names) {
      if (p1 == p2) {
        continue;
      }
      final diff = getAngularDistance(lon1, planets[p2]!);
      final (name, orb) = getAspectType(diff, maxOrb);
      if (name != null && name.isNotEmpty) {
        aspects.add({'Planet': p1, 'Type': name, 'Target': p2, 'Orb': orb});
      }
    }
  }
  return aspects;
}

/// Aspects from each planet to each house cusp (houses numbered from 1).
List<Map<String, Object?>> calculateHouseAspects(
  List<double> cusps,
  Map<String, double> planets, [
  double maxOrb = 6.0,
]) {
  final aspects = <Map<String, Object?>>[];
  for (final p in _sortedKeys(planets)) {
    final lonP = planets[p]!;
    for (var i = 0; i < cusps.length; i++) {
      final diff = getAngularDistance(lonP, cusps[i]);
      final (name, orb) = getAspectType(diff, maxOrb);
      if (name != null && name.isNotEmpty) {
        aspects.add({'Planet': p, 'Type': name, 'House': i + 1, 'Orb': orb});
      }
    }
  }
  return aspects;
}
