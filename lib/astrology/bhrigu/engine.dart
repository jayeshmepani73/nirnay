/// Bhrigu Samhita engine: permutation (index) keys used to locate charts in
/// Bhrigu Samhita collections, and Bhrigu Chakra Paddhati.
library;

import '../core/constants_data.dart';
import '../core/core.dart';
import '../core/py_compat.dart';

/// Permutation keys for a chart: house keys for all nine planets and for the
/// seven without the nodes, a sign key, and a key grouping planets by sign.
Map<String, String> getBhriguPermutationKeys(
  Map<String, double> planets,
  double ascendant,
) {
  final ascSign = getSign(ascendant);
  final planetHouses = <String, int>{};
  final planetSigns = <String, String>{};

  for (final p in bhriguPlanets) {
    if (!planets.containsKey(p)) {
      continue;
    }
    final sIdx = getSign(planets[p]!);
    planetHouses[p] = getHouseNumFromLagna(sIdx, ascSign);
    planetSigns[p] = zodiacSigns[sIdx];
  }

  String makeHKey(List<String> pList) => [
        for (final p in pList)
          if (planetHouses.containsKey(p)) '$p${planetHouses[p]}',
      ].join('-');

  String makeSKey(List<String> pList) => [
        for (final p in pList)
          if (planetSigns.containsKey(p))
            '$p${planetSigns[p]!.substring(0, 3)}',
      ].join('-');

  final signGroups = {for (var i = 0; i < 12; i++) i: <String>[]};
  for (final p in bhriguPlanets) {
    if (!planets.containsKey(p)) {
      continue;
    }
    signGroups[getSign(planets[p]!)]!.add(p);
  }
  final nandiParts = <String>[];
  for (var sIdx = 0; sIdx < 12; sIdx++) {
    final g = signGroups[sIdx]!;
    if (g.isNotEmpty) {
      final sorted = [...g];
      pyListSortLt<String>(sorted, (x, y) => pyStrCompare(x, y) < 0);
      nandiParts
          .add('${zodiacSigns[sIdx].substring(0, 3)}:${sorted.join(',')}');
    }
  }

  return {
    'house_key_full': makeHKey(bhriguPlanets),
    'house_key_7': makeHKey(bhriguPlanets.sublist(0, 7)),
    'sign_key_full': makeSKey(bhriguPlanets),
    'bhrigu_nandi_key': nandiParts.join('|'),
    'ascendant_sign': zodiacSigns[ascSign],
  };
}

/// Active house and sign by Bhrigu Chakra Paddhati (a twelve-year cycle):
/// active house = (int(age) % 12) + 1.
Map<String, Object> calculateBhriguChakraPaddhati(
  int ascSignIdx,
  double currentAgeYears,
) {
  final ageInt = pyInt(currentAgeYears);
  final cycleIdx = pyIntMod(ageInt, 12);
  final activeSignIdx = pyIntMod(ascSignIdx + cycleIdx, 12);
  return {
    'current_age': currentAgeYears,
    'active_house_number': cycleIdx + 1,
    'active_sign_name': zodiacSigns[activeSignIdx],
    'active_sign_id': activeSignIdx,
    'cycle_number': pyIntFloorDiv(ageInt, 12) + 1,
  };
}
