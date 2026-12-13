// Port of astrology/dasha/engine.py: Vimshottari, Yogini, Chara, Narayana,
// Drig, Shoola, Kaalachakra, the conditional and nakshatra dashas, and the
// Jaimini and Parashari sign dashas.
import '../core/constants_data.dart'
    show
        apSeqs,
        ashtottariOrder,
        chaturashitiOrder,
        dashaYears,
        debilitationSigns,
        dualLords,
        dualSigns,
        dwadashottariOrder,
        dwisaptatiOrder,
        exaltationSigns,
        fixedSigns,
        kcdYears,
        movableSigns,
        nakSpanDeg,
        oddFooted,
        oddSigns,
        panchottariOrder,
        savyaNaks,
        savyaSeqs,
        shatTrimshatOrder,
        shatabdikaOrder,
        shodashottariOrder,
        signLords,
        vimshottariOrder,
        yoginiOrder,
        yoginiYears,
        zodiacSigns;
import '../core/core.dart'
    show addPeriod, getDurationYmd, getHouseNumFromLagna, getSign, getSignLon;
import '../core/py_compat.dart';
import '../horoscope/divisional.dart' show divisional;
import '../horoscope/points.dart' show get28Nakshatra, horaLagna, varnadaLagna;
import '../jaimini/engine.dart' show charaKarakas;
import '../jaimini/longevity.dart' show calculateBrahma;
import '../utils.dart' show getPlanetDignity;

typedef BirthData = Map<String, Object>;

Map<String, double> _planets(BirthData b) =>
    pyMapGet(b, 'planets') as Map<String, double>;
PyDateTime _date(BirthData b) => pyMapGet(b, 'date') as PyDateTime;
double _asc(BirthData b) => pyMapGet(b, 'ascendant') as double;

/// `dt.replace(year=dt.year + y)`, falling back to day 28 (Feb 29).
PyDateTime _addYears(PyDateTime dt, int y) {
  try {
    return dt.replace(year: dt.year + y);
  } on PyValueError {
    return dt.replace(year: dt.year + y, day: 28);
  }
}

PyDateTime _plusDays(PyDateTime dt, num days) =>
    dt.addMicros(pyTimedeltaMicros(days: days));

// ==============================================================================
// COMMON HELPERS
// ==============================================================================

/// Subtracts Y, M, D from a date.
PyDateTime subtractPeriod(PyDateTime birthDate, int y, int m, num d) {
  var dt = birthDate.addMicros(-pyTimedeltaMicros(days: d));

  var targetM = dt.month - m;
  var targetY = dt.year;
  while (targetM < 1) {
    targetM += 12;
    targetY -= 1;
  }

  final daysInMonth = pyDaysInMonth(targetY, targetM);
  final newDay = dt.day < daysInMonth ? dt.day : daysInMonth;
  dt = dt.replace(year: targetY, month: targetM, day: newDay);

  try {
    return dt.replace(year: dt.year - y);
  } on PyValueError {
    return dt.replace(year: dt.year - y, day: 28);
  }
}

// ==============================================================================
// 1. VIMSOTTARI DASHA
// ==============================================================================

/// The birth dasha: its lord and logical start (birth minus the elapsed
/// part), end and balance.
Map<String, Object> getDashaBalance(double moonLon, PyDateTime birthDate) {
  var nakIdx = pyInt(moonLon / nakSpanDeg);
  if (nakIdx > 26) {
    nakIdx = 26;
  }

  final degreesInNak = pyMod(moonLon, nakSpanDeg);
  final fractionTraversed = degreesInNak / nakSpanDeg;

  final lordIdx = pyIntMod(nakIdx, 9);
  final lordName = vimshottariOrder[lordIdx];
  final years = dashaYears[lordName]!;

  final elapsedYearsFloat = years * fractionTraversed;
  final (eY, eM, eD) = getDurationYmd(elapsedYearsFloat, 1);
  final startDate = subtractPeriod(birthDate, eY, eM, eD);

  final endDate = startDate.replace(year: startDate.year + years);
  final balanceYears = years * (1.0 - fractionTraversed);

  return {
    'lord': lordName,
    'start': startDate,
    'end': endDate,
    'balance_years': balanceYears,
    'total_years': years,
    'lord_idx': lordIdx,
  };
}

List<Map<String, Object>> generateVimsottariSubPeriods(
  PyDateTime startDate,
  String lordName,
  double parentDurationYears,
  int currentDepth,
  int maxDepth,
) {
  if (currentDepth > maxDepth) {
    return [];
  }

  final subPeriods = <Map<String, Object>>[];
  var currentStart = startDate;

  final startIdx = vimshottariOrder.indexOf(lordName);
  if (startIdx < 0) {
    return [];
  }

  for (var i = 0; i < 9; i++) {
    final idx = pyIntMod(startIdx + i, 9);
    final subLord = vimshottariOrder[idx];
    final subYearsBase = dashaYears[subLord]!;

    final valY = (subYearsBase / 120.0) * parentDurationYears;

    final (y, m, d) = getDurationYmd(valY, 1);
    final endDate = addPeriod(currentStart, y, m, d);

    final node = <String, Object>{
      'lord': subLord,
      'level': currentDepth,
      'start': currentStart,
      'end': endDate,
    };

    if (currentDepth < maxDepth) {
      node['sub_periods'] = generateVimsottariSubPeriods(
        currentStart,
        subLord,
        valY,
        currentDepth + 1,
        maxDepth,
      );
    }

    subPeriods.add(node);
    currentStart = endDate;
  }

  return subPeriods;
}

List<Map<String, Object>> generateVimsottariSequence(
  BirthData birthData, {
  int depth = 5,
}) {
  final moon = pyMapGet(_planets(birthData), 'Moon');
  final dob = _date(birthData);

  final balance = getDashaBalance(moon, dob);

  final timeline = <Map<String, Object>>[];

  final startLordIdx = balance['lord_idx']! as int;
  var currentStart = balance['start']! as PyDateTime;

  final lifeEnd = dob.replace(year: dob.year + 100);

  for (var i = 0; i < 15; i++) {
    final idx = pyIntMod(startLordIdx + i, 9);
    final lord = vimshottariOrder[idx];
    final yDur = dashaYears[lord]!;

    final mdEnd = _addYears(currentStart, yDur);

    if (mdEnd.compareTo(dob) > 0) {
      final mdEntry = <String, Object>{
        'lord': lord,
        'level': 1,
        'start': currentStart,
        'end': mdEnd,
      };

      if (depth > 1) {
        mdEntry['sub_periods'] = generateVimsottariSubPeriods(
          currentStart,
          lord,
          yDur.toDouble(),
          2,
          depth,
        );
      }

      timeline.add(mdEntry);
    }

    currentStart = mdEnd;
    if (currentStart.compareTo(lifeEnd) > 0) {
      break;
    }
  }

  return timeline;
}

// ==============================================================================
// 2. YOGINI DASHA
// ==============================================================================

Map<String, Object> getYoginiBalance(double moonLon, PyDateTime dob) {
  const span = 13.333333333333334;
  final idx = pyInt(moonLon / span) + 1;
  final r = pyIntMod(idx + 3, 8);
  final rem = r != 0 ? r : 8;
  final lord = yoginiOrder[rem - 1];
  final years = yoginiYears[lord]!;
  final frac = pyMod(moonLon, span) / span;
  final (y, m, d) = getDurationYmd(years * frac);
  final start = subtractPeriod(dob, y, m, d);
  return {'lord': lord, 'start': start, 'idx': rem - 1};
}

List<Map<String, Object>> generateYoginiSubPeriods(
  PyDateTime start,
  String lord,
  num parentDur,
  int depth,
  int maxDepth,
) {
  if (depth > maxDepth) {
    return [];
  }
  final res = <Map<String, Object>>[];
  var cur = start;
  final sIdx = yoginiOrder.indexOf(lord);
  if (sIdx < 0) {
    throw PyValueError("'$lord' is not in list");
  }
  for (var i = 0; i < 8; i++) {
    final sl = yoginiOrder[pyIntMod(sIdx + i, 8)];
    final valY = (yoginiYears[sl]! / 36.0) * parentDur;
    final (y, m, d) = getDurationYmd(valY);
    final end = addPeriod(cur, y, m, d);
    final node = <String, Object>{
      'lord': sl,
      'level': depth,
      'start': cur,
      'end': end,
    };
    if (depth < maxDepth) {
      node['sub_periods'] =
          generateYoginiSubPeriods(cur, sl, valY, depth + 1, maxDepth);
    }
    res.add(node);
    cur = end;
  }
  return res;
}

List<Map<String, Object>> generateYoginiSequence(
  BirthData birthData, {
  int depth = 1,
}) {
  final bal =
      getYoginiBalance(pyMapGet(_planets(birthData), 'Moon'), _date(birthData));
  var cur = bal['start']! as PyDateTime;
  final sIdx = bal['idx']! as int;
  final dob = _date(birthData);
  final lifeEnd = dob.replace(year: dob.year + 100);
  final res = <Map<String, Object>>[];
  var i = 0;
  while (cur.compareTo(lifeEnd) < 0) {
    final lord = yoginiOrder[pyIntMod(sIdx + i, 8)];
    final dur = yoginiYears[lord]!;
    final end = cur.replace(year: cur.year + dur);
    if (end.compareTo(dob) > 0) {
      final entry = <String, Object>{
        'lord': lord,
        'start': cur,
        'end': end,
        'duration': dur,
        'level': 1,
      };
      if (depth > 1) {
        entry['sub_periods'] =
            generateYoginiSubPeriods(cur, lord, dur, 2, depth);
      }
      res.add(entry);
    }
    cur = end;
    i += 1;
  }
  return res;
}

// ==============================================================================
// 3. CHARA DASHA (Jaimini)
// ==============================================================================

/// Dual-lordship score: 100 per planet in the same sign plus the degrees.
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
  final count = (signsOccupants[sign] ?? const <String>[]).length;
  final deg = getSignLon(lon);
  return (count * 100) + deg;
}

/// Position and name of the (stronger) lord of a sign; Scorpio and
/// Aquarius compare their two lords.
(double?, String) getStrongerLordSign(
  int signIdx,
  Map<String, double> planets,
  Map<int, List<String>> signsOccupants,
) {
  if (!dualLords.containsKey(signIdx)) {
    final lord = pyMapGet(signLords, signIdx);
    return (planets[lord], lord);
  }
  final pair = dualLords[signIdx]!;
  final l1 = pair[0];
  final l2 = pair[1];
  final s1 = getPlanetStrengthScore(l1, planets, signsOccupants);
  final s2 = getPlanetStrengthScore(l2, planets, signsOccupants);
  final stronger = s1 >= s2 ? l1 : l2;
  return (planets[stronger], stronger);
}

/// Chara dasha years of a sign: counted to its lord, forward for odd signs
/// (and Taurus, Scorpio), backward for even (and Aquarius); 0 becomes 12.
int calculateCharaYears(
  int signIdx,
  Map<String, double> planets,
  Map<int, List<String>> signsOccupants,
) {
  final (lordLon, _) = getStrongerLordSign(signIdx, planets, signsOccupants);
  if (lordLon == null) {
    return 1;
  }

  final lordSign = pyInt(lordLon / 30);

  final isOdd = pyIntMod(signIdx + 1, 2) != 0;
  final bool isForward;
  if (signIdx == 1) {
    isForward = true;
  } else if (signIdx == 7) {
    isForward = true;
  } else if (signIdx == 10) {
    isForward = false;
  } else {
    isForward = isOdd;
  }

  int count;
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

  var years = count - 1;
  if (years == 0) {
    years = 12;
  }
  return years;
}

List<Map<String, Object>> generateCharaSubPeriods(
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

  final subPeriods = <Map<String, Object>>[];
  final subDurationYears = parentYears / 12.0;

  final isDirect = pyIntMod(signIdx + 1, 2) != 0;

  var currentStart = startDate;

  for (var k = 0; k < 12; k++) {
    final int currentSignIdx;
    if (isDirect) {
      currentSignIdx = pyIntMod(signIdx + 1 + k, 12);
    } else {
      currentSignIdx = pyIntMod(signIdx - 1 - k, 12);
    }

    final daysTotal = subDurationYears * 365.2425;
    final endDate = _plusDays(currentStart, daysTotal);

    final node = <String, Object>{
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

/// Chara dasha from the birth date: twelve signs from the lagna, forward
/// for an odd lagna and backward for an even one.
List<Map<String, Object>> getCharaDashaSequence(
  BirthData birthData, {
  int depth = 1,
}) {
  final planets = _planets(birthData);
  final ascLon = _asc(birthData);
  final ascSign = pyInt(ascLon / 30);

  final occupants = <int, List<String>>{};
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    (occupants[pyInt(lon / 30)] ??= []).add(p);
  }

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

  final timeline = <Map<String, Object>>[];
  var currentDate = _date(birthData);

  for (final signIdx in sequence) {
    final years = calculateCharaYears(signIdx, planets, occupants);
    final endDate = _plusDays(currentDate, years * 365.2425);

    final entry = <String, Object>{
      'sign': zodiacSigns[signIdx],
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

// ==============================================================================
// 4. NARAYANA DASHA
// ==============================================================================

int getNarayanaPeriod(int signIdx, Map<String, double> planets) {
  final lord = pyMapGet(signLords, signIdx);
  final llon = planets[lord] ?? 0.0;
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

int _occCount(Map<String, double> planets, int s) =>
    planets.values.where((lon) => pyInt(lon / 30) == s).length;

List<Map<String, Object>> calculateNarayanaDasha(
  int ascSign,
  Map<String, double> planets,
) {
  final s7 = pyIntMod(ascSign + 6, 12);
  final start =
      _occCount(planets, ascSign) >= _occCount(planets, s7) ? ascSign : s7;
  final fwd = oddFooted.contains(pyIntMod(start + 8, 12));
  final res = <Map<String, Object>>[];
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

// ==============================================================================
// 5. DRIG DASHA
// ==============================================================================

/// Rashi aspects as used by Drig dasha (movable to fixed except the
/// adjacent, fixed to movable except the adjacent, dual to dual).
List<int> getRashiAspects(int s) {
  final adj = [pyIntMod(s + 1, 12), pyIntMod(s - 1, 12)];
  if (movableSigns.contains(s)) {
    return [
      for (final x in fixedSigns)
        if (!adj.contains(x)) x,
    ];
  }
  if (fixedSigns.contains(s)) {
    return [
      for (final x in movableSigns)
        if (!adj.contains(x)) x,
    ];
  }
  return [
    for (final x in dualSigns)
      if (x != s) x,
  ];
}

List<Map<String, Object>> calculateDrigDasha(
  int ascSign,
  Map<String, double> planets,
) {
  final seeds = [
    pyIntMod(ascSign + 8, 12),
    pyIntMod(ascSign + 9, 12),
    pyIntMod(ascSign + 10, 12),
  ];
  final res = <Map<String, Object>>[];
  var age = 0;
  for (final root in seeds) {
    for (final s in [root, ...(getRashiAspects(root)..sort())]) {
      final y = getNarayanaPeriod(s, planets);
      res.add({'sign': s, 'duration': y, 'start_age': age, 'end_age': age + y});
      age += y;
    }
  }
  return res;
}

// ==============================================================================
// 6. SHOOLA DASHA
// ==============================================================================

List<Map<String, Object>> calculateShoolaDasha(
  int ascSign,
  Map<String, double> planets,
) {
  final s1 = ascSign;
  final s7 = pyIntMod(ascSign + 6, 12);
  final start = _occCount(planets, s1) >= _occCount(planets, s7) ? s1 : s7;
  final res = <Map<String, Object>>[];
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

// ==============================================================================
// 7. KAALACHAKRA DASHA
// ==============================================================================

Map<String, Object> calculateKaalaChakraDasha(double moonLon) {
  const span = 13.333333333333334;
  final nIdx = pyInt(moonLon / span);
  final p = pyInt(pyMod(moonLon, span) / (span / 4.0)) + 1;
  final isSavya = savyaNaks.contains(nIdx);
  final seq = (isSavya ? savyaSeqs : apSeqs)[p] ?? const <int>[];
  final frac = pyMod(moonLon, span / 4.0) / (span / 4.0);
  final bal = pyMapGet(kcdYears, seq[0]) * (isSavya ? 1.0 - frac : frac);

  final dehaSign = zodiacSigns[seq[0]];
  final jeevaSign = zodiacSigns[seq.length > 4 ? seq[4] : seq[0]];

  final res = <Map<String, Object>>[];
  num age = 0.0;
  int? prevS;
  final doubled = [...seq, ...seq];
  for (var i = 0; i < doubled.length; i++) {
    final s = doubled[i];
    final d = i == 0 ? bal : pyMapGet(kcdYears, s);

    var gatiType = 'Normal';
    var interpretation = 'Regular sequential progression';

    if (prevS != null) {
      final diff = pyIntMod(s - prevS, 12);

      if (diff == 2) {
        gatiType = 'Mandooka';
        interpretation = 'Frog Jump - Sudden leap forward, unexpected '
            'progress, karmic acceleration';
      } else if (diff > 6) {
        final actualDiff = diff - 12;
        gatiType = 'Markati';
        interpretation = 'Monkey Jump - Retrograde motion of '
            '${actualDiff.abs()} signs. Revisiting past lessons.';
      } else if (diff == 4 || diff == 8) {
        gatiType = 'Simhaavalokana';
        interpretation = "Lion's Glance - Powerful dharmic shift. "
            'Connecting past life merit or guru grace.';
      } else if (diff == 0) {
        gatiType = 'Stambhana';
        interpretation = 'Stationary - Focus on current sign themes.';
      }
    }

    res.add({
      'sign': zodiacSigns[s],
      'sign_id': s,
      'duration': d,
      'start_age': age,
      'end_age': age + d,
      'gati': gatiType,
      'gati_interpretation': interpretation,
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

// ==============================================================================
// 8. CONDITIONAL DASHAS
// ==============================================================================

Map<String, Map<String, Object>> checkConditionDashas(
  BirthData birthData,
  Map<String, double> planets,
  int ascSign,
  double sunLon,
  double moonLon,
) {
  final res = <String, Map<String, Object>>{};
  final angle = pyMod(moonLon - sunLon, 360);
  final isShukla = angle / 12 < 15;
  final paksha = isShukla ? 'Shukla Paksha' : 'Krishna Paksha';

  final ad = pyMod((birthData['ascendant_degree'] ?? 0.0) as double, 30);
  final bool horaSun;
  if (pyIntMod(ascSign, 2) == 0) {
    horaSun = ad < 15;
  } else {
    horaSun = ad >= 15;
  }
  final horaType = horaSun ? 'Sun Hora' : 'Moon Hora';

  final isDay = pyIntMod(pyInt(sunLon / 30) - ascSign, 12) >= 6;
  final birthTime = isDay ? 'Day' : 'Night';

  var app = (!isShukla && horaSun) || (isShukla && !horaSun);
  res['Shodashottari'] = {
    'applicable': app,
    'reason': 'Birth is $paksha, Lagna in $horaType. '
        '(${paksha.split(' ')[0]}+${horaType.split(' ')[0]}Hora)',
  };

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
  final ascNavamsa =
      pyIntMod(ascSign * 9 + pyInt(pyMod(ad, 30) / (30 / 9)), 12);
  final venusOwned = ascNavamsa == 1 || ascNavamsa == 6;
  final ownership = venusOwned ? 'Venus Owned' : 'Not Venus Owned';
  res['Dwadashottari'] = {
    'applicable': venusOwned,
    'reason': 'Lagna Navamsa is ${zodiacSigns[ascNavamsa]}. ($ownership)',
  };

  app = (isDay && horaSun) || (!isDay && !horaSun);
  res['Shat_Trimshat_Sama'] = {
    'applicable': app,
    'reason': 'Birth is $birthTime, Lagna in $horaType. '
        '($birthTime+${horaType.split(' ')[0]}Hora)',
  };
  return res;
}

// ==============================================================================
// 9. STHIRA & ASHTOTTARI (Symmetry)
// ==============================================================================

List<Map<String, Object>> getSthiraDasha(BirthData birthData) {
  final p = _planets(birthData);
  final s = pyInt(_asc(birthData) / 30);
  final d = _date(birthData);
  final cands = [
    pyMapGet(signLords, pyIntMod(s + 5, 12)),
    pyMapGet(signLords, pyIntMod(s + 7, 12)),
    pyMapGet(signLords, pyIntMod(s + 11, 12)),
  ];
  var best = cands[0];
  var bestS = -1;
  for (final c in cands) {
    var score = getPlanetDignity(c, pyMapGet(p, c)) == 'Exalted' ? 100 : 0;
    if (oddSigns.contains(pyInt(pyMapGet(p, c) / 30))) {
      score += 50;
    }
    if (score > bestS) {
      best = c;
      bestS = score;
    }
  }
  var curS = pyInt(pyMapGet(p, best) / 30);
  final res = <Map<String, Object>>[];
  var curD = d;
  for (var i = 0; i < 12; i++) {
    final y =
        movableSigns.contains(curS) ? 7 : (fixedSigns.contains(curS) ? 8 : 9);
    final end = _plusDays(curD, y * 365.2425);
    res.add({'sign': zodiacSigns[curS], 'years': y, 'start': curD, 'end': end});
    curD = end;
    curS = pyIntMod(curS + 1, 12);
  }
  return res;
}

// ==============================================================================
// 10. NAVAMSHA DASHA (Jaimini)
// ==============================================================================

/// Jaimini Navamsha dasha over the D9 positions.
List<Map<String, Object>> calculateNavamshaDasha(
  double d1AscLon,
  Map<String, double> planets,
) {
  final d9Planets = <String, double>{};
  final (d9AscS, _) = divisional(d1AscLon, 9);
  final d9AscSign = d9AscS;

  for (final MapEntry(key: p, value: lon) in planets.entries) {
    final (s, d) = divisional(lon, 9);
    d9Planets[p] = (s * 30) + d;
  }

  final isOdd = oddSigns.contains(d9AscSign) || (pyIntMod(d9AscSign, 2) == 0);

  final startSign = isOdd ? d9AscSign : pyIntMod(d9AscSign + 6, 12);
  final direction = isOdd ? 1 : -1;

  final res = <Map<String, Object>>[];
  var currentAge = 0.0;

  for (var i = 0; i < 12; i++) {
    final currS = pyIntMod(startSign + (i * direction), 12);

    final lord = pyMapGet(signLords, currS);
    final lordLon = d9Planets[lord] ?? 0.0;
    final lordS = pyInt(lordLon / 30);

    final isCurrOdd = oddSigns.contains(currS) || (pyIntMod(currS, 2) == 0);

    int count;
    if (isCurrOdd) {
      count = pyIntMod(lordS - currS, 12);
      if (count == 0) {
        count = 12;
      } else {
        count += 1;
      }
    } else {
      count = pyIntMod(currS - lordS, 12);
      if (count == 0) {
        count = 12;
      } else {
        count += 1;
      }
    }

    var years = (count - 1).toDouble();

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

// ==============================================================================
// 11. MANDOOKA DASHA (Frog Jump)
// ==============================================================================

/// Mandooka (frog jump) dasha: signs in steps of three, 7/8/9 years for
/// movable/fixed/dual; applicable with four or more planets (not the
/// nodes) in kendras.
Map<String, Object> calculateMandookaDasha(
  int ascSign,
  Map<String, double> planets,
) {
  const kendraHouses = [1, 4, 7, 10];
  var planetsInKendra = 0;
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    if (p == 'Rahu' || p == 'Ketu') {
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

  final res = <Map<String, Object>>[];
  var currentAge = 0.0;

  var curr = start;
  for (var i = 0; i < 12; i++) {
    final int y;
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

// ==============================================================================
// 12. ASHTOTTARI DASHA (108 Years)
// ==============================================================================

const double _span = 13.3333333333;

/// Ashtottari dasha (108 years) with the 27-nakshatra lord mapping
/// starting from Ardra.
List<Map<String, Object>> calculateAshtottariDasha(BirthData birthData) {
  final moonLon = pyMapGet(_planets(birthData), 'Moon');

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

  var nakIdx = pyInt(moonLon / _span);
  if (nakIdx > 26) {
    nakIdx = 26;
  }

  final startLord = pyMapGet(nMap, nakIdx);

  final degInNak = pyMod(moonLon, _span);
  final frac = degInNak / _span;

  final yMap = <String, int>{for (final (k, v) in ashtottariOrder) k: v};

  final totalY = pyMapGet(yMap, startLord);
  final balY = totalY * (1.0 - frac);

  final res = <Map<String, Object>>[];
  var sIdx = 0;
  for (var i = 0; i < ashtottariOrder.length; i++) {
    if (ashtottariOrder[i].$1 == startLord) {
      sIdx = i;
      break;
    }
  }

  var currDate = _date(birthData);

  final (y1, m1, d1) = getDurationYmd(balY);
  final end1 = addPeriod(currDate, y1, m1, d1);
  res.add({
    'lord': startLord,
    'start': currDate,
    'end': end1,
    'duration': balY,
    'sub_periods': generateConditionalSubPeriods(
      startLord,
      currDate,
      balY,
      ashtottariOrder,
      108,
      isAshtottari: true,
    ),
  });
  currDate = end1;

  for (var k = 1; k < 9; k++) {
    final idx = pyIntMod(sIdx + k, 8);
    final (lNext, yNext) = ashtottariOrder[idx];
    final (y2, m2, d2) = getDurationYmd(yNext.toDouble());
    final end2 = addPeriod(currDate, y2, m2, d2);
    res.add({
      'lord': lNext,
      'start': currDate,
      'end': end2,
      'duration': yNext,
      'sub_periods': generateConditionalSubPeriods(
        lNext,
        currDate,
        yNext.toDouble(),
        ashtottariOrder,
        108,
        isAshtottari: true,
      ),
    });
    currDate = end2;
  }

  return res;
}

/// The shared shape of the nakshatra-counted conditional dashas: count
/// from [fromNak] to the birth nakshatra, take it modulo the order length,
/// give the first lord the unexpired part and run once through the order.
List<Map<String, Object>> _countedDasha(
  BirthData birthData,
  List<(String, int)> order,
  int fromNak,
  int totalCycle, {
  double? fixedYears,
}) {
  final moonLon = pyMapGet(_planets(birthData), 'Moon');
  final nakIdx = pyInt(moonLon / _span);

  var count = nakIdx - fromNak;
  if (count < 0) {
    count += 27;
  }

  final n = order.length;
  final seqIdx = pyIntMod(count, n);
  final (startLord, totalY) = order[seqIdx];

  final degIn = pyMod(moonLon, _span);
  final frac = degIn / _span;
  final balY = (fixedYears ?? totalY) * (1.0 - frac);

  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);

  final (y1, m1, d1) = getDurationYmd(balY);
  final end1 = addPeriod(currDate, y1, m1, d1);
  res.add({
    'lord': startLord,
    'start': currDate,
    'end': end1,
    'duration': balY,
    'sub_periods': generateConditionalSubPeriods(
      startLord,
      currDate,
      balY,
      order,
      totalCycle,
    ),
  });
  currDate = end1;

  for (var k = 1; k < n; k++) {
    final idx = pyIntMod(seqIdx + k, n);
    final (lord, y) = order[idx];
    final dur = fixedYears ?? y.toDouble();
    final (y2, m2, d2) = getDurationYmd(dur);
    final end2 = addPeriod(currDate, y2, m2, d2);
    res.add({
      'lord': lord,
      'start': currDate,
      'end': end2,
      'duration': fixedYears ?? y,
      'sub_periods': generateConditionalSubPeriods(
        lord,
        currDate,
        dur,
        order,
        totalCycle,
      ),
    });
    currDate = end2;
  }

  return res;
}

/// Shodashottari (116 years), counted from Pushya.
List<Map<String, Object>> calculateShodashottariDasha(BirthData birthData) =>
    _countedDasha(birthData, shodashottariOrder, 7, 116);

/// Dwisaptati Sama (72 years, 9 each), counted from Moola.
List<Map<String, Object>> calculateDwisaptatiDasha(BirthData birthData) =>
    _countedDasha(birthData, dwisaptatiOrder, 18, 72, fixedYears: 9);

/// Dwadashottari (112 years), counted from Revati.
List<Map<String, Object>> calculateDwadashottariDasha(BirthData birthData) =>
    _countedDasha(birthData, dwadashottariOrder, 26, 112);

/// Shat-Trimshat Sama (36 years), counted from Shravana.
List<Map<String, Object>> calculateShatTrimshatDasha(BirthData birthData) =>
    _countedDasha(birthData, shatTrimshatOrder, 21, 36);

// ==============================================================================
// SUB-PERIOD (ANTARDASHA) GENERATORS
// ==============================================================================

/// Antardashas of a conditional dasha in proportion to the base years;
/// Ashtottari starts from the next lord and ends with the MD lord.
List<Map<String, Object>> generateConditionalSubPeriods(
  String mdLord,
  PyDateTime mdStart,
  num mdDuration,
  List<(String, int)> orderList,
  int totalCycle, {
  bool isAshtottari = false,
}) {
  final res = <Map<String, Object>>[];
  var currStart = mdStart;

  final lords = [for (final x in orderList) x.$1];
  final years = <String, int>{for (final x in orderList) x.$1: x.$2};

  final idx = lords.indexOf(mdLord);
  if (idx < 0) {
    return [];
  }

  final n = lords.length;
  final List<String> seq;
  if (isAshtottari) {
    seq = [for (var i = 0; i < n; i++) lords[pyIntMod(idx + i + 1, n)]];
  } else {
    seq = [for (var i = 0; i < n; i++) lords[pyIntMod(idx + i, n)]];
  }

  for (final sl in seq) {
    final slBase = years[sl]!;
    final valY =
        (slBase.toDouble() / totalCycle.toDouble()) * mdDuration.toDouble();

    final (y, m, d) = getDurationYmd(valY);
    final end = addPeriod(currStart, y, m, d);

    res.add({'lord': sl, 'start': currStart, 'end': end, 'duration': valY});
    currStart = end;
  }

  return res;
}

/// Panchottari (105 years), counted from Anuradha.
List<Map<String, Object>> calculatePanchottariDasha(BirthData birthData) =>
    _countedDasha(birthData, panchottariOrder, 16, 105);

/// Shatabdika (100 years), counted from Revati.
List<Map<String, Object>> calculateShatabdikaDasha(BirthData birthData) =>
    _countedDasha(birthData, shatabdikaOrder, 26, 100);

/// Chaturashiti Sama (84 years), counted from Swati.
List<Map<String, Object>> calculateChaturashitiDasha(BirthData birthData) =>
    _countedDasha(birthData, chaturashitiOrder, 14, 84);

// ==============================================================================
// 20. VARNADA DASHA (BPHS Ch. 6)
// ==============================================================================

/// Varnada dasha: forward from the Varnada lagna, a sign's years being its
/// number from Aries.
List<Map<String, Object>> calculateVarnadaDasha(BirthData birthData) {
  final planets = _planets(birthData);
  final asc = _asc(birthData);
  final sun = pyMapGet(planets, 'Sun');

  final hl = horaLagna(birthData, sun);
  final vlLon = varnadaLagna(asc, hl);
  final vlSign = pyInt(vlLon / 30);

  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);

  for (var i = 0; i < 12; i++) {
    final sIdx = pyIntMod(vlSign + i, 12);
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

// ==============================================================================
// 21. ASHTAKAVARGA DASHA
// ==============================================================================

/// Ashtakavarga dasha: each planet's years are its own bindus in the sign
/// it occupies, in house order from the lagna; zero-bindu planets are
/// skipped.
List<Map<String, Object>> calculateAshtakavargaDasha(
  BirthData birthData,
  Map<String, List<num>> bhavBindus,
) {
  final planets = _planets(birthData);
  final ascSign = pyInt(_asc(birthData) / 30);

  final orderedPlanets = <(String, int, int)>[];
  for (final p in const [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ]) {
    if (planets.containsKey(p)) {
      final sIdx = pyInt(planets[p]! / 30);
      final h = pyIntMod(sIdx - ascSign, 12) + 1;
      orderedPlanets.add((p, h, sIdx));
    }
  }

  pyListSortLt(orderedPlanets, (a, b) => a.$2 < b.$2);

  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);

  for (final (p, _, sIdx) in orderedPlanets) {
    final double years;
    final b = bhavBindus[p];
    if (b != null && b.length == 12) {
      years = b[sIdx].toDouble();
    } else {
      years = 4.0;
    }

    if (years == 0) {
      continue;
    }

    final (y, m, d) = getDurationYmd(years);
    final end = addPeriod(currDate, y, m, d);

    res.add({
      'lord': p,
      'start': currDate,
      'end': end,
      'duration': years,
      'bindus': pyInt(years),
    });
    currDate = end;
  }

  return res;
}

// ==============================================================================
// 23. SHASTIHAYANI DASHA (BPHS Ch. 46)
// ==============================================================================

/// Shastihayani dasha (60-year cycle) over the 28-nakshatra groups; the
/// first period is half of its lord's years.
List<Map<String, Object>> calculateShastihayaniDasha(BirthData birthData) {
  final moonLon = pyMapGet(_planets(birthData), 'Moon');
  final dob = _date(birthData);

  const groups = <(String, int, List<int>)>[
    ('Jupiter', 10, [0, 1, 2, 6]),
    ('Sun', 10, [3, 4, 5, 21]),
    ('Mars', 10, [7, 8, 9, 27]),
    ('Moon', 6, [10, 11, 12]),
    ('Mercury', 6, [13, 14, 15]),
    ('Venus', 6, [16, 17, 18]),
    ('Saturn', 6, [19, 20, 22]),
    ('Rahu', 6, [23, 24, 25, 26]),
  ];

  final nkInfo = get28Nakshatra(moonLon);
  final nkIdx = pyMapGet(nkInfo, 'index') as int;

  var startGroupIdx = 0;
  for (var i = 0; i < groups.length; i++) {
    if (groups[i].$3.contains(nkIdx)) {
      startGroupIdx = i;
      break;
    }
  }

  final res = <Map<String, Object>>[];
  var currDate = dob;

  const balFrac = 0.5;
  final balY = groups[startGroupIdx].$2 * balFrac;

  for (var k = 0; k < 8; k++) {
    final idx = pyIntMod(startGroupIdx + k, 8);
    final g = groups[idx];
    final dur = k == 0 ? balY : g.$2.toDouble();

    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);
    res.add({'lord': g.$1, 'start': currDate, 'end': end, 'duration': dur});
    currDate = end;
  }

  return res;
}

// ==============================================================================
// 24. SAPTASHITI-SAMA DASHA (BPHS Ch. 46)
// ==============================================================================

/// Saptashiti-Sama dasha: 10.875 years for each of eight lords, counted
/// from Swati.
List<Map<String, Object>> calculateSaptashitiDasha(BirthData birthData) {
  final moonLon = pyMapGet(_planets(birthData), 'Moon');
  final dob = _date(birthData);

  const order = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
    'Rahu',
  ];

  final nkIdx = pyInt(moonLon / _span);

  final dist = pyIntMod(nkIdx - 14 + 27, 27);
  final startIdx = pyIntMod(dist, 8);

  final res = <Map<String, Object>>[];
  var currDate = dob;
  const dur = 10.875;

  for (var i = 0; i < 8; i++) {
    final lIdx = pyIntMod(startIdx + i, 8);
    final lord = order[lIdx];

    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);
    res.add({'lord': lord, 'start': currDate, 'end': end, 'duration': dur});
    currDate = end;
  }

  return res;
}

// ==============================================================================
// 25. STHIRA (BRAHMA) DASHA (BPHS Ch. 45)
// ==============================================================================

/// Brahma graha for Sthira dasha, from the Jaimini longevity rules.
String? getBrahmaGraha(BirthData birthData) {
  final res = calculateBrahma(
    _planets(birthData),
    _asc(birthData),
    gender: (birthData['gender'] ?? 'Male') as String,
  );
  return res['planet'];
}

/// Sthira dasha (Parashari): forward from the Brahma graha's sign, 7/8/9
/// years for movable/fixed/dual.
List<Map<String, Object>> calculateSthiraDasha(BirthData birthData) {
  var brahma = getBrahmaGraha(birthData);
  if (brahma == null || brahma.isEmpty || brahma == 'None') {
    brahma = 'Sun';
  }

  final bLon = _planets(birthData)[brahma] ?? 0.0;
  final startSign = pyInt(bLon / 30);

  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);

  for (var i = 0; i < 12; i++) {
    final sIdx = pyIntMod(startSign + i, 12);
    final int dur;
    if (const [0, 3, 6, 9].contains(sIdx)) {
      dur = 7;
    } else if (const [1, 4, 7, 10].contains(sIdx)) {
      dur = 8;
    } else {
      dur = 9;
    }

    final (y, m, d) = getDurationYmd(dur.toDouble());
    final end = addPeriod(currDate, y, m, d);
    res.add({
      'sign': zodiacSigns[sIdx],
      'start': currDate,
      'end': end,
      'duration': dur,
    });
    currDate = end;
  }

  return res;
}

// ==============================================================================
// 26. KENDRA / KARAKA / YOGARDHA DASHAS
// ==============================================================================

List<Map<String, Object>> _signRun(
  PyDateTime start,
  int startSign,
  double dur,
) {
  final res = <Map<String, Object>>[];
  var currDate = start;
  for (var i = 0; i < 12; i++) {
    final sIdx = pyIntMod(startSign + i, 12);
    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);
    res.add({'sign': zodiacSigns[sIdx], 'start': currDate, 'end': end});
    currDate = end;
  }
  return res;
}

/// Kendra dasha: twelve signs of nine years from the lagna.
List<Map<String, Object>> calculateKendraDasha(BirthData birthData) {
  final ascSign = pyInt(_asc(birthData) / 30);
  return _signRun(_date(birthData), ascSign, 9);
}

/// Karaka dasha: twelve signs of ten years from the Atmakaraka's sign.
List<Map<String, Object>> calculateKarakaDasha(BirthData birthData) {
  final planets = _planets(birthData);
  final ak = charaKarakas(planets)['Atmakaraka'];
  final akLon = planets[ak] ?? 0.0;
  final startSign = pyInt(akLon / 30);
  return _signRun(_date(birthData), startSign, 10);
}

/// Yogardha dasha: twelve signs from Aries of 8.5 years each.
List<Map<String, Object>> calculateYogardhaDasha(BirthData birthData) {
  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);
  for (var i = 0; i < 12; i++) {
    const dur = 8.5;
    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);
    res.add({
      'sign': zodiacSigns[i],
      'start': currDate,
      'end': end,
      'duration': dur,
    });
    currDate = end;
  }
  return res;
}

// ==============================================================================
// 27. NAISARGIKA / CHAKRA DASHAS
// ==============================================================================

/// Naisargika dasha over the fixed ages 1, 3, 12, 32, 50, 70 and 120.
List<Map<String, Object>> calculateNaisargikaDasha(BirthData birthData) {
  const sequence = <(String, int)>[
    ('Moon', 1),
    ('Mars', 3),
    ('Mercury', 12),
    ('Venus', 32),
    ('Jupiter', 50),
    ('Sun', 70),
    ('Saturn', 120),
  ];
  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);
  var prevAge = 0;
  for (final (lord, endAge) in sequence) {
    final dur = endAge - prevAge;
    final (y, m, d) = getDurationYmd(dur.toDouble());
    final end = addPeriod(currDate, y, m, d);
    res.add({
      'lord': lord,
      'start': currDate,
      'end': end,
      'age_range': '$prevAge-$endAge',
    });
    currDate = end;
    prevAge = endAge;
  }
  return res;
}

// ==============================================================================
// 28. PANCHASVARA DASHA (BPHS Ch. 46)
// ==============================================================================

/// Panchasvara dasha: five svaras of twelve years each, with five
/// antardashas of 2y 4m 24d.
List<Map<String, Object>> calculatePanchasvaraDasha(BirthData birthData) {
  final moonLon = pyMapGet(_planets(birthData), 'Moon');
  final dob = _date(birthData);

  final nkIdx = pyInt(moonLon / _span) + 1;

  final int startIdx;
  if (nkIdx <= 6) {
    startIdx = 0;
  } else if (nkIdx <= 12) {
    startIdx = 1;
  } else if (nkIdx <= 18) {
    startIdx = 2;
  } else if (nkIdx <= 24) {
    startIdx = 3;
  } else {
    startIdx = 4;
  }

  const svaras = ['A (अ)', 'I (इ)', 'U (उ)', 'E (ए)', 'O (ओ)'];
  final res = <Map<String, Object>>[];
  var currDate = dob;

  for (var i = 0; i < 5; i++) {
    final idx = pyIntMod(startIdx + i, 5);
    const dur = 12.0;
    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);

    final subPeriods = <Map<String, Object>>[];
    var sCurr = currDate;
    for (var j = 0; j < 5; j++) {
      final sIdx = pyIntMod(idx + j, 5);
      final sEnd = addPeriod(sCurr, 2, 4, 24);
      subPeriods.add({'svara': svaras[sIdx], 'start': sCurr, 'end': sEnd});
      sCurr = sEnd;
    }

    res.add({
      'svara': svaras[idx],
      'start': currDate,
      'end': end,
      'antardashas': subPeriods,
    });
    currDate = end;
  }

  return res;
}

// ==============================================================================
// 29. SANDHYA & PACHAKA DASHAS
// ==============================================================================

/// Pachaka parts of a duration D: X, X/2, X/2, X/2 and X/3 for the rest,
/// with X = 6D/31.
List<double> calculatePachakaDasha(num totalDurationYears) {
  final d = totalDurationYears.toDouble();
  final x = (d * 6.0) / 31.0;

  final ratios = [1.0, 0.5, 0.5, 0.5, for (var i = 0; i < 8; i++) 1.0 / 3.0];

  return [for (final r in ratios) x * r];
}

/// Sandhya dasha: twelve years per planet in weekday order from the lagna
/// lord, each with its Pachaka parts.
List<Map<String, Object>> calculateSandhyaDasha(BirthData birthData) {
  final ascSign = pyInt(_asc(birthData) / 30);
  final ll = pyMapGet(signLords, ascSign);

  const weekdayOrder = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
    'Rahu',
    'Ketu',
  ];

  var startIdx = weekdayOrder.indexOf(ll);
  if (startIdx < 0) {
    startIdx = 0;
  }

  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);

  for (var i = 0; i < 9; i++) {
    final idx = pyIntMod(startIdx + i, 9);
    final p = weekdayOrder[idx];
    const dur = 12.0;
    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);

    final pachakaYears = calculatePachakaDasha(dur);
    final subs = <Map<String, Object>>[];
    var sCurr = currDate;
    for (var hIdx = 0; hIdx < pachakaYears.length; hIdx++) {
      final pY = pachakaYears[hIdx];
      final (sy, sm, sd) = getDurationYmd(pY);
      final sEnd = addPeriod(sCurr, sy, sm, sd);
      subs.add({
        'house': hIdx + 1,
        'start': sCurr,
        'end': sEnd,
        'duration': pY,
      });
      sCurr = sEnd;
    }

    res.add({
      'lord': p,
      'start': currDate,
      'end': end,
      'pachaka_dashas': subs,
    });
    currDate = end;
  }

  return res;
}

// ==============================================================================
// 30. PINDA & AMSHA DASHAS (Ayur-Dashas)
// ==============================================================================

/// Ayur dasha (Pinda or Amsha) from longevity years: kendra, then
/// panaphara, then apoklima planets.
List<Map<String, Object>> calculateAyurDasha(
  BirthData birthData,
  Map<String, num> longevityYearsDict, {
  String systemName = 'Pinda',
}) {
  final planets = _planets(birthData);
  final ascSign = pyInt(_asc(birthData) / 30);

  final pHouses = <String, int>{};
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    final sIdx = pyInt(lon / 30);
    pHouses[p] = pyIntMod(sIdx - ascSign + 12, 12) + 1;
  }

  final kendra = <String>[];
  final panaphara = <String>[];
  final apoklima = <String>[];

  for (final MapEntry(key: p, value: h) in pHouses.entries) {
    if (!longevityYearsDict.containsKey(p)) {
      continue;
    }
    if (const [1, 4, 7, 10].contains(h)) {
      kendra.add(p);
    } else if (const [2, 5, 8, 11].contains(h)) {
      panaphara.add(p);
    } else {
      apoklima.add(p);
    }
  }

  final orderedPlanets = [...kendra, ...panaphara, ...apoklima];

  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);

  for (final p in orderedPlanets) {
    final dur = (longevityYearsDict[p] ?? 0.0).toDouble();
    if (dur <= 0) {
      continue;
    }

    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);
    res.add({'lord': p, 'start': currDate, 'end': end, 'duration': dur});
    currDate = end;
  }

  return res;
}

/// Trikona dasha: twelve signs of nine years from the lagna lord's sign.
List<Map<String, Object>> calculateTrikonaDasha(BirthData birthData) {
  final ascSign = pyInt(_asc(birthData) / 30);
  final l1 = pyMapGet(signLords, ascSign);

  final startLon = _planets(birthData)[l1] ?? 0.0;
  final startSign = pyInt(startLon / 30);

  return _signRun(_date(birthData), startSign, 9);
}

/// Tara dasha: planets by nakshatra distance from the janma nakshatra,
/// with Vimshottari years.
List<Map<String, Object>> calculateTaraDasha(BirthData birthData) {
  final planets = _planets(birthData);
  final moonLon = pyMapGet(planets, 'Moon');
  final janmaNak = pyInt(moonLon / _span);

  final planetTara = <(String, int, int)>[];
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    if (!dashaYears.containsKey(p)) {
      continue;
    }
    final pNak = pyInt(lon / _span);
    final dist = pyIntMod(pNak - janmaNak + 27, 27);
    final tara = pyIntMod(dist, 9);
    planetTara.add((p, tara, dist));
  }

  pyListSortLt(planetTara, (a, b) => a.$3 < b.$3);

  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);

  for (final (p, tara, _) in planetTara) {
    final dur = dashaYears[p]!.toDouble();

    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);
    res.add({
      'lord': p,
      'tara_index': tara,
      'start': currDate,
      'end': end,
      'duration': dur,
    });
    currDate = end;
  }

  return res;
}

// ==============================================================================
// 32. SHISHU DASHA (Balarishta Timing)
// ==============================================================================

/// Shishu dasha: Vimshottari scaled by 0.1 for the first twelve years.
List<Map<String, Object>> calculateShishuDasha(BirthData birthData) {
  final moonLon = pyMapGet(_planets(birthData), 'Moon');
  final dob = _date(birthData);

  var nakIdx = pyInt(moonLon / _span);
  if (nakIdx > 26) {
    nakIdx = 26;
  }

  final lordIdx = pyIntMod(nakIdx, 9);
  final startLord = vimshottariOrder[lordIdx];

  final degInNak = pyMod(moonLon, _span);
  final frac = degInNak / _span;

  final res = <Map<String, Object>>[];
  var currDate = dob;

  const scaleFactor = 0.1;

  final baseY = dashaYears[startLord]! * scaleFactor;
  final balY = baseY * (1.0 - frac);

  final (y1, m1, d1) = getDurationYmd(balY);
  final end1 = addPeriod(currDate, y1, m1, d1);
  res.add({
    'lord': startLord,
    'start': currDate,
    'end': end1,
    'duration_years': balY,
  });
  currDate = end1;

  for (var i = 1; i < 9; i++) {
    final idx = pyIntMod(lordIdx + i, 9);
    final lord = vimshottariOrder[idx];
    final dur = dashaYears[lord]! * scaleFactor;

    final (y2, m2, d2) = getDurationYmd(dur);
    final end2 = addPeriod(currDate, y2, m2, d2);
    res.add({
      'lord': lord,
      'start': currDate,
      'end': end2,
      'duration_years': dur,
    });
    currDate = end2;
  }

  return res;
}

// ==============================================================================
// 33. CHAKRA DASHA (10-Year House Progression)
// ==============================================================================

/// Chakra dasha: ten years per house from the lagna.
List<Map<String, Object>> calculateChakraDasha(BirthData birthData) {
  final ascSign = pyInt(_asc(birthData) / 30);
  final res = <Map<String, Object>>[];
  var currDate = _date(birthData);
  for (var i = 0; i < 12; i++) {
    final sIdx = pyIntMod(ascSign + i, 12);
    const dur = 10.0;
    final (y, m, d) = getDurationYmd(dur);
    final end = addPeriod(currDate, y, m, d);
    res.add({
      'house': i + 1,
      'sign': zodiacSigns[sIdx],
      'start': currDate,
      'end': end,
      'duration': 10.0,
    });
    currDate = end;
  }
  return res;
}
