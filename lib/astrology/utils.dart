/// Port of `astrology/utils.py`.
library;

import 'core/constants.dart'
    show
        APOKLIMA_HOUSES,
        BPHS_FUNCTIONAL_NATURE,
        CONJUNCTION_ORB_STRICT,
        DEBILITATION_SIGNS,
        DUAL_SIGNS,
        DUSTHANA_HOUSES,
        ENEMY_HOUSES,
        EXALTATION_SIGNS,
        FIXED_SIGNS,
        JAIMINI_RASHI_ASPECTS,
        KENDRA_HOUSES,
        MARAKA_HOUSES,
        MOOLATRIKONA_RANGES,
        MOVABLE_SIGNS,
        NAKSHATRA_LORDS,
        PANAPARA_HOUSES,
        PARASHARA_RELATIONSHIPS,
        RAHU_KETU_DIGNITIES_BPHS,
        SIGN_LORDS,
        TAJIKA_DEEPTAMSHA,
        TAJIKA_SPEED_ORDER,
        TRIKONA_HOUSES,
        TRISHADAYA_HOUSES,
        UPACHAYA_HOUSES;
import 'core/core.dart' show getSign, normalize;
import 'core/core.dart' as core show getSignLon;
import 'core/enums.dart' show Nakshatra;
import 'core/py_compat.dart';
import 'core/zodiac_division.dart';
import 'horoscope/aspects.dart' show getAspectsToPlanet;
import 'horoscope/divisional.dart' show divisional;
import 'panchanga/electional_evaluator.dart' show ElectionalEvaluator;
import 'panchanga/kala_nirnaya.dart' show KalaNirnayaEngine;

export 'core/core.dart' show getHouseNumFromLagna;

typedef PyDict = Map<String, Object?>;

/// Python `get_degree_in_sign` (alias of `core.get_sign_lon`).
double getDegreeInSign(double lon) => core.getSignLon(lon);

// -----------------------------------------------------------------------------
// RESTORED LOGIC FUNCTIONS
// -----------------------------------------------------------------------------

/// How PLANET views TARGET_PLANET: 'friend', 'neutral', 'enemy' or null.
String? getPlanetaryRelationship(
  String planet,
  String targetPlanet, [
  String system = 'parashara',
]) {
  if (system.toLowerCase() == 'parashara') {
    final relations = PARASHARA_RELATIONSHIPS[planet] ?? const {};
    if ((relations['friends'] ?? const []).contains(targetPlanet)) {
      return 'friend';
    }
    if ((relations['neutrals'] ?? const []).contains(targetPlanet)) {
      return 'neutral';
    }
    if ((relations['enemies'] ?? const []).contains(targetPlanet)) {
      return 'enemy';
    }
  }
  return null;
}

/// Strict BPHS-only sign-quality classifier for Nodes.
String getNodeSignQualityBphs(
  String node,
  int signIdx, {
  bool useSomeSages = false,
}) {
  if (!RAHU_KETU_DIGNITIES_BPHS.containsKey(node)) {
    return 'Neutral/Unspecified';
  }

  final d = RAHU_KETU_DIGNITIES_BPHS[node]!;

  if (signIdx == pyMapGet(d, 'exaltation_sign')) {
    return 'Exalted';
  }

  if (signIdx == pyMapGet(d, 'moolatrikona_sign')) {
    return 'Moolatrikona';
  }

  if ((pyMapGet(d, 'own_signs') as List).contains(signIdx)) {
    return 'Own';
  }

  if (useSomeSages &&
      (pyMapGet(d, 'alt_own_signs_some_sages') as List).contains(signIdx)) {
    return 'Own (Some Sages)';
  }

  if (signIdx == pyMapGet(d, 'debilitation_sign_inferred')) {
    return 'Debilitated';
  }

  return 'Neutral/Unspecified';
}

/// Planet in an enemy sign (does PLANET view the sign's lord as an enemy?).
/// Nodes have no Ch. 3 relationships, so they are never in an enemy sign.
bool isEnemySign(String planet, int signIdx, [String text = 'BPHS']) {
  if (internalIsNode(planet)) {
    return false;
  }

  final hostName = SIGN_LORDS[signIdx];
  if (hostName == null || hostName.isEmpty) {
    return false;
  }

  // Check if PLANET views HOST as Enemy
  final relation = getPlanetaryRelationship(planet, hostName);
  return relation == 'enemy';
}

bool isEnemyHouse(int houseNum) => ENEMY_HOUSES.contains(houseNum);

/// True if the condition allows a yoga (not in enemy sign/house).
bool checkYogaCondition(
  String planet,
  int signIdx,
  int houseNum, [
  String text = 'BPHS',
]) {
  if (isEnemySign(planet, signIdx, text) || isEnemyHouse(houseNum)) {
    return false;
  }
  return true;
}

bool internalIsNode(String planet) => ['Rahu', 'Ketu'].contains(planet);

/// 'own', or how the sign's lord (host) views the planet (guest).
String? getSignRelationshipForPlanet(
  String planet,
  int signIdx, [
  String system = 'parashara',
]) {
  final signLord = SIGN_LORDS[signIdx];
  if (signLord == null || signLord.isEmpty) {
    return null;
  }

  // Check if it's the planet's own sign
  final ownedSigns = [
    for (final MapEntry(key: s, value: lord) in SIGN_LORDS.entries)
      if (lord == planet) s,
  ];
  if (ownedSigns.contains(signIdx)) {
    return 'own';
  }

  // Host-centric: a sign is an enemy sign when its lord treats the guest as
  // an enemy.
  return getPlanetaryRelationship(signLord, planet, system);
}

// -----------------------------------------------------------------------------
// HOUSE CLASSIFICATIONS (14 TYPES)
// -----------------------------------------------------------------------------

/// Kendra (Angular): 1, 4, 7, 10.
bool checkKendra(int houseNum) => KENDRA_HOUSES.contains(houseNum);

/// Trikona (Trinal): 1, 5, 9.
bool checkTrikona(int houseNum) => TRIKONA_HOUSES.contains(houseNum);

/// Panapara (Succedent): 2, 5, 8, 11.
bool checkPanapara(int houseNum) => PANAPARA_HOUSES.contains(houseNum);

/// Apoklima (Cadent): 3, 6, 9, 12.
bool checkApoklima(int houseNum) => APOKLIMA_HOUSES.contains(houseNum);

/// Dusthana: 6, 8, 12.
bool checkDusthana(int houseNum) => DUSTHANA_HOUSES.contains(houseNum);

/// Trik: 6, 8, 12. Same as Dusthana.
bool checkTrik(int houseNum) => DUSTHANA_HOUSES.contains(houseNum);

/// Upachaya (Growth): 3, 6, 10, 11.
bool checkUpachaya(int houseNum) => UPACHAYA_HOUSES.contains(houseNum);

/// Trishadaya: 3, 6, 11.
bool checkTrishadaya(int houseNum) => TRISHADAYA_HOUSES.contains(houseNum);

/// Maraka (Killer): 2, 7.
bool checkMaraka(int houseNum) => MARAKA_HOUSES.contains(houseNum);

/// Badhaka sthana: movable lagna 11th, fixed 9th, dual 7th.
bool checkBadhaka(int houseNum, int lagnaSignIdx) {
  if (checkCharaRashi(lagnaSignIdx)) {
    return houseNum == 11;
  } else if (checkSthiraRashi(lagnaSignIdx)) {
    return houseNum == 9;
  } else if (checkDwiswabhavaRashi(lagnaSignIdx)) {
    return houseNum == 7;
  }
  return false;
}

/// Chara (Movable) Signs: Aries, Cancer, Libra, Capricorn (0, 3, 6, 9).
bool checkCharaRashi(int signIdx) => MOVABLE_SIGNS.contains(signIdx);

const checkCardinal = checkCharaRashi; // Alias
const checkMovable = checkCharaRashi; // Alias for engine

/// Sthira (Fixed) Signs: Taurus, Leo, Scorpio, Aquarius (1, 4, 7, 10).
bool checkSthiraRashi(int signIdx) => FIXED_SIGNS.contains(signIdx);

const checkFixed = checkSthiraRashi; // Alias

/// Dwiswabhava (Dual) Signs: Gemini, Virgo, Sagittarius, Pisces (2, 5, 8, 11).
bool checkDwiswabhavaRashi(int signIdx) => DUAL_SIGNS.contains(signIdx);

const checkMutable = checkDwiswabhavaRashi; // Alias
const checkDual = checkDwiswabhavaRashi; // Alias for engine

/// 'Dharma', 'Artha', 'Kama', 'Moksha' or null.
String? checkPurushartha(int houseNum) {
  if ([1, 5, 9].contains(houseNum)) {
    return 'Dharma';
  }
  if ([2, 6, 10].contains(houseNum)) {
    return 'Artha';
  }
  if ([3, 7, 11].contains(houseNum)) {
    return 'Kama';
  }
  if ([4, 8, 12].contains(houseNum)) {
    return 'Moksha';
  }
  return null;
}

// -----------------------------------------------------------------------------
// CORE HELPERS
// -----------------------------------------------------------------------------

String? getSignLord(int signIdx) => SIGN_LORDS[signIdx];

/// Nakshatra index (0-26) for a longitude.
int getNakshatra(double lon) => nakshatraIndex(lon);

/// Lord of the nakshatra for a longitude (Nadi).
String? getNakshatraLord(double lon) {
  final idx = getNakshatra(lon);
  if (0 <= idx && idx < 27) {
    return NAKSHATRA_LORDS[idx];
  }
  return null;
}

num _get0(Map<String, double> m, String k) => m[k] ?? 0;
double _d(num v) => v.toDouble();

/// Dispositor by system: parashari sign lord; jaimini with Scorpio and
/// Aquarius co-lordship resolution (BPHS Ch 46); nadi nakshatra lord.
String? getDispositor(
  String planetName,
  Map<String, double> planets, [
  String system = 'parashari',
]) {
  if (!planets.containsKey(planetName)) {
    return null;
  }
  final lon = planets[planetName]!;

  if (system == 'nadi') {
    return getNakshatraLord(lon);
  }

  if (system == 'jaimini') {
    final sign = getSign(lon);

    int getSignOccupancyCount(int targetSign, Map<String, double> allPlanets) {
      var count = 0;
      for (final pLon in allPlanets.values) {
        if (getSign(pLon) == targetSign) {
          count += 1;
        }
      }
      return count;
    }

    String resolveLord(
      String p1,
      String p2,
      int signIdx,
      Map<String, double> allPlanets,
    ) {
      // 1. Occupancy: If one is in the sign itself, it is stronger
      final s1 = getSign(_d(_get0(allPlanets, p1)));
      final s2 = getSign(_d(_get0(allPlanets, p2)));

      if (s1 == signIdx && s2 != signIdx) {
        return p1;
      }
      if (s2 == signIdx && s1 != signIdx) {
        return p2;
      }

      // 2. Number of Planets: Lord in sign with more planets is stronger
      final count1 = getSignOccupancyCount(s1, allPlanets);
      final count2 = getSignOccupancyCount(s2, allPlanets);
      if (count1 > count2) {
        return p1;
      }
      if (count2 > count1) {
        return p2;
      }

      // 3. Degrees: Higher degree planet wins (Standard Jaimini)
      final d1 = _pyModNum(_get0(allPlanets, p1), 30);
      final d2 = _pyModNum(_get0(allPlanets, p2), 30);

      return d1 >= d2 ? p1 : p2;
    }

    if (sign == 7) {
      // Scorpio (Mars vs Ketu)
      return resolveLord('Mars', 'Ketu', 7, planets);
    }

    if (sign == 10) {
      // Aquarius (Saturn vs Rahu)
      return resolveLord('Saturn', 'Rahu', 10, planets);
    }

    return getSignLord(sign);
  }

  // Default Parashari
  final sign = getSign(lon);
  return getSignLord(sign);
}

num _pyModNum(num a, int b) => a is int ? pyIntMod(a, b) : pyMod(_d(a), _d(b));

/// Sign dignity: Exalted, Moolatrikona, Own, Debilitated, Friend, Enemy,
/// Neutral. Retrograde motion does not change sign dignity.
String getPlanetDignity(String planet, double lon, {bool isRetro = false}) {
  final sign = getSign(lon);

  // 1. Exaltation
  final exSign = EXALTATION_SIGNS[planet];
  if (exSign != null && sign == exSign) {
    return 'Exalted';
  }

  // 2. Debilitation
  final debSign = DEBILITATION_SIGNS[planet];
  if (debSign != null && sign == debSign) {
    return 'Debilitated';
  }

  // 3. Moolatrikona
  if (getMoolatrikonaStatus(planet, lon)) {
    return 'Moolatrikona';
  }

  // 4. Own Sign
  final owned = [
    for (final MapEntry(key: s, value: lord) in SIGN_LORDS.entries)
      if (lord == planet) s,
  ];
  if (owned.contains(sign)) {
    return 'Own';
  }

  // 5. Relationship (Friend/Enemy/Neutral)
  final rel = getSignRelationshipForPlanet(planet, sign);
  if (rel == 'friend') {
    return 'Friend';
  }
  if (rel == 'enemy') {
    return 'Enemy';
  }

  return 'Neutral';
}

/// Two planets conjunct: same sign, or within [orbDeg] (strict: 8°).
bool isConjunct(
  String planet1,
  String planet2,
  Map<String, double> planets, {
  num? orbDeg,
  bool strict = false,
}) {
  if (!planets.containsKey(planet1) || !planets.containsKey(planet2)) {
    return false;
  }

  var orb = orbDeg;
  if (strict && orb == null) {
    orb = CONJUNCTION_ORB_STRICT;
  }

  if (orb == null) {
    return getSign(planets[planet1]!) == getSign(planets[planet2]!);
  } else {
    var diff = normalize(planets[planet1]! - planets[planet2]!).abs();
    if (diff > 180) {
      diff = 360 - diff;
    }
    return diff <= orb;
  }
}

List<String> getPlanetInHouse(
  int houseNum,
  int ascSign,
  Map<String, double> planets,
) {
  final targetSign = pyIntMod(ascSign + (houseNum - 1), 12);
  final found = <String>[];
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    if (getSign(lon) == targetSign) {
      found.add(p);
    }
  }
  return found;
}

/// Whether a planet is in its Moolatrikona range.
bool getMoolatrikonaStatus(String planetName, double lon) {
  if (!MOOLATRIKONA_RANGES.containsKey(planetName)) {
    return false;
  }

  final (mtSign, start, end) = MOOLATRIKONA_RANGES[planetName]!;
  final currSign = getSign(lon);
  final currDeg = getDegreeInSign(lon);

  if (currSign == mtSign) {
    if (start <= currDeg && currDeg <= end) {
      return true;
    }
  }
  return false;
}

/// Functional nature per BPHS Ch. 34; nodes are Neutral.
String getFunctionalNature(String planetName, int ascSignIdx) {
  if (['Rahu', 'Ketu'].contains(planetName)) {
    return 'Neutral';
  }

  return (BPHS_FUNCTIONAL_NATURE[ascSignIdx] ?? const {})[planetName] ??
      'Neutral';
}

// -----------------------------------------------------------------------------
// ADVANCED UTILS: DISPOSITOR CHAINS
// -----------------------------------------------------------------------------

/// Dispositor chain with loop detection.
PyDict getDispositorChain(
  String startPlanet,
  Map<String, double> planets, [
  String system = 'parashari',
]) {
  final chain = <PyDict>[];
  final visitedMap = <String, int>{};

  var curr = startPlanet;

  while (true) {
    if (!planets.containsKey(curr)) {
      return {
        'type': 'Broken',
        'chain': chain,
        'final_lord': null,
        'loop_planets': null,
      };
    }

    final currLon = planets[curr]!;
    final dignity = getPlanetDignity(curr, currLon);

    final node = <String, Object?>{'planet': curr, 'dignity': dignity};

    // 1. Check Loop (if curr seen before)
    if (visitedMap.containsKey(curr)) {
      final startIndex = visitedMap[curr]!;
      final loopPartNodes = chain.sublist(startIndex);
      final loopPlanets = [for (final x in loopPartNodes) x['planet']];

      return {
        'type': loopPlanets.length == 2 ? 'Parivartana' : 'Loop',
        'chain': chain,
        'final_lord': null,
        'loop_planets': loopPlanets,
      };
    }

    // Add to history
    visitedMap[curr] = chain.length;
    chain.add(node);

    // 2. Determine next dispositor
    final disp = getDispositor(curr, planets, system);

    if (disp == null || disp.isEmpty) {
      return {
        'type': 'Broken',
        'chain': chain,
        'final_lord': null,
        'loop_planets': null,
      };
    }

    // 3. Own sign termination
    if (disp == curr) {
      return {
        'type': chain.length == 1 ? 'Own' : 'Final',
        'chain': chain,
        'final_lord': curr,
        'loop_planets': null,
      };
    }

    curr = disp;

    if (chain.length > 15) {
      // Safety break
      return {
        'type': 'Infinite',
        'chain': chain,
        'final_lord': null,
        'loop_planets': null,
      };
    }
  }
}

// -----------------------------------------------------------------------------
// MISSING HELPERS FOR FULL COVERAGE
// -----------------------------------------------------------------------------

/// Planet ruling the sign of a house.
String? getHouseLord(int houseNum, int ascSign) {
  final targetSign = pyIntMod(ascSign + houseNum - 1, 12);
  return getSignLord(targetSign);
}

/// Signs aspected by a sign (Jaimini rashi drishti table).
List<int> getRashiAspects(int signIdx) =>
    JAIMINI_RASHI_ASPECTS[signIdx] ?? const <int>[];

/// Same sign in D1 and D9.
bool isVargottama(
  String planetName,
  Map<String, double> d1Planets,
  Map<String, double> d9Planets,
) {
  if (!d1Planets.containsKey(planetName) ||
      !d9Planets.containsKey(planetName)) {
    return false;
  }

  final d1Sign = getSign(d1Planets[planetName]!);
  final d9Sign = getSign(d9Planets[planetName]!);

  return d1Sign == d9Sign;
}

/// Navamsa sign index (0-11) via `divisional(lon, 9)`.
int getNavamsaSign(double lon) {
  final (s, _) = divisional(lon, 9);
  return s;
}

const checkConjunction = isConjunct;

/// Whether [sourcePlanet] aspects [targetPlanet] (positions from
/// [planetsSource]).
bool checkAspectByPlanet(
  String sourcePlanet,
  Map<String, double> planetsSource,
  String targetPlanet,
  Map<String, double> planetsTarget,
) {
  final aspectingList = getAspectsToPlanet(targetPlanet, planetsSource);
  return aspectingList.contains(sourcePlanet);
}

// -----------------------------------------------------------------------------
// NADI / BHRIGU SPECIFIC HELPERS
// -----------------------------------------------------------------------------

/// Same element (1-5-9 trine group).
bool checkNadiTrineConnection(
  String planet1,
  String planet2,
  Map<String, double> planets,
) {
  if (!planets.containsKey(planet1) || !planets.containsKey(planet2)) {
    return false;
  }

  final s1 = getSign(planets[planet1]!);
  final s2 = getSign(planets[planet2]!);

  return pyIntMod(s1, 4) == pyIntMod(s2, 4);
}

/// Opposition (1-7 axis).
bool checkNadiOpposition(
  String planet1,
  String planet2,
  Map<String, double> planets,
) {
  if (!planets.containsKey(planet1) || !planets.containsKey(planet2)) {
    return false;
  }

  final s1 = getSign(planets[planet1]!);
  final s2 = getSign(planets[planet2]!);

  return pyIntMod(s1 - s2, 12) == 6;
}

// -----------------------------------------------------------------------------
// TAJIKA / VARSHAPHALA SPECIFIC HELPERS
// -----------------------------------------------------------------------------

/// Tajika aspect: 'Conjunction', 'Friendly', 'Hostile' or 'Neutral'.
String getTajikaAspect(double lon1, double lon2) {
  final s1 = pyInt(pyFloorDiv(lon1, 30));
  final s2 = pyInt(pyFloorDiv(lon2, 30));

  final dist = pyIntMod(s2 - s1, 12) + 1;

  if (dist == 1) {
    return 'Conjunction';
  }
  if ([5, 9, 3, 11].contains(dist)) {
    return 'Friendly';
  } else if ([7, 4, 10].contains(dist)) {
    return 'Hostile';
  } else if ([2, 12, 6, 8].contains(dist)) {
    return 'Neutral';
  }
  return 'Neutral';
}

/// (within mean deeptamsha orb, angular difference).
(bool, double) checkTajikaOrb(
  String p1Name,
  double p1Lon,
  String p2Name,
  double p2Lon,
) {
  final orb1 = TAJIKA_DEEPTAMSHA[p1Name] ?? 0.0;
  final orb2 = TAJIKA_DEEPTAMSHA[p2Name] ?? 0.0;
  final meanOrb = (orb1 + orb2) / 2.0;

  var diff = (p1Lon - p2Lon).abs();
  if (diff > 180) {
    diff = 360 - diff;
  }

  return (diff <= meanOrb, diff);
}

/// (degree difference within mean deeptamsha, mean orb).
(bool, double) checkTajikaOrbDiff(
  String p1Name,
  String p2Name,
  double degDiff,
) {
  final orb1 = TAJIKA_DEEPTAMSHA[p1Name] ?? 0.0;
  final orb2 = TAJIKA_DEEPTAMSHA[p2Name] ?? 0.0;
  final meanOrb = (orb1 + orb2) / 2.0;
  return (degDiff <= meanOrb, meanOrb);
}

/// Faster planet by Mo > Me > Ve > Su > Ma > Ju > Sa; p1 when either is
/// not in the order.
String getFasterPlanet(String p1, String p2) {
  final idx1 = TAJIKA_SPEED_ORDER.indexOf(p1);
  final idx2 = TAJIKA_SPEED_ORDER.indexOf(p2);
  if (idx1 < 0 || idx2 < 0) {
    return p1; // Default if one is Node/Unknown
  }
  return idx1 < idx2 ? p1 : p2;
}

/// Ithasala (application): aspect, faster behind slower, within orb.
(bool, String?) checkIthasala(
  String p1,
  String p2,
  Map<String, double?> planetsLon,
) {
  final lon1 = planetsLon[p1];
  final lon2 = planetsLon[p2];

  if (lon1 == null || lon2 == null) {
    return (false, null);
  }

  final faster = getFasterPlanet(p1, p2);
  final slower = faster == p1 ? p2 : p1;

  final fLon = faster == p1 ? lon1 : lon2;
  final sLon = faster == p1 ? lon2 : lon1;

  // 1. Check Aspect
  final aspect = getTajikaAspect(fLon, sLon);
  if (aspect == 'Neutral') {
    return (false, null);
  }

  // 2. Degree difference; application needs fast < slow.
  final fDeg = pyMod(fLon, 30);
  final sDeg = pyMod(sLon, 30);

  if (fDeg >= sDeg) {
    return (false, null);
  }

  final diff = sDeg - fDeg;

  // 3. Check Orb
  final (inOrb, _) = checkTajikaOrbDiff(faster, slower, diff);

  if (inOrb) {
    return (true, aspect);
  }

  return (false, null);
}

/// Isharafa/Eshapha (separation): within orb, fast > slow.
(bool, String?) checkEshapha(
  String p1,
  String p2,
  Map<String, double?> planetsLon,
) {
  final lon1 = planetsLon[p1];
  final lon2 = planetsLon[p2];

  if (lon1 == null || lon2 == null) {
    return (false, null);
  }

  final faster = getFasterPlanet(p1, p2);
  final slower = faster == p1 ? p2 : p1;

  final fLon = faster == p1 ? lon1 : lon2;
  final sLon = faster == p1 ? lon2 : lon1;

  // 1. Check Aspect
  final aspect = getTajikaAspect(fLon, sLon);
  if (aspect == 'Neutral') {
    return (false, null);
  }

  // 2. Check Degree Relation
  final fDeg = pyMod(fLon, 30);
  final sDeg = pyMod(sLon, 30);

  // Separation: Fast > Slow
  if (fDeg <= sDeg) {
    return (false, null);
  }

  final diff = fDeg - sDeg;

  // 3. Check Orb
  final (inOrb, _) = checkTajikaOrbDiff(faster, slower, diff);

  if (inOrb) {
    return (true, aspect);
  }

  return (false, null);
}

// -----------------------------------------------------------------------------
// PANCHANGA & ELECTIONAL UTILS
// -----------------------------------------------------------------------------

/// Moorthy classification for transits.
PyDict calculateTransitMoorthy(String nakName) {
  final normalized = nakName.replaceAll(' ', '').toLowerCase();
  var nakNum = 1;
  for (final nak in Nakshatra.values) {
    if (nak.name_.toLowerCase() == normalized) {
      nakNum = nak.value + 1;
      break;
    }
  }
  const mapping = {
    1: ('Suvarna', 'Excellent', 4),
    2: ('Rajata', 'Good', 3),
    3: ('Tamra', 'Mixed', 2),
    0: ('Lauha', 'Challenging', 1),
  };
  final (name, qual, score) = mapping[pyIntMod(nakNum, 4)]!;
  return {'moorthy': name, 'quality': qual, 'score': score};
}

/// Panchaka validation logic.
PyDict calculatePanchakaDosha(int tithi, int vara, int nak, int lagna) {
  final vNum = vara + 1;
  final total = tithi + vNum + nak + lagna;
  final remainder = pyIntMod(total, 9);
  final info = pyMapGet(ElectionalEvaluator.PANCHAKA_TYPES, remainder);
  final hasDosha = [1, 2, 4, 6, 8].contains(remainder);
  return {
    'sum': total,
    'remainder': remainder,
    'panchaka_name': pyMapGet(info, 'name'),
    'has_dosha': hasDosha,
    'is_panchaka_rahita': !hasDosha,
    'severity': pyMapGet(info, 'severity'),
  };
}

PyDict calculateDagdhaTithi(int tithiNum, int moonSignIdx) {
  final isDagdha =
      (ElectionalEvaluator.DAGDHA_TITHI_MAP[moonSignIdx] ?? const [])
          .contains(tithiNum);
  return {
    'is_dagdha': isDagdha,
    'has_dosha': isDagdha,
    'severity': isDagdha ? 'high' : 'none',
  };
}

PyDict calculateBhadraStatus(int moonSignIdx) {
  var abode = 'unknown';
  if (pyMapGet(ElectionalEvaluator.BHADRA_ABODES, 'earth')
      .contains(moonSignIdx)) {
    abode = 'Earth';
  } else if (pyMapGet(
    ElectionalEvaluator.BHADRA_ABODES,
    'heaven',
  ).contains(moonSignIdx)) {
    abode = 'Heaven';
  } else if (pyMapGet(
    ElectionalEvaluator.BHADRA_ABODES,
    'underworld',
  ).contains(moonSignIdx)) {
    abode = 'Underworld';
  }
  return {'abode_name': abode, 'is_auspicious': abode != 'Earth'};
}

/// Shuddha/Viddha/Kshaya tithi resolution.
PyDict determineViddhaTithi(
  int tNum,
  double startJd,
  double endJd,
  double sr1,
  double sr2,
  double prevEndJd,
) {
  final atSr1 = startJd <= sr1 && sr1 < endJd;
  final atSr2 = startJd <= sr2 && sr2 < endJd;
  final pierced = prevEndJd > sr1;
  String status;
  double obsJd;
  if (atSr1 && !pierced) {
    (status, obsJd) = ('Shuddha', sr1);
  } else if (atSr1) {
    (status, obsJd) = ('Viddha', atSr2 ? sr2 : sr1);
  } else if (atSr2) {
    (status, obsJd) = ('Shuddha', sr2);
  } else {
    (status, obsJd) = ('Kshaya', sr2);
  }
  return {'status': status, 'observance_jd': obsJd};
}

/// Ekadashi fasting day by tradition and vedha.
PyDict determineEkadashi(
  double eStart,
  double eEnd,
  double dEnd,
  double dvStart,
  double sr,
  double nsr, {
  String tradition = 'Vaishnava',
  double? previousSunriseJd,
  double? dvadashiEndJd,
  double? thirdSunriseJd,
  double? dashamiStartJd,
  bool? followingPakshaEndVriddhi,
}) {
  const arunodayaGhatikas = KalaNirnayaEngine.ARUNODAYA_GHATIKAS;
  const arunodayaMinutes =
      arunodayaGhatikas * KalaNirnayaEngine.GHATI_IN_MINUTES;
  final arun = sr - (arunodayaMinutes / 1440.0);
  final previousSunrise = previousSunriseJd ?? sr - 1.0;
  final dashamiVedhaThresholdJd = previousSunrise +
      (KalaNirnayaEngine.DASHAMI_VEDHA_THRESHOLD_MINUTES_FROM_PREVIOUS_SUNRISE /
          1440.0);

  final atSr = eStart <= sr && sr < eEnd;
  final atNsr = eStart <= nsr && nsr < eEnd;
  final atPreviousSr = previousSunriseJd != null &&
      eStart <= previousSunriseJd &&
      previousSunriseJd < eEnd;
  final dashAtSr = dEnd > sr;
  final dashAtArun = dEnd > arun;
  final dashAtPreviousSr = dashamiStartJd != null &&
      previousSunriseJd != null &&
      dashamiStartJd <= previousSunriseJd &&
      previousSunriseJd < dEnd;
  final dashamiKshaya = dashamiStartJd != null &&
      previousSunriseJd != null &&
      !dashAtPreviousSr &&
      !dashAtSr;
  final ekadashiVriddhi = atSr && atNsr;
  final ekadashiKshaya = (!atSr) && (!atNsr);
  final third = thirdSunriseJd ?? nsr + pyMax(0, nsr - sr);
  final dvadashiAtNextSr =
      dvadashiEndJd != null && dvStart <= nsr && nsr < dvadashiEndJd;
  final dvadashiAtThirdSr =
      dvadashiEndJd != null && dvStart <= third && third < dvadashiEndJd;
  final dvadashiVriddhi = dvadashiAtNextSr && dvadashiAtThirdSr;
  final dvadashiKshaya =
      dvadashiEndJd != null && !dvadashiAtNextSr && !dvadashiAtThirdSr;
  final result = <String, Object?>{
    'tradition': tradition,
    'ekadashi_start_jd': eStart,
    'ekadashi_end_jd': eEnd,
    'dashami_end_jd': dEnd,
    'sunrise_jd': sr,
    'arunodaya_jd': arun,
    'arunodaya_ghatikas': arunodayaGhatikas,
    'arunodaya_minutes': arunodayaMinutes,
    'arunodaya_basis': 'fixed_ghati_elapsed_before_dynamic_local_sunrise',
    'fixed_ghati_minutes': KalaNirnayaEngine.GHATI_IN_MINUTES,
    'dashami_vedha_threshold_jd': dashamiVedhaThresholdJd,
    'dashami_vedha_threshold_ghatikas_from_previous_sunrise': KalaNirnayaEngine
        .DASHAMI_VEDHA_THRESHOLD_GHATIKAS_FROM_PREVIOUS_SUNRISE,
    'dashami_vedha_threshold_basis': previousSunriseJd != null
        ? 'fixed_ghati_elapsed_from_previous_sunrise'
        : 'fixed_ghati_elapsed_before_sunrise',
    'status': '',
    'fasting_day': '',
    'ekadashi_at_sunrise': atSr,
    'ekadashi_at_next_sunrise': atNsr,
    'ekadashi_at_previous_sunrise': atPreviousSr,
    'dashami_at_sunrise': dashAtSr,
    'dashami_at_arunodaya': dashAtArun,
    'dashami_start_jd': dashamiStartJd,
    'dashami_at_previous_sunrise': dashAtPreviousSr,
    'is_dashami_kshaya': dashamiKshaya,
    'is_ekadashi_vriddhi': ekadashiVriddhi,
    'is_ekadashi_kshaya': ekadashiKshaya,
    'dvadashi_end_jd': dvadashiEndJd,
    'third_sunrise_jd': third,
    'dvadashi_at_next_sunrise': dvadashiAtNextSr,
    'dvadashi_at_third_sunrise': dvadashiAtThirdSr,
    'is_dvadashi_vriddhi': dvadashiVriddhi,
    'is_dvadashi_kshaya': dvadashiKshaya,
    'is_following_paksha_end_vriddhi': followingPakshaEndVriddhi ?? false,
  };

  if (tradition == 'Vaishnava') {
    final dashamiPiercesNirnayVedha = dEnd > dashamiVedhaThresholdJd;
    result['dashami_pierces_nirnay_vedha'] = dashamiPiercesNirnayVedha;
    if (atPreviousSr && atSr) {
      result.addAll({
        'status': 'Vriddhi_Ekadashi',
        'case_key': 'vaishnava_satsangijivan_ekadashi_vriddhi_second_day',
        'fasting_day': 'Today',
      });
    } else if (ekadashiVriddhi && dvadashiKshaya) {
      result.addAll({
        'status': 'Vriddhi_Ekadashi_Dvadashi_Kshaya',
        'case_key': 'vaishnava_satsangijivan_ekadashi_vriddhi_dwadashi_kshaya',
        'fasting_day': 'Tomorrow',
      });
    } else if (ekadashiVriddhi) {
      result.addAll({
        'status': 'Vriddhi_Ekadashi',
        'case_key': 'vaishnava_satsangijivan_ekadashi_vriddhi_second_day',
        'fasting_day': 'Tomorrow',
      });
    } else if (followingPakshaEndVriddhi ?? false) {
      result.addAll({
        'status': 'Pakshavarddhini_Mahadvadashi',
        'case_key': 'vaishnava_pakshavarddhini_mahadvadashi',
        'fasting_day': 'Tomorrow_Mahadvadashi',
      });
    } else if (dashamiPiercesNirnayVedha) {
      result.addAll({
        'status': 'Viddha_Ekadashi',
        'case_key': 'vaishnava_dashami_55_ghati_vedha',
        'fasting_day': 'Tomorrow_Mahadvadashi',
      });
    } else if (dvadashiKshaya) {
      result.addAll({
        'status': 'Trisparsha_Mahadvadashi',
        'case_key': 'vaishnava_trisparsha_dwadashi_kshaya',
        'fasting_day': 'Today',
      });
    } else if (dashamiKshaya) {
      result.addAll({
        'status': 'Dashami_Kshaya',
        'case_key': 'vaishnava_satsangijivan_dashami_kshaya_mahadvadashi',
        'fasting_day': 'Tomorrow_Mahadvadashi',
      });
    } else if (ekadashiKshaya) {
      result.addAll({
        'status': 'Kshaya_Ekadashi',
        'case_key': 'vaishnava_kshaya_mahadvadashi',
        'fasting_day': 'Tomorrow_Mahadvadashi',
      });
    } else if (dvadashiVriddhi) {
      result.addAll({
        'status': 'Dvadashi_Vriddhi_Mahadvadashi',
        'case_key': 'vaishnava_satsangijivan_dwadashi_vriddhi_mahadvadashi',
        'fasting_day': 'Tomorrow_Mahadvadashi',
        'capable_devotee_fast_option': 'Today_And_Tomorrow',
        'primary_fast_day': 'Tomorrow_Mahadvadashi',
      });
    } else if (atSr && !dashamiPiercesNirnayVedha) {
      result.addAll({
        'status': 'Shuddha_Ekadashi',
        'case_key': 'vaishnava_shuddha_clean',
        'fasting_day': 'Today',
      });
    } else if (atNsr) {
      result.addAll({
        'status': 'Ekadashi_Next_Day',
        'case_key': 'vaishnava_ekadashi_next_sunrise',
        'fasting_day': 'Tomorrow',
      });
    } else {
      result.addAll({
        'status': 'Unmillani_Mahadvadashi',
        'case_key': 'vaishnava_unmillani_mahadvadashi',
        'fasting_day': 'Tomorrow_Mahadvadashi',
      });
    }
    return result;
  }

  if (ekadashiVriddhi && !dashAtSr) {
    result.addAll({
      'status': 'Vriddhi_Ekadashi',
      'case_key': 'smarta_vriddhi_first_day',
      'fasting_day': 'Today',
    });
  } else if (atSr && !dashAtSr) {
    result.addAll({
      'status': 'Shuddha_Ekadashi',
      'case_key': dashAtArun
          ? 'smarta_shuddha_arunodaya_dashami_tolerated'
          : 'smarta_shuddha_clean',
      'fasting_day': 'Today',
    });
  } else if (atSr) {
    result.addAll({
      'status': 'Viddha_Ekadashi',
      'case_key': 'smarta_dashami_at_sunrise_rejected',
      'fasting_day': 'Tomorrow',
    });
  } else {
    result.addAll({
      'status': 'Ekadashi_Next_Day',
      'case_key': ekadashiKshaya
          ? 'smarta_kshaya_next_day'
          : 'smarta_ekadashi_next_sunrise',
      'fasting_day': 'Tomorrow',
    });
  }
  return result;
}

/// Sankranti punya kaal window.
PyDict calculatePunyaKaal(String name, double sJd, double sr, double ss) {
  final cfg = KalaNirnayaEngine.SANKRANTI_PUNYA_KAAL[name] ??
      const <String, Object>{'before': 7, 'after': 7, 'type': 'Punya_Kaal'};
  final before = cfg['before']! as num;
  final after = cfg['after']! as num;
  var start = sJd - (before * 24.0 / 1440.0);
  var end = sJd + (after * 24.0 / 1440.0);
  if (!(sr <= sJd && sJd <= ss)) {
    if (sJd < sr) {
      start = sJd - (before * 24.0 / 1440.0);
      end = sr + (after * 24.0 / 1440.0);
    } else {
      start = sJd - (before * 24.0 / 1440.0);
      end = (sr + 1.0) + (after * 24.0 / 1440.0);
    }
  }
  return {'start_jd': start, 'end_jd': end, 'type': cfg['type']};
}

PyDict calculateAbhijitCancellation(
  double sunrise,
  double sunset,
  int varaNum,
  double currentTime,
) {
  final dayDur = (sunset - sunrise) * 3600.0;
  final muhurtaDur = dayDur / 15.0;
  final start = sunrise + (7 * muhurtaDur / 3600.0);
  final end = start + (muhurtaDur / 3600.0);
  final isIn = start <= currentTime && currentTime < end;
  final isWed = varaNum == 3;
  final hasPower = isIn && !isWed;
  return {
    'is_in_abhijit': isIn,
    'is_wednesday': isWed,
    'has_cancellation_power': hasPower,
    'abhijit_start': start,
    'abhijit_end': end,
  };
}
