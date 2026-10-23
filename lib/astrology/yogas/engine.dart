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
import '../horoscope/divisional.dart' show divisional;
import '../jaimini/engine.dart' show charaKarakas;
import '../utils.dart'
    show
        checkDual,
        checkFixed,
        checkKendra,
        checkMovable,
        getPlanetDignity,
        getSignLord;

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

  bool isStrong(String planetName, Map<String, Object?> ctx) {
    final lon = _planets(ctx)[planetName];
    if (lon == null || lon == 0.0) {
      return false;
    }
    final dig = getPlanetDignity(planetName, lon);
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
}
