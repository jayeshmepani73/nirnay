/// Port of `astrology/horoscope/points.py`.
library;

import '../advanced_transit_dasha.dart'
    show KotaChakra, SarvatobhadraChakra, SudarshanaChakraDasha;
import '../astronomy/ephemeris.dart' show getPlanets;
import '../astronomy/jme_compat.dart' as jme;
import '../astronomy/sun_times.dart'
    show
        getBirthDatetime,
        getIntervalAndStart,
        getSunriseSunset,
        pyDateAddDays,
        pyDateOf,
        pyDateTimeCompare,
        pyFloatOf;
import '../core/config.dart' show AYANAMSA;
import '../core/constants_data.dart'
    show
        MANDI_GHATI_DAY,
        MANDI_GHATI_NIGHT,
        MRITYU_BHAGA_TABLE,
        NAKSHATRAS_28,
        ODD_SIGNS,
        PLANETARY_RAYS,
        PUSHKARA_BHAGA_SIGNS,
        PUSHKARA_NAVAMSA_PARTS,
        SIDM_MAP,
        SIGN_LORDS;
import '../core/core.dart' show getHouseNumFromLagna, getSign, normalize, toDms;
import '../core/py_compat.dart';

// ==============================================================================
// HELPERS
// ==============================================================================

void _ensureSidereal() {
  final sidMode = SIDM_MAP[AYANAMSA.toUpperCase()];
  if (sidMode == null) {
    throw PyValueError('Unknown ayanamsa: $AYANAMSA');
  }
  jme.setSidMode(sidMode);
}

double _dtToJdUt(PyDateTime dt) {
  final dtUtc = dt.isAware ? dt.toUtc() : dt;
  return jme.julday(
    dtUtc.year,
    dtUtc.month,
    dtUtc.day,
    dtUtc.hour + dtUtc.minute / 60.0 + dtUtc.second / 3600.0,
  );
}

PyDateTime _lastSunriseBefore(Map<String, Object> birth) {
  final birthDt = getBirthDatetime(birth);
  final (srToday, _) = getSunriseSunset(birth);
  if (pyDateTimeCompare(birthDt, srToday) >= 0) {
    return srToday;
  }
  final prev = pyDateAddDays(pyDateOf(birthDt), -1);
  final prevBirth = Map<String, Object>.of(birth)
    ..addAll({'year': prev.$1, 'month': prev.$2, 'day': prev.$3});
  final (srPrev, _) = getSunriseSunset(prevBirth);
  return srPrev;
}

// ==============================================================================
// SPECIAL LAGNAS & POINTS
// ==============================================================================

double getIshtaGhati(Map<String, Object> birth) {
  final (sunrise, _) = getSunriseSunset(birth);
  final birthDt = getBirthDatetime(birth);
  PyDateTime relevantSunrise;
  if (pyDateTimeCompare(birthDt, sunrise) < 0) {
    relevantSunrise = _lastSunriseBefore(birth);
  } else {
    relevantSunrise = sunrise;
  }
  final deltaSeconds =
      pyTotalSeconds(birthDt.differenceMicros(relevantSunrise));
  return deltaSeconds / 1440.0;
}

double horaLagna(Map<String, Object> birth, double sunLon) {
  final ishta = getIshtaGhati(birth);
  return normalize(sunLon + (ishta * 12.0));
}

double ghatiLagna(Map<String, Object> birth, double sunLon) {
  final ishta = getIshtaGhati(birth);
  return normalize(sunLon + (ishta * 30.0));
}

double vighatiLagna(Map<String, Object> birth, double sunLon) {
  final ishta = getIshtaGhati(birth);
  return normalize(sunLon + (ishta * 1800.0));
}

double bhavaLagna(Map<String, Object> birth, double sunLon) {
  final ishta = getIshtaGhati(birth);
  // 1 Sign per 5 Ghatis -> Ishta/5 * 30 = Ishta * 6
  return normalize(sunLon + (ishta * 6.0));
}

double sreeLagna(
  Map<String, Object> birth,
  double moonLon, [
  double ascLon = 0.0,
]) {
  // Rule: Ascendant + ((Moon passed in Nakshatra / Total Nakshatra) * 360)
  // Nakshatra span = 13 deg 20 min = 13.3333 deg
  const nakSpan = 13.3333333333;
  final moonInNak = pyMod(moonLon, nakSpan);
  final progressRatio = moonInNak / nakSpan;

  // Add to Ascendant
  final sl = ascLon + (progressRatio * 360.0);
  return normalize(sl);
}

double induLagna(double ascLon, double moonLon) {
  final ascSign = pyInt(ascLon / 30);
  final monSign = pyInt(moonLon / 30);
  final ninthAsc = pyIntMod(ascSign + 8, 12);
  final lordAsc = pyMapGet(SIGN_LORDS, ninthAsc);
  final ninthMon = pyIntMod(monSign + 8, 12);
  final lordMon = pyMapGet(SIGN_LORDS, ninthMon);
  final totalRays = pyMapGet<String, int>(PLANETARY_RAYS, lordAsc) +
      pyMapGet<String, int>(PLANETARY_RAYS, lordMon);
  var remainder = pyIntMod(totalRays, 12);
  if (remainder == 0) {
    remainder = 12;
  }
  final induSignIdx = pyIntMod(monSign + remainder - 1, 12);
  final moonRelativeDeg = pyMod(moonLon, 30);
  return normalize((induSignIdx * 30) + moonRelativeDeg);
}

/// Varnada Lagna (BPHS Ch 6): the longitude of the start of its sign.
double varnadaLagna(double ascLon, double horaLagnaLon) {
  final ascSign = pyInt(ascLon / 30);
  final hlSign = pyInt(horaLagnaLon / 30);

  int getCount(int signIdx) {
    if (ODD_SIGNS.contains(signIdx)) {
      return signIdx + 1; // Aries(0) -> 1
    } else {
      return 12 - signIdx; // Pisces(11) -> 1
    }
  }

  final lCount = getCount(ascSign);
  final hCount = getCount(hlSign);

  final sameParity = ODD_SIGNS.contains(ascSign) == ODD_SIGNS.contains(hlSign);

  int val;
  if (sameParity) {
    val = lCount + hCount;
  } else {
    val = (lCount - hCount).abs();
  }

  // Handle wrap / zero
  if (val == 0) {
    val = 12;
  }
  while (val > 12) {
    val -= 12;
  }

  // Result Parity
  int resSign;
  if (pyIntMod(val, 2) != 0) {
    // Odd: forward from Aries
    resSign = val - 1;
  } else {
    // Even: reverse from Pisces
    resSign = 12 - val;
  }

  return resSign * 30.0;
}

// ==============================================================================
// PRANAPADA
// ==============================================================================

Map<String, Object> computePranapada(
  Map<String, Object> birth, [
  String sunReference = 'natal',
]) {
  _ensureSidereal();
  final birthDt = getBirthDatetime(birth);
  final sunriseRef = _lastSunriseBefore(birth);
  final elapsedSeconds = pyTotalSeconds(birthDt.differenceMicros(sunriseRef));
  final xDeg = (elapsedSeconds / 24.0 / 15.0) * 30.0;

  double sunLon;
  if (sunReference == 'natal') {
    final planets = getPlanets(birth);
    sunLon = pyMapGet(planets, 'Sun');
  } else {
    // Sunrise sun
    final jdSr = _dtToJdUt(sunriseRef);
    sunLon = jme.calcUt(jdSr, jme.SUN, jme.FLG_JME | jme.FLG_SIDEREAL).$1[0];
  }

  final sunSign = pyFloor(sunLon / 30.0);
  final rem3 = pyIntMod(sunSign, 3);
  // 0=Movable, 1=Fixed(+240), 2=Dual(+120)
  final addAdj = const [0.0, 240.0, 120.0][rem3];

  final pranapadaDeg = normalize(sunLon + xDeg + addAdj);
  return {
    'pranapada_deg': pranapadaDeg,
    'pranapada_sign_index': pyInt(pranapadaDeg / 30),
    'pranapada_deg_in_sign': pyMod(pranapadaDeg, 30),
  };
}

// ==============================================================================
// UPAGRAHAS (11)
// ==============================================================================

Map<String, double> computeAllUpagrahas(
  double sunLon,
  Map<String, Object> birth,
) {
  // Dhumadi
  final dhuma = normalize(sunLon + 133.3333333333);
  final vyatipata = normalize(360.0 - dhuma);
  final parivesha = normalize(vyatipata + 180.0);
  final indrachapa = normalize(360.0 - parivesha);
  final upaketu = normalize(indrachapa + 16.6666666667);

  // Gulikadi
  final (idx, start, isDay) = getIntervalAndStart(birth);
  final weekday = pyIntMod(getBirthDatetime(birth).weekday() + 1, 7); // Sun=0

  double ascAt(PyDateTime dt) {
    _ensureSidereal();
    final jd = _dtToJdUt(dt);
    final ayan = jme.getAyanamsaUt(jd, model: jme.SIDM_TRUE_CITRA);
    final (_, ascmc) = jme.houses(
      jd,
      pyFloatOf(pyMapGet(birth, 'latitude')),
      pyFloatOf(pyMapGet(birth, 'longitude')),
    );
    return normalize(ascmc[0] - ayan);
  }

  PyDateTime getTime(int pIdx, [String pos = 'middle']) {
    // Night cycle starts from 5th lord
    final s = isDay ? weekday : pyIntMod(weekday + 4, 7);
    var part = 1;
    var curr = s;
    while (curr != pIdx) {
      curr = pyIntMod(curr + 1, 7);
      part += 1;
    }

    final base = idx / 8.0;
    final offset = base * (part - (pos == 'beginning' ? 1.0 : 0.5));
    return start.addMicros(pyTimedeltaMicros(seconds: offset));
  }

  final kaala = ascAt(getTime(0));
  final gulika = ascAt(getTime(6, 'beginning'));
  final mrityu = ascAt(getTime(2));
  final artha = ascAt(getTime(3));
  final yama = ascAt(getTime(4));

  final mGhati = isDay
      ? pyMapGet(MANDI_GHATI_DAY, weekday)
      : pyMapGet(MANDI_GHATI_NIGHT, weekday);
  final mandi = ascAt(
    start.addMicros(
      pyTimedeltaMicros(seconds: idx * pyIntTrueDiv(mGhati, 30)),
    ),
  );

  return {
    'Dhuma': dhuma,
    'Vyatipata': vyatipata,
    'Parivesha': parivesha,
    'Indrachapa': indrachapa,
    'Upaketu': upaketu,
    'Kaala': kaala,
    'Gulika': gulika,
    'Mrityu': mrityu,
    'Artha Prahara': artha,
    'Yama Ghantaka': yama,
    'Mandi': mandi,
  };
}

// ==============================================================================
// BHRIGU BINDU & SPHUTAS
// ==============================================================================

double calculateBhriguBindu(double moonLon, double rahuLon) {
  // classical BNN rule: R + ((M - R) mod 360) / 2
  // represents the midpoint of the forward arc travelled by the Moon from Rahu
  final forwardArc = pyMod(moonLon - rahuLon, 360);
  return normalize(rahuLon + (forwardArc / 2.0));
}

Map<String, double> calculateSphutas(
  Map<String, double> planets,
  double ascLon,
  double gulikaLon,
) {
  final v = [
    for (final k in const ['Sun', 'Moon', 'Mars', 'Jupiter', 'Venus', 'Rahu'])
      planets[k] ?? 0.0,
  ];
  final (sun, moon, mars, jup, ven, rahu) =
      (v[0], v[1], v[2], v[3], v[4], v[5]);
  final tri = normalize(ascLon + moon + gulikaLon);
  final chatus = normalize(tri + sun);
  return {
    'Beeja Sphuta': normalize(sun + ven + jup),
    'Kshetra Sphuta': normalize(moon + mars + jup),
    'Tithi Sphuta': normalize(moon - sun),
    'Yoga Sphuta': normalize(sun + moon),
    'TriSphuta': tri,
    'ChatusSphuta': chatus,
    'PanchaSphuta': normalize(chatus + rahu),
  };
}

// ==============================================================================
// WRAPPERS & UTILS
// ==============================================================================

/// Unified wrapper for the Sudarshana Chakra wheels.
Map<String, Map<int, List<String>>> getSudarshanaChakra(
  double ascLon,
  Map<String, double> planetPositions,
) {
  final scd = SudarshanaChakraDasha(
    lagnaIdx: getSign(ascLon),
    moonIdx: getSign(planetPositions['Moon'] ?? 0.0),
    sunIdx: getSign(planetPositions['Sun'] ?? 0.0),
    planetPositions: planetPositions,
  );
  return scd.buildWheels();
}

Map<String, double> getAllSpecialLagnasRaw(
  Map<String, Object> birth,
  double sunLon,
  double moonLon,
  double ascLon,
  double ppLon,
) {
  final hl = horaLagna(birth, sunLon);
  return {
    'Hora Lagna': hl,
    'Ghati Lagna': ghatiLagna(birth, sunLon),
    'Vighati Lagna': vighatiLagna(birth, sunLon),
    'Bhava Lagna': bhavaLagna(birth, sunLon),
    'Pranapada Lagna': ppLon,
    'Indu Lagna': induLagna(ascLon, moonLon),
    'Sree Lagna': sreeLagna(birth, moonLon, ascLon),
    'Varnada Lagna': varnadaLagna(ascLon, hl),
  };
}

Map<String, (int, int, double)> getAllSpecialLagnas(
  Map<String, Object> birth,
  double sunLon,
  double moonLon,
  double ascLon,
  double ppLon,
) {
  final raw = getAllSpecialLagnasRaw(birth, sunLon, moonLon, ascLon, ppLon);
  return {for (final e in raw.entries) e.key: toDms(e.value)};
}

Map<String, Object> getBhriguBinduInfo(double binduLon, double ascLon) {
  final s = getSign(binduLon);
  return {
    'longitude': binduLon,
    'sign': s,
    'house': getHouseNumFromLagna(s, getSign(ascLon)),
  };
}

Map<String, (int, int, double)> getFormattedSphutas(
  Map<String, double> planets,
  double ascLon,
  double gulikaLon,
) {
  final raw = calculateSphutas(planets, ascLon, gulikaLon);
  return {for (final e in raw.entries) e.key: toDms(e.value)};
}

/// Whether a body is in Mrityu Bhaga (fatal degree).
Map<String, Object> checkMrityuBhaga(String pName, double lon, [int? signIdx]) {
  signIdx ??= pyInt(lon / 30);
  final degIn = pyMod(lon, 30);

  final signData = MRITYU_BHAGA_TABLE[signIdx] ?? const <String, int>{};
  final targetDeg = signData[pName];

  if (targetDeg != null) {
    // Check within 1 degree
    final diff = (degIn - targetDeg).abs();
    if (diff < 1.0) {
      return {'is_active': true, 'target': targetDeg, 'diff': diff};
    }
  }

  return {'is_active': false};
}

/// Pushkara Navamsa and Pushkara Bhaga.
Map<String, bool> checkPushkaraStatus(double lon) {
  final signIdx = pyInt(lon / 30);
  final degIn = pyMod(lon, 30);

  // 1. Bhaga
  var isBhaga = false;
  final targetBhaga = PUSHKARA_BHAGA_SIGNS[signIdx];
  if (targetBhaga != null) {
    if ((degIn - targetBhaga).abs() < 1.0) {
      isBhaga = true;
    }
  }

  // 2. Navamsa
  var isNavamsa = false;
  // Identify Element
  const elements = ['Fire', 'Earth', 'Air', 'Water'];
  final elem = pyListIndex(elements, pyIntMod(signIdx, 4));

  final navPart = pyInt(degIn / (30 / 9.0)) + 1; // 1-9
  if (pyMapGet(PUSHKARA_NAVAMSA_PARTS, elem).contains(navPart)) {
    isNavamsa = true;
  }

  return {'Pushkara_Bhaga': isBhaga, 'Pushkara_Navamsa': isNavamsa};
}

// ==============================================================================
// COMPLEX CHAKRAS & YANTRAS (Occult / Muhurta / Electional)
// ==============================================================================

/// The 28-Nakshatra system details for a longitude. Abhijit is inserted
/// between Uttarashada and Shravana.
Map<String, Object> get28Nakshatra(double longitude) {
  final lon = normalize(longitude);

  // Abhijit special span: 276°40'00" to 280°53'20"
  const abhijitStart = 276.666666667;
  const abhijitEnd = 280.888888889;

  int idx;
  String nk;
  if (abhijitStart <= lon && lon <= abhijitEnd) {
    idx = 21; // Abhijit is index 21 in NAKSHATRAS_28
    nk = 'Abhijit';
  } else {
    // Standard 27 calculation, but shift index if past Abhijit
    final standardIdx = pyInt(lon / 13.333333333);
    if (standardIdx >= 21) {
      // Passed Uttarashadha (index 20)
      idx = standardIdx + 1;
    } else {
      idx = standardIdx;
    }
    nk = pyListIndex(NAKSHATRAS_28, idx);
  }

  return {'index': idx, 'name': nk, 'longitude': lon};
}

/// Unified wrapper for the Sarvatobhadra Chakra placements and vedhas.
Map<String, Object> calculateSarvatobhadraChakra(Map<String, double> planets) {
  // Use Ashwini as default Janma for mapping vectors
  final sbc = SarvatobhadraChakra(0);

  final placements = <String, List<String>>{};
  final vedhas = <String, Object>{};
  final sbcData = <String, Object>{
    'nakshatra_placements': placements,
    'vedhas': vedhas,
  };

  for (final MapEntry(key: pName, value: lon) in planets.entries) {
    final nkInfo = get28Nakshatra(lon);
    final nkName = nkInfo['name']! as String;

    placements.putIfAbsent(nkName, () => <String>[]).add(pName);

    // Calculate vedhas using the class logic
    final vedhaRes = sbc.checkVedha(nkInfo['index']! as int, 0);
    final vectors = vedhaRes['vedha_vectors']! as Map<String, String>;
    vedhas[pName] = {
      'source_nakshatra': nkName,
      'across_vedha_target': vectors['across'],
      'fore_vedha_target': vectors['fore'],
      'hind_vedha_target': vectors['hind'],
    };
  }

  return sbcData;
}

/// Unified wrapper for the Kota Chakra transit analysis.
Map<String, Object> calculateKotaChakra(
  double natalMoonLon,
  Map<String, double> transitingPlanets,
) {
  final nkInfo = get28Nakshatra(natalMoonLon);
  final kc = KotaChakra(nkInfo['index']! as int);

  final transits = <String, Object>{};
  final res = <String, Object>{
    'janma_nakshatra': nkInfo['name']!,
    'transits': transits,
  };

  for (final MapEntry(key: pName, value: lon) in transitingPlanets.entries) {
    final tNkInfo = get28Nakshatra(lon);
    final analysis = kc.analyzeTransit(pName, tNkInfo['index']! as int);
    final zone = analysis['zone']! as String;
    transits[pName] = {
      'nakshatra': tNkInfo['name'],
      'region': zone,
      'path': analysis['path'],
      'danger_level': zone.contains('Stambha') &&
              const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'].contains(pName)
          ? 'High'
          : 'Low',
    };
  }

  return res;
}

/// Bhadra Ganita (magic square) Anka Yantra for a planet: a 3x3 grid whose
/// rows, columns and diagonals sum to the planetary number.
Map<String, Object> generateNavagrahaYantra(String planetName) {
  const planetSums = {
    'Sun': 15,
    'Moon': 18,
    'Mars': 21,
    'Mercury': 24,
    'Jupiter': 27,
    'Venus': 30,
    'Saturn': 33,
    'Rahu': 36,
    'Ketu': 39,
  };

  final targetSum = planetSums[planetName] ?? 15;

  // The center is always S / 3.
  final center = pyIntFloorDiv(targetSum, 3);

  final grid = [
    [center - 1, center + 4, center - 3],
    [center - 2, center, center + 2],
    [center + 3, center - 4, center + 1],
  ];

  int sum(List<int> r) => r.fold(0, (a, b) => a + b);
  final s0 = sum(grid[0]);
  final s1 = sum(grid[1]);
  final s2 = sum(grid[2]);

  return {
    'planet': planetName,
    'magic_sum': targetSum,
    'grid': grid,
    'is_valid_bhadra_ganita': s0 == s1 && s1 == s2 && s2 == targetSum,
  };
}
