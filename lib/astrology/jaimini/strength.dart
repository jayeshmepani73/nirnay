// Port of astrology/jaimini/strength.py: Jaimini sources of strength, the
// stronger of two signs.
import '../core/constants_data.dart' show dualSigns, fixedSigns, oddSigns;
import '../core/core.dart' show getSign;
import '../utils.dart' show getPlanetDignity, getSignLord;
import 'engine.dart' show charaKarakas;

/// Planets in [signIdx], the nodes excluded.
List<String> getSignOccupants(int signIdx, Map<String, double> planets) => [
      for (final MapEntry(key: p, value: lon) in planets.entries)
        if (getSign(lon) == signIdx && !const ['Rahu', 'Ketu'].contains(p)) p,
    ];

int getJaiminiDignityScore(String planet, double lon) {
  final d = getPlanetDignity(planet, lon);
  const scores = {
    'Exalted': 5,
    'Moolatrikona': 4,
    'Own': 3,
    'GreatFriend': 2,
    'Friend': 2,
    'Neutral': 1,
    'Enemy': 0,
    'GreatEnemy': 0,
    'Debilitated': -1,
  };
  return scores[d] ?? 1;
}

/// AK = 8 (strongest) down to DK = 1; 0 when the planet holds no karaka.
int getCharaKarakaRank(String planet, Map<String, String> karakas) {
  const order = [
    'Atmakaraka',
    'Amatyakaraka',
    'Bhratrikaraka',
    'Matrikaraka',
    'Pitrikaraka',
    'Putrakaraka',
    'Gnatikaraka',
    'Darakaraka',
  ];
  for (var i = 0; i < order.length; i++) {
    if (karakas[order[i]] == planet) {
      return 8 - i;
    }
  }
  return 0;
}

/// Raw strength components for a sign.
Map<String, int> getSignStrengthDetails(
  int signIdx,
  Map<String, double> planets,
  Map<String, String> karakas,
) {
  final occupants = getSignOccupants(signIdx, planets);
  final numOccupants = occupants.length;

  var dignitySum = 0;
  for (final p in occupants) {
    dignitySum += getJaiminiDignityScore(p, planets[p]!);
  }

  final int natStrength;
  if (dualSigns.contains(signIdx)) {
    natStrength = 3;
  } else if (fixedSigns.contains(signIdx)) {
    natStrength = 2;
  } else {
    natStrength = 1;
  }

  final lord = getSignLord(signIdx);
  var lordScore = 0;
  if (lord != null && planets.containsKey(lord)) {
    lordScore = getJaiminiDignityScore(lord, planets[lord]!);
  }

  var ckScore = 0;
  for (final p in occupants) {
    ckScore += getCharaKarakaRank(p, karakas);
  }

  return {
    'num_occupants': numOccupants,
    'dignity_sum': dignitySum,
    'nat_strength': natStrength,
    'lord_score': lordScore,
    'ck_score': ckScore,
  };
}

/// The stronger of two signs by the Jaimini rules: occupants, dignity,
/// nature (dual > fixed > movable), the lord's dignity, karaka rank, then
/// odd/even contrast with the lord's sign; [s1] on a full tie.
int findStrongerSign(
  int s1,
  int s2,
  Map<String, double> planets, [
  Map<String, String>? karakas,
]) {
  final k = karakas ?? charaKarakas(planets);

  final stats1 = getSignStrengthDetails(s1, planets, k);
  final stats2 = getSignStrengthDetails(s2, planets, k);

  for (final key in const [
    'num_occupants',
    'dignity_sum',
    'nat_strength',
    'lord_score',
    'ck_score',
  ]) {
    if (stats1[key]! > stats2[key]!) {
      return s1;
    }
    if (stats2[key]! > stats1[key]!) {
      return s2;
    }
  }

  int parityScore(int sIdx) {
    final lord = getSignLord(sIdx);
    if (lord == null || !planets.containsKey(lord)) {
      return 0;
    }
    final lSign = getSign(planets[lord]!);
    final sOdd = oddSigns.contains(sIdx);
    final lOdd = oddSigns.contains(lSign);
    return sOdd != lOdd ? 1 : 0;
  }

  final p1 = parityScore(s1);
  final p2 = parityScore(s2);

  if (p1 > p2) {
    return s1;
  }
  if (p2 > p1) {
    return s2;
  }
  return s1;
}
