/// Port of `astrology/constants.py`.
///
/// The data (243 module-level constants) is generated verbatim into
/// `constants_data.dart` and re-exported here. This file holds the
/// `LalKitabRemedy` class and the dasha functions defined in constants.py.
library;

import '../horoscope/divisional.dart' show divisional;
import '../horoscope/points.dart' show horaLagna, varnadaLagna;
import '../utils.dart' show getPlanetDignity;
import 'constants_data.dart';
import 'core.dart'
    show addPeriod, getDurationYmd, getHouseNumFromLagna, getSign, getSignLon;
import 'py_compat.dart';

export 'constants_data.dart';

/// Python `get_degree_in_sign` (alias of `core.get_sign_lon`).
double getDegreeInSign(double lon) => getSignLon(lon);

/// Lal Kitab remedy record.
class LalKitabRemedy {
  const LalKitabRemedy(
    this.description,
    this.type, [
    this.planet,
    this.house,
    this.durationDays = 43,
  ]);

  final String description;
  final String type;
  final String? planet;
  final int? house;
  final int durationDays;

  Map<String, Object?> toDict() => {
        'description': description,
        'type': type,
        'planet': planet,
        'house': house,
        'duration': durationDays,
      };
}

typedef PyDict = Map<String, Object?>;

num _get0(Map<String, double> m, String k) => m[k] ?? 0;

/// Score for dual lordship resolution: (conjoined count * 100) + degree.
num getPlanetStrengthScore(
  String planetName,
  Map<String, double> planets,
  Map<int, List<String>> signsOccupants,
) {
  if (!planets.containsKey(planetName)) {
    return 0;
  }
  final lon = planets[planetName]!;
  final sign = pyInt(lon / 30);

  // 1. Conjunction count
  final count = (signsOccupants[sign] ?? const <String>[]).length;

  // 2. Degree score (fractional 0.0-30.0)
  final deg = getDegreeInSign(lon);

  return (count * 100) + deg;
}

/// Position and name of the stronger lord for Scorpio/Aquarius; the standard
/// lord for other signs.
(double?, String) getStrongerLordSign(
  int signIdx,
  Map<String, double> planets,
  Map<int, List<String>> signsOccupants,
) {
  if (!dualLords.containsKey(signIdx)) {
    final lord = pyMapGet(signLords, signIdx);
    return (planets[lord], lord);
  }

  // Dual Case
  final pair = dualLords[signIdx]!;
  final l1 = pair[0];
  final l2 = pair[1];

  final s1 = getPlanetStrengthScore(l1, planets, signsOccupants);
  final s2 = getPlanetStrengthScore(l2, planets, signsOccupants);

  final stronger = s1 >= s2 ? l1 : l2;

  return (planets[stronger], stronger);
}

/// Chara dasha years for a sign: count from sign to lord (odd forward, even
/// backward; Taurus and Scorpio forward, Aquarius backward). 0 becomes 12.
int calculateCharaYears(
  int signIdx,
  Map<String, double> planets,
  Map<int, List<String>> signsOccupants,
) {
  // 1. Determine Lord Position
  final (lordLon, _) = getStrongerLordSign(signIdx, planets, signsOccupants);
  if (lordLon == null) {
    return 1; // Error fallback
  }

  final lordSign = pyInt(lordLon / 30);

  // 2. Determine Direction for Year Counting
  final isOdd = pyIntMod(signIdx + 1, 2) != 0;
  final isTaurus = signIdx == 1;
  final isScorpio = signIdx == 7;
  final isAquarius = signIdx == 10;

  bool isForward;
  if (isTaurus) {
    isForward = true; // Exception
  } else if (isScorpio) {
    isForward = true; // Exception
  } else if (isAquarius) {
    isForward = false; // Exception
  } else {
    isForward = isOdd;
  }

  var count = 0;
  if (isForward) {
    if (lordSign >= signIdx) {
      count = (lordSign - signIdx) + 1;
    } else {
      count = (12 - signIdx + lordSign) + 1;
    }
  } else {
    if (lordSign <= signIdx) {
      count = (signIdx - lordSign) + 1;
    } else {
      count = (signIdx + 12 - lordSign) + 1;
    }
  }

  // Years = Count - 1
  var years = count - 1;
  if (years == 0) {
    years = 12;
  }

  return years;
}

List<PyDict> generateCharaSubPeriods(
  PyDateTime startDate,
  int signIdx,
  double parentYears,
  int currentDepth,
  int maxDepth,
  Map<String, double> planets,
  Map<int, List<String>> occupants,
) {
  if (currentDepth > maxDepth) {
    return [];
  }

  final subPeriods = <PyDict>[];
  final subDurationYears = parentYears / 12.0;

  // Sequence based on Odd/Even nature of the PARENT Sign
  final isOdd = pyIntMod(signIdx + 1, 2) != 0;
  final isDirect = isOdd;

  var currentStart = startDate;

  for (var k = 0; k < 12; k++) {
    int currentSignIdx;
    if (isDirect) {
      currentSignIdx = pyIntMod(signIdx + 1 + k, 12);
    } else {
      final val = signIdx - 1 - k;
      currentSignIdx = pyIntMod(val, 12);
    }

    final daysTotal = subDurationYears * 365.2425;
    final endDate = currentStart.addMicros(pyTimedeltaMicros(days: daysTotal));

    final node = <String, Object?>{
      'sign': zodiacSigns[currentSignIdx],
      'idx': currentSignIdx,
      'start': currentStart,
      'end': endDate,
      'level': currentDepth,
    };

    if (currentDepth < maxDepth) {
      node['sub_periods'] = generateCharaSubPeriods(
        currentStart,
        currentSignIdx,
        subDurationYears,
        currentDepth + 1,
        maxDepth,
        planets,
        occupants,
      );
    }

    subPeriods.add(node);
    currentStart = endDate;
  }

  return subPeriods;
}

/// Chara dasha timeline.
List<PyDict> getCharaDashaSequence(PyDict birthData, [int depth = 1]) {
  final planets = birthData['planets']! as Map<String, double>;
  final ascLon = birthData['ascendant']! as double;
  final ascSign = pyInt(ascLon / 30);

  // Precompute occupants
  final occupants = <int, List<String>>{};
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    final s = pyInt(lon / 30);
    occupants.putIfAbsent(s, () => <String>[]).add(p);
  }

  // 1. Determine Sequence Direction based on LAGNA
  final isLagnaOdd = pyIntMod(ascSign + 1, 2) != 0;

  final sequence = <int>[];
  if (isLagnaOdd) {
    for (var i = 0; i < 12; i++) {
      sequence.add(pyIntMod(ascSign + i, 12));
    }
  } else {
    for (var i = 0; i < 12; i++) {
      var val = ascSign - i;
      if (val < 0) {
        val += 12;
      }
      sequence.add(val);
    }
  }

  // 2. Generate Timeline
  final timeline = <PyDict>[];
  var currentDate = birthData['date']! as PyDateTime;

  for (final signIdx in sequence) {
    final years = calculateCharaYears(signIdx, planets, occupants);

    final endDate = currentDate.addMicros(
      pyTimedeltaMicros(days: years * 365.2425),
    );

    final entry = <String, Object?>{
      'sign': pyListIndex(zodiacSigns, signIdx),
      'idx': signIdx,
      'years': years,
      'start': currentDate,
      'end': endDate,
      'level': 1,
    };

    if (depth > 1) {
      entry['sub_periods'] = generateCharaSubPeriods(
        currentDate,
        signIdx,
        years.toDouble(),
        2,
        depth,
        planets,
        occupants,
      );
    }

    timeline.add(entry);

    currentDate = endDate;
  }

  return timeline;
}

// =============================================================================
// 4. NARAYANA DASHA
// =============================================================================

int getNarayanaPeriod(int signIdx, Map<String, double> planets) {
  final lord = pyMapGet(signLords, signIdx);
  final llon = _get0(planets, lord);
  final ls = pyInt(llon / 30);
  final dist = oddFooted.contains(signIdx)
      ? pyIntMod(ls - signIdx + 12, 12)
      : pyIntMod(signIdx - ls + 12, 12);
  var y = dist != 0 ? dist : 12;
  if (exaltationSigns[lord] == ls) {
    y = y + 1 < 12 ? y + 1 : 12;
  }
  if (debilitationSigns[lord] == ls) {
    y = y - 1 > 0 ? y - 1 : 0;
  }
  return y;
}

int _countIn(Map<String, double> planets, int sign) => [
      for (final p in planets.keys)
        if (pyInt(planets[p]! / 30) == sign) p,
    ].length;

List<PyDict> calculateNarayanaDasha(int ascSign, Map<String, double> planets) {
  final s7 = pyIntMod(ascSign + 6, 12);
  final start =
      _countIn(planets, ascSign) >= _countIn(planets, s7) ? ascSign : s7;
  final fwd = oddFooted.contains(pyIntMod(start + 8, 12));
  final res = <PyDict>[];
  var curS = start;
  var age = 0;
  for (var i = 0; i < 12; i++) {
    final y = getNarayanaPeriod(curS, planets);
    res.add(
        {'sign': curS, 'duration': y, 'start_age': age, 'end_age': age + y});
    age += y;
    curS = fwd ? pyIntMod(curS + 1, 12) : pyIntMod(curS - 1, 12);
  }
  return res;
}

// =============================================================================
// 5. DRIG DASHA
// =============================================================================

List<int> getRashiAspects(int s) {
  if (movableSigns.contains(s)) {
    return [
      for (final x in fixedSigns)
        if (![pyIntMod(s + 1, 12), pyIntMod(s - 1, 12)].contains(x)) x,
    ];
  }
  if (fixedSigns.contains(s)) {
    return [
      for (final x in movableSigns)
        if (![pyIntMod(s + 1, 12), pyIntMod(s - 1, 12)].contains(x)) x,
    ];
  }
  return [
    for (final x in dualSigns)
      if (x != s) x,
  ];
}

List<PyDict> calculateDrigDasha(int ascSign, Map<String, double> planets) {
  final seeds = [
    pyIntMod(ascSign + 8, 12),
    pyIntMod(ascSign + 9, 12),
    pyIntMod(ascSign + 10, 12),
  ];
  final res = <PyDict>[];
  var age = 0;
  for (final root in seeds) {
    for (final s in [root, ...(getRashiAspects(root)..sort())]) {
      final y = getNarayanaPeriod(s, planets);
      res.add({
        'sign': s,
        'duration': y,
        'start_age': age,
        'end_age': age + y,
      });
      age += y;
    }
  }
  return res;
}

// =============================================================================
// 6. SHOOLA DASHA
// =============================================================================

List<PyDict> calculateShoolaDasha(int ascSign, Map<String, double> planets) {
  final s1 = ascSign;
  final s7 = pyIntMod(ascSign + 6, 12);

  int occ(int s) => _countIn(planets, s);

  final start = occ(s1) >= occ(s7) ? s1 : s7;
  final res = <PyDict>[];
  var age = 0.0;
  for (var i = 0; i < 12; i++) {
    final s = pyIntMod(start + i, 12);
    res.add({
      'sign': zodiacSigns[s],
      'idx': s,
      'duration': 9.0,
      'start_age': age,
      'end_age': age + 9.0,
    });
    age += 9.0;
  }
  return res;
}

// =============================================================================
// 7. KAALACHAKRA DASHA
// =============================================================================

PyDict calculateKaalaChakraDasha(double moonLon) {
  const span = 13.333333333333334;
  final nIdx = pyInt(moonLon / span);
  final p = pyInt(pyMod(moonLon, span) / (span / 4.0)) + 1;
  final isSavya = savyaNaks.contains(nIdx);
  final seq = (isSavya ? savyaSeqs : apSeqs)[p] ?? const <int>[];
  final frac = pyMod(moonLon, span / 4.0) / (span / 4.0);
  final bal =
      pyMapGet(kcdYears, pyListIndex(seq, 0)) * (isSavya ? 1.0 - frac : frac);

  // Deha and Jeeva calculation
  final dehaSign = zodiacSigns[seq[0]];
  final jeevaSign = zodiacSigns[seq.length > 4 ? seq[4] : seq[0]];

  final res = <PyDict>[];
  var age = 0.0;
  int? prevS;
  final doubled = [...seq, ...seq];
  for (var i = 0; i < doubled.length; i++) {
    final s = doubled[i];
    final d = i == 0 ? bal : pyMapGet(kcdYears, s);

    // Determine Gati (movement pattern)
    var gati = 'Normal';
    if (prevS != null) {
      final diff = pyIntMod(s - prevS, 12);
      if (diff == 1 || diff == 11) {
        gati = 'Normal';
      } else if (diff > 1 && diff < 6) {
        gati = 'Atichara'; // Fast forward
      } else if (diff > 6 && diff < 11) {
        gati = 'Mandagati'; // Slow/retrograde
      } else if (diff == 0) {
        gati = 'Stambhana'; // Stopped
      }
    }

    res.add({
      'sign': zodiacSigns[s],
      'sign_id': s,
      'duration': d,
      'start_age': age,
      'end_age': age + d,
      'gati': gati,
    });
    prevS = s;
    age += d;
    if (age > 120) {
      break;
    }
  }

  return {
    'type': isSavya ? 'Savya' : 'Apsavya',
    'nakshatra_pada': p,
    'deha_sign': dehaSign,
    'jeeva_sign': jeevaSign,
    'dashas': res,
  };
}

// =============================================================================
// 8. CONDITIONAL DASHAS
// =============================================================================

PyDict checkConditionDashas(
  PyDict birthData,
  Map<String, double> planets,
  int ascSign,
  double sunLon,
  double moonLon,
) {
  final res = <String, Object?>{};
  final angle = pyMod(moonLon - sunLon, 360);
  final isShukla = angle / 12 < 15;
  final paksha = isShukla ? 'Shukla Paksha' : 'Krishna Paksha';

  final adRaw = birthData.containsKey('ascendant_degree')
      ? birthData['ascendant_degree']! as num
      : 0.0;
  final ad = adRaw is int ? pyIntMod(adRaw, 30) : pyMod(adRaw as double, 30);
  bool horaSun;
  if (pyIntMod(ascSign, 2) == 0) {
    horaSun = ad < 15;
  } else {
    horaSun = ad >= 15;
  }
  final horaType = horaSun ? 'Sun Hora' : 'Moon Hora';

  // Birth time (day/night)
  final isDay = pyIntMod(pyInt(sunLon / 30) - ascSign, 12) >= 6;
  final birthTime = isDay ? 'Day' : 'Night';

  // Shodashottari
  var app = (!isShukla && horaSun) || (isShukla && !horaSun);
  res['Shodashottari'] = {
    'applicable': app,
    'reason': 'Birth is $paksha, Lagna in $horaType. '
        '(${pySplit(paksha)[0]}+${pySplit(horaType)[0]}Hora)',
  };

  // Dwisaptati Sama
  final ll = pyMapGet(signLords, ascSign);
  final l7 = pyMapGet(signLords, pyIntMod(ascSign + 6, 12));
  final llSign = pyInt(pyMapGet(planets, ll) / 30);
  final l7Sign = pyInt(pyMapGet(planets, l7) / 30);
  app = (llSign == pyIntMod(ascSign + 6, 12)) || (l7Sign == ascSign);
  res['Dwisaptati_Sama'] = {
    'applicable': app,
    'reason': 'LagnaLord in 7th or 7thLord in Lagna',
  };

  // Dwadashottari applies when the ascendant is in a navamsha of Venus
  // (BPHS 27-28, shukramshake): Taurus or Libra, not Leo.
  final adMod =
      ad is int ? pyIntMod(ad, 30).toDouble() : pyMod(ad as double, 30);
  final ascNavamsa = pyIntMod(
    ascSign * 9 + pyInt(adMod / (30 / 9)),
    12,
  );
  final venusOwned = ascNavamsa == 1 || ascNavamsa == 6;
  final ownership = venusOwned ? 'Venus Owned' : 'Not Venus Owned';
  res['Dwadashottari'] = {
    'applicable': venusOwned,
    'reason': 'Lagna Navamsa is ${zodiacSigns[ascNavamsa]}. ($ownership)',
  };

  // Shat-Trimshat Sama
  app = (isDay && horaSun) || (!isDay && !horaSun);
  res['Shat_Trimshat_Sama'] = {
    'applicable': app,
    'reason': 'Birth is $birthTime, Lagna in $horaType. '
        '($birthTime+${pySplit(horaType)[0]}Hora)',
  };
  return res;
}

// =============================================================================
// 9. STHIRA & ASHTOTTARI (Symmetry)
// =============================================================================

List<PyDict> getSthiraDasha(PyDict birthData) {
  final p = birthData['planets']! as Map<String, double>;
  final s = pyInt((birthData['ascendant']! as double) / 30);
  final d = birthData['date']! as PyDateTime;
  final cands = [
    pyMapGet(signLords, pyIntMod(s + 5, 12)),
    pyMapGet(signLords, pyIntMod(s + 7, 12)),
    pyMapGet(signLords, pyIntMod(s + 11, 12)),
  ];
  var best = cands[0];
  var bestS = -1;
  for (final c in cands) {
    var score = getPlanetDignity(c, pyMapGet(p, c)) == 'Exalted' ? 100 : 0;
    if (oddSigns.contains(pyInt(p[c]! / 30))) {
      score += 50;
    }
    if (score > bestS) {
      best = c;
      bestS = score;
    }
  }
  var curS = pyInt(p[best]! / 30);
  final res = <PyDict>[];
  var curD = d;
  for (var i = 0; i < 12; i++) {
    final y =
        movableSigns.contains(curS) ? 7 : (fixedSigns.contains(curS) ? 8 : 9);
    final end = curD.addMicros(pyTimedeltaMicros(days: y * 365.2425));
    res.add({
      'sign': zodiacSigns[curS],
      'years': y,
      'start': curD,
      'end': end,
    });
    curD = end;
    curS = pyIntMod(curS + 1, 12);
  }
  return res;
}

// =============================================================================
// 10. NAVAMSHA DASHA (Jaimini)
// =============================================================================

/// Jaimini Navamsha Dasha on D9 positions computed here.
List<PyDict> calculateNavamshaDasha(
  double d1AscLon,
  Map<String, double> planets,
) {
  // Calculate D9
  final d9Planets = <String, double>{};
  final (d9AscS, _) = divisional(d1AscLon, 9);
  final d9AscSign = d9AscS;

  for (final MapEntry(key: p, value: lon) in planets.entries) {
    final (s, d) = divisional(lon, 9);
    d9Planets[p] = (s * 30) + d; // Store as longitude for consistency
  }

  // Start: Odd=Lagna, Even=7th
  final isOdd = oddSigns.contains(d9AscSign) || (pyIntMod(d9AscSign, 2) == 0);

  final startSign = isOdd ? d9AscSign : pyIntMod(d9AscSign + 6, 12);
  final direction = isOdd ? 1 : -1;

  final res = <PyDict>[];
  var currentAge = 0.0;

  // Cycle 12 signs
  for (var i = 0; i < 12; i++) {
    final currS = pyIntMod(startSign + (i * direction), 12);

    // Count to Lord
    final lord = pyMapGet(signLords, currS);
    final lordLon = _get0(d9Planets, lord);
    final lordS = pyInt(lordLon / 30);

    final isCurrOdd = oddSigns.contains(currS) || (pyIntMod(currS, 2) == 0);

    int count;
    if (isCurrOdd) {
      // Direct
      count = pyIntMod(lordS - currS, 12);
      if (count == 0) {
        count = 12; // Own sign -> 12
      } else {
        count += 1; // 1-based
      }
    } else {
      // Reverse
      count = pyIntMod(currS - lordS, 12);
      if (count == 0) {
        count = 12;
      } else {
        count += 1;
      }
    }

    var years = (count - 1).toDouble();

    // Exception Check (12th from Sign)
    if (count == 12) {
      years = 12.0;
    }

    res.add({
      'sign': zodiacSigns[currS],
      'duration': years,
      'start_age': currentAge,
      'end_age': currentAge + years,
    });
    currentAge += years;
  }

  return res;
}

// =============================================================================
// 11. MANDOOKA DASHA (Frog Jump)
// =============================================================================

/// Mandooka Dasha: sequence 1, 4, 7, 10, ...; movable 7, fixed 8, dual 9.
/// Applicable when 4 or more planets (not nodes) are in kendras.
PyDict calculateMandookaDasha(int ascSign, Map<String, double> planets) {
  const kendraHouses = [1, 4, 7, 10];
  var planetsInKendra = 0;
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    if (['Rahu', 'Ketu'].contains(p)) {
      continue;
    }
    final h = getHouseNumFromLagna(getSign(lon), ascSign);
    if (kendraHouses.contains(h)) {
      planetsInKendra += 1;
    }
  }

  final isApplicable = planetsInKendra >= 4;

  final isOdd = oddSigns.contains(ascSign) || (pyIntMod(ascSign, 2) == 0);
  final start = isOdd ? ascSign : pyIntMod(ascSign + 6, 12);

  final step = isOdd ? 3 : -3;

  final res = <PyDict>[];
  var currentAge = 0.0;

  var curr = start;
  for (var i = 0; i < 12; i++) {
    int y;
    if (movableSigns.contains(curr)) {
      y = 7;
    } else if (fixedSigns.contains(curr)) {
      y = 8;
    } else {
      y = 9;
    }

    res.add({
      'sign': zodiacSigns[curr],
      'duration': y.toDouble(),
      'start_age': currentAge,
      'end_age': currentAge + y.toDouble(),
    });
    currentAge += y.toDouble();

    curr = pyIntMod(curr + step, 12);
  }

  return {
    'is_applicable': isApplicable,
    'planets_in_kendra_count': planetsInKendra,
    'dashas': res,
  };
}

// =============================================================================
// 12-19. CONDITIONAL NAKSHATRA DASHAS
// =============================================================================

PyDict _md(
  String lord,
  PyDateTime start,
  PyDateTime end,
  num duration,
  List<PyDict> sub,
) =>
    {
      'lord': lord,
      'start': start,
      'end': end,
      'duration': duration,
      'sub_periods': sub,
    };

PyDateTime _addYears(PyDateTime from, double years) {
  final (y, m, d) = getDurationYmd(years);
  return addPeriod(from, y, m, d);
}

/// Ashtottari Dasha (108 years), "Ardra-adi" 27-nakshatra lord mapping.
List<PyDict> calculateAshtottariDasha(PyDict birthData) {
  final moonLon = (birthData['planets']! as Map<String, double>)['Moon']!;

  final nMap = <int, String>{};
  for (final n in [5, 6, 7, 8]) {
    nMap[n] = 'Sun';
  }
  for (final n in [9, 10, 11]) {
    nMap[n] = 'Moon';
  }
  for (final n in [12, 13, 14, 15]) {
    nMap[n] = 'Mars';
  }
  for (final n in [16, 17, 18]) {
    nMap[n] = 'Mercury';
  }
  for (final n in [19, 20, 21]) {
    nMap[n] = 'Saturn';
  }
  for (final n in [22, 23, 24]) {
    nMap[n] = 'Jupiter';
  }
  for (final n in [25, 26, 0, 1]) {
    nMap[n] = 'Rahu';
  }
  for (final n in [2, 3, 4]) {
    nMap[n] = 'Venus';
  }

  const span = 13.3333333333;
  var nakIdx = pyInt(moonLon / span);
  if (nakIdx > 26) {
    nakIdx = 26;
  }

  // Start Lord
  final startLord = pyMapGet(nMap, nakIdx);

  // Balance
  final degInNak = pyMod(moonLon, span);
  final frac = degInNak / span;

  // Years
  final yMap = {for (final (k, v) in ashtottariOrder) k: v};

  final totalY = yMap[startLord]!;
  final balY = totalY * (1.0 - frac);

  final res = <PyDict>[];
  var sIdx = 0;
  for (var i = 0; i < ashtottariOrder.length; i++) {
    if (ashtottariOrder[i].$1 == startLord) {
      sIdx = i;
      break;
    }
  }

  var currDate = birthData['date']! as PyDateTime;

  // First Dasha (Balance)
  final end1 = _addYears(currDate, balY);
  res.add(
    _md(
      startLord,
      currDate,
      end1,
      balY,
      generateConditionalSubPeriods(
        startLord,
        currDate,
        balY,
        ashtottariOrder,
        108,
        isAshtottari: true,
      ),
    ),
  );
  currDate = end1;

  // Loop for 108 years
  for (var k = 1; k < 9; k++) {
    final idx = pyIntMod(sIdx + k, 8);
    final (lordNext, yNext) = ashtottariOrder[idx];
    final end2 = _addYears(currDate, yNext.toDouble());
    res.add(
      _md(
        lordNext,
        currDate,
        end2,
        yNext,
        generateConditionalSubPeriods(
          lordNext,
          currDate,
          yNext.toDouble(),
          ashtottariOrder,
          108,
          isAshtottari: true,
        ),
      ),
    );
    currDate = end2;
  }

  return res;
}

/// Shared body of the count-from-a-nakshatra conditional dashas
/// (Shodashottari, Dwadashottari, Shat-Trimshat, Panchottari, Shatabdika,
/// Chaturashiti). Each Python function is this exact sequence with its own
/// order, anchor nakshatra, cycle length and total years.
List<PyDict> _countedDasha(
  PyDict birthData,
  List<(String, int)> order,
  int anchor,
  int cycle,
  int total,
) {
  final moonLon = (birthData['planets']! as Map<String, double>)['Moon']!;
  const span = 13.3333333333;
  final nakIdx = pyInt(moonLon / span);

  var count = nakIdx - anchor;
  if (count < 0) {
    count += 27;
  }

  final seqIdx = pyIntMod(count, cycle);
  final (startLord, totalY) = pyListIndex(order, seqIdx);

  final degIn = pyMod(moonLon, span);
  final frac = degIn / span;
  final balY = totalY * (1.0 - frac);

  final res = <PyDict>[];
  var currDate = birthData['date']! as PyDateTime;

  final end1 = _addYears(currDate, balY);
  res.add(
    _md(
      startLord,
      currDate,
      end1,
      balY,
      generateConditionalSubPeriods(startLord, currDate, balY, order, total),
    ),
  );
  currDate = end1;

  for (var k = 1; k < cycle; k++) {
    final idx = pyIntMod(seqIdx + k, cycle);
    final (lord, y) = order[idx];
    final end2 = _addYears(currDate, y.toDouble());
    res.add(
      _md(
        lord,
        currDate,
        end2,
        y,
        generateConditionalSubPeriods(
          lord,
          currDate,
          y.toDouble(),
          order,
          total,
        ),
      ),
    );
    currDate = end2;
  }

  return res;
}

/// Shodashottari (116 years): count from Pushya (7), divide by 8.
List<PyDict> calculateShodashottariDasha(PyDict birthData) =>
    _countedDasha(birthData, shodashottariOrder, 7, 8, 116);

/// Dwisaptati Sama (72 years): all planets 9 years; count from Moola (18).
List<PyDict> calculateDwisaptatiDasha(PyDict birthData) {
  final moonLon = (birthData['planets']! as Map<String, double>)['Moon']!;
  const span = 13.3333333333;
  final nakIdx = pyInt(moonLon / span);

  // Moola is Index 18
  var count = nakIdx - 18;
  if (count < 0) {
    count += 27;
  }

  final seqIdx = pyIntMod(count, 8);
  final (startLord, _) = pyListIndex(dwisaptatiOrder, seqIdx); // Always 9

  final degIn = pyMod(moonLon, span);
  final frac = degIn / span;
  final balY = 9.0 * (1.0 - frac);

  final res = <PyDict>[];
  var currDate = birthData['date']! as PyDateTime;

  final end1 = _addYears(currDate, balY);
  res.add(
    _md(
      startLord,
      currDate,
      end1,
      balY,
      generateConditionalSubPeriods(
        startLord,
        currDate,
        balY,
        dwisaptatiOrder,
        72,
      ),
    ),
  );
  currDate = end1;

  // Next 7
  for (var k = 1; k < 8; k++) {
    final idx = pyIntMod(seqIdx + k, 8);
    final (lord, _) = dwisaptatiOrder[idx];
    final end2 = _addYears(currDate, 9);
    res.add(
      _md(
        lord,
        currDate,
        end2,
        9.0,
        generateConditionalSubPeriods(lord, currDate, 9.0, dwisaptatiOrder, 72),
      ),
    );
    currDate = end2;
  }

  return res;
}

/// Dwadashottari (112 years): count from Revati (26), divide by 8.
List<PyDict> calculateDwadashottariDasha(PyDict birthData) =>
    _countedDasha(birthData, dwadashottariOrder, 26, 8, 112);

/// Shat-Trimshat Sama (36 years): count from Shravana (21), divide by 8.
List<PyDict> calculateShatTrimshatDasha(PyDict birthData) =>
    _countedDasha(birthData, shatTrimshatOrder, 21, 8, 36);

/// Generic sub-period generator for conditional dashas.
List<PyDict> generateConditionalSubPeriods(
  String mdLord,
  PyDateTime mdStart,
  num mdDuration,
  List<(String, int)> orderList,
  int totalCycle, {
  bool isAshtottari = false,
}) {
  final res = <PyDict>[];
  var currStart = mdStart;

  // Sequence determination
  final lords = [for (final x in orderList) x.$1];
  final years = {for (final x in orderList) x.$1: x.$2};

  final idx = lords.indexOf(mdLord);
  if (idx < 0) {
    return [];
  }

  final List<String> seq;
  if (isAshtottari) {
    // Start from next planet, MD lord is last
    seq = [
      for (var i = 0; i < lords.length; i++)
        lords[pyIntMod(idx + i + 1, lords.length)],
    ];
  } else {
    // Standard: Start from MD lord
    seq = [
      for (var i = 0; i < lords.length; i++)
        lords[pyIntMod(idx + i, lords.length)],
    ];
  }

  for (final sl in seq) {
    final slBase = years[sl]!;
    final valY =
        (slBase.toDouble() / totalCycle.toDouble()) * mdDuration.toDouble();

    final end = _addYears(currStart, valY);

    res.add({'lord': sl, 'start': currStart, 'end': end, 'duration': valY});
    currStart = end;
  }

  return res;
}

/// Panchottari (105 years): count from Anuradha (16), divide by 7.
List<PyDict> calculatePanchottariDasha(PyDict birthData) =>
    _countedDasha(birthData, panchottariOrder, 16, 7, 105);

/// Shatabdika (100 years): count from Revati (26), divide by 7.
List<PyDict> calculateShatabdikaDasha(PyDict birthData) =>
    _countedDasha(birthData, shatabdikaOrder, 26, 7, 100);

/// Chaturashiti Sama (84 years): count from Swati (14), divide by 7.
List<PyDict> calculateChaturashitiDasha(PyDict birthData) =>
    _countedDasha(birthData, chaturashitiOrder, 14, 7, 84);

// =============================================================================
// 20. VARNADA DASHA (BPHS Ch. 6)
// =============================================================================

/// Varnada Dasha (BPHS): forward from Varnada Lagna, each sign running its
/// 1-based index from Aries in years (Aries 1, Taurus 2 ... Pisces 12).
List<PyDict> calculateVarnadaDasha(PyDict birthData) {
  final planets = pyMapGet(birthData, 'planets')! as Map<String, double>;
  final asc = pyMapGet(birthData, 'ascendant')! as double;
  final sun = pyMapGet(planets, 'Sun');

  // Need HL
  final birth = birthData.cast<String, Object>();
  final hl = horaLagna(birth, sun);
  final vlLon = varnadaLagna(asc, hl);
  final vlSign = pyInt(vlLon / 30);

  final res = <PyDict>[];
  var currDate = pyMapGet(birthData, 'date')! as PyDateTime;

  // Forward sequence 12 signs
  for (var i = 0; i < 12; i++) {
    final sIdx = pyIntMod(vlSign + i, 12);
    // Years = Index from Aries (1-based)
    final y = sIdx + 1;

    final (yInt, m, d) = getDurationYmd(y.toDouble());
    final end = addPeriod(currDate, yInt, m, d);

    res.add({
      'sign': zodiacSigns[sIdx],
      'idx': sIdx,
      'start': currDate,
      'end': end,
      'duration': y,
    });
    currDate = end;
  }

  return res;
}
