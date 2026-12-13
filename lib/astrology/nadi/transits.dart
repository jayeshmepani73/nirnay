// Port of astrology/nadi/transits.py: Bhrigu Nandi Nadi transit analysis
// (sign links, directional transits, Navamsa-Tulya Rasi transits,
// 600-amsha micro-transits) and Bhrigu annual progression.
import '../core/constants_data.dart' show zodiacSigns;
import '../core/py_compat.dart';
import '../utils.dart' show getSignLord;

int getSignIndex(double lon) => pyIntMod(pyInt(lon / 30), 12);

/// Direction of a sign: fire signs East, earth South, air West, water North.
String getDirection(int signIdx) {
  if (const [0, 4, 8].contains(signIdx)) {
    return 'East';
  } else if (const [1, 5, 9].contains(signIdx)) {
    return 'South';
  } else if (const [2, 6, 10].contains(signIdx)) {
    return 'West';
  } else if (const [3, 7, 11].contains(signIdx)) {
    return 'North';
  }
  return 'Unknown';
}

const _skipped = ['Ascendant', 'Uranus', 'Neptune', 'Pluto'];
const _slow = ['Jupiter', 'Saturn', 'Rahu', 'Ketu'];

String _sign(int i) => pyListIndex(zodiacSigns, i);

/// Bhrigu Nandi Nadi transit links (conjunction, trine, opposition, next
/// and previous sign) from each transit planet to the natal planets.
Map<String, Object?> analyzeBnnTransits(
  Map<String, double> natalPlanets,
  Map<String, double> transitPlanets,
) {
  final res = <String, Object?>{};
  for (final MapEntry(key: tP, value: tLon) in transitPlanets.entries) {
    if (_skipped.contains(tP)) {
      continue;
    }
    final ts = pyInt(tLon / 30);
    final links = <Map<String, Object?>>[];
    final tType = _slow.contains(tP) ? 'slow' : 'fast';
    for (final MapEntry(key: nP, value: nLon) in natalPlanets.entries) {
      if (_skipped.contains(nP)) {
        continue;
      }
      final ns = pyInt(nLon / 30);
      final diff = pyIntMod(ns - ts, 12);
      if (ts == ns) {
        links.add({
          'type': 'Conjunction (1)',
          'natal_planet': nP,
          'sign': _sign(ts),
          'desc': 'Transit $tP is with Natal $nP.',
        });
      } else if (diff == 4 || diff == 8) {
        links.add({
          'type': 'Trine (5/9)',
          'natal_planet': nP,
          'sign': _sign(ns),
          'desc': 'Transit $tP connects to Natal $nP.',
        });
      } else if (diff == 6) {
        links.add({
          'type': 'Opposition (7)',
          'natal_planet': nP,
          'sign': _sign(ns),
          'desc': 'Transit $tP aspects Natal $nP.',
        });
      } else if (diff == 1) {
        links.add({
          'type': '2nd House (Next)',
          'natal_planet': nP,
          'sign': _sign(ns),
          'desc': 'Transit $tP is moving towards Natal $nP.',
        });
      } else if (diff == 11) {
        links.add({
          'type': '12th House (Prev)',
          'natal_planet': nP,
          'sign': _sign(ns),
          'desc': 'Transit $tP is supported by/leaving Natal $nP.',
        });
      }
    }
    if (links.isNotEmpty) {
      res[tP] = {
        'transit_sign': _sign(ts),
        'transit_type': tType,
        'links': links,
      };
    }
  }
  return res;
}

/// Bhrigu Nandi Nadi directional transits of the slow planets: same
/// direction (1-5-9) and opposite direction activations.
Map<String, Object?> checkDirectionalTransit(
  Map<String, double> transitPlanets,
  Map<String, double> natalPlanets,
) {
  final transits = <String, Object?>{};
  final natalDirMap = <String, List<Map<String, Object?>>>{};
  for (final MapEntry(key: p, value: lon) in natalPlanets.entries) {
    final sIdx = getSignIndex(lon);
    (natalDirMap[getDirection(sIdx)] ??= []).add(
      {'planet': p, 'sign_idx': sIdx, 'degree': pyMod(lon, 30)},
    );
  }
  const oppositeDirs = {
    'East': 'West',
    'West': 'East',
    'North': 'South',
    'South': 'North',
  };

  for (final MapEntry(key: tPlanet, value: tLon) in transitPlanets.entries) {
    if (!_slow.contains(tPlanet)) {
      continue;
    }
    final tSIdx = getSignIndex(tLon);
    final tDir = getDirection(tSIdx);
    final tDegree = pyMod(tLon, 30);
    final effects = <String>[];

    for (final np in natalDirMap[tDir] ?? const <Map<String, Object?>>[]) {
      final nDeg = np['degree']! as double;
      final isApproaching = !(tPlanet == 'Rahu' || tPlanet == 'Ketu')
          ? tDegree < nDeg
          : tDegree > nDeg;
      final strength =
          isApproaching ? 'Strong (Approaching)' : 'Weak (Separating)';
      final npName = np['planet'];
      if (tPlanet == 'Jupiter') {
        effects.add('Jupiter transit in same direction ($tDir) as natal '
            '$npName: Activation of life flow, expansion, or blessing. '
            'Strength: $strength');
      } else if (tPlanet == 'Saturn') {
        effects.add('Saturn transit in same direction ($tDir) as natal '
            '$npName: Activation of karma, career shifts, and past actions. '
            'Strength: $strength');
      } else if (tPlanet == 'Rahu' || tPlanet == 'Ketu') {
        effects.add('$tPlanet transit in same direction ($tDir) as natal '
            '$npName: Sudden changes, destiny breaks, or significant '
            'disruption. Strength: $strength');
      }
    }

    final oppDir = oppositeDirs[tDir];
    for (final np in natalDirMap[oppDir] ?? const <Map<String, Object?>>[]) {
      final npName = np['planet'];
      effects.add('$tPlanet transit in opposite direction ($tDir vs '
          '$oppDir) to natal $npName: Creates secondary '
          'directional aspect and challenges/opportunities related to '
          '$npName.');
    }

    if (effects.isNotEmpty) {
      transits[tPlanet] = {
        'Direction': tDir,
        'Sign': zodiacSigns[tSIdx],
        'Effects': effects,
      };
    }
  }
  return {'Transits': transits};
}

/// Navamsa-Tulya Rasi transits: Saturn over the D9 sign (or trines) of the
/// 8th lord, Jupiter over the D9 sign (or trines) of Venus or Mars.
Map<String, Object?> checkNavamsaTulyaRasiTransit(
  Map<String, double> transitPlanets,
  Map<String, double> natalPlanets,
  Map<String, double> natalD9Planets,
  double ascLon,
) {
  final transits = <String, Object?>{};
  final ascSign = getSignIndex(ascLon);
  final lord8th = getSignLord(pyIntMod(ascSign + 7, 12));

  final d9Signs = <String, int>{};
  for (final p in [lord8th, 'Venus', 'Mars']) {
    if (p != null && p.isNotEmpty && natalD9Planets.containsKey(p)) {
      d9Signs[p] = getSignIndex(natalD9Planets[p]!);
    }
  }

  List<int> trinesOf(int s) => [s, pyIntMod(s + 4, 12), pyIntMod(s + 8, 12)];

  for (final MapEntry(key: tPlanet, value: tLon) in transitPlanets.entries) {
    if (!(tPlanet == 'Saturn' || tPlanet == 'Jupiter')) {
      continue;
    }
    final tSIdx = getSignIndex(tLon);
    final effects = <String>[];

    if (d9Signs.containsKey(lord8th)) {
      if (trinesOf(d9Signs[lord8th]!).contains(tSIdx) && tPlanet == 'Saturn') {
        effects.add('Saturn transits Navamsa-Tulya Rasi (or trine) of 8th '
            'lord $lord8th: Critical period, potential destruction of '
            'specific bhava significations or health challenges.');
      }
    }

    for (final karaka in const ['Venus', 'Mars']) {
      if (d9Signs.containsKey(karaka)) {
        if (trinesOf(d9Signs[karaka]!).contains(tSIdx) &&
            tPlanet == 'Jupiter') {
          effects.add('Jupiter transits Navamsa-Tulya Rasi (or trine) of '
              'natal $karaka: Strong indicator for marriage, major '
              'relationship, or relationship expansion.');
        }
      }
    }

    if (effects.isNotEmpty) {
      transits[tPlanet] = {'Sign': zodiacSigns[tSIdx], 'Effects': effects};
    }
  }
  return {'Transits': transits};
}

/// Nadi 600-amsha (three arc-minute) micro-transits of the slow planets
/// over natal planets in trine signs.
Map<String, Object?> check600AmshaTransit(
  Map<String, double> transitPlanets,
  Map<String, double> natalPlanets,
) {
  final transits = <String, Object?>{};
  for (final MapEntry(key: tPlanet, value: tLon) in transitPlanets.entries) {
    if (!_slow.contains(tPlanet)) {
      continue;
    }
    final tDegree = pyMod(tLon, 30);
    final tAmshaId = pyInt(tDegree / 0.05);
    final effects = <String>[];
    for (final MapEntry(key: nPlanet, value: nLon) in natalPlanets.entries) {
      final tSIdx = getSignIndex(tLon);
      final nSIdx = getSignIndex(nLon);
      if (pyIntMod(tSIdx, 4) == pyIntMod(nSIdx, 4)) {
        final nAmshaId = pyInt(pyMod(nLon, 30) / 0.05);
        if (tAmshaId == nAmshaId) {
          effects.add("Micro-Transit: $tPlanet is in the exact 600-amsha (3' "
              'arc) of natal $nPlanet. Powerful trigger for events related '
              'to $nPlanet.');
        }
      }
    }
    if (effects.isNotEmpty) {
      transits[tPlanet] = {'Amsha_ID': tAmshaId, 'Effects': effects};
    }
  }
  return {'Transits': transits};
}

const _progressed = [
  'Jupiter',
  'Saturn',
  'Sun',
  'Moon',
  'Venus',
  'Mars',
  'Mercury',
  'Rahu',
  'Ketu',
];

/// Bhrigu annual progression: one sign per year of life.
Map<String, Object?> checkBhriguProgression(
  Map<String, double> natalPlanets,
  double ageYears,
) {
  final positions = <String, Object?>{};
  final offset = pyIntMod(pyInt(ageYears), 12);

  for (final MapEntry(key: p, value: lon) in natalPlanets.entries) {
    if (!_progressed.contains(p)) {
      continue;
    }
    final nSIdx = getSignIndex(lon);
    final pSIdx = pyIntMod(nSIdx + offset, 12);
    final effects = <String>[];
    if (p == 'Jupiter') {
      effects.add('Progressed Jupiter (Jiva) is in ${zodiacSigns[pSIdx]}. '
          'This activates the themes of this sign for the current year.');
    } else if (p == 'Saturn') {
      effects.add('Progressed Saturn (Karma) is in ${zodiacSigns[pSIdx]}. '
          "Work and responsibilities will focus on this sign's domain.");
    }
    for (final MapEntry(key: np, value: nLon) in natalPlanets.entries) {
      if (np == p) {
        continue;
      }
      if (pSIdx == getSignIndex(nLon)) {
        effects.add('Progressed $p conjuncts natal $np: Triggers $p-$np '
            'combination results this year.');
      }
    }
    if (effects.isNotEmpty) {
      positions[p] = {
        'Natal_Sign': zodiacSigns[nSIdx],
        'Progressed_Sign': zodiacSigns[pSIdx],
        'Effects': effects,
      };
    }
  }
  return {'Progression_Age': ageYears, 'Progressed_Positions': positions};
}
