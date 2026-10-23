/// Port of `astrology/horoscope/relationships.py`: permanent, temporary and
/// compound planetary relationships (BPHS, Saravali, Parashara).
library;

import '../core/constants_data.dart' show parasharaRelationships, signLords;
import '../core/core.dart' show normalize;
import '../core/py_compat.dart';

/// Sign index (0-11) from a longitude.
int signIndex(num lon) => pyInt(pyFloorDiv(normalize(lon.toDouble()), 30));

/// Permanent (Naisargika) relationship: friend, neutral or enemy.
String permanentRelation(String p1, String p2) {
  final rel = parasharaRelationships[p1] ?? const <String, List<String>>{};
  if ((rel['friends'] ?? const <String>[]).contains(p2)) {
    return 'friend';
  }
  if ((rel['neutrals'] ?? const <String>[]).contains(p2)) {
    return 'neutral';
  }
  if ((rel['enemies'] ?? const <String>[]).contains(p2)) {
    return 'enemy';
  }
  return 'neutral';
}

/// Temporary (Tatkalika) relationship: friend or enemy.
String temporaryRelation(String p1, String p2, Map<String, num> planetsLon) {
  final l1 = planetsLon[p1];
  final l2 = planetsLon[p2];
  if (l1 == null || l2 == null) {
    return 'enemy';
  }
  final dist = pyIntMod(signIndex(l2) - signIndex(l1), 12);
  return const {1, 2, 3, 9, 10, 11}.contains(dist) ? 'friend' : 'enemy';
}

/// Compound (Panchadha) relationship.
String compoundRelation(String p1, String p2, Map<String, num> planetsLon) {
  final perm = permanentRelation(p1, p2);
  final temp = temporaryRelation(p1, p2, planetsLon);
  if (perm == 'friend' && temp == 'friend') {
    return 'GreatFriend';
  }
  if (perm == 'enemy' && temp == 'enemy') {
    return 'GreatEnemy';
  }
  if (perm == 'neutral' && temp == 'friend') {
    return 'Friend';
  }
  if (perm == 'neutral' && temp == 'enemy') {
    return 'Enemy';
  }
  return 'Neutral';
}

/// Sign indices (0-11) owned by [planet].
List<int> ownSignsOf(String planet) => [
      for (var i = 0; i < 12; i++)
        if (signLords[i] == planet) i,
    ];

/// How [planet] views [targetPlanet] (permanent relationship). [system] is
/// unused, as in Python.
String getPlanetaryRelationship(
  String planet,
  String targetPlanet, {
  String system = 'parashara',
}) =>
    permanentRelation(planet, targetPlanet);
