// Port of astrology/strengths/avasthas.py.

import '../astronomy/sun_times.dart' show getSunriseSunset;
import '../core/constants_data.dart';
import '../core/core.dart' show getHouseNumFromLagna;
import '../core/py_compat.dart';
import '../core/zodiac_division.dart' show nakshatraIndex, zodiacSegment;
import '../horoscope/relationships.dart' show compoundRelation;
import '../utils.dart'
    show checkAspectByPlanet, checkConjunction, getPlanetDignity;

/// Python `a % b` for an int or float left operand.
num _numMod(num a, int b) =>
    a is int ? pyIntMod(a, b) : pyMod(a.toDouble(), b.toDouble());

// -----------------------------------------------------------------------------
// 1. BAALADI AVASTHA (Age)
// -----------------------------------------------------------------------------

/// Baaladi (Age) Avastha: Bala, Kumara, Yuva, Vriddha, Mrityu.
String getBaaladiAvastha(String planet, double lon) {
  final deg = pyMod(lon, 30);
  final signIdx = pyInt(lon / 30);

  var part = pyInt(deg / 6) + 1;
  if (part > 5) {
    part = 5; // Handle exactly 30.0 edge case
  }

  final isOdd = oddSigns.contains(signIdx) || pyIntMod(signIdx + 1, 2) != 0;

  const states = <String>[
    'Bala (Infant)',
    'Kumara (Adolescent)',
    'Yuva (Youth)',
    'Vriddha (Old)',
    'Mrityu (Dead)',
  ];

  final int finalIdx;
  if (!isOdd) {
    finalIdx = 5 - part;
  } else {
    finalIdx = part - 1;
  }

  return pyListIndex(states, finalIdx);
}

// -----------------------------------------------------------------------------
// 2. JAGRADADI AVASTHA (Alertness)
// -----------------------------------------------------------------------------

/// Jagradadi (Alertness) Avastha: Jagrata, Swapna, Nidra.
String getJagradadiAvastha(
  String planet,
  double lon,
  Map<String, double> planets,
) {
  final dignity = getPlanetDignity(planet, lon);

  if (const ['Exalted', 'Moolatrikona', 'Own'].contains(dignity)) {
    return 'Jagrata (Awake)';
  } else if (const ['Friend', 'Neutral'].contains(dignity)) {
    return 'Swapna (Dreaming)';
  } else if (const ['Enemy', 'Debilitated'].contains(dignity)) {
    return 'Nidra (Sleeping)';
  }

  return 'Swapna (Dreaming)'; // Python default fallback, ported as-is.
}

// -----------------------------------------------------------------------------
// 3. SAYANAADI AVASTHA (Activity / Mood)
// -----------------------------------------------------------------------------

/// Python `sayanaadi_remainder` (BPHS ch.45 v.30-32): remainder of
/// (S*P*N + A + G + R) / 12, with 0 taken as 12 (Nidra).
int sayanaadiRemainder(int s, int p, int n, int a, int g, int r) {
  final rem = pyIntMod(s * p * n + a + g + r, 12);
  return rem == 0 ? 12 : rem;
}

/// Python `sayanaadi_ghatis`: Ghatis since sunrise, a part-Ghati counted
/// whole, exact microseconds (1 Ghati = 1440 s); before sunrise counts from
/// the previous sunrise.
int sayanaadiGhatis(PyDateTime birthDt, PyDateTime sunrise) {
  var us = birthDt.differenceMicros(sunrise);
  if (us < 0) {
    us += 86400 * 1000000;
  }
  const ghatiMicros = 1440000000;
  var q = us ~/ ghatiMicros;
  if (us > 0 && us.remainder(ghatiMicros) != 0) {
    q += 1;
  }
  return q;
}

/// The 12 Sayanaadi Avasthas and the sub-state (Drishti, Cheshta,
/// Vicheshta). Returns null for planets outside `PLANET_INDICES` or when
/// the Moon longitude is falsy, as Python does.
Map<String, Object>? getSayanaadiAvastha(
  String planet,
  double lon,
  Map<String, Object> birthData, {
  num nameFirstSyllableValue = 1,
}) {
  if (!planetIndices.containsKey(planet)) {
    return null;
  }

  final s = nakshatraIndex(lon) + 1;
  final p = planetIndices[planet]!;
  final n = pyIntMod(zodiacSegment(lon, 108), 9) + 1;

  final birthPlanets = pyMapGet(birthData, 'planets') as Map<String, double>;
  final moonLon = birthPlanets['Moon'];
  if (moonLon == null || moonLon == 0.0) {
    return null;
  }
  final a = nakshatraIndex(moonLon) + 1;

  final (sunrise, _) = getSunriseSunset(birthData);
  final g = sayanaadiGhatis(pyMapGet(birthData, 'date') as PyDateTime, sunrise);

  final ascLon = pyMapGet(birthData, 'ascendant') as num;
  final r = pyInt(ascLon / 30 + 1);

  final total = s * p * n + a + g + r;
  final remainder = sayanaadiRemainder(s, p, n, a, g, r);

  final primaryState = pyListIndex(sayanaadiAvasthasList, remainder - 1);

  final remSq = remainder * remainder;
  final val2 = remSq + nameFirstSyllableValue;

  final rem2 = _numMod(val2, 12);
  final pConst = planetAddConstants[planet] ?? 0;

  final val3 = rem2 + pConst;

  final rem3 = _numMod(val3, 3);

  final String subState;
  final String subDesc;

  if (rem3 == 1) {
    subState = 'Drishti (Sight)';
    subDesc = 'Giving medium results.';
  } else if (rem3 == 2) {
    subState = 'Cheshta (Vigour)';
    subDesc = 'Giving full results. Extremely intense.';
  } else {
    subState = 'Vicheshta (Deprived)';
    subDesc = 'Giving negligible results.';
  }

  return <String, Object>{
    'primary_id': remainder,
    'primary_name': primaryState,
    'sub_state': subState,
    'description': subDesc,
    'calc_details': <String, int>{
      'S': s,
      'P': p,
      'N': n,
      'A': a,
      'G': g,
      'R': r,
      'Total': total,
      'Rem': remainder,
    },
  };
}

// -----------------------------------------------------------------------------
// WRAPPER
// -----------------------------------------------------------------------------

/// Baaladi, Jagradadi and Sayanaadi for all planets.
Map<String, Map<String, Object?>> calculateAllAvasthas(
  Map<String, Object> birthData,
) {
  final output = <String, Map<String, Object?>>{};

  final planets = pyMapGet(birthData, 'planets') as Map<String, double>;

  for (final p in planetsList) {
    if (!planets.containsKey(p)) {
      continue;
    }
    final lon = planets[p]!;

    final baaladi = getBaaladiAvastha(p, lon);
    final jagradadi = getJagradadiAvastha(p, lon, planets);
    final sayanaadi = getSayanaadiAvastha(p, lon, birthData);

    output[p] = <String, Object?>{
      'Baaladi': baaladi,
      'Jagradadi': jagradadi,
      'Sayanaadi': sayanaadi,
    };
  }

  return output;
}

// -----------------------------------------------------------------------------
// 4. LAJJITADI AVASTHA (BPHS Ch. 45)
// -----------------------------------------------------------------------------

/// Lajjitadi Avasthas; a planet can be in several states at once.
/// [housesMap] is accepted and unused, as in Python.
List<String> getLajjitadiAvasthas(
  String planet,
  double lon,
  Map<String, double> planets,
  double ascLon, {
  Object? housesMap,
}) {
  final states = <String>[];

  final signIdx = pyInt(lon / 30);
  final houseNum = getHouseNumFromLagna(signIdx, pyInt(ascLon / 30));
  final dignity = getPlanetDignity(planet, lon);

  // 1. Lajjita
  if (houseNum == 5) {
    const malefics = ['Sun', 'Saturn', 'Mars', 'Rahu', 'Ketu'];
    var isLajjita = false;
    for (final m in malefics) {
      if (m == planet) {
        continue;
      }
      if (checkConjunction(planet, m, planets)) {
        isLajjita = true;
        break;
      }
    }
    if (isLajjita) {
      states.add('Lajjita (Ashamed)');
    }
  }

  // 2. Garvita
  if (const ['Exalted', 'Moolatrikona'].contains(dignity)) {
    states.add('Garvita (Proud)');
  }

  // 3. Kshudhita
  var isKshudhita = false;
  if (const ['Enemy', 'GreatEnemy', 'Debilitated'].contains(dignity)) {
    isKshudhita = true;
  }

  if (!isKshudhita) {
    if (planet != 'Saturn' && checkConjunction(planet, 'Saturn', planets)) {
      isKshudhita = true;
    }
  }

  if (!isKshudhita) {
    for (final other in planets.keys) {
      if (other == planet) {
        continue;
      }

      final rel = compoundRelation(planet, other, planets);
      final isEnemy = const ['Enemy', 'GreatEnemy'].contains(rel);

      if (checkConjunction(planet, other, planets) && isEnemy) {
        isKshudhita = true;
        break;
      }
      if (checkAspectByPlanet(other, planets, planet, planets) && isEnemy) {
        isKshudhita = true;
        break;
      }
    }
  }

  if (isKshudhita) {
    states.add('Kshudhita (Starved)');
  }

  // 4. Trishita
  const waterySigns = [3, 7, 11];
  if (waterySigns.contains(signIdx)) {
    var receivedMalefic = false;
    var receivedBenefic = false;

    for (final other in planets.keys) {
      if (other == planet) {
        continue;
      }
      if (checkAspectByPlanet(other, planets, planet, planets)) {
        if (naturalMalefics.contains(other)) {
          receivedMalefic = true;
        }
        if (naturalBenefics.contains(other)) {
          receivedBenefic = true;
        }
      }
    }

    if (receivedMalefic && !receivedBenefic) {
      states.add('Trishita (Thirsty)');
    }
  }

  // 5. Mudita
  var isMudita = false;
  if (const [
    'Friend',
    'GreatFriend',
    'Own',
    'Exalted',
    'Moolatrikona',
  ].contains(dignity)) {
    isMudita = true;
  }

  if (!isMudita) {
    if (planet != 'Jupiter' && checkConjunction(planet, 'Jupiter', planets)) {
      isMudita = true;
    }
  }

  if (!isMudita) {
    for (final other in planets.keys) {
      if (other == planet) {
        continue;
      }
      final rel = compoundRelation(planet, other, planets);
      final isFriend = const ['Friend', 'GreatFriend'].contains(rel);

      if (isFriend) {
        if (checkConjunction(planet, other, planets)) {
          isMudita = true;
          break;
        }
        if (checkAspectByPlanet(other, planets, planet, planets)) {
          isMudita = true;
          break;
        }
      }
    }
  }

  if (isMudita) {
    states.add('Mudita (Delighted)');
  }

  // 6. Kshobhita
  var isKshobhita = false;
  final isWithSun = planet != 'Sun' && checkConjunction(planet, 'Sun', planets);

  if (isWithSun) {
    var associatedBadly = false;
    for (final other in planets.keys) {
      if (other == planet) {
        continue;
      }
      final rel = compoundRelation(planet, other, planets);
      final isEnemy = const ['Enemy', 'GreatEnemy'].contains(rel);
      final isMalefic = naturalMalefics.contains(other);

      if (isEnemy || isMalefic) {
        if (checkConjunction(planet, other, planets)) {
          associatedBadly = true;
          break;
        }
        if (checkAspectByPlanet(other, planets, planet, planets)) {
          associatedBadly = true;
          break;
        }
      }
    }

    if (associatedBadly) {
      isKshobhita = true;
    }
  }

  if (isKshobhita) {
    states.add('Kshobhita (Agitated)');
  }

  return states;
}

// -----------------------------------------------------------------------------
// 5. DEEPTADI AVASTHA (BPHS Ch. 45)
// -----------------------------------------------------------------------------

/// Deeptadi Avasthas (9 states).
String getDeeptadiAvastha(
  String planet,
  double lon,
  Map<String, double> planets,
) {
  final dignity = getPlanetDignity(planet, lon);
  if (dignity == 'Exalted') {
    return 'Deepta (Radiant)';
  }
  if (const ['Own', 'Moolatrikona'].contains(dignity)) {
    return 'Svastha (Content)';
  }
  if (dignity == 'GreatFriend') {
    return 'Pramudita (Delighted)';
  }
  if (dignity == 'Friend') {
    return 'Shanta (Peaceful)';
  }
  if (dignity == 'Neutral') {
    return 'Dina (Depressed)';
  }
  if (dignity == 'Enemy') {
    return 'Duhkhita (Miserable)';
  }
  if (const ['GreatEnemy', 'Debilitated'].contains(dignity)) {
    return 'Khala (Wicked)';
  }

  // 9. Kopi (Combust). Python defaults: Sun 0.0, orb 10.0.
  final sunLon = planets['Sun'] ?? 0.0;
  if (planet != 'Sun') {
    var dist = (lon - sunLon).abs();
    if (dist > 180) {
      dist = 360 - dist;
    }
    final orb = combustionOrbs[planet] ?? 10.0;
    if (dist < orb) {
      return 'Kopi (Angry/Combust)';
    }
  }

  // 8. Vikala (With Malefic)
  for (final mal in naturalMalefics) {
    if (mal == planet) {
      continue;
    }
    if (checkConjunction(planet, mal, planets)) {
      return 'Vikala (Impaired)';
    }
  }

  return '$dignity (Generic)';
}

/// Graha Samaya (27 states).
Map<String, Object> calculateGrahaSamaya(
  String planet,
  double lon,
  int signIdx,
  int houseNum,
  num dashaYears,
) {
  final sIdx1 = signIdx + 1;
  final hIdx1 = houseNum;

  final val = (sIdx1 + hIdx1) * 2 * dashaYears;
  final modded = _numMod(val, 27);
  var rem = modded is int ? modded : pyInt(modded as double);
  if (rem == 0) {
    rem = 27;
  }

  final name = pyListIndex(grahaSamayaNames, rem - 1);
  return <String, Object>{
    'samaya_id': rem,
    'name': name,
    'calc': '(($sIdx1+$hIdx1)*2*${pyStrOf(dashaYears)}) % 27',
  };
}
