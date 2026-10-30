// Port of astrology/medical/longevity.py: Ayurdaya (longevity) by Pindayu,
// Amsayu and Nisargayu, and the Varahamihira method selection.
import '../core/constants_data.dart'
    show naturalBenefics, naturalMalefics, signLords;
import '../core/core.dart' show getHouseNumFromLagna, normalize;
import '../core/py_compat.dart';
import '../horoscope/divisional.dart' show divisional;
import '../utils.dart' show getPlanetDignity;

const Map<String, double> _deepExalt = {
  'Sun': 10.0,
  'Moon': 33.0,
  'Mars': 298.0,
  'Mercury': 165.0,
  'Jupiter': 95.0,
  'Venus': 357.0,
  'Saturn': 200.0,
};

// Chakrapatha loss for house [h] (7..12); 0.0 otherwise.
double _chakrapathaLoss(int h, bool isMalefic) {
  if (h == 12) {
    return isMalefic ? 1.0 : 0.5;
  } else if (h == 11) {
    return isMalefic ? 0.5 : 0.25;
  } else if (h == 10) {
    return isMalefic ? 1.0 / 3.0 : 1.0 / 6.0;
  } else if (h == 9) {
    return isMalefic ? 0.25 : 0.125;
  } else if (h == 8) {
    return isMalefic ? 0.2 : 0.1;
  } else if (h == 7) {
    return isMalefic ? 1.0 / 6.0 : 1.0 / 12.0;
  }
  return 0;
}

double _interpolated(double lon, String p, int fullYears) {
  var dist = normalize(lon - _deepExalt[p]!).abs();
  if (dist > 180) {
    dist = 360 - dist;
  }
  final fraction = (180.0 - dist) / 180.0;
  return fullYears / 2.0 + fullYears / 2.0 * fraction;
}

// Houses 7..12 occupied by [names], in first-seen order.
Map<int, List<String>> _visibleHalf(
    Iterable<String> names, Map<String, double> planets, double ascLon) {
  final occ = <int, List<String>>{};
  for (final p in names) {
    final h = getHouseNumFromLagna(
        pyInt(pyMapGet(planets, p) / 30), pyInt(ascLon / 30));
    if (const [7, 8, 9, 10, 11, 12].contains(h)) {
      occ.putIfAbsent(h, () => <String>[]).add(p);
    }
  }
  return occ;
}

/// Pindayu (Sun-based longevity).
Map<String, Object?> calculatePindayu(
  Map<String, double> planets,
  double ascLon,
  double sunLon,
  double moonLon, [
  Map<String, Object?>? planetaryStates,
]) {
  const baseYears = {
    'Sun': 19,
    'Moon': 25,
    'Mars': 15,
    'Mercury': 12,
    'Jupiter': 15,
    'Venus': 21,
    'Saturn': 20,
  };
  final contributions = <String, double>{};
  for (final e in baseYears.entries) {
    final lon = pyMapGet(planets, e.key);
    contributions[e.key] = _interpolated(lon, e.key, e.value);
  }

  // Astangata. The 8-degree gate is checked before the per-planet orb, so
  // every orb at or above 8 acts as 8, as in the Python.
  for (final p in contributions.keys.toList()) {
    if (p == 'Venus' || p == 'Saturn') {
      continue;
    }
    final sunPos = pyMapGet(planets, 'Sun');
    final pPos = planets[p]!;
    if (p != 'Sun') {
      var dist = normalize(pPos - sunPos).abs();
      if (dist > 180) {
        dist = 360 - dist;
      }
      if (dist < 8.0) {
        final orb = p == 'Moon'
            ? 12.0
            : (p == 'Mars' ? 17.0 : (p == 'Mercury' ? 14.0 : 11.0));
        if (dist < orb) {
          contributions[p] = contributions[p]! / 2.0;
        }
      }
    }
  }

  for (final p in contributions.keys.toList()) {
    final dignity = getPlanetDignity(p, planets[p]!);
    if (dignity == 'Enemy' || dignity == 'GreatEnemy') {
      Object? isRetro = false;
      if (planetaryStates != null && planetaryStates.isNotEmpty) {
        final st = planetaryStates[p];
        if (planetaryStates.containsKey(p) && st is Map) {
          isRetro =
              st.containsKey('is_retrograde') ? st['is_retrograde'] : false;
        }
      }
      if (p == 'Mars' || pyTruthy(isRetro)) {
        // exempt
      } else {
        contributions[p] = contributions[p]! * (2.0 / 3.0);
      }
    }
  }

  for (final e in _visibleHalf(contributions.keys, planets, ascLon).entries) {
    String? strongest;
    var maxStrength = -1.0;
    for (final p in e.value) {
      final v = contributions[p]!;
      if (v > maxStrength) {
        maxStrength = v;
        strongest = p;
      }
    }
    if (strongest != null && strongest.isNotEmpty) {
      final loss = _chakrapathaLoss(e.key, naturalMalefics.contains(strongest));
      contributions[strongest] = contributions[strongest]! * (1.0 - loss);
    }
  }

  return {
    'Total_Years': pySum(contributions.values),
    'Contributions': contributions,
  };
}

/// Amsayu (Navamsa-based longevity).
Map<String, Object?> calculateAmsayu(
    Map<String, double> planets, double ascLon) {
  final contributions = <String, double>{};
  final items = [
    ...planets.entries.map((e) => MapEntry(e.key, e.value)),
    MapEntry('Ascendant', ascLon),
  ];
  for (final e in items) {
    final mins = e.value * 60.0;
    final navamsas = mins / 200.0;
    var years = pyMod(navamsas, 12);
    if (years == 0) {
      years = 12.0;
    }
    contributions[e.key] = years;
  }

  final d9 = <String, int>{};
  for (final e in planets.entries) {
    d9[e.key] = divisional(e.value, 9).$1;
  }
  d9['Ascendant'] = divisional(ascLon, 9).$1;

  for (final p in contributions.keys.toList()) {
    var multiplier = 1.0;
    if (p != 'Ascendant') {
      final dig = getPlanetDignity(p, planets[p]!);
      if (dig == 'Exalted') {
        multiplier = multiplier > 3.0 ? multiplier : 3.0;
      }
      if (dig == 'Own') {
        multiplier = multiplier > 2.0 ? multiplier : 2.0;
      }
      final d1s = pyInt(planets[p]! / 30);
      final d9s = d9[p]!;
      if (d1s == d9s) {
        multiplier = multiplier > 2.0 ? multiplier : 2.0;
      }
      if (pyMapGet(signLords, d9s) == p) {
        multiplier = multiplier > 2.0 ? multiplier : 2.0;
      }
    }
    contributions[p] = contributions[p]! * multiplier;
  }

  for (final p in contributions.keys.toList()) {
    if (p == 'Ascendant') {
      continue;
    }
    var lossFactor = 1.0;
    final dig = getPlanetDignity(p, planets[p]!);
    if (dig == 'Debilitated') {
      lossFactor *= 0.5;
    } else if (dig == 'Enemy' || dig == 'GreatEnemy') {
      lossFactor *= 2.0 / 3.0;
    }
    contributions[p] = contributions[p]! * lossFactor;
  }

  final names = contributions.keys.where((p) => p != 'Ascendant');
  for (final e in _visibleHalf(names, planets, ascLon).entries) {
    String? strongest;
    var maxYears = -1.0;
    for (final p in e.value) {
      if (contributions[p]! > maxYears) {
        maxYears = contributions[p]!;
        strongest = p;
      }
    }
    if (strongest != null && strongest.isNotEmpty) {
      final loss = _chakrapathaLoss(e.key, naturalMalefics.contains(strongest));
      contributions[strongest] = contributions[strongest]! * (1.0 - loss);
    }
  }

  return {
    'Total_Years': pySum(contributions.values),
    'Contributions': contributions,
  };
}

/// Nisargayu (natural longevity) with the four BPHS haranas.
Map<String, Object?> calculateNisargayu(
  Map<String, double> planets,
  double ascLon, {
  double? sunLon,
  Map<String, Object?>? planetaryStates,
}) {
  const baseYears = {
    'Sun': 20,
    'Moon': 1,
    'Mars': 2,
    'Mercury': 9,
    'Jupiter': 18,
    'Venus': 20,
    'Saturn': 50,
  };
  const combustionOrbs = {
    'Moon': 12.0,
    'Mars': 17.0,
    'Mercury': 14.0,
    'Jupiter': 11.0,
    'Venus': 10.0,
    'Saturn': 15.0,
  };
  final contributions = <String, double>{};
  final details = <String, Map<String, Object?>>{};
  List<Object?> reductions(String p) =>
      details[p]!['reductions']! as List<Object?>;

  for (final e in baseYears.entries) {
    if (!planets.containsKey(e.key)) {
      continue;
    }
    final years = _interpolated(planets[e.key]!, e.key, e.value);
    contributions[e.key] = years;
    details[e.key] = {'initial': years, 'reductions': <Object?>[]};
  }

  if (sunLon != null) {
    for (final p in contributions.keys.toList()) {
      if (p == 'Sun' || p == 'Venus' || p == 'Saturn') {
        continue;
      }
      var diff = (planets[p]! - sunLon).abs();
      if (diff > 180) {
        diff = 360 - diff;
      }
      final orb = combustionOrbs[p] ?? 15.0;
      if (diff < orb) {
        final reduction = contributions[p]! * 0.5;
        contributions[p] = contributions[p]! - reduction;
        reductions(p)
            .add({'type': 'Astangata', 'orb': diff, 'reduction': reduction});
      }
    }
  }

  for (final p in contributions.keys.toList()) {
    if (p == 'Mars') {
      continue;
    }
    final dig = getPlanetDignity(p, planets[p]!);
    if (dig == 'Enemy' || dig == 'GreatEnemy') {
      final reduction = contributions[p]! / 3.0;
      contributions[p] = contributions[p]! - reduction;
      reductions(p).add(
          {'type': 'Shatrukshetra', 'dignity': dig, 'reduction': reduction});
    }
  }

  final ascSign = pyInt(ascLon / 30);
  for (final e in _visibleHalf(contributions.keys, planets, ascLon).entries) {
    final h = e.key;
    // max(occupants, key=...): the first occupant with the largest value.
    var strongest = e.value.first;
    for (final p in e.value.skip(1)) {
      if (contributions[p]! > contributions[strongest]!) {
        strongest = p;
      }
    }
    final lossFrac = _chakrapathaLoss(h, naturalMalefics.contains(strongest));
    if (lossFrac > 0) {
      final reduction = contributions[strongest]! * lossFrac;
      contributions[strongest] = contributions[strongest]! - reduction;
      reductions(strongest).add({
        'type': 'Chakrapata',
        'house': h,
        'loss_fraction': lossFrac,
        'reduction': reduction,
      });
    }
  }

  final lagnaOccupants = [
    for (final p in contributions.keys)
      if (getHouseNumFromLagna(pyInt(planets[p]! / 30), ascSign) == 1) p,
  ];
  final maleficInLagna =
      lagnaOccupants.where(naturalMalefics.contains).toList();
  final beneficInLagna =
      lagnaOccupants.where(naturalBenefics.contains).toList();
  for (final m in maleficInLagna) {
    final lagnaMinutes = ascLon * 60.0;
    var deduction = lagnaMinutes * contributions[m]! / 21600.0;
    if (beneficInLagna.isNotEmpty) {
      deduction = deduction / 2.0;
    }
    contributions[m] = contributions[m]! - deduction;
    reductions(m).add({
      'type': 'Krurodaya',
      'lagna_minutes': lagnaMinutes,
      'reduction': deduction,
      'halved_by_benefic': beneficInLagna.isNotEmpty,
    });
  }

  for (final p in contributions.keys) {
    details[p]!['final'] = contributions[p];
  }
  return {
    'Total_Years': pySum(contributions.values),
    'Contributions': contributions,
    'Harana_Details': details,
  };
}

/// Strengths within this many virupas count as equal.
const double _strengthTieVirupas = 1e-4;

// `_bala_number`: a non-bool int or float as a float, else None.
double? _balaNumber(Object? value) => value is num ? value.toDouble() : null;

// Python `sum()` of int/float values (CPython 3.12+): ints accumulate
// exactly until the first float; in the float loop floats use Neumaier
// compensation while ints are added to the running total without it.
num _sumYears(List<Object?> values) {
  var i = 0;
  var acc = 0;
  while (i < values.length && values[i] is int) {
    acc += values[i]! as int;
    i++;
  }
  if (i == values.length) {
    return acc;
  }
  var f = acc.toDouble();
  var c = 0.0;
  for (final v in values.skip(i)) {
    if (v is int) {
      f += v;
      continue;
    }
    final x = (v! as num).toDouble();
    final t = f + x;
    if (f.abs() >= x.abs()) {
      c += (f - t) + x;
    } else {
      c += (x - t) + f;
    }
    f = t;
  }
  if (c != 0.0 && c.isFinite) {
    f += c;
  }
  return f;
}

/// Picks Pindayu, Amsayu or Nisargayu by the strongest of Sun, Moon and
/// Lagna; equal strengths average the tied methods.
Map<String, Object?> calculateVarahamihiraAyurdaya(
  Map<String, double> planets,
  double ascLon,
  double sunLon,
  double moonLon, {
  Map<String, Object?>? planetaryStates,
  Map<String, Object?>? shadbala,
  Object? lagnaBala,
  Map<String, Object?>? pindayuResult,
  Map<String, Object?>? amsayuResult,
  Map<String, Object?>? nisargayuResult,
}) {
  final pind = (pindayuResult != null && pindayuResult.isNotEmpty)
      ? pindayuResult
      : calculatePindayu(planets, ascLon, sunLon, moonLon, planetaryStates);
  final amsa = (amsayuResult != null && amsayuResult.isNotEmpty)
      ? amsayuResult
      : calculateAmsayu(planets, ascLon);
  final nis = (nisargayuResult != null && nisargayuResult.isNotEmpty)
      ? nisargayuResult
      : calculateNisargayu(planets, ascLon,
          sunLon: sunLon, planetaryStates: planetaryStates);
  Object? years(Map<String, Object?> m) =>
      m.containsKey('Total_Years') ? m['Total_Years'] : 0.0;
  final yearOf = <String, Object?>{
    'Amsayu': years(amsa),
    'Pindayu': years(pind),
    'Nisargayu': years(nis),
  };
  final full = {'Amsayu': amsa, 'Pindayu': pind, 'Nisargayu': nis};

  final sb = shadbala ?? const <String, Object?>{};
  final sunBala = _balaNumber(sb['Sun']);
  final moonBala = _balaNumber(sb['Moon']);
  final lagna = _balaNumber(lagnaBala);
  final base = <String, Object?>{
    'Pindayu_Years': yearOf['Pindayu'],
    'Amsayu_Years': yearOf['Amsayu'],
    'Nisargayu_Years': yearOf['Nisargayu'],
    'Strength_Source': 'Sun and Moon are shadbala virupas. Lagna is 1st-house '
        "bhava bala in virupas, not the lagna lord's shadbala.",
  };
  if (sunBala == null || moonBala == null || lagna == null) {
    return {
      ...base,
      'Method_Selected': null,
      'Selected_Years': null,
      'Tied_Methods': <String>[],
      'Strengths_Virupas': {'Lagna': lagna, 'Sun': sunBala, 'Moon': moonBala},
      'Reason': 'Lagna, Sun, and Moon strengths were not supplied. Dignity '
          'buckets are not used, and the three year-counts are not averaged.',
      'Result': null,
    };
  }

  final strengths = [
    ('Lagna', lagna, 'Amsayu'),
    ('Sun', sunBala, 'Pindayu'),
    ('Moon', moonBala, 'Nisargayu'),
  ];
  var top = strengths[0].$2;
  for (final s in strengths.skip(1)) {
    if (s.$2 > top) {
      top = s.$2;
    }
  }
  final tied = [
    for (final s in strengths)
      if ((s.$2 - top).abs() <= _strengthTieVirupas) s,
  ];
  final tiedMethods = [for (final s in tied) s.$3];
  final named =
      strengths.map((s) => '${s.$1} ${pyFormatF(s.$2, 2)}').join(', ');
  final String method;
  final Object? selected;
  final String reason;
  final Object? result;
  if (tiedMethods.length == 1) {
    method = tiedMethods[0];
    selected = yearOf[method];
    reason = '$named virupas. The ${tied[0].$1} is strongest, so $method. '
        'Unequal methods are not averaged.';
    result = full[method];
  } else {
    method = 'Average of ${tiedMethods.join(' and ')}';
    final total = _sumYears([for (final n in tiedMethods) yearOf[n]]);
    // An int total divides exactly below 2**53, as Python's int / int.
    selected = total / tiedMethods.length;
    if (tiedMethods.length == 3) {
      reason = '$named virupas. All three strengths are equal, so Amsayu, '
          'Pindayu, and Nisargayu are averaged.';
    } else {
      final leftOut =
          strengths.firstWhere((s) => !tiedMethods.contains(s.$3)).$3;
      reason = '$named virupas. ${tiedMethods.join(' and ')} are tied and '
          'stronger than $leftOut, so only the tied methods are averaged.';
    }
    result = {
      'Total_Years': selected,
      'Averaged_Methods': tiedMethods,
      'Components': {for (final n in tiedMethods) n: full[n]},
      'Note': 'Average of methods whose reference strengths are equal. '
          'Methods that are not tied are excluded.',
    };
  }

  return {
    ...base,
    'Method_Selected': method,
    'Selected_Years': selected,
    'Tied_Methods': tiedMethods,
    'Strengths_Virupas': {'Lagna': lagna, 'Sun': sunBala, 'Moon': moonBala},
    'Reason': reason,
    'Result': result,
  };
}
