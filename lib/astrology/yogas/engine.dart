// Port of astrology/yogas/engine.py (in progress: ported section by
// section; see docs/PORTING_TRACKER.md).
//
// Python's private `_check_*` helpers are public here (without the leading
// underscore) so the parity tests can drive them directly. Where the Python
// class defines a method twice, the later definition is the one Python
// uses, and only that one is ported.

import 'dart:convert';
import 'dart:io';

import '../core/constants_data.dart';
import '../core/core.dart' show getHouseNumFromLagna, getSign;
import '../core/py_compat.dart';
import '../horoscope/aspects.dart' show hasMutualAspect;
import '../horoscope/divisional.dart' show divisional;
import '../jaimini/engine.dart' show charaKarakas;
import '../utils.dart'
    show
        checkDual,
        checkFixed,
        checkKendra,
        checkMovable,
        checkTrikona,
        getHouseLord,
        getPlanetDignity,
        getPlanetInHouse,
        getSignLord,
        isConjunct;

/// Python `ctx["planets"]`.
Map<String, double> _planets(Map<String, Object?> ctx) =>
    pyMapGet(ctx, 'planets')! as Map<String, double>;

int _ascSign(Map<String, Object?> ctx) => pyMapGet(ctx, 'asc_sign')! as int;

/// Python `ctx.get("planetary_states", {})`.
Map<String, Map<String, Object?>> _states(Map<String, Object?> ctx) =>
    (ctx['planetary_states'] ?? <String, Map<String, Object?>>{})
        as Map<String, Map<String, Object?>>;

bool _setEquals(Set<int> a, Set<int> b) =>
    a.length == b.length && a.containsAll(b);

class YogaVerifier {
  YogaVerifier([String? yogaDbPath]) {
    if (yogaDbPath != null && yogaDbPath.isNotEmpty) {
      loadDefinitions(yogaDbPath);
    }
  }

  List<Object?> yogas = <Object?>[];

  void loadDefinitions(String path) {
    final file = File(path);
    if (!file.existsSync()) {
      stdout.writeln('Warning: Yoga DB Path $path does not exist.');
      return;
    }
    final data = jsonDecode(file.readAsStringSync());
    if (data is Map<String, Object?> && data.containsKey('yogas')) {
      yogas = data['yogas']! as List<Object?>;
    } else if (data is List<Object?>) {
      yogas = data;
    } else {
      stdout.writeln('Unknown Yoga DB format.');
    }
  }

  String getDignity(String planet, double lon, Map<String, Object?> ctx) {
    var isRetro = false;
    final states = _states(ctx);
    if (states.isNotEmpty && states.containsKey(planet)) {
      isRetro = pyTruthy(states[planet]!['is_retrograde'] ?? false);
    }
    return getPlanetDignity(planet, lon, isRetro: isRetro);
  }

  /// The `ctx` dict `verify_chart` builds before running the checks,
  /// including the computed divisional charts.
  Map<String, Object?> buildContext(
    Map<String, double> planets,
    double ascLon, {
    Map<String, double>? allBodies,
    Map<String, double>? specialLagnas,
    Map<String, Map<String, double>>? externalCharts,
    Map<String, double>? arudhas,
    Map<String, Map<String, Object?>>? planetaryStates,
    String chartType = 'D1',
  }) {
    final ascSign = getSign(ascLon);

    final mainPlanets = <String, double>{
      for (final e in planets.entries)
        if (planetsList.contains(e.key)) e.key: e.value,
    };

    final bodiesWithUpagrahas =
        allBodies != null && allBodies.isNotEmpty ? allBodies : planets;

    final charts = externalCharts != null && externalCharts.isNotEmpty
        ? externalCharts
        : <String, Map<String, double>>{};

    final ctx = <String, Object?>{
      'chart_type': chartType,
      'planets': mainPlanets,
      'all_bodies': bodiesWithUpagrahas,
      'asc_lon': ascLon,
      'asc_sign': ascSign,
      'benefics_cache': [
        for (final p in mainPlanets.keys)
          if (naturalBenefics.contains(p)) p,
      ],
      'malefics_cache': [
        for (final p in mainPlanets.keys)
          if (naturalMalefics.contains(p)) p,
      ],
      'karakas': charaKarakas(mainPlanets),
      'special_lagnas': specialLagnas != null && specialLagnas.isNotEmpty
          ? specialLagnas
          : <String, double>{},
      'charts': charts,
      'arudhas':
          arudhas != null && arudhas.isNotEmpty ? arudhas : <String, double>{},
      'planetary_states': planetaryStates != null && planetaryStates.isNotEmpty
          ? planetaryStates
          : <String, Map<String, Object?>>{},
      'asc_lord': getSignLord(ascSign),
    };

    const chartsToCalc = [2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 60];

    for (final dNum in chartsToCalc) {
      final dKey = 'D$dNum';
      if (!charts.containsKey(dKey)) {
        final dPlanets = <String, double>{};
        for (final MapEntry(key: p, value: lon) in mainPlanets.entries) {
          final (sIdx, dDeg) = divisional(lon, dNum);
          dPlanets[p] = sIdx * 30 + dDeg;
        }
        charts[dKey] = dPlanets;
      }
    }
    return ctx;
  }

  Map<String, Object?> formatResult(
    Map<String, Object?> yogaDef,
    Map<String, Object?> ctx, {
    Object? strengthInfo,
  }) {
    final res = <String, Object?>{
      'name': yogaDef['name'],
      'description': yogaDef['description'],
      'status': 'Active',
      'system': yogaDef['system'] ?? 'Parashara',
      'rule': yogaDef['rule'] ?? 'No specific rule defined',
      'cancellation_rules': yogaDef['cancellation_rules'] ?? <Object?>[],
      'strength_conditions': yogaDef['strength_conditions'] ?? <Object?>[],
    };
    if (strengthInfo != null && pyTruthy(strengthInfo)) {
      res['strength_analysis'] = strengthInfo;
    }
    return res;
  }

  // ---------------------------------------------------------------------------
  // Pancha Mahapurusha
  // ---------------------------------------------------------------------------

  /// Shared body of the five Mahapurusha checks: [planet] in a Kendra, in
  /// one of [signs], and not within its combustion orb of the Sun. A zero
  /// longitude counts as missing (Python `if not lon`).
  bool _mahapurushaNotCombust(
    String planet,
    List<int> signs,
    Map<String, Object?> ctx,
  ) {
    final lon = _planets(ctx)[planet];
    if (lon == null || lon == 0.0) {
      return false;
    }
    final house = getHouseNumFromLagna(getSign(lon), _ascSign(ctx));
    if (!checkKendra(house)) {
      return false;
    }
    if (!signs.contains(getSign(lon))) {
      return false;
    }
    final sun = _planets(ctx)['Sun'];
    if (sun != null && sun != 0.0) {
      var diff = (lon - sun).abs();
      if (diff > 180) {
        diff = 360 - diff;
      }
      if (diff < pyMapGet(combustionOrbs, planet)) {
        return false;
      }
    }
    return true;
  }

  bool checkBhadra(Map<String, Object?> ctx) =>
      _mahapurushaNotCombust('Mercury', const [2, 5], ctx);

  bool checkHamsa(Map<String, Object?> ctx) =>
      _mahapurushaNotCombust('Jupiter', const [8, 11, 3], ctx);

  bool checkMalavya(Map<String, Object?> ctx) =>
      _mahapurushaNotCombust('Venus', const [1, 6, 11], ctx);

  bool checkSasa(Map<String, Object?> ctx) =>
      _mahapurushaNotCombust('Saturn', const [9, 10, 6], ctx);

  bool checkRuchaka(Map<String, Object?> ctx) =>
      _mahapurushaNotCombust('Mars', const [0, 7, 9], ctx);

  bool checkMahapurusha(String planet, Map<String, Object?> ctx) {
    final pLon = _planets(ctx)[planet];
    if (pLon == null || pLon == 0.0) {
      return false;
    }
    final sIdx = getSign(pLon);
    const validSigns = <String, List<int>>{
      'Mars': [0, 7, 9],
      'Mercury': [2, 5],
      'Jupiter': [8, 11, 3],
      'Venus': [1, 6, 11],
      'Saturn': [9, 10, 6],
    };
    if (!(validSigns[planet] ?? const <int>[]).contains(sIdx)) {
      return false;
    }
    final hNum = getHouseNumFromLagna(sIdx, _ascSign(ctx));
    return checkKendra(hNum);
  }

  // ---------------------------------------------------------------------------
  // Nabhasa
  // ---------------------------------------------------------------------------

  static const _core = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ];

  bool checkNabhasaSankhya(String name, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final occupiedSigns = <int>{
      for (final p in _core)
        if (pl.containsKey(p)) getSign(pl[p]!),
    };
    final count = occupiedSigns.length;
    final n = pyLower(name);
    if (n.contains('gola')) {
      return count == 1;
    }
    if (n.contains('yuga')) {
      return count == 2;
    }
    if (n.contains('sula') || n.contains('shoola')) {
      return count == 3;
    }
    if (n.contains('kedara')) {
      return count == 4;
    }
    if (n.contains('pasha')) {
      return count == 5;
    }
    if (n.contains('damini')) {
      return count == 6;
    }
    if (n.contains('vallaki') || n.contains('veena')) {
      return count == 7;
    }
    return false;
  }

  Set<int> getOccupiedHouses(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    return <int>{
      for (final p in _core)
        if (pl.containsKey(p))
          getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx)),
    };
  }

  bool checkNabhasaAshraya(String name, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final signs = [
      for (final p in _core)
        if (pl.containsKey(p)) getSign(pl[p]!),
    ];
    if (signs.isEmpty) {
      return false;
    }
    // Case-sensitive, as in Python.
    if (name.contains('rajju')) {
      return signs.every(checkMovable);
    }
    if (name.contains('musala')) {
      return signs.every(checkFixed);
    }
    if (name.contains('nala')) {
      return signs.every(checkDual);
    }
    return false;
  }

  bool checkNabhasaDala(String name, Map<String, Object?> ctx) {
    const kendras = kendraHouses;
    final beneficsInKendra = <String>[];
    final maleficsInKendra = <String>[];
    final pl = _planets(ctx);

    for (final MapEntry(key: p, value: lon) in pl.entries) {
      if (!planetsList.contains(p)) {
        continue;
      }
      if (p == 'Rahu' || p == 'Ketu') {
        continue;
      }
      final h = getHouseNumFromLagna(getSign(lon), _ascSign(ctx));
      if (kendras.contains(h)) {
        if (naturalBenefics.contains(p)) {
          beneficsInKendra.add(p);
        }
        if (naturalMalefics.contains(p)) {
          maleficsInKendra.add(p);
        }
      }
    }

    for (final node in const ['Rahu', 'Ketu']) {
      if (pl.containsKey(node)) {
        final h = getHouseNumFromLagna(getSign(pl[node]!), _ascSign(ctx));
        if (kendras.contains(h)) {
          maleficsInKendra.add(node);
        }
      }
    }

    final nLower = pyLower(name);

    if (nLower.contains('mala')) {
      return beneficsInKendra.isNotEmpty && maleficsInKendra.isEmpty;
    }
    if (nLower.contains('sarpa')) {
      return maleficsInKendra.isNotEmpty && beneficsInKendra.isEmpty;
    }
    return false;
  }

  bool checkNabhasaAkriti(String name, Map<String, Object?> ctx) {
    final occupied = getOccupiedHouses(ctx);
    bool sub(Set<int> s) => s.containsAll(occupied);
    final n = pyLower(name);
    if (n.contains('gada')) {
      return sub({1, 4, 7, 10});
    }
    if (n.contains('sakata')) {
      return sub({1, 7});
    }
    if (n.contains('vihaga')) {
      return sub({4, 10});
    }
    if (n.contains('sringataka')) {
      return sub({1, 5, 9});
    }
    if (n.contains('hala')) {
      return sub({2, 6, 10}) || sub({3, 7, 11}) || sub({4, 8, 12});
    }
    if (n.contains('kamala')) {
      return occupied.containsAll({1, 4, 7, 10});
    }
    if (n.contains('vapi')) {
      return sub({2, 5, 8, 11}) || sub({3, 6, 9, 12});
    }
    if (n.contains('yupa')) {
      return sub({1, 2, 3, 4});
    }
    if (n.contains('shara') || n.contains('arrow')) {
      return sub({4, 5, 6, 7});
    }
    if (n.contains('shakti')) {
      return sub({7, 8, 9, 10});
    }
    if (n.contains('danda')) {
      return sub({10, 11, 12, 1});
    }
    if (n.contains('nauka')) {
      return _setEquals(occupied, {1, 2, 3, 4, 5, 6, 7});
    }
    if (n.contains('koota')) {
      return _setEquals(occupied, {4, 5, 6, 7, 8, 9, 10});
    }
    if (n.contains('chatra')) {
      return _setEquals(occupied, {7, 8, 9, 10, 11, 12, 1});
    }
    if (n.contains('chapa')) {
      return _setEquals(occupied, {10, 11, 12, 1, 2, 3, 4});
    }
    if (n.contains('chakra')) {
      return sub({1, 3, 5, 7, 9, 11});
    }
    if (n.contains('samudra')) {
      return sub({2, 4, 6, 8, 10, 12});
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // Planet condition helpers
  // ---------------------------------------------------------------------------

  bool isStrong(String? planetName, Map<String, Object?> ctx) {
    final lon = _planets(ctx)[planetName];
    if (lon == null || lon == 0.0) {
      return false;
    }
    final dig = getPlanetDignity(planetName!, lon);
    return const ['Exalted', 'Own', 'Moolatrikona'].contains(dig);
  }

  /// `states[planet].get("is_retrograde", False)`, returned as stored.
  Object? isRetrograde(String planetName, Map<String, Object?> ctx) {
    final states = _states(ctx);
    if (states.containsKey(planetName)) {
      final s = states[planetName]!;
      return s.containsKey('is_retrograde') ? s['is_retrograde'] : false;
    }
    return false;
  }

  /// `states[planet].get("is_combust", False)`, returned as stored.
  Object? isCombust(String planetName, Map<String, Object?> ctx) {
    final states = _states(ctx);
    if (states.containsKey(planetName)) {
      final s = states[planetName]!;
      return s.containsKey('is_combust') ? s['is_combust'] : false;
    }
    return false;
  }

  bool isWeak(String planetName, Map<String, Object?> ctx) {
    final lon = _planets(ctx)[planetName];
    if (lon == null || lon == 0.0) {
      return true;
    }
    final dig = getPlanetDignity(planetName, lon);
    if (dig == 'Debilitated') {
      return true;
    }
    if (pyTruthy(isCombust(planetName, ctx))) {
      return true;
    }
    return false;
  }
  // ---------------------------------------------------------------------------
  // Section 2: Lakshmi .. Parajata (Python lines 1084-1433). `_check_srinatha`
  // and `_check_chamara` defined there are overridden later in Python.
  // ---------------------------------------------------------------------------

  /// Python `ctx["planets"].get(p)` treated as falsy when missing or 0.0.
  double? _lonOf(String? p, Map<String, Object?> ctx) {
    final lon = _planets(ctx)[p];
    return lon == null || lon == 0.0 ? null : lon;
  }

  int _houseOf(double lon, Map<String, Object?> ctx) =>
      getHouseNumFromLagna(getSign(lon), _ascSign(ctx));

  /// Whether Jupiter's sign sees sign [s] (same sign or 5/7/9 from it).
  bool? _jupiterSees(int s, Map<String, Object?> ctx) {
    final jup = _lonOf('Jupiter', ctx);
    if (jup == null) {
      return null;
    }
    final dist = pyIntMod(s - getSign(jup), 12) + 1;
    return const [1, 5, 7, 9].contains(dist);
  }

  bool checkLakshmi(Map<String, Object?> ctx) {
    final l9 = getHouseLord(9, _ascSign(ctx));
    final l1 = getHouseLord(1, _ascSign(ctx));
    if (!isStrong(l1, ctx)) {
      return false;
    }
    final l9Lon = _lonOf(l9, ctx);
    if (l9Lon == null) {
      return false;
    }
    if (!isStrong(l9, ctx)) {
      return false;
    }
    return checkKendra(_houseOf(l9Lon, ctx));
  }

  bool checkGouri(Map<String, Object?> ctx) {
    final mon = _lonOf('Moon', ctx);
    if (mon == null) {
      return false;
    }
    if (!isStrong('Moon', ctx)) {
      return false;
    }
    final s = getSign(mon);
    final h = getHouseNumFromLagna(s, _ascSign(ctx));
    if (!(checkKendra(h) || checkTrikona(h))) {
      return false;
    }
    return _jupiterSees(s, ctx) ?? false;
  }

  bool checkSaraswati(Map<String, Object?> ctx) {
    const validHouses = [1, 2, 4, 5, 7, 9, 10];
    final pl = _planets(ctx);
    for (final p in const ['Mercury', 'Jupiter', 'Venus']) {
      if (!pl.containsKey(p)) {
        return false;
      }
      if (!validHouses.contains(_houseOf(pl[p]!, ctx))) {
        return false;
      }
    }
    return true;
  }

  bool checkShankha(Map<String, Object?> ctx) {
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    if (isStrong(l1, ctx)) {
      final l5 = getHouseLord(5, asc);
      final l6 = getHouseLord(6, asc);
      if (l5 != null && l5.isNotEmpty && l6 != null && l6.isNotEmpty) {
        final l5Lon = _lonOf(l5, ctx);
        final l6Lon = _lonOf(l6, ctx);
        if (l5Lon != null && l6Lon != null) {
          final dist = pyIntMod(getSign(l5Lon) - getSign(l6Lon), 12) + 1;
          if (checkKendra(dist)) {
            return true;
          }
        }
      }
    }

    final l10 = getHouseLord(10, asc);
    final l1Lon = _lonOf(l1, ctx);
    final l10Lon = _lonOf(l10, ctx);
    final l9 = getHouseLord(9, asc);

    if (l1Lon != null && l10Lon != null && isStrong(l9, ctx)) {
      if (checkMovable(getSign(l1Lon)) && checkMovable(getSign(l10Lon))) {
        return true;
      }
    }
    return false;
  }

  bool checkBheri(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final l9 = getHouseLord(9, _ascSign(ctx));
    if (l9 == null || l9.isEmpty || !pl.containsKey(l9)) {
      return false;
    }
    final l9Lon = pl[l9]!;
    final l9Dignity = getPlanetDignity(l9, l9Lon);
    final isStrongDignity =
        const ['Exalted', 'Own', 'Moolatrikona'].contains(l9Dignity);
    final l9House = _houseOf(l9Lon, ctx);
    final isStrongPosition = checkKendra(l9House) || checkTrikona(l9House);
    if (!(isStrongDignity && isStrongPosition)) {
      return false;
    }
    const targetHouses = [1, 2, 7, 12];
    for (final p in _core) {
      if (!pl.containsKey(p)) {
        return false;
      }
      if (!targetHouses.contains(_houseOf(pl[p]!, ctx))) {
        return false;
      }
    }
    return true;
  }

  bool checkMridanga(Map<String, Object?> ctx) {
    final l1 = getHouseLord(1, _ascSign(ctx));
    if (!isStrong(l1, ctx)) {
      return false;
    }
    var strongOthersCount = 0;
    const validHouses = [1, 4, 7, 10, 5, 9];
    for (final MapEntry(key: p, value: lon) in _planets(ctx).entries) {
      if (p == l1) {
        continue;
      }
      if (!planetsList.contains(p)) {
        continue;
      }
      final dig = getPlanetDignity(p, lon);
      if (const ['Exalted', 'Own', 'Moolatrikona'].contains(dig)) {
        if (validHouses.contains(_houseOf(lon, ctx))) {
          strongOthersCount += 1;
        }
      }
    }
    return strongOthersCount >= 2;
  }

  bool checkBudhaAditya(Map<String, Object?> ctx) =>
      isConjunct('Sun', 'Mercury', _planets(ctx));

  bool checkChandraMangala(Map<String, Object?> ctx) =>
      isConjunct('Moon', 'Mars', _planets(ctx));

  bool checkGuruMangala(Map<String, Object?> ctx) =>
      isConjunct('Jupiter', 'Mars', _planets(ctx));

  bool checkShakata(Map<String, Object?> ctx) {
    final mon = _lonOf('Moon', ctx);
    final jup = _lonOf('Jupiter', ctx);
    if (mon == null || jup == null) {
      return false;
    }
    final h = pyIntMod(getSign(mon) - getSign(jup), 12) + 1;
    return const [6, 8, 12].contains(h);
  }

  bool checkParajata(Map<String, Object?> ctx) {
    final k = ctx['karakas'] as Map<String, String>?;
    if (k == null || k.isEmpty) {
      return false;
    }
    final ak = k['Atmakaraka'];
    if (ak == null || ak.isEmpty) {
      return false;
    }
    if (naturalMaleficsWithoutNodes.contains(ak)) {
      return false;
    }
    final charts = pyMapGet(ctx, 'charts')! as Map<String, Map<String, double>>;
    final d9Ak = (charts['D9'] ?? const <String, double>{})[ak];
    if (d9Ak == null) {
      return false;
    }
    final karakamsa = pyInt(d9Ak / 30);

    final planetsInKk = [
      for (final MapEntry(key: p, value: lon) in _planets(ctx).entries)
        if (getSign(lon) == karakamsa) p,
    ];
    if (planetsInKk.isEmpty) {
      return false;
    }
    const benefics = {'Jupiter', 'Venus', 'Mercury', 'Moon'};
    for (final p in planetsInKk) {
      if (benefics.contains(p)) {
        return false;
      }
    }
    final jup = _lonOf('Jupiter', ctx);
    if (jup != null) {
      final dig = getPlanetDignity('Jupiter', jup);
      if (const ['Exalted', 'Own', 'Moolatrikona'].contains(dig)) {
        return false;
      }
    }
    return true;
  }
  // ---------------------------------------------------------------------------
  // Section 3: Parivartana .. house safety (Python lines 1434-1749).
  // ---------------------------------------------------------------------------

  bool checkParivartana(String name, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final owners = <String, String?>{};
    const signLordsLocal = <int, String>{
      0: 'Mars',
      1: 'Venus',
      2: 'Mercury',
      3: 'Moon',
      4: 'Sun',
      5: 'Mercury',
      6: 'Venus',
      7: 'Mars',
      8: 'Jupiter',
      9: 'Saturn',
      10: 'Saturn',
      11: 'Jupiter',
    };
    for (final p in _core) {
      if (!pl.containsKey(p)) {
        continue;
      }
      owners[p] = signLordsLocal[getSign(pl[p]!)];
    }

    for (final p1 in _core) {
      final lord1 = owners[p1];
      if (lord1 == null || lord1.isEmpty) {
        continue;
      }
      final p2 = lord1;
      if (p2 == p1) {
        continue;
      }
      if (!owners.containsKey(p2)) {
        continue;
      }
      final lord2 = owners[p2];
      if (lord2 == p1) {
        final h1 = _houseOf(pl[p1]!, ctx);
        final h2 = _houseOf(pl[p2]!, ctx);
        const khalaHouse = [3];
        final isDainya =
            dusthanaHouses.contains(h1) || dusthanaHouses.contains(h2);
        final isKhala = khalaHouse.contains(h1) || khalaHouse.contains(h2);
        final isMaha = !(isDainya || isKhala);
        final n = pyLower(name);
        if (n.contains('dainya') && isDainya) {
          return true;
        }
        if (n.contains('khala') && isKhala) {
          return true;
        }
        if (n.contains('maha') && isMaha) {
          return true;
        }
        if (n.contains('parivartana') || n.contains('parivartan')) {
          return true;
        }
      }
    }
    return false;
  }

  bool checkSubha(Map<String, Object?> ctx) =>
      hasBeneficInHouse(1, ctx) &&
      hasBeneficInHouse(2, ctx) &&
      hasBeneficInHouse(12, ctx);

  bool checkKahala(Map<String, Object?> ctx) {
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    if (!isStrong(l1, ctx)) {
      return false;
    }
    final l4 = getHouseLord(4, asc);
    final l9 = getHouseLord(9, asc);
    if (l4 == null || l4.isEmpty || l9 == null || l9.isEmpty) {
      return false;
    }
    final l4Lon = _lonOf(l4, ctx);
    final l9Lon = _lonOf(l9, ctx);
    if (l4Lon == null || l9Lon == null) {
      return false;
    }
    final dist = pyIntMod(getSign(l4Lon) - getSign(l9Lon), 12) + 1;
    return checkKendra(dist);
  }

  bool checkParvata(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    var opt1 = false;
    if (isHouseSafe(6, ctx) && isHouseSafe(8, ctx)) {
      var hasBeneficInKendra = false;
      for (final p in naturalBenefics) {
        if (!pl.containsKey(p)) {
          continue;
        }
        if (kendraHouses.contains(_houseOf(pl[p]!, ctx))) {
          hasBeneficInKendra = true;
          break;
        }
      }
      if (hasBeneficInKendra) {
        opt1 = true;
      }
    }
    if (opt1) {
      return true;
    }
    final l1 = getHouseLord(1, _ascSign(ctx));
    final l12 = getHouseLord(12, _ascSign(ctx));
    if (l1 != null &&
        l1.isNotEmpty &&
        l12 != null &&
        l12.isNotEmpty &&
        pl.containsKey(l1) &&
        pl.containsKey(l12)) {
      final dist = pyIntMod(getSign(pl[l1]!) - getSign(pl[l12]!), 12) + 1;
      if (checkKendra(dist)) {
        return true;
      }
    }
    return false;
  }

  bool checkChatussagara(Map<String, Object?> ctx) =>
      getOccupiedHouses(ctx).containsAll(const {1, 4, 7, 10});

  bool checkRajalakshana(Map<String, Object?> ctx) {
    final cond1 = hasBeneficInHouse(2, ctx) &&
        hasBeneficInHouse(4, ctx) &&
        hasBeneficInHouse(5, ctx);
    if (cond1) {
      return true;
    }
    final l10 = getHouseLord(10, _ascSign(ctx));
    if (!isStrong(l10, ctx)) {
      return false;
    }
    var isAssoc = false;
    for (final ben in naturalBenefics) {
      if (ben == l10) {
        continue;
      }
      // isStrong(l10) held, so l10 names a planet in the chart.
      if (isConjunct(l10!, ben, _planets(ctx))) {
        isAssoc = true;
        break;
      }
    }
    return isAssoc;
  }

  bool checkHarihara(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final l2 = getHouseLord(2, _ascSign(ctx));
    if (l2 != null && l2.isNotEmpty && pl.containsKey(l2)) {
      final l2S = getSign(pl[l2]!);
      var hasBen812 = false;
      for (final b in naturalBenefics) {
        if (!pl.containsKey(b)) {
          continue;
        }
        final hRel = pyIntMod(getSign(pl[b]!) - l2S, 12) + 1;
        if (hRel == 8 || hRel == 12) {
          hasBen812 = true;
          break;
        }
      }
      if (hasBen812) {
        return true;
      }
    }
    final l7 = getHouseLord(7, _ascSign(ctx));
    if (l7 != null && l7.isNotEmpty && pl.containsKey(l7)) {
      final l7S = getSign(pl[l7]!);
      for (final tp in const ['Jupiter', 'Moon', 'Mercury']) {
        if (!pl.containsKey(tp)) {
          continue;
        }
        final hRel = pyIntMod(getSign(pl[tp]!) - l7S, 12) + 1;
        if (const [4, 8, 9].contains(hRel)) {
          return true;
        }
      }
    }
    return false;
  }

  bool hasBeneficInHouse(int houseNum, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    for (final p in naturalBenefics) {
      if (!pl.containsKey(p)) {
        continue;
      }
      if (_houseOf(pl[p]!, ctx) == houseNum) {
        return true;
      }
    }
    return false;
  }

  bool isHouseSafe(int houseNum, Map<String, Object?> ctx) {
    var maleficsPresent = false;
    var planetsPresent = false;
    for (final MapEntry(key: p, value: lon) in _planets(ctx).entries) {
      if (!planetsList.contains(p)) {
        continue;
      }
      if (_houseOf(lon, ctx) == houseNum) {
        planetsPresent = true;
        if (naturalMalefics.contains(p)) {
          maleficsPresent = true;
        }
      }
    }
    if (!planetsPresent) {
      return true; // Vacant = Safe
    }
    if (maleficsPresent) {
      return false;
    }
    return true;
  }
  // ---------------------------------------------------------------------------
  // Section 4: Adhi .. Kalpadruma (Python lines 1750-2193).
  // ---------------------------------------------------------------------------

  /// Python `((a - b) % 12) + 1` for signs.
  int _rel(int a, int b) => pyIntMod(a - b, 12) + 1;

  bool checkAdhiYoga(Map<String, Object?> ctx) {
    final monLon = _lonOf('Moon', ctx);
    if (monLon == null) {
      return false;
    }
    final monSign = getSign(monLon);
    final pl = _planets(ctx);
    final housesOccupied = <int>{};
    var beneficCount = 0;
    for (final b in const ['Mercury', 'Jupiter', 'Venus']) {
      if (!pl.containsKey(b)) {
        continue;
      }
      final hFromMoon = _rel(getSign(pl[b]!), monSign);
      if (const [6, 7, 8].contains(hFromMoon)) {
        housesOccupied.add(hFromMoon);
        beneficCount += 1;
      }
    }
    return beneficCount >= 1; // At least one benefic in 6, 7, or 8 from Moon
  }

  bool checkLagnadhi(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    var occupiedByBenefic = false;
    const housesChecked = [6, 7, 8];
    for (final b in const ['Mercury', 'Jupiter', 'Venus']) {
      if (!pl.containsKey(b)) {
        continue;
      }
      if (housesChecked.contains(_houseOf(pl[b]!, ctx))) {
        occupiedByBenefic = true;
      }
    }
    if (!occupiedByBenefic) {
      return false;
    }
    for (final m in naturalMalefics) {
      if (!pl.containsKey(m)) {
        continue;
      }
      if (housesChecked.contains(_houseOf(pl[m]!, ctx))) {
        return false; // Malefic present in Adhi zone -> Broken
      }
    }
    return true;
  }

  bool checkGajaKesari(Map<String, Object?> ctx) {
    final jup = _lonOf('Jupiter', ctx);
    final mon = _lonOf('Moon', ctx);
    if (jup == null || mon == null) {
      return false;
    }
    final dist = _rel(getSign(jup), getSign(mon));
    final isKendra = checkKendra(dist);
    final isConjunction = getSign(jup) == getSign(mon);
    if (!(isKendra || isConjunction)) {
      return false;
    }
    if (getPlanetDignity('Moon', mon) == 'Debilitated') {
      return false;
    }
    if (getPlanetDignity('Jupiter', jup) == 'Debilitated') {
      return false;
    }
    return true;
  }

  bool checkKemadruma(Map<String, Object?> ctx) {
    const ex = ['Sun', 'Rahu', 'Ketu'];
    final has2 = checkAdj('Moon', 2, ex, ctx);
    final has12 = checkAdj('Moon', 12, ex, ctx);
    if (has2 || has12) {
      return false;
    }
    final pl = _planets(ctx);
    final moonLon = _lonOf('Moon', ctx);
    if (moonLon != null) {
      if (checkKendra(_houseOf(moonLon, ctx))) {
        return false;
      }
    }
    if (moonLon != null) {
      final moonSign = getSign(moonLon);
      for (final p in const ['Jupiter', 'Venus', 'Mercury']) {
        if (!pl.containsKey(p)) {
          continue;
        }
        final dist = _rel(getSign(pl[p]!), moonSign);
        if (const [1, 4, 7, 10].contains(dist)) {
          return false;
        }
      }
    }
    if (moonLon != null && pl.containsKey('Jupiter')) {
      if (getSign(moonLon) == getSign(pl['Jupiter']!)) {
        return false;
      }
    }
    for (final p in planetsList) {
      if (p == 'Rahu' || p == 'Ketu') {
        continue;
      }
      if (!pl.containsKey(p)) {
        continue;
      }
      if (checkKendra(_houseOf(pl[p]!, ctx))) {
        return false;
      }
    }
    return true;
  }

  bool checkSenadhipa(Map<String, Object?> ctx) {
    final int alSign;
    final arudhas = ctx['arudhas'];
    if (ctx.containsKey('arudhas') &&
        (arudhas! as Map<String, double>).containsKey('AL')) {
      alSign = getSign((arudhas as Map<String, double>)['AL']!);
    } else {
      alSign = getArudhaLagna(ctx);
    }
    final thirdFromAl = pyIntMod(alSign + 2, 12);
    final sixthFromAl = pyIntMod(alSign + 5, 12);
    final pl = _planets(ctx);
    var maleficIn3 = false;
    var maleficIn6 = false;
    for (final m in const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu']) {
      if (!pl.containsKey(m)) {
        continue;
      }
      final pSign = getSign(pl[m]!);
      if (pSign == thirdFromAl) {
        maleficIn3 = true;
      }
      if (pSign == sixthFromAl) {
        maleficIn6 = true;
      }
    }
    return maleficIn3 || maleficIn6;
  }

  bool checkAmala(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final in10Lagna = [
      for (final MapEntry(key: p, value: lon) in pl.entries)
        if (_houseOf(lon, ctx) == 10) p,
    ];
    if (in10Lagna.length == 1 && naturalBenefics.contains(in10Lagna[0])) {
      return true;
    }
    final mon = _lonOf('Moon', ctx);
    if (mon != null) {
      final moonSign = getSign(mon);
      final in10Moon = [
        for (final MapEntry(key: p, value: lon) in pl.entries)
          if (_rel(getSign(lon), moonSign) == 10) p,
      ];
      if (in10Moon.length == 1 && naturalBenefics.contains(in10Moon[0])) {
        return true;
      }
    }
    return false;
  }

  bool checkAsubha(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    var h1 = false;
    var h2 = false;
    var h12 = false;
    for (final m in const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu']) {
      if (!pl.containsKey(m)) {
        continue;
      }
      final h = _houseOf(pl[m]!, ctx);
      if (h == 1) {
        h1 = true;
      } else if (h == 2) {
        h2 = true;
      } else if (h == 12) {
        h12 = true;
      }
    }
    return h1 && h2 && h12;
  }

  bool checkDharmaKarmadhipati(Map<String, Object?> ctx) {
    final l9 = getHouseLord(9, _ascSign(ctx));
    final l10 = getHouseLord(10, _ascSign(ctx));
    if (l9 == null || l9.isEmpty || l10 == null || l10.isEmpty) {
      return false;
    }
    if (l9 == l10) {
      return true;
    }
    final pl = _planets(ctx);
    if (isConjunct(l9, l10, pl)) {
      return true;
    }
    if (hasMutualAspect(l9, l10, pl)) {
      return true;
    }
    final l9Lon = _lonOf(l9, ctx);
    final l10Lon = _lonOf(l10, ctx);
    if (l9Lon != null && l10Lon != null) {
      final s9 = getSign(l9Lon);
      final s10 = getSign(l10Lon);
      final lordS9 = s9 < 12 ? pyMapGet(signLords, s9) : null;
      final lordS10 = s10 < 12 ? pyMapGet(signLords, s10) : null;
      if (lordS9 == l10 && lordS10 == l9) {
        return true;
      }
    }
    if (l9Lon != null && l10Lon != null) {
      final h9 = _houseOf(l9Lon, ctx);
      final h10 = _houseOf(l10Lon, ctx);
      final a = checkKendra(h9) || checkTrikona(h9);
      final b = checkKendra(h10) || checkTrikona(h10);
      if (a && b) {
        return true;
      }
    }
    return false;
  }

  bool checkUbhayachari(Map<String, Object?> ctx) =>
      checkAdj('Sun', 2, const ['Moon', 'Rahu', 'Ketu'], ctx) &&
      checkAdj('Sun', 12, const ['Moon', 'Rahu', 'Ketu'], ctx);

  bool checkVesi(Map<String, Object?> ctx) =>
      checkAdj('Sun', 2, const ['Moon', 'Rahu', 'Ketu'], ctx);

  bool checkVasi(Map<String, Object?> ctx) =>
      checkAdj('Sun', 12, const ['Moon', 'Rahu', 'Ketu'], ctx);

  bool checkAdj(
    String centerP,
    int offset,
    List<String> exclude,
    Map<String, Object?> ctx,
  ) {
    final cLon = _lonOf(centerP, ctx);
    if (cLon == null) {
      return false;
    }
    final target = pyIntMod(getSign(cLon) + (offset - 1), 12);
    for (final MapEntry(key: p, value: lon) in _planets(ctx).entries) {
      if (p == centerP || exclude.contains(p)) {
        continue;
      }
      if (getSign(lon) == target) {
        return true;
      }
    }
    return false;
  }

  bool checkKalpadruma(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final p1 = getHouseLord(1, _ascSign(ctx));
    if (p1 == null || p1.isEmpty || !pl.containsKey(p1)) {
      return false;
    }
    final p2 = getSignLord(getSign(pl[p1]!));
    if (p2 == null || p2.isEmpty || !pl.containsKey(p2)) {
      return false;
    }
    final p3 = getSignLord(getSign(pl[p2]!));
    if (p3 == null || p3.isEmpty || !pl.containsKey(p3)) {
      return false;
    }
    final charts = ctx['charts']! as Map<String, Map<String, double>>;
    if (!charts.containsKey('D9')) {
      return false;
    }
    final p3D9Lon = charts['D9']![p3];
    if (p3D9Lon == null) {
      return false;
    }
    final s3D9 = pyInt(p3D9Lon / 30); // Get sign from longitude
    final p4 = getSignLord(s3D9);
    if (p4 == null || p4.isEmpty || !pl.containsKey(p4)) {
      return false;
    }
    const validHouses = [1, 4, 7, 10, 5, 9];
    for (final p in [p1, p2, p3, p4]) {
      final inKT = validHouses.contains(_houseOf(pl[p]!, ctx));
      if (!(inKT || isStrong(p, ctx))) {
        return false;
      }
    }
    return true;
  }

  /// Python `_get_arudha_lagna` (line 7144).
  int getArudhaLagna(Map<String, Object?> ctx) {
    final asc = _ascSign(ctx);
    final pl = _planets(ctx);
    final l1 = getHouseLord(1, asc);
    if (l1 == null || l1.isEmpty || !pl.containsKey(l1)) {
      return asc; // Fallback (as in Python)
    }
    final l1Sign = getSign(pl[l1]!);
    final dist = _rel(l1Sign, asc);
    var alSign = pyIntMod(l1Sign + (dist - 1), 12);
    final relAl = _rel(alSign, asc);
    if (relAl == 1) {
      alSign = pyIntMod(asc + 9, 12); // 10th house
    } else if (relAl == 7) {
      alSign = pyIntMod(asc + 3, 12); // 4th house
    }
    return alSign;
  }
  // ---------------------------------------------------------------------------
  // Section 5: Neechabhanga .. Chatra (Python lines 2194-2882). The
  // `_check_sunapha`/`_check_anapha`/`_check_durudhara` here are the ones
  // Python uses.
  // ---------------------------------------------------------------------------

  static const _core7 = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ];

  /// Houses of the seven classical planets, or null when one is missing
  /// (the Python loops `return False` there).
  Set<int>? _core7Houses(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final out = <int>{};
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return null;
      }
      out.add(_houseOf(pl[p]!, ctx));
    }
    return out;
  }

  bool _core7SignsIn(List<int> signs, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      if (!signs.contains(getSign(pl[p]!))) {
        return false;
      }
    }
    return true;
  }

  bool _core7HousesIn(Iterable<int> houses, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      if (!houses.contains(_houseOf(pl[p]!, ctx))) {
        return false;
      }
    }
    return true;
  }

  Set<int> _housesOf(List<String> ps, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    return {
      for (final p in ps)
        if (pl.containsKey(p)) _houseOf(pl[p]!, ctx),
    };
  }

  /// Whether [lon] is in a kendra from Lagna or (when Moon is truthy) Moon.
  bool _kendraFromLagnaOrMoon(double lon, Map<String, Object?> ctx) {
    var hit = false;
    if (checkKendra(_houseOf(lon, ctx))) {
      hit = true;
    }
    final mon = _lonOf('Moon', ctx);
    if (mon != null) {
      if (checkKendra(_rel(getSign(lon), getSign(mon)))) {
        hit = true;
      }
    }
    return hit;
  }

  bool checkNeechabhanga(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final debilitated = [
      for (final MapEntry(key: p, value: lon) in pl.entries)
        if (planetsList.contains(p) &&
            getPlanetDignity(p, lon) == 'Debilitated')
          p,
    ];
    if (debilitated.isEmpty) {
      return false;
    }
    const exaltsIn = <int, String>{
      0: 'Sun',
      1: 'Moon',
      9: 'Mars',
      5: 'Mercury',
      3: 'Jupiter',
      11: 'Venus',
      6: 'Saturn',
    };
    for (final p in debilitated) {
      var isCancelled = false;
      final s = getSign(pl[p]!);
      final lord = getSignLord(s);
      if (lord != null && lord.isNotEmpty && pl.containsKey(lord)) {
        if (_kendraFromLagnaOrMoon(pl[lord]!, ctx)) {
          isCancelled = true;
        }
      }
      if (isCancelled) {
        return true;
      }
      final who = exaltsIn[s];
      if (who != null && pl.containsKey(who)) {
        if (_kendraFromLagnaOrMoon(pl[who]!, ctx)) {
          isCancelled = true;
        }
      }
      if (isCancelled) {
        return true;
      }
    }
    return false;
  }

  static const _lunarValid = ['Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'];
  static const _lunarExclude = ['Sun', 'Rahu', 'Ketu', 'Moon'];

  bool checkSunapha(Map<String, Object?> ctx) =>
      checkAdjWithSubset('Moon', 2, _lunarExclude, ctx, _lunarValid);

  bool checkAnapha(Map<String, Object?> ctx) =>
      checkAdjWithSubset('Moon', 12, _lunarExclude, ctx, _lunarValid);

  bool checkDurudhara(Map<String, Object?> ctx) {
    final has2 = checkSunapha(ctx);
    final has12 = checkAnapha(ctx);
    return has2 && has12;
  }

  bool checkAdjWithSubset(
    String centerP,
    int offset,
    List<String> exclude,
    Map<String, Object?> ctx,
    List<String>? planetSubset,
  ) {
    final cLon = _lonOf(centerP, ctx);
    if (cLon == null) {
      return false;
    }
    final target = pyIntMod(getSign(cLon) + (offset - 1), 12);
    for (final MapEntry(key: p, value: lon) in _planets(ctx).entries) {
      if (p == centerP || exclude.contains(p)) {
        continue;
      }
      if (planetSubset != null &&
          planetSubset.isNotEmpty &&
          !planetSubset.contains(p)) {
        continue;
      }
      if (getSign(lon) == target) {
        return true;
      }
    }
    return false;
  }

  bool checkYupa(Map<String, Object?> ctx) => check4ContinuousHouses(ctx, 1);

  bool checkShakti(Map<String, Object?> ctx) => check4ContinuousHouses(ctx, 7);

  bool checkDanda(Map<String, Object?> ctx) => check4ContinuousHouses(ctx, 10);

  bool check4ContinuousHouses(Map<String, Object?> ctx, int startFrom) {
    final occupied = _core7Houses(ctx);
    if (occupied == null) {
      return false;
    }
    final target = {
      for (var i = 0; i < 4; i++) pyIntMod(startFrom - 1 + i, 12) + 1,
    };
    return target.containsAll(occupied);
  }

  bool checkNala(Map<String, Object?> ctx) => _core7SignsIn(dualSigns, ctx);

  bool checkKamala(Map<String, Object?> ctx) =>
      _core7HousesIn(kendraHouses, ctx);

  bool checkVajra(Map<String, Object?> ctx) {
    final bh = _housesOf(const ['Jupiter', 'Venus', 'Mercury', 'Moon'], ctx);
    if (!bh.containsAll(const {1, 7})) {
      return false;
    }
    final mh = _housesOf(naturalMaleficsWithoutNodes, ctx);
    if (!mh.containsAll(const {4, 10})) {
      return false;
    }
    return true;
  }

  bool checkHala(Map<String, Object?> ctx) {
    final occupied = _core7Houses(ctx);
    if (occupied == null) {
      return false;
    }
    for (final validSet in const [
      {2, 6, 10},
      {3, 7, 11},
      {4, 8, 12},
    ]) {
      if (validSet.containsAll(occupied)) {
        return true;
      }
    }
    return false;
  }

  bool checkRajju(Map<String, Object?> ctx) => _core7SignsIn(movableSigns, ctx);

  bool checkMusala(Map<String, Object?> ctx) => _core7SignsIn(fixedSigns, ctx);

  bool checkYava(Map<String, Object?> ctx) {
    final mh = _housesOf(const ['Sun', 'Mars', 'Saturn'], ctx);
    if (!mh.containsAll(const {1, 7})) {
      return false;
    }
    final bh = _housesOf(const ['Jupiter', 'Venus', 'Mercury'], ctx);
    if (!bh.containsAll(const {4, 10})) {
      return false;
    }
    return true;
  }

  bool checkVapi(Map<String, Object?> ctx) =>
      _core7HousesIn([...panaparaHouses, 3, 6, 9, 12], ctx);

  bool checkChakra(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final occupied = <int>{};
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      occupied.add(getSign(pl[p]!));
    }
    final lagnaSign = _ascSign(ctx);
    final set1 = {for (var i = 0; i < 6; i++) pyIntMod(lagnaSign + i * 2, 12)};
    final set2 = {
      for (var i = 0; i < 6; i++) pyIntMod(lagnaSign + 1 + i * 2, 12),
    };
    return set1.containsAll(occupied) || set2.containsAll(occupied);
  }

  bool checkMatsya(Map<String, Object?> ctx) {
    const benefics = ['Jupiter', 'Venus', 'Mercury'];
    const malefics = ['Sun', 'Mars', 'Saturn'];
    final bh = _housesOf(benefics, ctx);
    if (!(bh.contains(1) && bh.contains(9))) {
      return false;
    }
    final mh = _housesOf(malefics, ctx);
    if (!(mh.contains(4) && mh.contains(8))) {
      return false;
    }
    var hasBeneficIn5 = bh.contains(5);
    final hasMaleficIn5 = mh.contains(5);
    final pl = _planets(ctx);
    if (pl.containsKey('Moon')) {
      if (_houseOf(pl['Moon']!, ctx) == 5) {
        hasBeneficIn5 = true;
      }
    }
    return hasBeneficIn5 && hasMaleficIn5;
  }

  bool checkKurma(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final beneficInTarget = <int, bool>{5: false, 6: false, 7: false};
    for (final b in naturalBenefics) {
      if (!pl.containsKey(b)) {
        continue;
      }
      final bLon = pl[b]!;
      final h = _houseOf(bLon, ctx);
      if (const [5, 6, 7].contains(h)) {
        final dig = getPlanetDignity(b, bLon);
        if (const ['Exalted', 'Own', 'Moolatrikona'].contains(dig)) {
          beneficInTarget[h] = true;
        }
      }
    }
    if (!beneficInTarget.values.every((v) => v)) {
      return false;
    }
    final maleficInTarget = <int, bool>{1: false, 3: false, 11: false};
    for (final m in naturalMalefics) {
      if (m == 'Rahu' || m == 'Ketu') {
        continue;
      }
      if (!pl.containsKey(m)) {
        continue;
      }
      final mLon = pl[m]!;
      final h = _houseOf(mLon, ctx);
      if (const [1, 3, 11].contains(h)) {
        final dig = getPlanetDignity(m, mLon);
        if (const ['Exalted', 'Own'].contains(dig)) {
          maleficInTarget[h] = true;
        }
      }
    }
    if (!maleficInTarget.values.every((v) => v)) {
      return false;
    }
    return true;
  }

  bool checkVihaga(Map<String, Object?> ctx) =>
      _core7HousesIn(const [4, 10], ctx);

  bool checkGada(Map<String, Object?> ctx) {
    final occupied = _core7Houses(ctx);
    if (occupied == null) {
      return false;
    }
    for (final pair in const [
      {1, 4},
      {4, 7},
      {7, 10},
      {10, 1},
    ]) {
      if (pair.containsAll(occupied)) {
        return true;
      }
    }
    return false;
  }

  bool check7ConsecutiveHouses(Map<String, Object?> ctx, int startFrom) {
    final target = {
      for (var i = 0; i < 7; i++) pyIntMod(startFrom - 1 + i, 12) + 1,
    };
    return _core7HousesIn(target, ctx);
  }

  bool checkNauka(Map<String, Object?> ctx) => check7ConsecutiveHouses(ctx, 1);

  bool checkKoota(Map<String, Object?> ctx) => check7ConsecutiveHouses(ctx, 4);

  bool checkChatra(Map<String, Object?> ctx) => check7ConsecutiveHouses(ctx, 7);
  // ---------------------------------------------------------------------------
  // Section 6: Chapa .. Pasha (Python lines 2883-3470).
  // ---------------------------------------------------------------------------

  bool checkChapa(Map<String, Object?> ctx) => check7ConsecutiveHouses(ctx, 10);

  bool checkArdhachandra(Map<String, Object?> ctx) =>
      check7ConsecutiveHouses(ctx, 2);

  bool checkSamudra(Map<String, Object?> ctx) {
    final second = pyIntMod(_ascSign(ctx) + 1, 12);
    final valid = [for (var i = 0; i < 6; i++) pyIntMod(second + i * 2, 12)];
    return _core7SignsIn(valid, ctx);
  }

  bool checkSringataka(Map<String, Object?> ctx) =>
      _core7HousesIn(trikonaHouses, ctx);

  bool checkSara(Map<String, Object?> ctx) => check4ContinuousHouses(ctx, 4);

  bool checkVallaki(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final occ = <int>{};
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      occ.add(getSign(pl[p]!));
    }
    return occ.length == 7;
  }

  static const _trimurtiBenefics = ['Jupiter', 'Venus', 'Mercury', 'Moon'];

  bool _trimurti(int lordHouse, List<int> targets, Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final l = getHouseLord(lordHouse, _ascSign(ctx));
    if (l == null || l.isEmpty || !pl.containsKey(l)) {
      return false;
    }
    final lSign = getSign(pl[l]!);
    for (final h in targets) {
      final target = pyIntMod(lSign + h - 1, 12);
      var hasBenefic = false;
      for (final b in _trimurtiBenefics) {
        if (pl.containsKey(b) && getSign(pl[b]!) == target) {
          hasBenefic = true;
          break;
        }
      }
      if (!hasBenefic) {
        return false;
      }
    }
    return true;
  }

  bool checkBrahmaTrimurti(Map<String, Object?> ctx) =>
      _trimurti(1, const [4, 10, 11], ctx);

  bool checkHariTrimurti(Map<String, Object?> ctx) =>
      _trimurti(2, const [2, 8, 12], ctx);

  bool checkHara(Map<String, Object?> ctx) =>
      _trimurti(7, const [4, 8, 9], ctx);

  bool checkVishnu(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final l9 = getHouseLord(9, _ascSign(ctx));
    final l10 = getHouseLord(10, _ascSign(ctx));
    if (l9 == null || l9.isEmpty || !pl.containsKey(l9)) {
      return false;
    }
    if (l10 == null || l10.isEmpty || !pl.containsKey(l10)) {
      return false;
    }
    if (getPlanetDignity(l9, pl[l9]!) != 'Exalted') {
      return false;
    }
    final l10Sign = getSign(pl[l10]!);
    if (checkKendra(getHouseNumFromLagna(l10Sign, _ascSign(ctx)))) {
      return true;
    }
    for (final b in _trimurtiBenefics) {
      if (pl.containsKey(b) && getSign(pl[b]!) == l10Sign) {
        return true;
      }
    }
    return false;
  }

  bool checkBhriguMangala(Map<String, Object?> ctx) {
    final mars = _lonOf('Mars', ctx);
    final venus = _lonOf('Venus', ctx);
    if (mars == null || venus == null) {
      return false;
    }
    return getSign(mars) == getSign(venus);
  }

  bool checkGola(Map<String, Object?> ctx) => countOccupiedSigns(ctx) == 1;

  bool checkYuga(Map<String, Object?> ctx) => countOccupiedSigns(ctx) == 2;

  bool checkSoola(Map<String, Object?> ctx) => countOccupiedSigns(ctx) == 3;

  bool checkShoolaArishta(Map<String, Object?> ctx) {
    for (final h in const [6, 8, 12]) {
      final hp = getPlanetInHouse(h, _ascSign(ctx), _planets(ctx));
      var hasMalefic = false;
      for (final p in hp) {
        if (const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'].contains(p)) {
          hasMalefic = true;
          break;
        }
      }
      if (!hasMalefic) {
        return false;
      }
    }
    return true;
  }

  int countOccupiedSigns(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    return {
      for (final p in _core7)
        if (pl.containsKey(p)) getSign(pl[p]!),
    }.length;
  }

  bool checkChamara(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final l1 = getHouseLord(1, _ascSign(ctx));
    if (l1 == null || l1.isEmpty || !pl.containsKey(l1)) {
      return false;
    }
    final l1Lon = pl[l1]!;
    // Python compares against 'Own Sign' here, not 'Own'.
    if (!const ['Exalted', 'Own Sign'].contains(getPlanetDignity(l1, l1Lon))) {
      return false;
    }
    final l1Sign = getSign(l1Lon);
    if (!checkKendra(getHouseNumFromLagna(l1Sign, _ascSign(ctx)))) {
      return false;
    }
    final jup = _lonOf('Jupiter', ctx);
    if (jup == null) {
      return false;
    }
    final ju = getSign(jup);
    final aspects = [
      pyIntMod(ju + 4, 12),
      pyIntMod(ju + 6, 12),
      pyIntMod(ju + 8, 12),
    ];
    if (ju == l1Sign) {
      return true;
    }
    return aspects.contains(l1Sign);
  }

  bool checkSrinatha(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final l7 = getHouseLord(7, asc);
    if (l7 == null || l7.isEmpty || !pl.containsKey(l7)) {
      return false;
    }
    final l7Lon = pl[l7]!;
    if (getPlanetDignity(l7, l7Lon) != 'Exalted') {
      return false;
    }
    if (getHouseNumFromLagna(getSign(l7Lon), asc) != 10) {
      return false;
    }
    final l9 = getHouseLord(9, asc);
    final l10 = getHouseLord(10, asc);
    if (l9 == null || l9.isEmpty || l10 == null || l10.isEmpty) {
      return false;
    }
    if (!pl.containsKey(l9) || !pl.containsKey(l10)) {
      return false;
    }
    return getSign(pl[l9]!) == getSign(pl[l10]!);
  }

  bool checkMala(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    for (final b in _trimurtiBenefics) {
      if (pl.containsKey(b)) {
        if (!kendraHouses.contains(_houseOf(pl[b]!, ctx))) {
          return false;
        }
      }
    }
    return true;
  }

  bool checkSiva(Map<String, Object?> ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final l5 = getHouseLord(5, asc);
    final l9 = getHouseLord(9, asc);
    final l10 = getHouseLord(10, asc);
    if (!(l5 != null &&
        l5.isNotEmpty &&
        l9 != null &&
        l9.isNotEmpty &&
        l10 != null &&
        l10.isNotEmpty)) {
      return false;
    }
    if (!(pl.containsKey(l5) && pl.containsKey(l9) && pl.containsKey(l10))) {
      return false;
    }
    if (_houseOf(pl[l5]!, ctx) != 9) {
      return false;
    }
    final l9Lon = pl[l9]!;
    final l9House = _houseOf(l9Lon, ctx);
    final l9Deg = getPlanetDignity(l9, l9Lon);
    if (!(l9House == 10 || l9Deg == 'Exalted')) {
      return false;
    }
    if (_houseOf(pl[l10]!, ctx) != 5) {
      return false;
    }
    return true;
  }

  bool checkGargaMoonMercuryGemini(Map<String, Object?> ctx) {
    final mon = _lonOf('Moon', ctx);
    final mer = _lonOf('Mercury', ctx);
    if (mon == null || mer == null) {
      return false;
    }
    if (getSign(mon) != 2 || getSign(mer) != 2) {
      return false;
    }
    return _houseOf(mon, ctx) == 9;
  }

  bool _gargaSingle(String p, int sign, int house, Map<String, Object?> ctx) {
    final lon = _lonOf(p, ctx);
    if (lon == null) {
      return false;
    }
    if (getSign(lon) != sign) {
      return false;
    }
    return _houseOf(lon, ctx) == house;
  }

  bool checkGargaSunLeo(Map<String, Object?> ctx) =>
      _gargaSingle('Sun', 4, 9, ctx);

  bool checkGargaSaturnLibra(Map<String, Object?> ctx) =>
      _gargaSingle('Saturn', 6, 6, ctx);

  bool checkKedara(Map<String, Object?> ctx) => countOccupiedSigns(ctx) == 4;

  bool checkPasha(Map<String, Object?> ctx) => countOccupiedSigns(ctx) == 5;
}
