// Port of astrology/jaimini/engine.py.

import '../core/constants_data.dart' show signLords, zodiacSigns;
import '../core/core.dart' show normalize, toDms;
import '../core/py_compat.dart';
import '../utils.dart' show getPlanetDignity;

// ==============================================================================
// KARAKAS
// ==============================================================================

/// Jaimini Chara Karakas: [scheme] '7' skips Rahu, '8' counts Rahu
/// backwards in its sign.
Map<String, String> charaKarakas(
  Map<String, double> planets, {
  String scheme = '7',
}) {
  final grahas = <(String, double)>[];
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    if (p == 'Ketu') {
      continue;
    }
    if (scheme == '7' && p == 'Rahu') {
      continue;
    }
    final deg = pyMod(lon, 30);
    final eff = p == 'Rahu' ? 30.0 - deg : deg;
    grahas.add((p, eff));
  }
  // sorted(..., reverse=True): CPython reverses, sorts stably, reverses.
  final ordered = grahas.reversed.toList();
  pyListSortLt(ordered, (x, y) => x.$2 < y.$2);
  final orderedDesc = ordered.reversed.toList();
  final names = scheme == '8'
      ? const [
          'Atmakaraka',
          'Amatyakaraka',
          'Bhratrikaraka',
          'Matrikaraka',
          'Pitrikaraka',
          'Putrakaraka',
          'Gnatikaraka',
          'Darakaraka',
        ]
      : const [
          'Atmakaraka',
          'Amatyakaraka',
          'Bhratrikaraka',
          'Matrikaraka',
          'Putrakaraka',
          'Gnatikaraka',
          'Darakaraka',
        ];
  final n =
      orderedDesc.length < names.length ? orderedDesc.length : names.length;
  return {for (var i = 0; i < n; i++) names[i]: orderedDesc[i].$1};
}

/// Jaimini Sthira Karakas (Fixed Significators).
Map<String, String> sthiraKarakas(Map<String, double> planets) {
  num strength(String pName) {
    if (!planets.containsKey(pName)) {
      return -1;
    }
    final dig = getPlanetDignity(pName, planets[pName]!);
    final score = const {
          'Exalted': 5,
          'Moolatrikona': 4,
          'Own': 3,
          'Friend': 2,
          'Neutral': 1,
          'Enemy': 0,
          'Debilitated': -1,
        }[dig] ??
        0;
    return score + pyMod(planets[pName]!, 30) / 30.0; // Tie-break with degree
  }

  final father = strength('Sun') >= strength('Venus') ? 'Sun' : 'Venus';
  final mother = strength('Moon') >= strength('Venus') ? 'Moon' : 'Venus';

  return {
    'Father (Pitri)': father,
    'Mother (Matru)': mother,
    'Younger_Sibling (Bhratri)': 'Mars',
    'Relatives (Gnati)': 'Mercury',
    'Children (Putra)': 'Jupiter',
    'Spouse (Dara)': 'Venus',
    'Longevity (Ayush)': 'Saturn',
  };
}

// ==============================================================================
// ARUDHAS
// ==============================================================================

double calculateArudha(
    int houseNum, double ascLon, Map<String, double> planets) {
  final ascSign = pyInt(ascLon / 30);
  final hSign = pyIntMod(ascSign + (houseNum - 1), 12);
  final lrd = pyMapGet(signLords, hSign);
  if (!planets.containsKey(lrd)) {
    return 0;
  }
  final lSign = pyInt(planets[lrd]! / 30);
  final dist = pyIntMod(lSign - hSign, 12);
  var arSign = pyIntMod(lSign + dist, 12);
  // Exceptions
  final arDist = pyIntMod(arSign - hSign, 12);
  if (arDist == 0) {
    arSign = pyIntMod(arSign + 9, 12);
  } else if (arDist == 6) {
    arSign = pyIntMod(hSign + 3, 12);
  }
  return normalize(arSign * 30 + pyMod(ascLon, 30));
}

Map<String, double> allArudhas(double ascLon, Map<String, double> planets) {
  final res = <String, double>{
    for (var i = 1; i < 13; i++)
      (i == 1 ? 'AL' : 'A$i'): calculateArudha(i, ascLon, planets),
  };
  res['UL'] = calculateArudha(12, ascLon, planets);
  return res;
}

Map<String, (int, int, double)> getFormattedArudhas(
  double ascLon,
  Map<String, double> planets,
) =>
    {
      for (final e in allArudhas(ascLon, planets).entries)
        e.key: toDms(e.value),
    };

Map<String, Map<String, Object>> getArudhaPadasReport(
  double ascLon,
  Map<String, double> planets,
) {
  final raw = allArudhas(ascLon, planets);
  return {
    for (final MapEntry(key: k, value: v) in raw.entries)
      k: <String, Object>{
        'sign': pyListIndex(zodiacSigns, pyInt(v / 30)),
        'sign_id': pyInt(v / 30) + 1,
      },
  };
}

// ==============================================================================
// ARGALA
// ==============================================================================

Map<String, Object> calculateArgala(
  Map<int, List<String>> housePlanetMap,
  int signIdx,
) {
  final rev = (housePlanetMap[signIdx] ?? const <String>[]).contains('Ketu');
  const pairs = [(2, 12), (4, 10), (11, 3), (5, 9)];
  final argala = <int, Map<String, Object>>{};
  final virodhargala = <int, Map<String, Object>>{};
  final netArgala = <String>[];
  for (final (aH, vH) in pairs) {
    final sa = rev
        ? pyIntMod(signIdx - (aH - 1) + 12, 12)
        : pyIntMod(signIdx + (aH - 1), 12);
    final sv = rev
        ? pyIntMod(signIdx - (vH - 1) + 12, 12)
        : pyIntMod(signIdx + (vH - 1), 12);
    final pa = housePlanetMap[sa] ?? <String>[];
    final pv = housePlanetMap[sv] ?? <String>[];
    if (pa.isNotEmpty) {
      argala[aH] = {'planets': pa, 'strength': pa.length};
    }
    if (pv.isNotEmpty) {
      virodhargala[vH] = {'planets': pv, 'strength': pv.length};
    }
    if (pa.length > pv.length) {
      netArgala.addAll(pa);
    }
  }
  return {
    'Argala': argala,
    'Virodhargala': virodhargala,
    'Net_Argala': netArgala,
  };
}

/// Atmakaraka, its D9 sign (Swamsha) and Karakamsha.
Map<String, Object> getKarakamshaInfo(
  Map<String, double> planets,
  Map<String, double> d9Planets,
) {
  final karakas = charaKarakas(planets);
  final ak = karakas['Atmakaraka'];
  if (ak == null || ak.isEmpty) {
    return {};
  }

  final swLon = d9Planets[ak] ?? 0.0;
  final swSign = pyInt(swLon / 30);

  return {
    'Atmakaraka': ak,
    'Swamsha_Sign': pyListIndex(zodiacSigns, swSign),
    'Karakamsha_Sign': pyListIndex(zodiacSigns, swSign),
    'Swamsha_Sign_ID': swSign + 1,
  };
}

// ==============================================================================
// DASHAS (Jaimini)
// ==============================================================================

const _oddSignIdx = [0, 2, 4, 6, 8, 10];

/// Chara Paryaya Dasha: forward from an odd sign, reverse from an even one.
List<Map<String, Object>> calculateJaiminiCharaParyaya(
  double ascLon,
  Map<String, double> planets,
) {
  final ascSign = pyInt(ascLon / 30);
  final res = <Map<String, Object>>[];
  final isOdd = _oddSignIdx.contains(ascSign);

  for (var i = 0; i < 12; i++) {
    final sIdx =
        isOdd ? pyIntMod(ascSign + i, 12) : pyIntMod(ascSign - i + 12, 12);
    final dur = const [2, 5, 8, 11].contains(sIdx)
        ? 9
        : const [1, 4, 7, 10].contains(sIdx)
            ? 8
            : 7;
    res.add({'sign': pyListIndex(zodiacSigns, sIdx), 'duration': dur});
  }
  return res;
}

/// Lagna Kendradi Rashi (Moola) Dasha (JUS 2.2).
List<Map<String, Object>> calculateMoolaDasha(
  double ascLon,
  Map<String, double> planets,
) {
  final ascSign = pyInt(ascLon / 30);
  const groups = [
    [0, 3, 6, 9],
    [1, 4, 7, 10],
    [2, 5, 8, 11],
  ];
  final order = [
    for (final group in groups)
      for (final offset in group) pyIntMod(ascSign + offset, 12),
  ];
  return [
    for (final sIdx in order)
      {'sign': pyListIndex(zodiacSigns, sIdx), 'duration': 9.0},
  ];
}

/// Surya Dasha starts from the sign containing the Sun.
List<Map<String, Object>> calculateSuryaDasha(Map<String, double> planets) {
  final sunLon = planets['Sun'] ?? 0.0;
  final startSign = pyInt(sunLon / 30);
  return [
    for (var i = 0; i < 12; i++)
      {
        'sign': pyListIndex(zodiacSigns, pyIntMod(startSign + i, 12)),
        'duration': 12.0,
      },
  ];
}

List<Map<String, Object>> _signRun(int start) {
  final isOdd = _oddSignIdx.contains(start);
  return [
    for (var i = 0; i < 12; i++)
      {
        'sign': pyListIndex(
          zodiacSigns,
          isOdd ? pyIntMod(start + i, 12) : pyIntMod(start - i + 12, 12),
        ),
        'duration': 9.0,
      },
  ];
}

/// Jaimini Trikona Dasha.
List<Map<String, Object>> calculateJaiminiTrikonaDasha(
  double ascLon,
  Map<String, double> planets,
) =>
    _signRun(pyInt(ascLon / 30));

/// Drekkana Dasha (Jaimini), from the Parivritti Traya D3 lagna.
List<Map<String, Object>> calculateJaiminiDrekkanaDasha(
  Map<String, Object> birthData,
) {
  final ascLon = (pyMapGet(birthData, 'ascendant') as num).toDouble();
  final s = pyInt(ascLon / 30);
  final d = pyMod(ascLon, 30);
  final int offset;
  if (d < 10) {
    offset = 0;
  } else if (d < 20) {
    offset = 4;
  } else {
    offset = 8;
  }
  return _signRun(pyIntMod(s + offset, 12));
}
