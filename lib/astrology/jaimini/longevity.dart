// Port of astrology/jaimini/longevity.py: Brahma, Rudra, Maheshwara and the
// three-pair longevity method.
import '../core/constants_data.dart' show fixedSigns, movableSigns;
import '../core/py_compat.dart';
import '../core/core.dart' show getSign;
import '../utils.dart' show getHouseLord, getSignLord;
import 'engine.dart' show charaKarakas;
import 'strength.dart' show findStrongerSign, getSignOccupants;

/// Brahma graha: the strongest eligible lord of the 6th, 8th or 12th from
/// the stronger of the lagna and the 7th. Saturn, Rahu and Ketu are
/// replaced by Mars, Mercury and Jupiter; planets in odd signs are
/// preferred for men and in even signs for women.
Map<String, String> calculateBrahma(
  Map<String, double> planets,
  double ascLon, {
  String gender = 'Male',
  Map<String, String>? karakas,
}) {
  final k = karakas ?? charaKarakas(planets);

  final sAsc = pyInt(ascLon / 30);
  final s7th = pyIntMod(sAsc + 6, 12);

  final strongerBase = findStrongerSign(sAsc, s7th, planets, k);

  final sIndices = [
    pyIntMod(strongerBase + 5, 12),
    pyIntMod(strongerBase + 7, 12),
    pyIntMod(strongerBase + 11, 12),
  ];

  final candidates = <(String, int, bool)>[];
  for (final s in sIndices) {
    var lord = getSignLord(s);
    if (lord == 'Saturn') {
      lord = 'Mars';
    } else if (lord == 'Rahu') {
      lord = 'Mercury';
    } else if (lord == 'Ketu') {
      lord = 'Jupiter';
    }

    if (lord == null || !planets.containsKey(lord)) {
      continue;
    }

    final pSign = pyInt(planets[lord]! / 30);
    var matchGender = false;
    if (gender == 'Male' && pyIntMod(pSign, 2) == 0) {
      matchGender = true;
    }
    if (gender == 'Female' && pyIntMod(pSign, 2) != 0) {
      matchGender = true;
    }
    candidates.add((lord, pSign, matchGender));
  }

  if (candidates.isEmpty) {
    return {
      'planet': 'None',
      'reasoning': 'No eligible Brahma candidates found after applying '
          'exclusions for Saturn, Rahu, and Ketu.',
    };
  }

  final matchList = [
    for (final c in candidates)
      if (c.$3) c,
  ];
  final pool = matchList.isNotEmpty ? matchList : candidates;

  var bestC = pool[0];
  for (var i = 1; i < pool.length; i++) {
    final c1 = bestC;
    final c2 = pool[i];
    final s1 = c1.$2;
    final s2 = c2.$2;

    final winnerS = findStrongerSign(s1, s2, planets, k);
    if (winnerS == s2) {
      bestC = c2;
    } else if (winnerS == s1) {
      // keep
    } else {
      if (pyMod(planets[c2.$1]!, 30) > pyMod(planets[c1.$1]!, 30)) {
        bestC = c2;
      }
    }
  }

  return {
    'planet': bestC.$1,
    'reasoning': '${bestC.$1} won the Brahma calculation: The strongest '
        'eligible lord of the 6th/8th/12th house evaluated from the stronger '
        'of either the Ascendant or the 7th house.',
  };
}

/// Maheshwara: lord of the 8th from the Atmakaraka, or the 6th lord from
/// the Sun when a node joins the Atmakaraka.
Map<String, String?> calculateMaheshwara(
  Map<String, double> planets, {
  Map<String, String>? karakas,
}) {
  final k = karakas ?? charaKarakas(planets);

  final ak = pyMapGet(k, 'Atmakaraka');
  final akLon = pyMapGet(planets, ak);
  final sAk = pyInt(akLon / 30);

  getSignOccupants(sAk, planets);

  var hasNodes = false;
  for (final node in const ['Rahu', 'Ketu']) {
    if (planets.containsKey(node)) {
      if (pyInt(planets[node]! / 30) == sAk) {
        hasNodes = true;
      }
    }
  }

  if (hasNodes) {
    final sSun = pyInt(pyMapGet(planets, 'Sun') / 30);
    final s6Sun = pyIntMod(sSun + 5, 12);
    final lord = getSignLord(s6Sun);
    return {
      'planet': lord,
      'reasoning': 'Atmakaraka ($ak) is conjunct Rahu/Ketu. According to '
          'Jaimini Sutras, Maheshwara defaults to ${pyStr(lord)}, the 6th '
          'lord from the Sun.',
    };
  }

  final s8Ak = pyIntMod(sAk + 7, 12);
  final maheshwara = getSignLord(s8Ak);

  return {
    'planet': maheshwara,
    'reasoning': '${pyStr(maheshwara)} is Maheshwara because it is the lord '
        'of the 8th house from the Atmakaraka ($ak).',
  };
}

/// Prani Rudra: the stronger of the 2nd and 8th lords from the lagna.
Map<String, String?> calculateRudra(
  Map<String, double> planets,
  double ascLon, {
  Map<String, String>? karakas,
}) {
  final k = karakas ?? charaKarakas(planets);

  final sAsc = pyInt(ascLon / 30);
  final s2 = pyIntMod(sAsc + 1, 12);
  final s8 = pyIntMod(sAsc + 7, 12);

  final l2 = getSignLord(s2);
  final l8 = getSignLord(s8);

  if (!planets.containsKey(l2) || !planets.containsKey(l8)) {
    final res = planets.containsKey(l8) ? l8 : l2;
    return {
      'planet': res,
      'reasoning': 'Only ${pyStr(res)} is a valid planetary entity out of '
          'the 2nd and 8th lords. It becomes the Rudra.',
    };
  }

  final sL2 = getSign(planets[l2]!);
  final sL8 = getSign(planets[l8]!);

  final winnerS = findStrongerSign(sL2, sL8, planets, k);

  if (winnerS == sL2) {
    return {
      'planet': l2,
      'reasoning': '$l2 is the lord of the 2nd house and is mathematically '
          'stronger than the 8th lord $l8 by structural sign strength rules. '
          'Thus it functions as Prani Rudra (Stronger Destroyer).',
    };
  }
  return {
    'planet': l8,
    'reasoning': '$l8 is the lord of the 8th house and is mathematically '
        'stronger than the 2nd lord $l2 by structural sign strength rules. '
        'Thus it functions as Prani Rudra (Stronger Destroyer).',
  };
}

/// Jaimini three-pairs longevity: 'Short', 'Middle' or 'Long'.
Map<String, Object> calculateJaimini3pairLongevity(
  Map<String, double> planets,
  double ascLon,
  double hlLon,
) {
  String getType(int sIdx) {
    if (movableSigns.contains(sIdx)) {
      return 'Movable';
    }
    if (fixedSigns.contains(sIdx)) {
      return 'Fixed';
    }
    return 'Dual';
  }

  String pairIndicator(int s1, int s2) {
    final combo = [getType(s1), getType(s2)]..sort(pyStrCompare);
    final c = combo.join('|');
    return switch (c) {
      'Movable|Movable' => 'Long',
      'Fixed|Movable' => 'Middle',
      'Dual|Movable' => 'Short',
      'Fixed|Fixed' => 'Short',
      'Dual|Fixed' => 'Long',
      'Dual|Dual' => 'Middle',
      _ => 'Middle',
    };
  }

  final ascSign = pyInt(ascLon / 30);
  final l1 = getHouseLord(1, ascSign);
  var l8 = getHouseLord(8, ascSign);
  if (l1 == l8) {
    l8 = getHouseLord(3, ascSign);
  }

  var p1Res = 'Unknown';
  if (planets.containsKey(l1) && planets.containsKey(l8)) {
    p1Res = pairIndicator(pyInt(planets[l1]! / 30), pyInt(planets[l8]! / 30));
  }

  var p2Res = 'Unknown';
  if (planets.containsKey('Moon') && planets.containsKey('Saturn')) {
    p2Res = pairIndicator(
      pyInt(planets['Moon']! / 30),
      pyInt(planets['Saturn']! / 30),
    );
  }

  final p3Res = pairIndicator(ascSign, pyInt(hlLon / 30));

  final results = [p1Res, p2Res, p3Res];
  final counts = {
    for (final key in const ['Short', 'Middle', 'Long'])
      key: results.where((r) => r == key).length,
  };

  // max(counts, key=counts.get): the first key with the largest count.
  var fin = 'Short';
  for (final key in const ['Middle', 'Long']) {
    if (counts[key]! > counts[fin]!) {
      fin = key;
    }
  }

  if (counts.values.every((v) => v == 1)) {
    fin = p3Res;
    final moonH =
        pyIntMod(pyInt(pyMapGet(planets, 'Moon') / 30) - ascSign, 12) + 1;
    if (moonH == 1 || moonH == 7) {
      fin = p2Res;
    }
  }

  return {
    'indications': {
      'LL_8L': p1Res,
      'Moon_Saturn': p2Res,
      'Lagna_HL': p3Res,
    },
    'final_longevity': fin,
  };
}
