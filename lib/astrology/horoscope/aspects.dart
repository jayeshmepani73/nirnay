/// Port of `astrology/horoscope/aspects.py`: Parashara graha drishti, Jaimini
/// rashi drishti and Western (KP) aspects. Based on BPHS Ch. 26.
library;

import '../core/constants.dart'
    show aspectRules, dualSigns, fixedSigns, kpAspects, movableSigns;
import '../core/core.dart' show getAngularDistance, getSign;
import '../core/py_compat.dart';

const grahaDrishtiRules = aspectRules;
const westernAspects = kpAspects;

/// Node graha drishti. Default "none": Varahamihira and Bhattotpala do not
/// treat Rahu as a graha, so no aspect is stated (BJ 2.13 lists the seven
/// only). Options: "7_only"; "5_7_9" (popular; attributed to Parashara,
/// unverified); "jyotistattva_full" (Jyotistattva via Vachaspatyam and
/// Shabdakalpadruma: full on 5, 7, 9, 12). Rashi drishti always includes
/// nodes.
String nodeGrahaDrishti = 'none';
bool ketuFollowsRahu = true;
const Map<String, List<int>> _nodeModes = {
  'none': [],
  '7_only': [7],
  '5_7_9': [5, 7, 9],
  'jyotistattva_full': [5, 7, 9, 12],
};
const List<String> _nodes = ['Rahu', 'Ketu'];

List<int> _nodeHouses(String planet, [String? nodeMode, bool? ketuAspects]) {
  final mode = nodeMode ?? nodeGrahaDrishti;
  if (!_nodeModes.containsKey(mode)) {
    throw PyValueError('node_mode ${pyReprStr(mode)}');
  }
  final kf = ketuAspects ?? ketuFollowsRahu;
  if (planet == 'Ketu' && !kf) {
    return [];
  }
  return List<int>.of(_nodeModes[mode]!);
}

/// Houses (1-based) a planet aspects via graha drishti. Nodes follow
/// [nodeMode] or [nodeGrahaDrishti].
List<int> getGrahaDrishtiHouses(
  String planet, [
  String? nodeMode,
  bool? ketuAspects,
]) {
  if (_nodes.contains(planet)) {
    return _nodeHouses(planet, nodeMode, ketuAspects);
  }
  return grahaDrishtiRules[planet] ?? const [7];
}

/// Planets aspecting a house via Parashara graha drishti.
List<String> getAspectsToHouse(
  int houseNum,
  int ascSignIdx,
  Map<String, double> planets, [
  String? nodeMode,
]) {
  final targetSign = pyIntMod(ascSignIdx + houseNum - 1, 12);
  final aspectingPlanets = <String>[];

  for (final MapEntry(key: p, value: lon) in planets.entries) {
    if (!grahaDrishtiRules.containsKey(p)) {
      continue;
    }
    final pSign = getSign(lon);
    final count = pyIntMod(targetSign - pSign, 12) + 1;
    if (getGrahaDrishtiHouses(p, nodeMode).contains(count)) {
      aspectingPlanets.add(p);
    }
  }

  return aspectingPlanets;
}

/// Planets aspecting the target planet via Parashara graha drishti.
List<String> getAspectsToPlanet(
  String targetPlanet,
  Map<String, double> planets, [
  String? nodeMode,
]) {
  if (!planets.containsKey(targetPlanet)) {
    return [];
  }

  final targetSign = getSign(planets[targetPlanet]!);
  final aspecting = <String>[];

  for (final MapEntry(key: p, value: lon) in planets.entries) {
    if (p == targetPlanet) {
      continue;
    }
    if (!grahaDrishtiRules.containsKey(p)) {
      continue;
    }
    final pSign = getSign(lon);
    final count = pyIntMod(targetSign - pSign, 12) + 1;
    if (getGrahaDrishtiHouses(p, nodeMode).contains(count)) {
      aspecting.add(p);
    }
  }

  return aspecting;
}

/// P1 aspects P2 and P2 aspects P1.
bool hasMutualAspect(
    String p1Name, String p2Name, Map<String, double> planets) {
  if (!planets.containsKey(p1Name) || !planets.containsKey(p2Name)) {
    return false;
  }

  final p1AspectsP2 = getAspectsToPlanet(p2Name, planets).contains(p1Name);
  final p2AspectsP1 = getAspectsToPlanet(p1Name, planets).contains(p2Name);

  return p1AspectsP2 && p2AspectsP1;
}

/// Whether [aspector] (in [planets]) aspects [targetPlanet] (in [allPlanets]).
bool checkAspectByPlanet(
  String aspector,
  Map<String, double> planets,
  String targetPlanet,
  Map<String, double> allPlanets,
) {
  if (!planets.containsKey(aspector) || !allPlanets.containsKey(targetPlanet)) {
    return false;
  }
  if (aspector == targetPlanet) {
    return false;
  }

  final aspectingList = getAspectsToPlanet(targetPlanet, {
    ...planets,
    ...allPlanets,
  });
  return aspectingList.contains(aspector);
}

// =============================================================================
// RASHI DRISHTI (Sign-based Aspects - Jaimini)
// =============================================================================

/// Signs aspected by a sign (Jaimini rashi drishti): movable aspect fixed
/// except adjacent, fixed aspect movable except adjacent, dual aspect the
/// other duals.
List<int> getRashiAspects(int signIdx) {
  if (movableSigns.contains(signIdx)) {
    return [
      for (final x in fixedSigns)
        if (![
          pyIntMod(signIdx + 1, 12),
          pyIntMod(signIdx - 1, 12),
        ].contains(x))
          x,
    ];
  }
  if (fixedSigns.contains(signIdx)) {
    return [
      for (final x in movableSigns)
        if (![
          pyIntMod(signIdx + 1, 12),
          pyIntMod(signIdx - 1, 12),
        ].contains(x))
          x,
    ];
  }
  return [
    for (final x in dualSigns)
      if (x != signIdx) x,
  ];
}

// =============================================================================
// WESTERN ASPECTS (KP System)
// =============================================================================

/// (aspect name, orb) if within [maxOrb], else (null, null).
(String?, num?) getWesternAspectType(double diff, [double maxOrb = 8.0]) {
  String? closestAspect;
  var minDev = double.infinity;

  for (final MapEntry(key: name, value: angle) in westernAspects.entries) {
    final dev = (diff - angle).abs();
    if (dev < minDev) {
      minDev = dev;
      closestAspect = name;
    }
  }

  if (minDev <= maxOrb) {
    return (closestAspect, minDev);
  }

  return (null, null);
}

/// Western-style aspects between planets.
List<Map<String, Object?>> calculateWesternAspects(
  Map<String, double> planets, [
  double maxOrb = 6.0,
]) {
  final aspects = <Map<String, Object?>>[];
  final planetNames = planets.keys.toList()..sort(pyStrCompare);

  for (final p1 in planetNames) {
    final lon1 = planets[p1]!;
    for (final p2 in planetNames) {
      if (p1 == p2) {
        continue;
      }
      final lon2 = planets[p2]!;

      final diff = getAngularDistance(lon1, lon2);
      final (name, orb) = getWesternAspectType(diff, maxOrb);

      if (name != null && name.isNotEmpty) {
        aspects.add({'Planet': p1, 'Type': name, 'Target': p2, 'Orb': orb});
      }
    }
  }

  return aspects;
}
