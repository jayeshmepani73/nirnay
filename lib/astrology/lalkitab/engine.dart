// Port of astrology/lalkitab/engine.py: the Lal Kitab chart, artificial
// planets (Masnui Grah), blind and Dharmi charts, sleeping planets and
// houses, the Varshphal, the 35-year cycle and planet remedies.
import '../astronomy/ephemeris.dart' show calculateHouses, calculatePlanets;
import '../core/constants.dart' show LalKitabRemedy;
import '../core/constants_data.dart'
    show artificialPlanets, commonRemedies, lkDashaSeq;
import '../core/core.dart' show getHouseNumFromLagna, getSign;
import '../core/py_compat.dart';
import '../tajika/engine.dart' show calculateVarshpravesh;

// ==============================================================================
// CORE ENGINE
// ==============================================================================

/// Lal Kitab chart: each planet's house counted from [ascSign].
Map<String, int> calculateLkChart(Map<String, Object?> planets, int ascSign) =>
    {
      for (final MapEntry(key: p, value: lon) in planets.entries)
        p: getHouseNumFromLagna(getSign((lon! as num).toDouble()), ascSign),
    };

Map<Object?, List<String>> _occupants(Map<String, Object?> lkPositions) {
  final houseOccupants = <Object?, List<String>>{};
  for (final MapEntry(key: p, value: h) in lkPositions.entries) {
    houseOccupants.putIfAbsent(h, () => []).add(p);
  }
  return houseOccupants;
}

/// Masnui Grah: artificial planets formed by two planets in one house.
List<Map<String, Object?>> detectArtificialPlanets(
    Map<String, Object?> lkPositions) {
  final artificial = <Map<String, Object?>>[];
  for (final MapEntry(key: h, value: occupants)
      in _occupants(lkPositions).entries) {
    final occSet = occupants.toSet();
    for (final MapEntry(key: (p1, p2), value: result)
        in artificialPlanets.entries) {
      if (occSet.contains(p1) && occSet.contains(p2)) {
        artificial.add({
          'components': (p1, p2),
          'result_planet': result,
          'house': h,
          'description': 'Creation of Artificial $result due to $p1-$p2 '
              'conjunction in House ${pyStr(h)}.',
        });
      }
    }
  }
  return artificial;
}

/// Blind chart (10th occupied, 4th empty) and half-blind chart (Sun in the
/// 4th with Saturn in the 7th).
Map<String, Object?> checkBlindHoroscope(Map<String, Object?> lkPositions) {
  List<String> inHouse(int n) => [
        for (final MapEntry(key: p, value: h) in lkPositions.entries)
          if (h == n) p,
      ];
  final p10 = inHouse(10);
  final p4 = inHouse(4);
  final p7 = inHouse(7);
  final description = <String>[];
  final res = <String, Object?>{
    'is_blind': false,
    'is_half_blind': false,
    'description': description,
  };
  if (p10.isNotEmpty && p4.isEmpty) {
    res['is_blind'] = true;
    description
        .add('Blind Horoscope: 10th House occupied while 4th House is empty.');
  }
  if (p4.contains('Sun') && p7.contains('Saturn')) {
    res['is_half_blind'] = true;
    description.add('Half-Blind (Ratandha): Sun in 4th and Saturn in 7th.');
  }
  return res;
}

/// Dharmi Teva: Saturn with Jupiter in one house, or Rahu or Ketu in the
/// 4th.
Map<String, Object?> checkDharmiTeva(Map<String, Object?> lkPositions) {
  var isDharmi = false;
  final reasons = <String>[];
  for (final MapEntry(key: h, value: occ) in _occupants(lkPositions).entries) {
    if (occ.contains('Saturn') && occ.contains('Jupiter')) {
      isDharmi = true;
      reasons.add('Saturn-Jupiter Conjunction in House ${pyStr(h)}');
    }
  }
  for (final p in const ['Rahu', 'Ketu']) {
    if (lkPositions[p] == 4) {
      isDharmi = true;
      reasons.add('$p in 4th House');
    }
  }
  return {'is_dharmi': isDharmi, 'reasons': reasons};
}

/// Sleeping planets (by half-chart vacancy and the 10th/2nd rules) and
/// sleeping houses (empty and unaspected by the 7th or the 8th-to-2nd
/// aspect).
Map<String, Object?> checkSleepingPlanetsAndHouses(
    Map<String, Object?> lkPositions) {
  final occupied = lkPositions.values.toSet();
  const firstHalf = {1, 2, 3, 4, 5, 6};
  const secondHalf = {7, 8, 9, 10, 11, 12};
  final has16 = occupied.any(firstHalf.contains);
  final has712 = occupied.any(secondHalf.contains);

  var sleepingPlanets = <String>[];
  var soyaType = 'None';
  if (!has16 && has712) {
    soyaType = 'Planets in 7-12 Sleeping (1-6 Empty)';
    sleepingPlanets = [
      for (final MapEntry(key: p, value: h) in lkPositions.entries)
        if (secondHalf.contains(h)) p,
    ];
  } else if (!has712 && has16) {
    soyaType = 'Planets in 1-6 Sleeping (7-12 Empty)';
    sleepingPlanets = [
      for (final MapEntry(key: p, value: h) in lkPositions.entries)
        if (firstHalf.contains(h)) p,
    ];
  }
  if (!occupied.contains(10)) {
    for (final MapEntry(key: p, value: h) in lkPositions.entries) {
      if (h == 2 && !sleepingPlanets.contains(p)) {
        sleepingPlanets.add(p);
      }
    }
  }
  if (!occupied.contains(2)) {
    for (final MapEntry(key: p, value: h) in lkPositions.entries) {
      if (const [9, 10].contains(h) && !sleepingPlanets.contains(p)) {
        sleepingPlanets.add(p);
      }
    }
  }
  final sleepingHouses = <int>[];
  for (var h = 1; h <= 12; h++) {
    if (occupied.contains(h)) {
      continue;
    }
    var isAspected = false;
    final aspectingHouse = pyIntMod(h + 6 - 1, 12) + 1;
    if (occupied.contains(aspectingHouse)) {
      isAspected = true;
    }
    if (h == 2 && occupied.contains(8)) {
      isAspected = true;
    }
    if (!isAspected) {
      sleepingHouses.add(h);
    }
  }
  return {
    'Soya_Type': soyaType,
    'Sleeping_Planets': sleepingPlanets,
    'Sleeping_Houses': sleepingHouses,
    'Description': 'Sleeping Planets give no results until awakened. '
        'Sleeping Houses contain no destiny until activated.',
  };
}

// ==============================================================================
// VARSHPHAL
// ==============================================================================

/// Lal Kitab Varshphal: the planets of the solar return placed in its
/// houses (by cusp), with the artificial planets they form.
Map<String, Object?> calculateLkVarshphal(
    Map<String, Object?> birthData, int targetYear) {
  final vpData = calculateVarshpravesh(birthData, targetYear);
  final vpDt = vpData['datetime']! as PyDateTime;
  final lat = (pyMapGet(birthData, 'latitude')! as num).toDouble();
  final lon = (pyMapGet(birthData, 'longitude')! as num).toDouble();
  final planets = calculatePlanets(vpDt, lat, lon);
  final (cusps, _) = calculateHouses(vpDt, lat, lon);
  final planetHouses = <String, Object?>{};
  for (final MapEntry(key: p, value: pLon) in planets.entries) {
    final pLonNorm = pyMod(pLon, 360);
    var found = false;
    for (var i = 0; i < 12; i++) {
      final hStart = cusps[i];
      final hEnd = cusps[(i + 1) % 12];
      if ((hStart < hEnd && hStart <= pLonNorm && pLonNorm < hEnd) ||
          (hStart > hEnd && (pLonNorm >= hStart || pLonNorm < hEnd))) {
        planetHouses[p] = i + 1;
        found = true;
        break;
      }
    }
    if (!found) {
      planetHouses[p] = 1;
    }
  }
  return {
    'year': targetYear,
    'pravesh_time': vpDt,
    'planets_in_houses': planetHouses,
    'masnui_grahas': detectArtificialPlanets(planetHouses),
    'meta': 'Lal Kitab Varshphal (Fixed Aries Lagna equivalent)',
  };
}

// ==============================================================================
// DASHA (35-YEAR CYCLE)
// ==============================================================================

/// The running period of the 35-year Lal Kitab cycle at [currentAgeYears].
Map<String, Object?>? calculateLk35YearCycle(num currentAgeYears) {
  final int cycleNum;
  final num ageInCycle;
  if (currentAgeYears is int) {
    cycleNum = pyIntFloorDiv(currentAgeYears, 35) + 1;
    ageInCycle = pyIntMod(currentAgeYears, 35);
  } else {
    cycleNum = pyInt(pyFloorDiv(currentAgeYears.toDouble(), 35)) + 1;
    ageInCycle = pyMod(currentAgeYears.toDouble(), 35);
  }
  var accum = 0.0;
  for (final (planet, dur) in lkDashaSeq) {
    if (accum <= ageInCycle && ageInCycle < (accum + dur)) {
      return {
        'system': 'Lal Kitab 35-Year Cycle',
        'cycle_number': cycleNum,
        'maha_dasha': planet,
        'duration': dur,
        'start_age': (cycleNum - 1) * 35 + accum,
        'end_age': (cycleNum - 1) * 35 + accum + dur,
        'balance_remaining': (accum + dur) - ageInCycle,
      };
    }
    accum += dur;
  }
  return null;
}

/// The common remedies for [planetName] as dictionaries.
List<Map<String, Object?>> getRemediesForPlanet(String planetName) => [
      for (final r in commonRemedies[planetName] ?? const <LalKitabRemedy>[])
        r.toDict(),
    ];
