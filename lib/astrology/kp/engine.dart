// Port of astrology/kp/engine.py: KP star, sub and sub-sub lords,
// significators, ruling planets, the 249-seed horary table and horary
// charts.
import 'dart:math' as math;

import '../astronomy/jme_compat.dart' as jme;
import '../astronomy/sun_times.dart' show getSunriseSunset;
import '../core/config.dart' as config;
import '../core/constants_data.dart'
    show
        dashaYears,
        jmePlanetIds,
        kpEps,
        nakSpanDeg,
        nakSpanMin,
        nakshatraLords,
        nakshatraNames,
        sidmMap,
        signLords,
        totalDashaYears,
        vimshottariOrder;
import '../core/core.dart' show normalize;
import '../core/py_compat.dart';
import '../dasha/mudda.dart' show getNakshatraInfo;
import '../utils.dart' show getSignLord, isConjunct;
import 'aspects.dart' show calculatePlanetaryAspects;

double _span(String p, double whole) =>
    (pyMapGet(dashaYears, p) / totalDashaYears) * whole;

/// Sign lord, star (nakshatra) lord, sub lord and sub-sub lord of a
/// longitude.
Map<String, Object?> kpSubAndSublord(double lonDeg) {
  final lon = normalize(lonDeg);

  final signLord = pyMapGet(signLords, pyInt(lon / 30));
  final ni = pyInt(pyFloorDiv(lon, nakSpanDeg));
  final nakIdx = ni < 26 ? ni : 26;
  final starLord = nakshatraLords[nakIdx];
  final nakName = nakshatraNames[nakIdx];
  final dn = lon - (nakIdx * nakSpanDeg);
  final degreesInNak = dn > 0.0 ? dn : 0.0;
  final minInNak = degreesInNak * 60.0;

  final startLordIdx = vimshottariOrder.indexOf(starLord);
  var cur = 0.0;
  String? subLord;
  int? subIdx;
  late double subSpan;
  late double minIntoSub;
  for (var i = 0; i < 9; i++) {
    final p = vimshottariOrder[(startLordIdx + i) % 9];
    final span = _span(p, nakSpanMin);
    if ((cur + span) + kpEps >= minInNak) {
      subLord = p;
      subIdx = i;
      subSpan = span;
      minIntoSub = minInNak - cur;
      break;
    }
    cur += span;
  }

  if (subLord == null) {
    subIdx = 8;
    subLord = vimshottariOrder[(startLordIdx + 8) % 9];
    var subStart = 0.0;
    for (var j = 0; j < 8; j++) {
      subStart += _span(vimshottariOrder[(startLordIdx + j) % 9], nakSpanMin);
    }
    subSpan = _span(subLord, nakSpanMin);
    minIntoSub = minInNak - subStart;
  }

  var curSs = 0.0;
  String? ssLord;
  final sSubIdx = vimshottariOrder.indexOf(subLord);
  for (var i = 0; i < 9; i++) {
    final p = vimshottariOrder[(sSubIdx + i) % 9];
    final ssSpan = _span(p, subSpan);
    if ((curSs + ssSpan) + kpEps >= minIntoSub) {
      ssLord = p;
      break;
    }
    curSs += ssSpan;
  }

  return {
    'sign_lord': signLord,
    'star_lord': starLord,
    'nakshatra': nakName,
    'nakshatra_lord': starLord,
    'sub_lord': subLord,
    'sub_sub_lord': ssLord ?? vimshottariOrder[(sSubIdx + 8) % 9],
    'degrees_in_nak': degreesInNak,
    'minutes_in_nak': minInNak,
    'sub_index': subIdx,
    'minutes_into_sub': minIntoSub,
  };
}

List<String> _sortedStrs(Iterable<String> s) {
  final l = s.toSet().toList();
  pyListSortLt<String>(l, (x, y) => pyStrCompare(x, y) < 0);
  return l;
}

/// Agents of the nodes: the lord of the node's sign and the planets
/// conjunct it (same sign).
Map<String, List<String>> getNodeAgents(
  Map<String, double> planets,
  Map<String, Object?>? hMap,
) {
  final agents = <String, Set<String?>>{'Rahu': {}, 'Ketu': {}};
  for (final node in const ['Rahu', 'Ketu']) {
    if (!planets.containsKey(node)) {
      continue;
    }
    agents[node]!.add(getSignLord(pyInt(planets[node]! / 30)));
    for (final p in planets.keys) {
      if (p != 'Rahu' && p != 'Ketu' && isConjunct(node, p, planets)) {
        agents[node]!.add(p);
      }
    }
  }
  return {
    for (final MapEntry(:key, :value) in agents.entries)
      key: _sortedStrs(value.map((x) => x!)),
  };
}

/// KP significators of each house: A planets in the star of occupants,
/// B occupants, C planets in the star of the owner, D the owner.
Map<int, Map<String, List<String>>> calculateAllKpSignificators(
  Map<String, double> planets,
  List<double> cusps,
  Map<String, Object?> hMap,
) {
  final pStarLords = {
    for (final MapEntry(:key, :value) in planets.entries)
      key: getNakshatraInfo(value).$3,
  };
  getNodeAgents(planets, hMap);

  final sigs = <int, Map<String, List<String>>>{};
  for (var i = 0; i < 12; i++) {
    final h = i + 1;
    final own = pyMapGet(signLords, pyInt(pyListIndex(cusps, i) / 30));
    final occ = [
      for (final MapEntry(:key, :value) in hMap.entries)
        if (value == h) key,
    ];
    final la = [
      for (final MapEntry(:key, :value) in pStarLords.entries)
        if (occ.contains(value)) key,
    ];
    final lc = [
      for (final MapEntry(:key, :value) in pStarLords.entries)
        if (value == own) key,
    ];
    sigs[h] = {
      'A': _sortedStrs(la),
      'B': _sortedStrs(occ),
      'C': _sortedStrs(lc),
      'D': [own],
    };
  }
  return sigs;
}

const _dayLords = {
  0: 'Moon',
  1: 'Mars',
  2: 'Mercury',
  3: 'Jupiter',
  4: 'Venus',
  5: 'Saturn',
  6: 'Sun',
};

/// The weekday lord at [dt], the day running from sunrise (UTC date).
String getDayLord(PyDateTime dt, Object lat, Object lon) {
  final (sr, _) = getSunriseSunset({
    'year': dt.year,
    'month': dt.month,
    'day': dt.day,
    'timezone': 'UTC',
    'latitude': lat,
    'longitude': lon,
  });
  final check = dt.compareTo(sr) < 0 ? dt.addMicros(-86400000000) : dt;
  return _dayLords[check.weekday()]!;
}

/// Kerala ruling planets: ascendant and Moon star and sign lords, and the
/// day lord.
Map<String, Object?> getKeralaRulingPlanets(Map<String, Object?> data) {
  final dl = getDayLord(
    pyMapGet(data, 'date')! as PyDateTime,
    pyMapGet(data, 'latitude')!,
    pyMapGet(data, 'longitude')!,
  );
  final pls = pyMapGet(data, 'planets')! as Map<String, Object?>;
  final mLon = (pyMapGet(pls, 'Moon')! as num).toDouble();
  final aLon = (pyMapGet(data, 'ascendant')! as num).toDouble();
  final mInfo = kpSubAndSublord(mLon);
  final aInfo = kpSubAndSublord(aLon);
  return {
    'rps': {
      'Asc_Star': aInfo['nakshatra_lord'],
      'Asc_Sign': pyMapGet(signLords, pyInt(aLon / 30)),
      'Moon_Star': mInfo['nakshatra_lord'],
      'Moon_Sign': pyMapGet(signLords, pyInt(mLon / 30)),
      'Day': dl,
    },
    'details': {'asc_sub': aInfo['sub_lord'], 'moon_sub': mInfo['sub_lord']},
  };
}

/// KP ruling planets with node proxies: a node acts for a ruling planet
/// when in its sign, conjunct it (3.3 degrees) or aspected by it.
Map<String, Object?> calculateKpRulingPlanets(
  Map<String, double> planets,
  double ascendant,
  PyDateTime dt,
  Object lat,
  Object lon, [
  List<String>? retrogradePlanets,
]) {
  final dl = getDayLord(dt, lat, lon);
  final mInfo = kpSubAndSublord(pyMapGet(planets, 'Moon'));
  final aInfo = kpSubAndSublord(ascendant);

  final primary = <String, Object?>{
    'Asc_Star': aInfo['nakshatra_lord'],
    'Asc_Sign': aInfo['sign_lord'],
    'Asc_Sub': aInfo['sub_lord'],
    'Moon_Star': mInfo['nakshatra_lord'],
    'Moon_Sign': mInfo['sign_lord'],
    'Moon_Sub': mInfo['sub_lord'],
    'Day': dl,
  };
  final rawRps = [
    for (final k in const [
      'Asc_Star',
      'Asc_Sign',
      'Asc_Sub',
      'Moon_Star',
      'Moon_Sign',
      'Moon_Sub',
      'Day',
    ])
      primary[k]! as String,
  ];
  final rpSet = {...rawRps}.toList();

  final nodeProxies = <String, List<String>>{'Rahu': [], 'Ketu': []};
  final aspects = calculatePlanetaryAspects(planets);
  final activeNodes = <String>[];

  for (final node in const ['Rahu', 'Ketu']) {
    if (!planets.containsKey(node)) {
      continue;
    }
    final nodeSignLord = getSignLord(pyInt(planets[node]! / 30));
    var isAgent = false;
    final reasons = <String>[];

    if (rpSet.contains(nodeSignLord)) {
      isAgent = true;
      reasons.add('In Sign of $nodeSignLord');
    }
    for (final rp in rpSet) {
      if (rp == 'Rahu' || rp == 'Ketu') {
        continue;
      }
      if (isConjunct(node, rp, planets, orbDeg: 3.3)) {
        isAgent = true;
        reasons.add('Conjunct $rp');
      }
    }
    for (final asp in aspects) {
      if (asp['Target'] == node && rpSet.contains(asp['Planet'])) {
        if (const ['Conjunction', 'Opposition', 'Trine', 'Square', 'Sextile']
            .contains(asp['Type'])) {
          isAgent = true;
          reasons.add('Aspected by ${asp['Planet']} (${asp['Type']})');
        }
      }
    }
    if (isAgent) {
      activeNodes.add(node);
      nodeProxies[node] = reasons;
    }
  }

  final retroStatus = <String, bool>{};
  if (retrogradePlanets != null && retrogradePlanets.isNotEmpty) {
    for (final p in {...rawRps, ...activeNodes}) {
      retroStatus[p] = retrogradePlanets.contains(p);
    }
  }

  return {
    'primary_rps': primary,
    'node_agents': {
      for (final MapEntry(:key, :value) in nodeProxies.entries)
        if (value.isNotEmpty) key: value,
    },
    'retrograde_status': retroStatus,
    'ordered_candidates': [...activeNodes, ...rawRps],
  };
}

/// The KP horary table: each nakshatra sub (split at sign boundaries) with
/// its seed number (1-249).
List<Map<String, Object>> generateKpHoraryTable() {
  final res = <Map<String, Object>>[];
  var seed = 1;
  for (var n = 0; n < 27; n++) {
    final sl = nakshatraLords[n];
    final stIdx = vimshottariOrder.indexOf(sl);
    var prog = 0.0;
    for (var i = 0; i < 9; i++) {
      final sub = vimshottariOrder[(stIdx + i) % 9];
      final span = _span(sub, nakSpanDeg);
      final start = n * nakSpanDeg + prog;
      final end = n * nakSpanDeg + prog + span;
      final s1 = pyInt(start / 30);
      final s2 = pyInt((end - 1e-9) / 30);
      if (s1 == s2) {
        res.add({
          'seed': seed,
          'sign_idx': s1,
          'star': sl,
          'sub': sub,
          'start': start,
          'end': end,
        });
        seed += 1;
      } else {
        res.add({
          'seed': seed,
          'sign_idx': s1,
          'star': sl,
          'sub': sub,
          'start': start,
          'end': (s1 + 1) * 30.0,
        });
        seed += 1;
        res.add({
          'seed': seed,
          'sign_idx': s2,
          'star': sl,
          'sub': sub,
          'start': (s1 + 1) * 30.0,
          'end': end,
        });
        seed += 1;
      }
      prog += span;
    }
  }
  return res;
}

/// A KP horary chart for [seed]: the KP New (Balachandran) ayanamsa,
/// planets at [dt], and the seed's starting longitude as ascendant. The
/// configured ayanamsa mode is restored afterwards.
Map<String, Object?> calculateKpHoraryChart(
  int seed,
  PyDateTime dt,
  double lat,
  double lon,
) {
  final table = generateKpHoraryTable();
  Map<String, Object>? ent;
  for (final x in table) {
    if (x['seed'] == seed) {
      ent = x;
      break;
    }
  }
  if (ent == null) {
    throw PyValueError('Invalid seed');
  }
  final target = ent['start']! as double;

  final jStart = jme.julday(dt.year, dt.month, dt.day,
      dt.hour + dt.minute / 60.0 + dt.second / 3600.0);

  const epoch1900Jd = 2415125.0;
  final tYears = (jStart - epoch1900Jd) / 365.2422;
  const baseVal = 22.375;
  const rateP = 50.2388475;
  const accelA = 0.000111;
  final ayanSeconds =
      (tYears * rateP) + (math.pow(tYears, 2).toDouble() * accelA);
  final kpAyanFormula = baseVal + (ayanSeconds / 3600.0);

  jme.setSidMode(jme.sidmUser, jStart, kpAyanFormula);
  try {
    final low = dt.replace(hour: 0, minute: 0, second: 0);
    for (var h = 0; h < 24; h++) {
      final t = low.addMicros(h * 3600000000);
      final jd = jme.julday(t.year, t.month, t.day, t.hour + t.minute / 60.0);
      final ayan =
          jme.getAyanamsaUt(jd, model: jme.sidmUser, trueOfDate: false);
      final asc = pyMod(jme.houses(jd, lat, lon, 'P').$2[0] - ayan, 360);
      if ((pyMod(asc - target + 180, 360) - 180).abs() < 15) {
        break;
      }
    }

    const flags = jme.flgJme | jme.flgSidereal;
    final jdDt = jme.julday(dt.year, dt.month, dt.day,
        dt.hour + dt.minute / 60.0 + dt.second / 3600.0);
    final planets = <String, double>{};
    for (final MapEntry(key: p, value: pid) in jmePlanetIds.entries) {
      planets[p] = normalize(jme.calcUt(jdDt, pid, flags).$1[0]);
    }
    planets['Ketu'] = normalize(planets['Rahu']! + 180.0);
    return {
      'seed': seed,
      'asc': target,
      'ayanamsa': {
        'name': 'KP New (Balachandran 2003)',
        'mode': 'USER',
        'degree':
            jme.getAyanamsaUt(jdDt, model: jme.sidmUser, trueOfDate: false),
      },
      'planets': planets,
    };
  } finally {
    final mode = sidmMap[pyUpper(config.ayanamsa)];
    if (mode == null) {
      throw PyValueError('Unknown ayanamsa: ${config.ayanamsa}');
    }
    jme.setSidMode(mode);
  }
}

/// Significators of house [hNum] (empty levels for an unknown house).
Map<String, List<String>> getHouseSignificators(
  Object? hNum,
  Map<String, Object?> hMap,
  Map<String, double> planets,
  List<double> cusps,
) =>
    calculateAllKpSignificators(planets, cusps, hMap)[hNum] ??
    {'A': [], 'B': [], 'C': [], 'D': []};

/// Part of Fortune: ascendant + Moon - Sun.
double calculateFortuna(double asc, double sun, double moon) =>
    normalize(asc + moon - sun);

const _allP = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Rahu',
  'Ketu',
  'Uranus',
  'Neptune',
  'Pluto',
];

/// House significators pivoted to planets: levels A-D become I-IV, each a
/// sorted list of houses; planets without any house are left out.
Map<String, Map<String, List<int>>> getPlanetarySignificators(
  Map<Object, Map<String, List<String>>> houseSigs,
) {
  Map<String, List<int>> blank() => {'I': [], 'II': [], 'III': [], 'IV': []};
  final pSigs = {for (final p in _allP) p: blank()};
  const levels = {'A': 'I', 'B': 'II', 'C': 'III', 'D': 'IV'};

  for (final MapEntry(key: h, value: lv) in houseSigs.entries) {
    final hInt = h is int ? h : int.parse((h as String).trim());
    for (final MapEntry(key: src, value: dst) in levels.entries) {
      for (final p in pyMapGet(lv, src)) {
        (pSigs[p] ??= blank())[dst]!.add(hInt);
      }
    }
  }

  final finalSigs = <String, Map<String, List<int>>>{};
  for (final MapEntry(key: p, value: m) in pSigs.entries) {
    var hasData = false;
    for (final k in const ['I', 'II', 'III', 'IV']) {
      final l = m[k]!.toSet().toList()..sort();
      m[k] = l;
      if (l.isNotEmpty) {
        hasData = true;
      }
    }
    if (hasData) {
      finalSigs[p] = m;
    }
  }
  return finalSigs;
}
