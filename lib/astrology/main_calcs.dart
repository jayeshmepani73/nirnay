// Calculations that astrology's main.py performs inline inside main().
// Each function names the main.py lines it mirrors; the parity goldens drive
// them through tool/astrology_parity/main_inline_ref.py.
import 'dart:math' as math;

import 'astronomy/ephemeris.dart' show getPlanets;
import 'astronomy/jme_compat.dart' as jme;
import 'core/constants_data.dart'
    show
        dualSigns,
        fixedSigns,
        jmePlanetIds,
        movableSigns,
        nakshatraAttrs,
        nakshatraNames,
        sidmMap,
        signLords,
        tatvaMapping,
        zodiacSigns;
import 'core/core.dart' show normalize;
import 'core/py_compat.dart';
import 'horoscope/aspects.dart' as asp;
import 'horoscope/bhava_chalit.dart' show getHousePlanetMapping;
import 'horoscope/divisional.dart' show divisional;
import 'jaimini/engine.dart' show calculateArgala;
import 'kp/aspects.dart' as kpa;
import 'kp/engine.dart' as kp;
import 'planetary_status.dart' show getPlanetStatus;
import 'utils.dart' as u;

const List<String> _stdPlanets = [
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

/// `jme_compat.jd_from_datetime`: aware values are converted to UTC first.
double jdFromDatetime(PyDateTime dt) {
  final d = dt.utcOffsetMicros != null ? dt.astimezoneUtc() : dt;
  final hour = d.hour +
      d.minute / 60.0 +
      (d.second + d.microsecond / 1000000.0) / 3600.0;
  return jme.julday(d.year, d.month, d.day, hour);
}

/// main.py 548-666: KP New ayanamsa planets, cusps and KP_System.
/// Leaves the sidereal mode on `ayanamsa` afterwards, as main.py does; an
/// unknown name raises after the USER mode was set (Python order kept).
Map<String, Object?> kpNewSystem(
  double jd,
  double latitude,
  double longitude,
  PyDateTime birthDt,
  List<String> retroList,
  String ayanamsa,
) {
  const epoch1900Jd = 2415125.0;
  final tYears = (jd - epoch1900Jd) / 365.2422;
  const baseVal = 22.0 + 22.0 / 60.0 + 30.0 / 3600.0;
  const rateP = 50.2388475;
  const accelA = 0.000111;
  // Python `t_years**2` is C pow().
  final ayanSeconds =
      (tYears * rateP) + (math.pow(tYears, 2).toDouble() * accelA);
  final kpAyanFormula = baseVal + (ayanSeconds / 3600.0);
  jme.setSidMode(jme.sidmUser, jd, kpAyanFormula);

  final planetsKp = <String, double>{};
  const flags = jme.flgJme | jme.flgSidereal;
  for (final MapEntry(key: p, value: pid) in jmePlanetIds.entries) {
    planetsKp[p] = normalize(jme.calcUt(jd, pid, flags).$1[0]);
  }
  planetsKp['Ketu'] = normalize(planetsKp['Rahu']! + 180.0);

  final kpCuspsTrop = jme.houses(jd, latitude, longitude, 'P').$1;
  final kpAyan = jme.getAyanamsaUt(jd, model: jme.sidmUser, trueOfDate: false);
  final kpCusps = [for (final c in kpCuspsTrop) normalize(c - kpAyan)];
  final kpAsc = kpCusps[0];

  final kpSubLords = <String, Object?>{
    for (final MapEntry(:key, :value) in planetsKp.entries)
      key: kp.kpSubAndSublord(value),
  };
  kpSubLords['Ascendant'] = kp.kpSubAndSublord(kpAsc);
  final kpMapping = getHousePlanetMapping(planetsKp, (kpCusps, <double>[]));
  final kpSigsRaw =
      kp.calculateAllKpSignificators(planetsKp, kpCusps, kpMapping);
  const levelMap = {'A': 'I', 'B': 'II', 'C': 'III', 'D': 'IV'};
  final kpHouseSignificators = <Object, Object?>{};
  for (final MapEntry(key: hNum, value: levels) in kpSigsRaw.entries) {
    kpHouseSignificators[hNum] = <String, Object?>{
      for (final MapEntry(:key, :value) in levels.entries)
        pyMapGet(levelMap, key): value,
    };
  }

  final kpPlanetarySigs = kp.getPlanetarySignificators(
      Map<Object, Map<String, List<String>>>.from(kpSigsRaw));
  final kpPlanetaryAspects = kpa.calculatePlanetaryAspects(planetsKp);
  final kpHouseAspects = kpa.calculateHouseAspects(kpCusps, planetsKp);
  final kpRulingPlanets = kp.calculateKpRulingPlanets(
      planetsKp, kpAsc, birthDt, latitude, longitude, retroList);
  final kpSystem = <String, Object?>{
    'Ruling_Planets': kpRulingPlanets,
    'Ayanamsa': <String, Object?>{
      'Name': 'KP New (Balachandran 2003)',
      'Mode': 'USER',
      'Degree': kpAyan,
      'Formula': '22d22m30s + (T*50.2388475 + T^2*0.000111)/3600',
    },
    'Planetary_Details': kpSubLords,
    'House_Significators': kpHouseSignificators,
    'Planetary_Significators': kpPlanetarySigs,
    'Planetary_Aspects': kpPlanetaryAspects,
    'House_Aspects': kpHouseAspects,
    'Fortuna':
        kp.calculateFortuna(kpAsc, planetsKp['Sun']!, planetsKp['Moon']!),
  };
  final kpCuspsDetailed = <Map<String, Object?>>[];
  for (var i = 0; i < kpCusps.length; i++) {
    final info = kp.kpSubAndSublord(kpCusps[i]);
    info['cusp_number'] = i + 1;
    kpCuspsDetailed.add(info);
  }

  final mode = sidmMap[pyUpper(ayanamsa)];
  if (mode == null) {
    throw PyValueError('Unknown ayanamsa: $ayanamsa');
  }
  jme.setSidMode(mode);
  return {
    'planets': planetsKp,
    'cusps': kpCusps,
    'ascendant': kpAsc,
    'ayanamsa_formula': kpAyanFormula,
    'ayanamsa': kpAyan,
    'KP_System': kpSystem,
    'KP_Cusps_Detailed': kpCuspsDetailed,
    'significators': kpSigsRaw,
  };
}

/// main.py 768-799: `get_varsha_chart`, with the birth place passed in.
Map<String, Object?> getVarshaChart(PyDateTime dt, Map<String, Object?> birth) {
  final jd = jdFromDatetime(dt);
  final utcDt = dt.astimezoneUtc();
  final vDict = <String, Object>{
    'year': utcDt.year,
    'month': utcDt.month,
    'day': utcDt.day,
    'hour': utcDt.hour,
    'minute': utcDt.minute,
    'second': utcDt.second,
    'microsecond': utcDt.microsecond,
    'timezone': 'UTC',
    'lat': birth['latitude']!,
    'lon': birth['longitude']!,
  };
  final vPlanets = getPlanets(vDict);
  final resAsc = jme
      .houses(jd, (birth['latitude']! as num).toDouble(),
          (birth['longitude']! as num).toDouble())
      .$1;
  final vAsc =
      pyMod(resAsc[0] - jme.getAyanamsaUt(jd, model: jme.sidmTrueCitra), 360);
  return {
    'date': dt,
    'latitude': birth['latitude'],
    'longitude': birth['longitude'],
    'timezone': birth['timezone'],
    'planets': vPlanets,
    'ascendant': vAsc,
  };
}

/// main.py 868-879: Bhava Bala relative ranks, written in place.
/// `list.sort(key=..., reverse=True)` is stable: ties keep house order.
Map<String, Object?> addBhavaBalaRanks(Map<String, Object?> bhavaBala) {
  final houses = bhavaBala['houses']! as Map;
  final bbList = <(Object?, num)>[
    for (final MapEntry(:key, :value) in houses.entries)
      (key, (value as Map)['bhava_bala_total']! as num),
  ];
  final idx = List<int>.generate(bbList.length, (i) => i);
  idx.sort((a, b) {
    final c = bbList[b].$2.compareTo(bbList[a].$2);
    return c != 0 ? c : a.compareTo(b);
  });
  final ranks = <Object?, int>{};
  for (var i = 0; i < idx.length; i++) {
    ranks[bbList[idx[i]].$1] = i + 1;
  }
  for (final MapEntry(:key, :value) in houses.entries) {
    (value as Map)['relative_rank'] = ranks[key];
  }
  return bhavaBala;
}

/// main.py 1201-1249: Core_Horoscope/Dispositors.
Map<String, Object?> dispositorChains(Map<String, double> planets) {
  final chains = <String, List<String>>{};
  final finalDispositors = <String>{};
  for (final p in _stdPlanets) {
    if (!planets.containsKey(p)) {
      continue;
    }
    final chain = [p];
    final visited = {p};
    var curr = p;
    for (var k = 0; k < 12; k++) {
      final disp = u.getDispositor(curr, planets);
      if (disp == null || disp.isEmpty) {
        break;
      }
      if (disp == curr) {
        finalDispositors.add(disp);
        break;
      }
      if (visited.contains(disp)) {
        chain.add(disp);
        finalDispositors
          ..add(disp)
          ..add(curr);
        break;
      }
      chain.add(disp);
      visited.add(disp);
      curr = disp;
    }
    chains[p] = chain;
  }
  return {
    'chains': chains,
    'final_dispositors': finalDispositors.toList()..sort(pyStrCompare),
  };
}

/// main.py 1255-1268: Argala for all twelve signs.
Map<String, Object?> argalaReport(Map<String, double> planets) {
  final hMap = <int, List<String>>{};
  for (final MapEntry(key: p, value: lon) in planets.entries) {
    final s = pyInt(lon / 30);
    (hMap[s] ??= []).add(p);
  }
  return {
    for (var i = 0; i < 12; i++) zodiacSigns[i]: calculateArgala(hMap, i),
  };
}

/// main.py 1046: `(int(c_moon_now * 1000000) % 249) + 1`.
int kpHorarySeed(double cMoonNow) =>
    pyIntMod(pyIntAny(cMoonNow * 1000000), 249) + 1;

/// main.py 1046-1057: seed and KP horary chart.
Map<String, Object?> kpHoraryFromMoon(
    double cMoonNow, PyDateTime nowUtc, double lat, double lon) {
  final seed = kpHorarySeed(cMoonNow);
  return {
    'seed': seed,
    'chart': kp.calculateKpHoraryChart(seed, nowUtc, lat, lon),
  };
}

int _houseOf(int sign, int ascSignIdx) => pyIntMod(sign - ascSignIdx, 12) + 1;

/// main.py 1630-1728: Core_Horoscope/Planetary_Analysis.
Map<String, Object?> planetaryAnalysis(Map<String, double> planets, double asc,
    Map<String, Object?>? planetaryStates) {
  final ascSignIdx = pyInt(asc / 30);
  final d9 = <String, double>{};
  for (final MapEntry(key: pName, value: pLon) in planets.entries) {
    final (d9s, d9d) = divisional(pLon, 9);
    d9[pName] = (d9s * 30.0) + d9d;
  }
  final out = <String, Object?>{};
  for (final p in _stdPlanets) {
    if (!planets.containsKey(p)) {
      continue;
    }
    final pLon = planets[p]!;
    final pSign = pyInt(pLon / 30);
    final pHouse = _houseOf(pSign, ascSignIdx);
    final status = getPlanetStatus(p, pLon,
        planetaryStates: planetaryStates, d1Planets: planets, d9Planets: d9);
    final funcNature = u.getFunctionalNature(p, ascSignIdx);
    final navSign = u.getNavamsaSign(pLon);
    final cls = <String>[
      if (u.checkKendra(pHouse)) 'Kendra',
      if (u.checkTrikona(pHouse)) 'Trikona',
      if (u.checkPanapara(pHouse)) 'Panapara',
      if (u.checkApoklima(pHouse)) 'Apoklima',
      if (u.checkDusthana(pHouse)) 'Dusthana',
      if (u.checkUpachaya(pHouse)) 'Upachaya',
      if (u.checkTrishadaya(pHouse)) 'Trishadaya',
      if (u.checkMaraka(pHouse)) 'Maraka',
      if (u.checkBadhaka(pHouse, ascSignIdx)) 'Badhaka',
    ];
    out[p] = <String, Object?>{
      'sign': zodiacSigns[pSign],
      'house': pHouse,
      'dignity': status['dignity'],
      'strength_dignity': status['strength_dignity'],
      'sign_relationship': status['sign_relationship'],
      'is_moolatrikona': status['is_moolatrikona'],
      'is_vargottama': status['is_vargottama'],
      'is_exalted': status['is_exalted'],
      'is_debilitated': status['is_debilitated'],
      'is_own_sign': status['is_own_sign'],
      'navamsa_sign': zodiacSigns[navSign],
      'functional_nature': funcNature,
      'house_classifications': cls,
      'purushartha': u.checkPurushartha(pHouse),
      'is_retrograde': status['is_retrograde'],
      'is_combust': status['is_combust'],
    };
  }
  return out;
}

/// main.py 1733-1753: Core_Horoscope/House_Lords.
Map<String, Object?> houseLordsTable(Map<String, double> planets, double asc) {
  final ascSignIdx = pyInt(asc / 30);
  final out = <String, Object?>{};
  for (var h = 1; h <= 12; h++) {
    final lord = u.getHouseLord(h, ascSignIdx);
    final hSignIdx = pyIntMod(ascSignIdx + h - 1, 12);
    // `planets.get(lord, 0)`: a missing lord sits at int 0 (Aries).
    final lordLon = planets[lord] ?? 0;
    final lordSign = pyInt(lordLon / 30);
    out['House_$h'] = <String, Object?>{
      'house_number': h,
      'sign': zodiacSigns[hSignIdx],
      'lord': lord,
      'lord_placed_in_sign': zodiacSigns[lordSign],
      'lord_placed_in_house': _houseOf(lordSign, ascSignIdx),
    };
  }
  return out;
}

/// main.py 1758-1825: Graha Drishti, Rashi Drishti and Western aspects.
Map<String, Object?> aspectTables(Map<String, double> planets, double asc) {
  final ascSignIdx = pyInt(asc / 30);
  final grahaDrishti = <String, Object?>{};
  for (final p in _stdPlanets) {
    if (!planets.containsKey(p)) {
      continue;
    }
    final pHouse = _houseOf(pyInt(planets[p]! / 30), ascSignIdx);
    grahaDrishti[p] = <String, Object?>{
      'from_house': pHouse,
      'aspects_houses': [
        for (final ah in asp.getGrahaDrishtiHouses(p))
          pyIntMod(pHouse - 1 + ah - 1, 12) + 1,
      ],
      'aspected_by': asp.getAspectsToPlanet(p, planets),
    };
  }
  final mutual = <String>[];
  for (var i = 0; i < _stdPlanets.length; i++) {
    for (final p2 in _stdPlanets.sublist(i + 1)) {
      final p1 = _stdPlanets[i];
      if (planets.containsKey(p1) &&
          planets.containsKey(p2) &&
          asp.hasMutualAspect(p1, p2, planets)) {
        mutual.add('$p1 <-> $p2');
      }
    }
  }
  final housesAspectedBy = <String, Object?>{
    for (var h = 1; h <= 12; h++)
      'House_$h': asp.getAspectsToHouse(h, ascSignIdx, planets),
  };
  final rashi = <String, Object?>{
    for (var i = 0; i < 12; i++)
      zodiacSigns[i]: [for (final s in asp.getRashiAspects(i)) zodiacSigns[s]],
  };
  return {
    'Graha_Drishti_Aspects': <String, Object?>{
      'Planet_Aspects': grahaDrishti,
      'Mutual_Aspects': mutual,
      'Houses_Aspected_By': housesAspectedBy,
    },
    'Rashi_Drishti_Aspects': rashi,
    'Western_Aspects': asp.calculateWesternAspects(planets),
  };
}

/// main.py 1888-1906: Nadi/Nadi_Connections.
Map<String, Object?> nadiConnections(Map<String, double> planets) {
  final trines = <String>[];
  final opps = <String>[];
  for (var i = 0; i < _stdPlanets.length; i++) {
    final p1 = _stdPlanets[i];
    for (final p2 in _stdPlanets.sublist(i + 1)) {
      if (planets.containsKey(p1) && planets.containsKey(p2)) {
        if (u.checkNadiTrineConnection(p1, p2, planets)) {
          trines.add('$p1 - $p2');
        }
        if (u.checkNadiOpposition(p1, p2, planets)) {
          opps.add('$p1 - $p2');
        }
      }
    }
  }
  return {'Trine_Connections_1_5_9': trines, 'Opposition_Pairs_1_7': opps};
}

/// main.py 1912-1932: Tajika_Varshphal/Tajika_Aspect_Pairs.
Map<String, Object?> tajikaAspectPairs(Map<String, double> planets) {
  const tajika7 = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ];
  final out = <String, Object?>{};
  for (var i = 0; i < tajika7.length; i++) {
    final p1 = tajika7[i];
    for (final p2 in tajika7.sublist(i + 1)) {
      if (planets.containsKey(p1) && planets.containsKey(p2)) {
        final aspectType = u.getTajikaAspect(planets[p1]!, planets[p2]!);
        final (ith, ithAspect) = u.checkIthasala(p1, p2, planets);
        final (esh, eshAspect) = u.checkEshapha(p1, p2, planets);
        out['$p1-$p2'] = <String, Object?>{
          'aspect_type': aspectType,
          'ithasala': ith,
          'ithasala_aspect': ithAspect,
          'eshapha': esh,
          'eshapha_aspect': eshAspect,
        };
      }
    }
  }
  return out;
}

/// `planets.get(p, asc if p == "Ascendant" else None)`.
double? _lonOrAsc(Map<String, double> planets, String p, double asc) =>
    planets.containsKey(p) ? planets[p] : (p == 'Ascendant' ? asc : null);

/// main.py 1938-1959: Core_Horoscope/Nakshatra_Attributes.
Map<String, Object?> nakshatraAttributes(
    Map<String, double> planets, double asc) {
  final out = <String, Object?>{};
  for (final p in [..._stdPlanets, 'Ascendant']) {
    final pLon = _lonOrAsc(planets, p, asc);
    if (pLon == null) {
      continue;
    }
    final nakIdx = pyIntMod(pyInt(pyFloorDiv(pLon * 60, 800)), 27);
    final nakPada = pyInt(pyFloorDiv(pyMod(pLon * 60, 800), 200)) + 1;
    final attrs = nakshatraAttrs[nakIdx] ?? const <String, String>{};
    out[p] = <String, Object?>{
      'nakshatra': nakshatraNames[nakIdx],
      'pada': nakPada,
      'gana': attrs['gana'] ?? 'Unknown',
      'yoni': attrs['yoni'] ?? 'Unknown',
      'nadi': attrs['nadi'] ?? 'Unknown',
      'symbol': attrs['symbol'] ?? 'Unknown',
    };
  }
  return out;
}

/// main.py 1965-1998: Core_Horoscope/Sign_Attributes.
Map<String, Object?> signAttributes(Map<String, double> planets, double asc) {
  final out = <String, Object?>{};
  for (final p in [..._stdPlanets, 'Ascendant']) {
    final pLon = _lonOrAsc(planets, p, asc);
    if (pLon == null) {
      continue;
    }
    final sIdx = pyInt(pLon / 30);
    final String modality;
    if (movableSigns.contains(sIdx)) {
      modality = 'Movable (Chara)';
    } else if (fixedSigns.contains(sIdx)) {
      modality = 'Fixed (Sthira)';
    } else if (dualSigns.contains(sIdx)) {
      modality = 'Dual (Dwiswabhava)';
    } else {
      modality = 'Unknown';
    }
    out[p] = <String, Object?>{
      'sign': zodiacSigns[sIdx],
      'element': tatvaMapping[sIdx] ?? 'Unknown',
      'modality': modality,
      'polarity':
          pyIntMod(sIdx, 2) == 0 ? 'Odd (Masculine)' : 'Even (Feminine)',
      'lord': signLords[sIdx] ?? 'Unknown',
    };
  }
  return out;
}
