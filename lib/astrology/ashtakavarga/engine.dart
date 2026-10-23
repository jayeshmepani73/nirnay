/// Port of `astrology/ashtakavarga/engine.py`: Bhinnashtakavarga,
/// Sarvashtakavarga, Prastara grid and Shodhya Pinda (BPHS basis).
library;

import '../core/constants_data.dart'
    show bavPoints, grahaGunakaras, rashiGunakaras;
import '../core/core.dart' show getSign;
import '../core/py_compat.dart';

const List<String> _sources = <String>[
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Ascendant',
];

const List<String> _kakshyaSequence = <String>[
  'Saturn',
  'Jupiter',
  'Mars',
  'Sun',
  'Venus',
  'Mercury',
  'Moon',
  'Ascendant',
];

Map<int, int> _zeros() => {for (var i = 0; i < 12; i++) i: 0};

/// Python `int(lon / 30)` for an `int` or `float` longitude.
int _signIndex(num lon) => pyInt(lon.toDouble() / 30);

/// Bhinnashtakavarga of [planetName]: sign index (0-11) to points.
Map<int, int> calculateBav(
  String planetName,
  Map<String, num?> planets,
  num asc,
) {
  final contributions = bavPoints[planetName];
  if (contributions == null) {
    return {};
  }
  final counts = _zeros();
  for (final source in _sources) {
    final sourceLon = source == 'Ascendant' ? asc : planets[source];
    if (sourceLon == null) {
      continue;
    }
    final sourceSign = getSign(sourceLon.toDouble());
    for (final houseNum in contributions[source] ?? const <int>[]) {
      final target = pyIntMod(sourceSign + houseNum - 1, 12);
      counts[target] = counts[target]! + 1;
    }
  }
  return counts;
}

/// Sarvashtakavarga: Python returns the tuple `(sav_counts, all_bavs)`.
List<Object?> calculateSav(Map<String, num?> planets, num asc) {
  final sav = _zeros();
  final all = <String, Map<int, int>>{};
  for (final p in _sources.take(7)) {
    final bav = calculateBav(p, planets, asc);
    all[p] = bav;
    bav.forEach((sign, points) => sav[sign] = sav[sign]! + points);
  }
  return [sav, all];
}

/// Kakshya lord for a degree within a sign (3°45' divisions).
String getKakshyaLord(num signDeg) {
  var idx = pyInt(signDeg.toDouble() / 3.75);
  if (idx > 7) {
    idx = 7;
  }
  return pyListIndex(_kakshyaSequence, idx);
}

/// Prastara Ashtakavarga grid of [planetName].
Map<String, Object?> calculatePrastaraAshtakavarga(
  String planetName,
  Map<String, num?> planets,
  num asc,
) {
  final contributions = bavPoints[planetName];
  if (contributions == null) {
    return {};
  }
  final grid = <String, Map<int, int>>{
    for (final lord in _kakshyaSequence) lord: _zeros(),
  };
  for (final source in _kakshyaSequence) {
    final sourceLon = source == 'Ascendant' ? asc : planets[source];
    if (sourceLon == null) {
      continue;
    }
    final sourceSign = getSign(sourceLon.toDouble());
    for (final houseNum in contributions[source] ?? const <int>[]) {
      grid[source]![pyIntMod(sourceSign + houseNum - 1, 12)] = 1;
    }
  }
  final total = _zeros();
  for (final source in _kakshyaSequence) {
    for (var s = 0; s < 12; s++) {
      total[s] = total[s]! + grid[source]![s]!;
    }
  }
  return {
    'planet': planetName,
    'kakshya_sequence': List<String>.of(_kakshyaSequence),
    'kakshya_span_degrees': 3.75,
    'grid': grid,
    'totals': total,
  };
}

/// Trikona Shodhana (triangular reduction).
Map<int, int> performTrikonaShodhana(Map<int, int> bav) {
  final counts = Map<int, int>.of(bav);
  const triads = [
    [0, 4, 8],
    [1, 5, 9],
    [2, 6, 10],
    [3, 7, 11],
  ];
  for (final triad in triads) {
    final vals = [for (final s in triad) pyMapGet(counts, s)];
    if (vals[0] == vals[1] && vals[1] == vals[2]) {
      for (final s in triad) {
        counts[s] = 0;
      }
      continue;
    }
    var minVal = vals[0];
    for (final v in vals.skip(1)) {
      if (v < minVal) {
        minVal = v;
      }
    }
    for (final s in triad) {
      counts[s] = counts[s]! - minVal;
    }
  }
  return counts;
}

/// Ekadhipatya Shodhana (dual lordship reduction).
Map<int, int> performEkadhipatyaShodhana(
  Map<int, int> bav,
  Map<String, num> planets,
) {
  final counts = Map<int, int>.of(bav);
  // Python assigns out-of-range sign indices into the dict without error.
  final occupied = <int, bool>{for (var i = 0; i < 12; i++) i: false};
  planets.forEach((name, lon) {
    if (name == 'Rahu' || name == 'Ketu') {
      return;
    }
    occupied[_signIndex(lon)] = true;
  });
  const pairs = [(0, 7), (2, 5), (8, 11), (1, 6), (9, 10)];
  for (final (s1, s2) in pairs) {
    final val1 = pyMapGet(counts, s1);
    final val2 = pyMapGet(counts, s2);
    final occ1 = occupied[s1]!;
    final occ2 = occupied[s2]!;
    if (!occ1 && !occ2) {
      if (val1 == val2) {
        counts[s1] = 0;
        counts[s2] = 0;
      } else {
        final m = val2 < val1 ? val2 : val1;
        counts[s1] = m;
        counts[s2] = m;
      }
    } else if (occ1 && !occ2) {
      if (val2 > val1) {
        counts[s2] = val1;
      }
    } else if (!occ1 && occ2) {
      if (val1 > val2) {
        counts[s1] = val2;
      }
    }
  }
  return counts;
}

/// Shodhya Pinda of a planet's BAV. [planetName] and [asc] are unused, as in
/// Python.
Map<String, Object?> calculateShodhyaPinda(
  String planetName,
  Map<int, int> originalBav,
  Map<String, num> planets,
  num asc,
) {
  final step1 = performTrikonaShodhana(originalBav);
  final step2 = performEkadhipatyaShodhana(step1, planets);
  var rashiPinda = 0;
  for (var s = 0; s < 12; s++) {
    rashiPinda += pyMapGet(step2, s) * rashiGunakaras[s]!;
  }
  var grahaPinda = 0;
  grahaGunakaras.forEach((p, mult) {
    final lon = planets[p];
    if (lon == null) {
      return;
    }
    grahaPinda += pyMapGet(step2, _signIndex(lon)) * mult;
  });
  return {
    'trikona_values': step1,
    'ekadhipatya_values': step2,
    'rashi_pinda': rashiPinda,
    'graha_pinda': grahaPinda,
    'shodhya_pinda': rashiPinda + grahaPinda,
  };
}
