// Port of astrology/yogas/engine.py (astrology 733e3fd), ported section by
// section; see docs/PORTING_TRACKER.md for the ranges covered.
//
// Python's private `_check_*` helpers are public here (without the leading
// underscore) so the parity tests can drive them directly. Checks that
// Python returns as either `False` or a result dict return `Object`
// (`false` or a `Map<String, Object?>`).

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import '../core/constants_data.dart';
import '../core/core.dart' show getHouseNumFromLagna, getSign;
import '../core/py_compat.dart';
import '../../src/engine/bhadra.dart' show BhadraEngine;
import '../horoscope/aspects.dart'
    show getAspectsToPlanet, grahaDrishtiRules, hasMutualAspect;
import '../horoscope/aspects.dart' as hasp
    show getGrahaDrishtiHouses, getRashiAspects;
import '../horoscope/divisional.dart' show divisional;
import '../horoscope/relationships.dart'
    show compoundRelation, permanentRelation;
import '../jaimini/engine.dart' show charaKarakas;
import '../utils.dart'
    show
        checkDual,
        checkFixed,
        checkIthasala,
        checkKendra,
        checkTajikaOrb,
        checkMovable,
        checkTrikona,
        getHouseLord,
        getPlanetDignity,
        getPlanetInHouse,
        getSignLord,
        getSignRelationshipForPlanet,
        getRashiAspects,
        isConjunct;
import '../strengths/shadbala.dart' show ShadbalaCalculator;
import '../tajika/configurations.dart' as tj show TajikaChart, analyze;

part 'engine_retired.dart';
part 'engine_gh.dart';
part 'engine_checks_a.dart';
part 'engine_checks_b1.dart';
part 'engine_checks_b2.dart';
part 'engine_checks_b3.dart';
part 'engine_library.dart';

typedef Ctx = Map<String, Object?>;

/// Python `ctx["planets"]`.
Map<String, double> _planets(Ctx ctx) =>
    pyMapGet(ctx, 'planets')! as Map<String, double>;

int _ascSign(Ctx ctx) => pyMapGet(ctx, 'asc_sign')! as int;

/// Python `ctx.get("planetary_states", {})`.
Map<String, Map<String, Object?>> _states(Ctx ctx) =>
    (ctx['planetary_states'] ?? <String, Map<String, Object?>>{})
        as Map<String, Map<String, Object?>>;

/// Python `ctx.get("yoga_options") or {}`.
Map<String, Object?> _yopts(Ctx ctx) {
  final o = ctx['yoga_options'] as Map<String, Object?>?;
  return o == null || o.isEmpty ? const <String, Object?>{} : o;
}

/// Python `d.get(key, default)`.
Object? _get(Map<String, Object?> d, String key, [Object? dflt]) =>
    d.containsKey(key) ? d[key] : dflt;

/// Python `ctx.setdefault(key, {})`.
Map<String, Object?> _setdefault(Ctx ctx, String key) =>
    (ctx[key] ??= <String, Object?>{}) as Map<String, Object?>;

bool _setEquals<T>(Set<T> a, Set<T> b) =>
    a.length == b.length && a.containsAll(b);

const List<String> _core7 = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
];

/// BPHS 3.11: Mercury is a malefic when joined (same sign) with a malefic:
/// Sun, Mars, Saturn, Rahu, Ketu or the waning Moon. Option
/// `yoga_options["mercury_benefic_rule"] = "always"` keeps Mercury benefic.
bool mercuryBenefic(Ctx ctx) {
  if (ctx.containsKey('mercury_benefic')) {
    return ctx['mercury_benefic']! as bool;
  }
  final pl =
      (ctx['planets'] ?? const <String, double>{}) as Map<String, double>;
  if (_get(_yopts(ctx), 'mercury_benefic_rule', 'bphs_3_11') == 'always') {
    return true;
  }
  final me = pl['Mercury'];
  if (me == null) {
    return true;
  }
  final ms = getSign(me);
  final mal = [
    for (final p in const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'])
      if (pl[p] != null) p,
  ];
  final sun = pl['Sun'];
  final moon = pl['Moon'];
  if (sun != null && moon != null && pyMod(moon - sun, 360.0) >= 180.0) {
    mal.add('Moon');
  }
  return !mal.any((p) => getSign(pl[p]!) == ms);
}

/// Benefic list filtered by BPHS 3.11 (Mercury joined with a malefic is
/// dropped).
List<String> bf(Ctx ctx, List<String> seq) {
  if (seq.contains('Mercury') && !mercuryBenefic(ctx)) {
    return [
      for (final p in seq)
        if (p != 'Mercury') p,
    ];
  }
  return seq;
}

const Map<int, List<String>> _coLords = {
  7: ['Mars', 'Ketu'],
  10: ['Saturn', 'Rahu'],
};

/// Arudha of [house] (BPHS 29.1-5). Scorpio and Aquarius count to the
/// stronger co-lord by default (BPHS 29.7; the comparison is the Jaimini
/// convention: more planets conjoined, then higher degree in sign), or to
/// Mars / Saturn with `co_lord_mode = "primary"`. Null when the lord is not
/// in the chart.
int? ghArudhaSign(Ctx ctx, int house, [Object? coLordMode]) {
  final opts = _yopts(ctx);
  coLordMode ??=
      _get(opts, 'co_lord_mode', _get(ctx, 'co_lord_mode', 'stronger'));
  final pl = _planets(ctx);
  final hSign = pyIntMod(_ascSign(ctx) + house - 1, 12);
  var lord = pyMapGet(signLords, hSign);
  if (coLordMode == 'stronger' && _coLords.containsKey(hSign)) {
    final cands = [
      for (final c in _coLords[hSign]!)
        if (pl[c] != null) c,
    ];
    if (cands.isNotEmpty) {
      List<num> key(String c) {
        final s = getSign(pl[c]!);
        var n = 0;
        for (final MapEntry(key: q, value: v) in pl.entries) {
          if (q != c && planetsList.contains(q) && getSign(v) == s) {
            n += 1;
          }
        }
        if (_get(opts, 'arudha_co_lord_compare') == 'degree') {
          return [pyMod(pl[c]!, 30)];
        }
        return [n, pyMod(pl[c]!, 30)];
      }

      int cmp(List<num> a, List<num> b) {
        for (var i = 0; i < a.length; i++) {
          if (a[i] != b[i]) {
            return a[i] < b[i] ? -1 : 1;
          }
        }
        return 0;
      }

      var best = cands.first;
      var bestKey = key(best);
      for (final c in cands.skip(1)) {
        final k = key(c);
        if (cmp(k, bestKey) > 0) {
          best = c;
          bestKey = k;
        }
      }
      lord = best;
    }
  }
  final lv = pl[lord];
  if (lv == null) {
    return null;
  }
  final lSign = getSign(lv);
  final dist = pyIntMod(lSign - hSign, 12);
  var ar = pyIntMod(lSign + dist, 12);
  final d = pyIntMod(ar - hSign, 12);
  if (d == 0) {
    ar = pyIntMod(hSign + 9, 12);
  } else if (d == 6) {
    ar = pyIntMod(hSign + 3, 12);
  }
  return ar;
}

// Nabhasa and Subha settings (module constants in Python; defaults kept).
const List<String> nabhasaPlanets = _core7;
const List<String> nabhasaBenefics = ['Jupiter', 'Venus', 'Mercury', 'Moon'];
const List<String> nabhasaMalefics = ['Sun', 'Mars', 'Saturn'];

/// "bphs_3_11" (default), "static" or "raman_no_moon".
const String beneficClassification = 'bphs_3_11';

/// "paksha" (default) or "ashtami".
const String moonNatureRule = 'paksha';

/// "half_moon" (default) or "tithi_start".
const String moonAshtamiEdge = 'half_moon';
const bool moonBeneficAssociationOverride = false;

/// "exclusive" (default) or "subset".
const String akritiOccupancy = 'exclusive';

/// "bj_12_12" (default), "bhattotpala" or "none".
const String nabhasaPrecedence = 'bj_12_12';

/// Legacy switch: true/false forces bj_12_12/none; null uses
/// [nabhasaPrecedence].
const bool? ashrayaSuppressedByDalaAkriti = null;
const bool subhaExclusive = false;

/// "panaphara_apoklima" (default) or "literal_bphs".
const String vapiRule = 'panaphara_apoklima';
const bool vapiRequireAllFour = true;

/// "exclude" (default) or "paksha".
const String dalaMoon = 'exclude';

/// 3 (default) or 4.
const int dalaKendras = 3;

/// Rules whose stored formula has no settled published source. They are not
/// evaluated unless `yoga_options["allow_unsourced_rules"]` asks for them.
const Set<String> unsourcedRules = {
  'bahistree yoga',
  'bhu dhana yoga',
  'brahmanda buddhi yoga',
  'brihaspati raja yoga',
  'brihat dhana yoga',
  'chandratreya yoga',
  'dattatreya yoga',
  'dhana-karma yoga',
  'dharma-karma yoga (saptarishi)',
  'dharma-karmadhipati yoga (bhrigu)',
  'guru gangadhara yoga',
  'jivatma yoga',
  'kaal sarp yoga',
  'kala yoga',
  'kantaka yoga (nadi)',
  'karma-klesha yoga',
  'karmadhipati yoga',
  'lakshmi-narayana yoga',
  'narayana yoga',
  'paramparagat vivah yoga',
  'pitra-dosha yoga (kashyapa)',
  'pitra-matra yoga',
  'rashmi yoga',
  'sanjeevani yoga',
  'sharada yoga',
  'shoola yoga (arishta)',
  'shrapit yoga',
  'sivaraja yoga',
  'subhapada yoga',
  'subharya yoga',
  'suki nadi yoga',
  'tejo agni yoga',
  'vidya yoga',
  'vishwa yoga',
};
const String notEvaluatedNoSource = 'not evaluated (no primary source)';

/// True when this held name was asked for: `true` enables every held name,
/// a string or a collection enables only those names.
bool unsourcedRequested(String? name, Map<String, Object?>? options) {
  final flag = _get(options ?? const {}, 'allow_unsourced_rules', false);
  final key = pyLower(pyStrip(name ?? ''));
  if (flag == true) {
    return true;
  }
  if (flag is String) {
    return key == pyLower(pyStrip(flag));
  }
  if (flag is Iterable) {
    return {for (final item in flag) pyLower(pyStrip(pyStr(item)))}
        .contains(key);
  }
  return false;
}

const Map<int, (List<String?>, List<int>)> _jpTrimurti = {
  2: ([null, null, null], [2, 12, 8]),
  7: (['Jupiter', 'Moon', 'Mercury'], [4, 9, 8]),
  1: (['Sun', 'Venus', 'Mars'], [4, 10, 11]),
};

class YogaVerifier {
  YogaVerifier([String? yogaDbPath, Map<String, Object?>? options])
      : options = {...?options} {
    if (yogaDbPath != null && yogaDbPath.isNotEmpty) {
      loadDefinitions(yogaDbPath);
    }
  }

  List<Object?> yogas = <Object?>[];
  List<Map<String, Object?>> notEvaluated = [];
  Map<String, Object?>? kemadrumaDetail;

  /// Interpretation switches.
  Map<String, Object?> options;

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

  String getDignity(String planet, double lon, Ctx ctx) {
    var isRetro = false;
    final states = _states(ctx);
    if (states.isNotEmpty && states.containsKey(planet)) {
      isRetro = pyTruthy(states[planet]!['is_retrograde'] ?? false);
    }
    return getPlanetDignity(planet, lon, isRetro: isRetro);
  }

  /// The `ctx` dict `verify_chart` builds before running each check,
  /// including the computed divisional charts.
  Ctx buildContext(
    Map<String, double> planets,
    double ascLon, {
    Map<String, double>? allBodies,
    Map<String, double>? specialLagnas,
    Map<String, Map<String, double>>? externalCharts,
    Map<String, double>? arudhas,
    Map<String, Map<String, Object?>>? planetaryStates,
    String chartType = 'D1',
    Map<String, Object?>? yogaOptions,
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
      'yoga_options': yogaOptions != null && yogaOptions.isNotEmpty
          ? {...yogaOptions}
          : <String, Object?>{},
    };
    ctx['mercury_benefic'] = mercuryBenefic(ctx);
    if (!(ctx['mercury_benefic']! as bool)) {
      ctx['benefics_cache'] = [
        for (final p in ctx['benefics_cache']! as List<String>)
          if (p != 'Mercury') p,
      ];
      ctx['malefics_cache'] = [
        ...ctx['malefics_cache']! as List<String>,
        'Mercury',
      ];
    }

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
    // Reset before every check in the verify_chart loop.
    ctx['_bd_strength_basis'] = <String, Object?>{};
    return ctx;
  }

  Map<String, Object?> formatResult(
    Map<String, Object?> yogaDef,
    Ctx ctx, {
    Object? strengthInfo,
  }) {
    final res = <String, Object?>{
      'name': yogaDef['name'],
      'description': yogaDef['description'],
      'status': 'Active',
      'system': _get(yogaDef, 'system', 'Parashara'),
      'rule': _get(yogaDef, 'rule', 'No specific rule defined'),
      'cancellation_rules': _get(yogaDef, 'cancellation_rules', <Object?>[]),
      'strength_conditions': _get(yogaDef, 'strength_conditions', <Object?>[]),
    };
    if (strengthInfo != null && pyTruthy(strengthInfo)) {
      res['strength_analysis'] = strengthInfo;
      if (strengthInfo is! Map<String, Object?>) {
        throw PyAttributeError(
          "'${pyTypeName(strengthInfo)}' object has no attribute 'get'",
        );
      }
      if (pyTruthy(strengthInfo['provisional'])) {
        res['provisional'] = true;
      }
      final explicit = strengthInfo['status'];
      if (const ['Mixed', 'Partial', 'Provisional'].contains(explicit)) {
        res['status'] = explicit;
      }
    }
    return res;
  }

  /// Held rules stay identifiable when a chart asks for them. The catalog
  /// evaluation is copied, not rewritten.
  Map<String, Object?> markExperimental(
    Map<String, Object?> yogaDef,
    Map<String, Object?> result,
  ) {
    final a = yogaDef['source_audit'];
    final audit = a != null && pyTruthy(a)
        ? a as Map<String, Object?>
        : const <String, Object?>{};
    Object? or(Object? x, Object? y) => pyTruthy(x) ? x : y;
    result['status'] = 'Experimental';
    result['experimental'] = true;
    result['warning'] = 'This combination has no settled classical source. '
        'It is reported only because that combination was requested.';
    result['evidence_status'] = or(yogaDef['evaluation'], notEvaluatedNoSource);
    result['source_class'] = or(audit['evidence_label'], 'no primary source');
    result['source_ref'] = [
      ...(or(yogaDef['sources'], <Object?>[])! as List<Object?>),
    ];
    result['rule_version'] = or(
      audit['date'],
      or(yogaDef['evaluation'], notEvaluatedNoSource),
    );
    return result;
  }

  // ---------------------------------------------------------------------------
  // Pancha Mahapurusha
  // ---------------------------------------------------------------------------

  Object checkBhadra(Ctx ctx) => checkMahapurusha('Mercury', ctx);

  Object checkHamsa(Ctx ctx) => checkMahapurusha('Jupiter', ctx);

  Object checkMalavya(Ctx ctx) => checkMahapurusha('Venus', ctx);

  Object checkSasa(Ctx ctx) => checkMahapurusha('Saturn', ctx);

  Object checkRuchaka(Ctx ctx) => checkMahapurusha('Mars', ctx);

  /// BPHS 75.1, Phaladeepika 6.1: the planet in its own or exaltation sign
  /// and in a kendra from Lagna (Phaladeepika 6.4 option: or from the
  /// Moon). The combustion, luminary and malefic-aspect gates are options.
  Object checkMahapurusha(String planet, Ctx ctx) {
    final pl = _planets(ctx);
    final pLon = pl[planet];
    if (pLon == null) {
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
    var inKendra = checkKendra(getHouseNumFromLagna(sIdx, _ascSign(ctx)));
    if (!inKendra && pyTruthy(opt(ctx, 'mahapurusha_from_moon', false))) {
      final mon = pl['Moon'];
      if (mon != null) {
        inKendra = checkKendra(relHouse(getSign(mon), sIdx));
      }
    }
    if (!inKendra) {
      return false;
    }
    if (pyTruthy(opt(ctx, 'mahapurusha_combust_gate', false)) &&
        combustState(planet, ctx)) {
      return false;
    }
    if (pyTruthy(opt(ctx, 'mahapurusha_luminary_conjunction_denies', false))) {
      if (const ['Sun', 'Moon']
          .any((l) => pl[l] != null && getSign(pl[l]!) == sIdx)) {
        return false;
      }
    }
    if (pyTruthy(opt(ctx, 'mahapurusha_malefic_aspect_denies', false))) {
      final asp = getAspectsToPlanet(planet, pl).toSet();
      if (naturalMalefics.any(asp.contains)) {
        return false;
      }
    }
    if (pyTruthy(opt(ctx, 'mahapurusha_weak_luminary_mixed', false))) {
      final weak = <(String, String)>[];
      for (final l in const ['Sun', 'Moon']) {
        if (pl[l] == null || getSign(pl[l]!) != sIdx) {
          continue;
        }
        final (w, basis) = luminaryWeak(l, ctx);
        if (w) {
          weak.add((l, basis));
        }
      }
      if (weak.isNotEmpty) {
        final res = <String, Object?>{
          'is_formed': true,
          'status': 'Mixed',
          'weak_luminaries': [for (final (l, _) in weak) l],
          'source': 'Brihat Samhita 68.4, 68.6',
        };
        if (weak.any((e) => e.$2 == 'dignity_fallback')) {
          res['provisional'] = true;
        }
        return res;
      }
    }
    return true;
  }

  /// Weakness for Brihat Samhita 68.4 "abala": Shadbala below the BPHS
  /// 27.32-33 minimum when `yoga_options["shadbala_virupas"]` has the planet,
  /// else debilitation (basis "dignity_fallback").
  (bool, String) luminaryWeak(String planet, Ctx ctx) {
    const mins = {'Sun': 390.0, 'Moon': 360.0};
    final sbRaw = opt(ctx, 'shadbala_virupas', null);
    final sb = sbRaw != null && pyTruthy(sbRaw)
        ? sbRaw as Map<String, Object?>
        : const <String, Object?>{};
    if (sb.containsKey(planet) && sb[planet] != null) {
      return (pyFloatOf(sb[planet]) < mins[planet]!, 'shadbala_bphs_27_32_33');
    }
    final lon = _planets(ctx)[planet];
    return (
      lon != null && getPlanetDignity(planet, lon) == 'Debilitated',
      'dignity_fallback',
    );
  }

  Set<int> getOccupiedHouses(Ctx ctx) {
    final pl = _planets(ctx);
    return <int>{
      for (final p in _core7)
        if (pl.containsKey(p))
          getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx)),
    };
  }

  // ---------------------------------------------------------------------------
  // Planet condition helpers
  // ---------------------------------------------------------------------------

  /// Strong per BPHS 27.32-33 Shadbala minimums when supplied, else the
  /// dignity fallback (see [bdStrong]).
  bool isStrong(String? planetName, Ctx ctx) {
    if (_planets(ctx)[planetName] == null) {
      return false;
    }
    return bdStrong(planetName, ctx);
  }

  /// `states[planet].get("is_retrograde", False)`, returned as stored.
  Object? isRetrograde(String planetName, Ctx ctx) {
    final states = _states(ctx);
    if (states.containsKey(planetName)) {
      final s = states[planetName]!;
      return s.containsKey('is_retrograde') ? s['is_retrograde'] : false;
    }
    return false;
  }

  /// `states[planet].get("is_combust", False)`, returned as stored.
  Object? isCombust(String planetName, Ctx ctx) {
    final states = _states(ctx);
    if (states.containsKey(planetName)) {
      final s = states[planetName]!;
      return s.containsKey('is_combust') ? s['is_combust'] : false;
    }
    return false;
  }

  /// Classical-variant switch read from `ctx["yoga_options"]`.
  Object? opt(Ctx ctx, String key, Object? dflt) =>
      _get(_yopts(ctx), key, dflt);

  /// Moon's natural nature: `moon_is_benefic` override, else
  /// `moon_nature_mode` "paksha" (default), "ashtami" or "always", with the
  /// optional benefic-aspect override (JP 2.10).
  bool moonIsBenefic(Ctx ctx) {
    final v = opt(ctx, 'moon_is_benefic', null);
    if (v != null) {
      return v is bool Function(Ctx) ? v(ctx) : pyTruthy(v);
    }
    final mode = opt(ctx, 'moon_nature_mode', 'paksha');
    if (mode == 'always') {
      return true;
    }
    final pl = _planets(ctx);
    if (pl['Moon'] == null || pl['Sun'] == null) {
      return true;
    }
    final e = pyMod(pl['Moon']! - pl['Sun']!, 360.0);
    bool ben;
    if (mode == 'ashtami') {
      final (lo, hi) =
          opt(ctx, 'moon_ashtami_edge', 'half_moon') == 'tithi_start'
              ? (84.0, 264.0)
              : (90.0, 270.0);
      ben = lo <= e && e < hi;
    } else {
      ben = e < 180.0;
    }
    if (!ben && pyTruthy(opt(ctx, 'moon_benefic_aspect_override', false))) {
      final ms = getSign(pl['Moon']!);
      final asp = getAspectsToPlanet('Moon', pl).toSet();
      for (final b in bf(ctx, const ['Jupiter', 'Venus', 'Mercury'])) {
        if (pl[b] != null && (getSign(pl[b]!) == ms || asp.contains(b))) {
          return true;
        }
      }
    }
    return ben;
  }

  /// Combustion: planetary_states wins when supplied; otherwise the engine
  /// orbs (retrograde orbs for Mercury and Venus).
  bool combustState(String planetName, Ctx ctx) {
    final states = _states(ctx);
    if (states.containsKey(planetName) &&
        states[planetName]!.containsKey('is_combust')) {
      return pyTruthy(states[planetName]!['is_combust']);
    }
    final pl = _planets(ctx);
    final p = pl[planetName];
    final sun = pl['Sun'];
    if (p == null || sun == null || !combustionOrbs.containsKey(planetName)) {
      return false;
    }
    var orb = combustionOrbs[planetName]!;
    if (pyTruthy(isRetrograde(planetName, ctx)) &&
        combustionOrbsRetro.containsKey(planetName)) {
      orb = combustionOrbsRetro[planetName]!;
    }
    var d = pyMod((p - sun).abs(), 360);
    if (d > 180) {
      d = 360 - d;
    }
    return d < orb;
  }

  /// BPHS 3.55-58 panchadha relationship of [planet] toward [other].
  String? compoundRelationOf(
    String planet,
    String? other,
    Map<String, double> positions,
  ) {
    if (planet == other) {
      return 'Own';
    }
    if (positions[planet] == null || positions[other] == null) {
      return null;
    }
    final rel = parasharaRelationships[planet] ?? const {};
    final int nat;
    if ((rel['friends'] ?? const []).contains(other)) {
      nat = 1;
    } else if ((rel['enemies'] ?? const []).contains(other)) {
      nat = -1;
    } else {
      nat = 0;
    }
    final h = relHouse(getSign(positions[planet]!), getSign(positions[other]!));
    final tmp = const [2, 3, 4, 10, 11, 12].contains(h) ? 1 : -1;
    return const {
      2: 'Great Friend',
      1: 'Friend',
      0: 'Neutral',
      -1: 'Enemy',
      -2: 'Great Enemy',
    }[nat + tmp];
  }

  int relHouse(int fromSign, int toSign) => pyIntMod(toSign - fromSign, 12) + 1;

  /// Weak: missing, debilitated (see [isDebilitated]) or combust.
  bool isWeak(String planetName, Ctx ctx) {
    final lon = _planets(ctx)[planetName];
    if (lon == null) {
      return true;
    }
    if (isDebilitated(ctx, planetName, lon)) {
      return true;
    }
    if (pyTruthy(isCombust(planetName, ctx))) {
      return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // BPHS 36 yogas
  // ---------------------------------------------------------------------------

  /// BPHS 36: 9th lord in a kendra in own/MT/exaltation and lagna lord
  /// strong. Options: lakshmi_school "phaladeepika" (PD 6.21) or
  /// "jataka_parijata" (JP 7.152).
  bool checkLakshmi(Ctx ctx) {
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    final l9 = getHouseLord(9, asc);
    final school = _get(bdOpts(ctx), 'lakshmi_school');
    if (school == 'phaladeepika') {
      return [l9, 'Venus'].every(
        (p) =>
            const [1, 4, 7, 10, 5, 9].contains(bdHouse(p, ctx)) &&
            const ['Exalted', 'Moolatrikona', 'Own'].contains(bdDig(p, ctx)),
      );
    }
    if (!const [1, 4, 7, 10].contains(bdHouse(l9, ctx))) {
      return false;
    }
    if (school == 'jataka_parijata') {
      return bdDig(l9, ctx) == 'Moolatrikona' && bdDig(l1, ctx) == 'Exalted';
    }
    return isStrong(l1, ctx) && isStrong(l9, ctx);
  }

  /// BPHS 36.13: (a) lagna lord strong and 5th and 6th lords in mutual
  /// kendras, or (b) lagna and 10th lords together in a movable sign and the
  /// 9th lord strong. Options: shankha_lords_together, shankha_school.
  Object checkShankha(Ctx ctx) {
    final opts = bdOpts(ctx);
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    final l5 = getHouseLord(5, asc);
    final l6 = getHouseLord(6, asc);
    final l9 = getHouseLord(9, asc);
    final l10 = getHouseLord(10, asc);
    if (_get(opts, 'shankha_school') == 'phaladeepika') {
      final kl = {
        for (final h in const [1, 4, 7, 10]) getHouseLord(h, asc)
      };
      final tl = {
        for (final h in const [1, 5, 9]) getHouseLord(h, asc)
      };
      for (final a in kl) {
        for (final b in tl) {
          if (a == b || _setEquals({a, b}, {l9, l10})) {
            continue;
          }
          if (bdConj(a, b, ctx) &&
              !const [6, 8, 12].contains(bdHouse(a, ctx))) {
            return <String, Object?>{
              'is_formed': true,
              'variants': ['pd_kendra_kona_lords_conjoined'],
              'pair': [a!, b!]..sort(),
              'source': 'Phaladeepika 6.37',
            };
          }
        }
      }
      return false;
    }
    final v = <String>[];
    if (bdStrong(l1, ctx) && bdMutualKendra(l5, l6, ctx)) {
      v.add('strong_lagna_lord_5th_6th_lords_mutual_kendra');
    }
    final s1 = bdSign(l1, ctx);
    final s10 = bdSign(l10, ctx);
    if (s1 != null &&
        s10 != null &&
        movableSigns.contains(s1) &&
        movableSigns.contains(s10)) {
      final together = s1 == s10;
      if ((together || _get(opts, 'shankha_lords_together') == false) &&
          bdStrong(l9, ctx)) {
        v.add('lagna_and_10th_lords_in_movable_sign_strong_9th_lord');
      }
    }
    if (v.isEmpty) {
      return false;
    }
    return bdAnnotate(
      {'is_formed': true, 'variants': v, 'source': 'BPHS 36.13-14'},
      [l1, l5, l6, l9, l10],
      ctx,
    );
  }

  /// BPHS 36.15: 9th lord strong and (a) 2nd, 12th, 1st and 7th each
  /// occupied, or (b) Venus, Jupiter and lagna lord in kendras. Options:
  /// bheri_occupants, bheri_include_nodes, bheri_exclusive, bheri_school.
  Object checkBheri(Ctx ctx) {
    final opts = bdOpts(ctx);
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    final l9 = getHouseLord(9, asc);
    var pool = _get(opts, 'bheri_occupants') as List<Object?>?;
    if (pool == null) {
      pool = <Object?>[..._core7];
      if (pyTruthy(_get(opts, 'bheri_include_nodes'))) {
        pool = [...pool, 'Rahu', 'Ketu'];
      }
    }
    final poolS = [for (final p in pool) p! as String];
    bool occAll() => const [2, 12, 1, 7]
        .every((h) => bdOcc(bdHsign(h, ctx), ctx, poolS).isNotEmpty);
    if (_get(opts, 'bheri_school') == 'jataka_parijata') {
      final l10 = getHouseLord(10, asc);
      final js = bdSign('Jupiter', ctx);
      final v = <String>[];
      if (bdStrong(l10, ctx) && occAll()) {
        v.add('jp_planets_2_12_1_7_strong_10th_lord');
      }
      if (js != null &&
          bdStrong(l9, ctx) &&
          ['Venus', l1].every(
            (p) => kendraHouses.contains(bdHouse(p, ctx, js)),
          )) {
        v.add('jp_venus_lagna_lord_kendra_from_jupiter');
      }
      return v.isNotEmpty
          ? <String, Object?>{
              'is_formed': true,
              'variants': v,
              'source': 'JP 7.140',
            }
          : false;
    }
    if (!bdStrong(l9, ctx)) {
      return false;
    }
    final v = <String>[];
    if (occAll() &&
        (!pyTruthy(_get(opts, 'bheri_exclusive')) ||
            poolS.where(pl.containsKey).every(
                  (p) => const [1, 2, 7, 12].contains(bdHouse(p, ctx)),
                ))) {
      v.add('planets_in_2_12_1_7');
    }
    if (['Venus', 'Jupiter', l1]
        .every((p) => kendraHouses.contains(bdHouse(p, ctx)))) {
      v.add('venus_jupiter_lagna_lord_in_kendras');
    }
    if (v.isEmpty) {
      return false;
    }
    return bdAnnotate(
      {'is_formed': true, 'variants': v, 'source': 'BPHS 36.15-16'},
      [l1, l9, 'Venus', 'Jupiter'],
      ctx,
    );
  }

  /// BPHS 36.17: lagna lord strong and other planets in own/MT/exaltation
  /// in kendras/trikonas (mridanga_min_planets, default 1). Option
  /// mridanga_school "jataka_parijata" (JP 7.142).
  Object checkMridanga(Ctx ctx) {
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    if (!bdStrong(l1, ctx)) {
      return false;
    }
    if (_get(bdOpts(ctx), 'mridanga_school') == 'jataka_parijata') {
      for (final x in planetsList) {
        if (bdDig(x, ctx) != 'Exalted') {
          continue;
        }
        final d9 = bdSign(x, ctx, 'D9');
        if (d9 == null) {
          continue;
        }
        final n = getSignLord(d9);
        if (const [1, 4, 7, 10, 5, 9].contains(bdHouse(n, ctx)) &&
            const ['Exalted', 'Own', 'Moolatrikona'].contains(bdDig(n, ctx))) {
          return <String, Object?>{
            'is_formed': true,
            'exalted': x,
            'navamsa_lord': n,
            'source': 'JP 7.142',
          };
        }
      }
      return false;
    }
    final pl = _planets(ctx);
    var cnt = 0;
    for (final p in planetsList) {
      if (p == l1 || !pl.containsKey(p)) {
        continue;
      }
      if (const ['Exalted', 'Own', 'Moolatrikona'].contains(bdDig(p, ctx)) &&
          const [1, 4, 7, 10, 5, 9].contains(bdHouse(p, ctx))) {
        cnt += 1;
      }
    }
    return cnt >= pyIntAny(_get(bdOpts(ctx), 'mridanga_min_planets', 1));
  }

  /// Raman 300: Moon and Mars in the same sign. Options: yuti_max_orb,
  /// chandra_mangala_mutual_aspect.
  bool checkChandraMangala(Ctx ctx) {
    final pl = _planets(ctx);
    if (pl['Moon'] == null || pl['Mars'] == null) {
      return false;
    }
    if (getSign(pl['Moon']!) == getSign(pl['Mars']!)) {
      final maxOrb = opt(ctx, 'yuti_max_orb', null);
      if (maxOrb != null) {
        final d0 = pyMod((pl['Moon']! - pl['Mars']!).abs(), 360);
        return pyMin(d0, 360 - d0) <= (maxOrb as num);
      }
      return true;
    }
    if (pyTruthy(opt(ctx, 'chandra_mangala_mutual_aspect', false))) {
      return hasMutualAspect('Moon', 'Mars', pl);
    }
    return false;
  }

  /// Phaladeepika 6.14: Moon in the 6th, 8th or 12th from Jupiter; absent
  /// when the Moon is in a kendra from Lagna (shakata_lagna_kendra_cancels).
  bool checkShakata(Ctx ctx) {
    final pl = _planets(ctx);
    final mon = pl['Moon'];
    final jup = pl['Jupiter'];
    if (mon == null || jup == null) {
      return false;
    }
    final ms = getSign(mon);
    if (!const [6, 8, 12].contains(relHouse(getSign(jup), ms))) {
      return false;
    }
    if (pyTruthy(opt(ctx, 'shakata_lagna_kendra_cancels', true))) {
      if (checkKendra(getHouseNumFromLagna(ms, _ascSign(ctx)))) {
        return false;
      }
    }
    return true;
  }

  /// BPHS 36.1 Subha; a lagna with both natures is flagged mixed in
  /// `ctx["yoga_flags"]`.
  bool checkSubha(Ctx ctx) {
    final st = subhaAsubhaState(ctx);
    if (st['subha']! && st['asubha']!) {
      _setdefault(ctx, 'yoga_flags')['subha yoga'] = {'mixed': true};
    }
    if (subhaExclusive && st['subha']! && st['asubha']!) {
      return false;
    }
    return st['subha']!;
  }

  /// BPHS 36.1: Subha = benefic in lagna, or benefics in both 12th and 2nd;
  /// Asubha likewise with malefics (BPHS 3.11, nodes included).
  Map<String, bool> subhaAsubhaState(Ctx ctx) {
    final pl = _planets(ctx);
    final (ben, mal0) = natures(ctx, dala: false);
    final mal = [
      ...mal0,
      for (final n in const ['Rahu', 'Ketu'])
        if (pl.containsKey(n)) n,
    ];
    Set<int> houses(List<String> ps) => {
          for (final p in ps)
            if (pl.containsKey(p))
              getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx)),
        };
    final hb = houses(ben);
    final hm = houses(mal);
    return {
      'subha': hb.contains(1) || hb.containsAll(const [2, 12]),
      'asubha': hm.contains(1) || hm.containsAll(const [2, 12]),
    };
  }

  /// BPHS 36.9: (a) 4th lord and Jupiter in mutual kendras and lagna lord
  /// strong, or (b) 4th lord in own/exaltation sign with the 10th lord.
  /// Option kahala_school "jataka_parijata" or "phaladeepika".
  Object checkKahala(Ctx ctx) {
    final opts = bdOpts(ctx);
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    final l4 = getHouseLord(4, asc);
    final l9 = getHouseLord(9, asc);
    final l10 = getHouseLord(10, asc);
    final jp = _get(opts, 'kahala_school') == 'jataka_parijata';
    if (_get(opts, 'kahala_school') == 'phaladeepika') {
      final s1 = bdSign(l1, ctx);
      final d1 = s1 != null ? getSignLord(s1) : null;
      final sd1 = d1 != null && d1.isNotEmpty ? bdSign(d1, ctx) : null;
      final d2 = sd1 != null ? getSignLord(sd1) : null;
      final ok = d2 != null &&
          const [1, 4, 7, 10, 5, 9].contains(bdHouse(d2, ctx)) &&
          const ['Exalted', 'Moolatrikona', 'Own'].contains(bdDig(d2, ctx));
      return ok
          ? <String, Object?>{
              'is_formed': true,
              'variants': ['pd_dispositor_chain'],
              'source': 'Phaladeepika 6.35',
            }
          : false;
    }
    final partner = jp ? l9 : 'Jupiter';
    final v = <String>[];
    if (partner != l4 &&
        bdMutualKendra(l4, partner, ctx) &&
        bdStrong(l1, ctx)) {
      v.add(
        '4th_lord_and_${jp ? '9th_lord' : 'jupiter'}'
        '_mutual_kendra_strong_lagna_lord',
      );
    }
    if (const ['Exalted', 'Moolatrikona', 'Own'].contains(bdDig(l4, ctx))) {
      var link = bdConj(l4, l10, ctx);
      if (jp && !link) {
        link = bdAspectsSign(l10, bdSign(l4, ctx), ctx);
      }
      if (link) {
        v.add('4th_lord_own_or_exalted_with_10th_lord');
      }
    }
    if (v.isEmpty) {
      return false;
    }
    return <String, Object?>{
      'is_formed': true,
      'variants': v,
      'source': 'BPHS 36.9-10',
    };
  }

  /// BPHS 36.7: benefics in kendras and the 7th and 8th vacant or holding
  /// only benefics. Options: parvata_houses, parvata_kendras_only_benefics,
  /// parvata_lord_variant, parvata_school ("phaladeepika", "hora_sara").
  Object checkParvata(Ctx ctx) {
    final opts = bdOpts(ctx);
    final asc = _ascSign(ctx);
    final ben = bdBenefics(ctx).toSet();
    final kendraOcc = [
      for (final h in kendraHouses) ...bdOcc(bdHsign(h, ctx), ctx),
    ];
    var okK = kendraOcc.any(ben.contains);
    if (pyTruthy(_get(opts, 'parvata_kendras_only_benefics'))) {
      okK = okK && kendraOcc.every(ben.contains);
    }
    final houses = [
      for (final h in _get(opts, 'parvata_houses', const [7, 8])! as List)
        h! as int,
    ];
    final school = _get(opts, 'parvata_school');
    if (school == 'phaladeepika') {
      final l1 = getHouseLord(1, asc);
      final s1 = bdSign(l1, ctx);
      final d1 = s1 != null ? getSignLord(s1) : null;
      final ok = d1 != null &&
          const [1, 4, 7, 10, 5, 9].contains(bdHouse(d1, ctx)) &&
          const ['Exalted', 'Moolatrikona', 'Own'].contains(bdDig(d1, ctx));
      return ok
          ? <String, Object?>{
              'is_formed': true,
              'variants': ['pd_lagna_dispositor'],
              'source': 'Phaladeepika 6.35',
            }
          : false;
    }
    if (school == 'hora_sara') {
      bool occ(int h) => bdOcc(bdHsign(h, ctx), ctx, planetsList).isNotEmpty;
      final ok = const [1, 4, 7, 10, 9].every(occ) && !occ(12) && !occ(8);
      return ok
          ? <String, Object?>{
              'is_formed': true,
              'variants': ['hora_sara_19_19'],
              'source': 'Hora Sara 19.19',
            }
          : false;
    }
    final okH =
        houses.every((h) => bdOcc(bdHsign(h, ctx), ctx).every(ben.contains));
    final v = <String>[];
    if (okK && okH) {
      v.add('benefics_in_kendras_${houses.join('_')}_clean');
    }
    if (pyTruthy(_get(opts, 'parvata_lord_variant'))) {
      final l1 = getHouseLord(1, asc);
      final l12 = getHouseLord(12, asc);
      bool seenByFriend(String? x) {
        final fr = parasharaRelationships[x]?['friends'] ?? const <String>[];
        final sx = bdSign(x, ctx);
        return sx != null && fr.any((f) => bdAspectsSign(f, sx, ctx));
      }

      if (l1 != l12 &&
          bdMutualKendra(l1, l12, ctx) &&
          seenByFriend(l1) &&
          seenByFriend(l12)) {
        v.add('lagna_and_12th_lords_mutual_kendra_aspected_by_friends');
      }
    }
    if (v.isEmpty) {
      return false;
    }
    return <String, Object?>{
      'is_formed': true,
      'variants': v,
      'source': 'BPHS 36.7-8',
    };
  }

  bool hasBeneficInHouse(int houseNum, Ctx ctx) {
    final pl = _planets(ctx);
    for (final p in bf(ctx, naturalBenefics)) {
      if (!pl.containsKey(p)) {
        continue;
      }
      if (getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx)) == houseNum) {
        return true;
      }
    }
    return false;
  }

  bool isHouseSafe(int houseNum, Ctx ctx) {
    var maleficsPresent = false;
    var planetsPresent = false;
    for (final MapEntry(key: p, value: lon) in _planets(ctx).entries) {
      if (!planetsList.contains(p)) {
        continue;
      }
      if (getHouseNumFromLagna(getSign(lon), _ascSign(ctx)) == houseNum) {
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
  // Chandra yogas and related
  // ---------------------------------------------------------------------------

  /// BPHS 37.5 Adhi: benefics in the 6th/7th/8th from the Moon. Options:
  /// adhi_reference, adhi_no_malefics, adhi_min_benefics.
  bool checkAdhiYoga(Ctx ctx) {
    final pl = _planets(ctx);
    final ref = opt(ctx, 'adhi_reference', 'moon');
    final refs = <int>[];
    final mon = pl['Moon'];
    if (ref == 'moon' || ref == 'either') {
      if (mon == null) {
        if (ref == 'moon') {
          return false;
        }
      } else {
        refs.add(getSign(mon));
      }
    }
    if (ref == 'lagna' || ref == 'either') {
      refs.add(_ascSign(ctx));
    }
    final need = opt(ctx, 'adhi_min_benefics', 1)! as num;
    final noMal = pyTruthy(opt(ctx, 'adhi_no_malefics', false));
    for (final rs in refs) {
      var n = 0;
      for (final b in bf(ctx, const ['Mercury', 'Jupiter', 'Venus'])) {
        if (pl[b] != null &&
            const [6, 7, 8].contains(relHouse(rs, getSign(pl[b]!)))) {
          n += 1;
        }
      }
      if (n < need) {
        continue;
      }
      if (noMal &&
          naturalMalefics.any(
            (m) =>
                pl[m] != null &&
                const [6, 7, 8].contains(relHouse(rs, getSign(pl[m]!))),
          )) {
        continue;
      }
      return true;
    }
    return false;
  }

  /// BPHS 36.37 Lagnadhi: benefics in the 7th and 8th from Lagna, none
  /// joined or aspected by a malefic. Options: lagnadhi_houses,
  /// lagnadhi_mode "jp", lagnadhi_fixed_lagna_only.
  bool checkLagnadhi(Ctx ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    if (pyTruthy(opt(ctx, 'lagnadhi_fixed_lagna_only', false)) &&
        pyIntMod(asc, 3) != 1) {
      return false;
    }
    final jp = opt(ctx, 'lagnadhi_mode', 'bphs') == 'jp';
    final houses = jp
        ? const {6, 7, 8}
        : {
            for (final h in opt(ctx, 'lagnadhi_houses', const [7, 8])! as List)
              h,
          };
    final bens = [
      for (final b in bf(ctx, const ['Mercury', 'Jupiter', 'Venus']))
        if (pl[b] != null &&
            houses.contains(getHouseNumFromLagna(getSign(pl[b]!), asc)))
          b,
    ];
    if (bens.isEmpty) {
      return false;
    }
    const mal = naturalMalefics;
    for (final b in bens) {
      final bs = getSign(pl[b]!);
      for (final m in mal) {
        if (pl[m] != null && getSign(pl[m]!) == bs) {
          return false;
        }
      }
      if (getAspectsToPlanet(b, pl).any(mal.contains)) {
        return false;
      }
    }
    if (jp) {
      for (final m in mal) {
        if (pl[m] != null && getHouseNumFromLagna(getSign(pl[m]!), asc) == 4) {
          return false;
        }
      }
    }
    return true;
  }

  /// BPHS 36.3-4 Gaja-Kesari: Jupiter in a kendra from Lagna or Moon,
  /// joined or aspected by a benefic, and not debilitated, combust or in an
  /// inimical sign. Options: gaja_kesari_mode, gk_moon_counts_as_benefic,
  /// gk_enemy_sign_basis, gk_reject_moon_debilitated.
  bool checkGajaKesari(Ctx ctx) {
    final pl = _planets(ctx);
    final jup = pl['Jupiter'];
    final mon = pl['Moon'];
    if (jup == null || mon == null) {
      return false;
    }
    final js = getSign(jup);
    final ms = getSign(mon);
    final fromMoon = checkKendra(relHouse(ms, js));
    final gmode = opt(ctx, 'gaja_kesari_mode', 'bphs');
    if (gmode == 'phaladeepika') {
      return fromMoon;
    }
    if (gmode == 'jp') {
      bool clean(String p) =>
          getPlanetDignity(p, pl[p]!) != 'Debilitated' && !combustState(p, ctx);
      if (fromMoon && clean('Jupiter')) {
        return true;
      }
      final asp = getAspectsToPlanet('Moon', pl).toSet();
      return const ['Venus', 'Jupiter', 'Mercury']
          .every((p) => pl[p] != null && asp.contains(p) && clean(p));
    }
    final fromLagna = checkKendra(getHouseNumFromLagna(js, _ascSign(ctx)));
    if (!(fromLagna || fromMoon)) {
      return false;
    }

    final bens = ['Mercury', 'Venus'];
    if (pyTruthy(opt(ctx, 'gk_moon_counts_as_benefic', true)) &&
        moonIsBenefic(ctx)) {
      bens.add('Moon');
    }
    const mal = naturalMalefics;
    final aspecting = getAspectsToPlanet('Jupiter', pl).toSet();
    var linked = false;
    for (final b in bens) {
      if (pl[b] == null) {
        continue;
      }
      final bs = getSign(pl[b]!);
      if (b == 'Mercury' &&
          mal.any((m) => pl.containsKey(m) && getSign(pl[m]!) == bs)) {
        continue;
      }
      if (bs == js || aspecting.contains(b)) {
        linked = true;
        break;
      }
    }
    if (!linked) {
      return false;
    }

    if (getPlanetDignity('Jupiter', jup) == 'Debilitated') {
      return false;
    }
    if (combustState('Jupiter', ctx)) {
      return false;
    }
    final basis = opt(ctx, 'gk_enemy_sign_basis', 'compound');
    final lord = getSignLord(js);
    if (basis == 'compound' &&
        const ['Enemy', 'Great Enemy']
            .contains(compoundRelationOf('Jupiter', lord, pl))) {
      return false;
    }
    if (basis == 'guest' &&
        parasharaRelationships['Jupiter']!['enemies']!.contains(lord)) {
      return false;
    }
    if (basis == 'host') {
      if (getSignRelationshipForPlanet('Jupiter', js) == 'enemy') {
        return false;
      }
    }
    if (pyTruthy(opt(ctx, 'gk_reject_moon_debilitated', false))) {
      if (getPlanetDignity('Moon', mon) == 'Debilitated') {
        return false;
      }
    }
    return true;
  }

  /// BPHS 37.11-13 Kemadruma with the cancellation options; the result with
  /// and without cancellation is kept in `ctx["kemadruma_detail"]`.
  bool checkKemadruma(Ctx ctx) {
    final pl = _planets(ctx);
    final asc = _ascSign(ctx);
    final mal = [
      for (final m in const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'])
        if (pl[m] != null) m,
    ];
    if (opt(ctx, 'kema_mode', 'bphs') == 'jaimini') {
      final refs = [asc];
      int? al;
      final arudhas = ctx['arudhas'] as Map<String, double>?;
      if (ctx.containsKey('arudhas') && arudhas!.containsKey('AL')) {
        al = getSign(arudhas['AL']!);
      } else {
        try {
          al = getArudhaLagna(ctx);
        } on Exception {
          al = null;
        }
      }
      if (al != null) {
        refs.add(al);
      }
      for (final r in refs) {
        final n2 = mal.where((m) => relHouse(r, getSign(pl[m]!)) == 2).length;
        final n8 = mal.where((m) => relHouse(r, getSign(pl[m]!)) == 8).length;
        if (n2 >= 1 && n2 == n8) {
          return true;
        }
      }
      return false;
    }

    final mon = pl['Moon'];
    if (mon == null) {
      return false;
    }
    final ms = getSign(mon);
    final mh = getHouseNumFromLagna(ms, asc);
    final aspMoon = getAspectsToPlanet('Moon', pl).toSet();
    final jp71 = pyTruthy(opt(ctx, 'kema_jp71_formation', false));
    if (jp71 && (mh == 1 || mh == 7) && !aspMoon.contains('Jupiter')) {
      return true;
    }
    final others = [
      for (final p in const ['Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'])
        if (pl[p] != null) p,
    ];
    var formed = true;
    for (final p in others) {
      final ps = getSign(pl[p]!);
      final rh = relHouse(ms, ps);
      if (rh == 2 || rh == 12) {
        formed = false;
      }
      if (rh == 1 && pyTruthy(opt(ctx, 'kema_conjunction_cancels', true))) {
        formed = false;
      }
      if (pyTruthy(opt(ctx, 'kema_lagna_kendra_cancels', true)) &&
          checkKendra(getHouseNumFromLagna(ps, asc))) {
        formed = false;
      }
    }
    if (jp71 && (mh == 1 || mh == 7) && !aspMoon.contains('Jupiter')) {
      formed = true;
    }
    final cancel = <String>[];
    if (pyTruthy(opt(ctx, 'kema_kendra_from_moon_cancels', true)) &&
        others.any((p) => checkKendra(relHouse(ms, getSign(pl[p]!))))) {
      cancel.add('kendra_from_moon (PD 6.5)');
    }
    if (pyTruthy(opt(ctx, 'kema_moon_in_kendra_cancels', true)) &&
        checkKendra(mh)) {
      cancel.add('moon_in_kendra (PD 6.5, BJ 13.3)');
    }
    if (pyTruthy(opt(ctx, 'kema_aspect_on_moon_cancels', false))) {
      if (others.any(aspMoon.contains)) {
        cancel.add('aspect_on_moon (Saravali 13.2)');
      }
    }
    if (pyTruthy(opt(ctx, 'kema_aspected_by_all_cancels', false))) {
      if (others.isNotEmpty &&
          const ['Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn']
              .every(aspMoon.contains)) {
        cancel.add('aspected_by_all (Manasagari 4.13.1)');
      }
    }
    if (pyTruthy(opt(ctx, 'kema_all_four_kendras_cancels', false))) {
      final occ = {
        for (final p in others) getHouseNumFromLagna(getSign(pl[p]!), asc),
      };
      if (occ.containsAll(const [1, 4, 7, 10])) {
        cancel.add('all_four_kendras (Jatakabharana 13.14)');
      }
    }
    if (pyTruthy(opt(ctx, 'kema_jb_13_15', false))) {
      int? sg(String p) => pl[p] != null ? getSign(pl[p]!) : null;
      if (sg('Jupiter') == 6 &&
          sg('Mars') == 6 &&
          sg('Sun') == 5 &&
          ms == 0 &&
          !const ['Mercury', 'Venus', 'Saturn'].any(aspMoon.contains)) {
        cancel.add('jb_13_15');
      }
    }
    if (pyTruthy(opt(ctx, 'kema_jp_bhanga', true))) {
      final ven = pl['Venus'];
      final venK = ven != null &&
          checkKendra(getHouseNumFromLagna(getSign(ven), asc)) &&
          getAspectsToPlanet('Venus', pl).contains('Jupiter');
      if ((checkKendra(mh) && aspMoon.contains('Jupiter')) || venK) {
        cancel.add('jp_7_80');
      }
    }
    final detail = <String, Object?>{
      'formed_without_cancellation': formed,
      'cancelled_by': cancel,
      'with_cancellation': formed && cancel.isEmpty,
    };
    ctx['kemadruma_detail'] = detail;
    kemadrumaDetail = detail;
    return formed && cancel.isEmpty;
  }

  /// BPHS 40.7 Senadhipa: malefics in the 3rd and 6th from AK, AL or
  /// Lagna. JUS 1.3.36: refs ["L1", "L7"], needBoth false.
  bool checkSenadhipa(
    Ctx ctx, {
    List<String> refs = const ['AK', 'AL', 'Lagna'],
    bool needBoth = true,
  }) {
    final pl = _planets(ctx);
    final signs = <int>[];
    for (final r in refs) {
      if (r == 'Lagna') {
        signs.add(_ascSign(ctx));
      } else if (r == 'AL') {
        final al = ((ctx['arudhas'] ?? const <String, double>{})
            as Map<String, double>)['AL'];
        final s = al != null ? getSign(al) : getArudhaLagna(ctx);
        signs.add(s);
      } else if (r == 'AK') {
        final k = ctx['karakas'] as Map<String, String>?;
        final ak = k == null || k.isEmpty ? null : k['Atmakaraka'];
        if (pl.containsKey(ak)) {
          signs.add(getSign(pl[ak]!));
        }
      } else if (r == 'L1' || r == 'L7') {
        final lord = getHouseLord(r == 'L1' ? 1 : 7, _ascSign(ctx));
        if (pl.containsKey(lord)) {
          signs.add(getSign(pl[lord]!));
        }
      }
    }
    final occ = {
      for (final m in const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'])
        if (pl.containsKey(m)) getSign(pl[m]!),
    };
    for (final s in signs) {
      final a = occ.contains(pyIntMod(s + 2, 12));
      final b = occ.contains(pyIntMod(s + 5, 12));
      if (needBoth ? (a && b) : (a || b)) {
        return true;
      }
    }
    return false;
  }

  /// BPHS 36.5-6 Amala: the 10th from Lagna or Moon held only by benefics.
  /// Options: amala_moon_as_benefic, amala_exclusive, amala_occupants,
  /// amala_reference.
  bool checkAmala(Ctx ctx) {
    final pl = _planets(ctx);
    final bens = bf(ctx, naturalBenefics).toSet();
    if (!(pyTruthy(opt(ctx, 'amala_moon_as_benefic', true)) &&
        moonIsBenefic(ctx))) {
      bens.remove('Moon');
    }
    final exclusive = pyTruthy(opt(ctx, 'amala_exclusive', true));
    final seven =
        opt(ctx, 'amala_occupants', 'grahas_plus_nodes') == 'seven_grahas';
    final aref = opt(ctx, 'amala_reference', 'lagna_or_moon');

    bool ok(int refSign, String? exclude) {
      final occ = [
        for (final MapEntry(key: p, value: lon) in pl.entries)
          if (p != exclude &&
              relHouse(refSign, getSign(lon)) == 10 &&
              !(seven && (p == 'Rahu' || p == 'Ketu')))
            p,
      ];
      if (exclusive) {
        return occ.isNotEmpty && occ.every(bens.contains);
      }
      return occ.any(bens.contains);
    }

    if ((aref == 'lagna_or_moon' || aref == 'lagna') &&
        ok(_ascSign(ctx), null)) {
      return true;
    }
    if (aref == 'lagna') {
      return false;
    }
    final mon = pl['Moon'];
    return mon != null && ok(getSign(mon), 'Moon');
  }

  /// BPHS 36.1-2 Asubha: a malefic in the Lagna, or malefics in both the
  /// 12th and 2nd. Options: asubha_require_all, asubha_mode "jp".
  bool checkAsubha(Ctx ctx) {
    final pl = _planets(ctx);
    final st = subhaAsubhaState(ctx);
    if (st['subha']! && st['asubha']!) {
      _setdefault(ctx, 'yoga_flags')['asubha yoga'] = {'mixed': true};
      if (subhaExclusive) {
        return false;
      }
    }
    final (_, mal0) = natures(ctx, dala: false);
    final mal = [
      ...mal0,
      for (final n in const ['Rahu', 'Ketu'])
        if (pl.containsKey(n)) n,
    ];
    final houses = {
      for (final p in mal)
        if (pl[p] != null) getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx)),
    };
    final in1 = houses.contains(1);
    final in2 = houses.contains(2);
    final in12 = houses.contains(12);
    if (opt(ctx, 'asubha_mode', 'bphs') == 'jp') {
      return in1;
    }
    if (pyTruthy(opt(ctx, 'asubha_require_all', false))) {
      return in1 && in2 && in12;
    }
    return in1 || (in2 && in12);
  }

  /// BPHS 34.11, 39.37: 9th and 10th lords the same planet, conjunct, in
  /// full mutual aspect, exchanged, or (default) one in the other's sign.
  bool checkDharmaKarmadhipati(Ctx ctx, {bool oneSidedOccupation = true}) {
    final pl = _planets(ctx);
    final l9 = getHouseLord(9, _ascSign(ctx));
    final l10 = getHouseLord(10, _ascSign(ctx));
    if (l9 == null || l9.isEmpty || l10 == null || l10.isEmpty) {
      return false;
    }
    if (l9 == l10) {
      return true;
    }
    if (!pl.containsKey(l9) || !pl.containsKey(l10)) {
      return false;
    }
    if (isConjunct(l9, l10, pl) || hasMutualAspect(l9, l10, pl)) {
      return true;
    }
    final s9 = getSign(pl[l9]!);
    final s10 = getSign(pl[l10]!);
    if (oneSidedOccupation &&
        (pyMapGet(signLords, s9) == l10 || pyMapGet(signLords, s10) == l9)) {
      return true;
    }
    return pyMapGet(signLords, s9) == l10 && pyMapGet(signLords, s10) == l9;
  }

  bool checkUbhayachari(Ctx ctx) =>
      checkAdj('Sun', 2, const ['Moon', 'Rahu', 'Ketu'], ctx) &&
      checkAdj('Sun', 12, const ['Moon', 'Rahu', 'Ketu'], ctx);

  bool checkVesi(Ctx ctx) =>
      checkAdj('Sun', 2, const ['Moon', 'Rahu', 'Ketu'], ctx);

  bool checkVasi(Ctx ctx) =>
      checkAdj('Sun', 12, const ['Moon', 'Rahu', 'Ketu'], ctx);

  bool checkAdj(
    String centerP,
    int offset,
    List<String> exclude,
    Ctx ctx,
  ) {
    final pl = _planets(ctx);
    final cLon = pl[centerP];
    if (cLon == null) {
      return false;
    }
    final target = pyIntMod(getSign(cLon) + (offset - 1), 12);
    for (final MapEntry(key: p, value: lon) in pl.entries) {
      if (p == centerP || exclude.contains(p)) {
        continue;
      }
      if (getSign(lon) == target) {
        return true;
      }
    }
    return false;
  }

  /// BPHS 36.33-34 Kalpadruma: lagna lord, its dispositor, that one's
  /// dispositor and the navamsa dispositor of the third, each in a
  /// kendra/kona or exalted (kalpadruma_accept_own adds own/MT).
  bool checkKalpadruma(Ctx ctx) {
    final pl = _planets(ctx);
    final p1 = getHouseLord(1, _ascSign(ctx));
    if (pl[p1] == null) {
      return false;
    }
    final p2 = getSignLord(getSign(pl[p1]!));
    if (pl[p2] == null) {
      return false;
    }
    final p3 = getSignLord(getSign(pl[p2]!));
    if (pl[p3] == null) {
      return false;
    }
    final charts = (ctx['charts'] ?? const <String, Map<String, double>>{})
        as Map<String, Map<String, double>>;
    final d9 = charts['D9'] ?? const <String, double>{};
    if (d9[p3] == null) {
      return false;
    }
    final p4 = getSignLord(getSign(d9[p3]!));
    if (pl[p4] == null) {
      return false;
    }
    final okDig = {'Exalted'};
    if (pyTruthy(opt(ctx, 'kalpadruma_accept_own', false))) {
      okDig.addAll(const ['Own', 'Moolatrikona']);
    }
    for (final p in [p1!, p2!, p3!, p4!]) {
      final h = getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx));
      if (const [1, 4, 5, 7, 9, 10].contains(h)) {
        continue;
      }
      if (okDig.contains(getPlanetDignity(p, pl[p]!))) {
        continue;
      }
      return false;
    }
    return true;
  }

  /// Varga sign from a D1 longitude: D1, D9 (navamsa), D3 (Parashari
  /// drekkana).
  static int vsign(double lon, [String v = 'D1']) {
    final l = pyMod(lon, 360.0);
    final s = pyInt(pyFloorDiv(l, 30));
    if (v == 'D1') {
      return s;
    }
    if (v == 'D9') {
      return pyIntMod(pyInt(pyFloorDiv(l * 9, 30)), 12);
    }
    if (v == 'D3') {
      return pyIntMod(s + 4 * pyInt(pyFloorDiv(pyMod(l, 30), 10)), 12);
    }
    throw PyValueError(v);
  }

  /// Natural benefic test; the Moon by paksha (`ctx["moon_nature"]`
  /// "paksha", "ashtami" or "always").
  bool isBenefic(Ctx ctx, String p) {
    final fn = ctx['benefic_fn'];
    if (fn is bool Function(String, Ctx)) {
      return fn(p, ctx);
    }
    if (bf(ctx, const ['Jupiter', 'Venus', 'Mercury']).contains(p)) {
      return true;
    }
    if (p != 'Moon') {
      return false;
    }
    final mode = _get(ctx, 'moon_nature', 'paksha');
    final pl = _planets(ctx);
    if (mode == 'always' || !pl.containsKey('Sun') || !pl.containsKey('Moon')) {
      return true;
    }
    final e = pyMod(pl['Moon']! - pl['Sun']!, 360.0);
    if (mode == 'ashtami') {
      return 90.0 <= e && e < 270.0;
    }
    return e < 180.0;
  }

  /// Sun, Mars, Saturn and the non-benefic Moon (nodes excluded).
  bool isMaleficGraha(Ctx ctx, String p) {
    final fn = ctx['malefic_fn'];
    if (fn is bool Function(String, Ctx)) {
      return fn(p, ctx);
    }
    if (const ['Sun', 'Mars', 'Saturn'].contains(p)) {
      return true;
    }
    return p == 'Moon' && !isBenefic(ctx, p);
  }

  /// Neechabhanga rule ids satisfied for debilitated planet [p]
  /// (PD 7.26-7.30; JP 7.13-7.14).
  List<String> neechabhangaRules(
    Ctx ctx,
    String p, {
    String pd727Reference = 'lagna_or_moon',
    bool includePd730 = false,
    bool includePd728Aspect = false,
    bool includeExaltedHereVariant = false,
    bool includeSelfInKendra = false,
    bool includeJp714 = false,
  }) {
    final pl = _planets(ctx);
    if (!pl.containsKey(p) ||
        p == 'Rahu' ||
        p == 'Ketu' ||
        getPlanetDignity(p, pl[p]!) != 'Debilitated') {
      return [];
    }
    final asc = _ascSign(ctx);
    final moon = pl['Moon'];
    final lag = [asc];
    final lagMoon = [...lag, if (moon != null) getSign(moon)];

    bool kendraFrom(String? q, List<int> refs) {
      if (!pl.containsKey(q)) {
        return false;
      }
      final s = getSign(pl[q]!);
      return refs
          .any((r) => const [1, 4, 7, 10].contains(pyIntMod(s - r, 12) + 1));
    }

    final s = getSign(pl[p]!);
    final dl = getSignLord(s);
    final el = getSignLord(pyMapGet(exaltationSigns, p));
    final out = <String>[];
    if (kendraFrom(dl, lagMoon) || kendraFrom(el, lagMoon)) {
      out.add('PD7.26/7.29=JP7.13');
    }
    final ref = pd727Reference == 'lagna_or_moon' ? lagMoon : lag;
    if (pd727Reference == 'mutual') {
      if (pl.containsKey(dl) &&
          pl.containsKey(el) &&
          dl != el &&
          kendraFrom(el, [getSign(pl[dl]!)])) {
        out.add('PD7.27[mutual]');
      }
    } else if (pd727Reference == 'lagna_or_moon') {
      if (ref.any((r) => kendraFrom(dl, [r]) && kendraFrom(el, [r]))) {
        out.add('PD7.27[lagna_or_moon]');
      }
    } else if (pd727Reference == 'lagna') {
      if (kendraFrom(dl, ref) && kendraFrom(el, ref)) {
        out.add('PD7.27[lagna]');
      }
    } else {
      throw PyValueError(pd727Reference);
    }
    if (includePd730 && (kendraFrom(dl, ref) || kendraFrom(el, ref))) {
      out.add('PD7.30');
    }
    if (includePd728Aspect &&
        dl != p &&
        getAspectsToPlanet(p, pl).contains(dl)) {
      out.add('PD7.28');
    }
    if (includeExaltedHereVariant) {
      final exHere = <int, String>{
        for (final MapEntry(key: k, value: v) in exaltationSigns.entries)
          if (k != 'Rahu' && k != 'Ketu') v: k,
      }[s];
      if (kendraFrom(exHere, lagMoon)) {
        out.add('PD7.26-note:exalted-here');
      }
    }
    if (includeSelfInKendra && kendraFrom(p, lagMoon)) {
      out.add('PD-note:self-in-kendra');
    }
    if (includeJp714) {
      final nl = getSignLord(vsign(pl[p]!, 'D9'));
      final l1 = getHouseLord(1, asc);
      if (pl.containsKey(nl) &&
          const [1, 4, 5, 7, 9, 10].contains(hn(ctx, nl))) {
        if (movableSigns.contains(asc) ||
            (pl.containsKey(l1) &&
                movableSigns.contains(vsign(pl[l1]!, 'D9')))) {
          out.add('JP7.14');
        }
      }
    }
    return out;
  }

  /// [neechabhangaRules] with Python keyword options from a map; an unknown
  /// key raises TypeError as Python's `**opts` does.
  List<String> neechabhangaRulesOpts(
    Ctx ctx,
    String p,
    Map<String, Object?> opts,
  ) {
    const known = {
      'pd727_reference',
      'include_pd_7_30',
      'include_pd_7_28_aspect',
      'include_exalted_here_variant',
      'include_self_in_kendra',
      'include_jp_7_14',
    };
    for (final k in opts.keys) {
      if (!known.contains(k)) {
        throw PyTypeError(
          "YogaVerifier._neechabhanga_rules() got an unexpected keyword "
          "argument '$k'",
        );
      }
    }
    return neechabhangaRules(
      ctx,
      p,
      pd727Reference:
          (_get(opts, 'pd727_reference', 'lagna_or_moon'))! as String,
      includePd730: pyTruthy(_get(opts, 'include_pd_7_30', false)),
      includePd728Aspect: pyTruthy(_get(opts, 'include_pd_7_28_aspect', false)),
      includeExaltedHereVariant:
          pyTruthy(_get(opts, 'include_exalted_here_variant', false)),
      includeSelfInKendra:
          pyTruthy(_get(opts, 'include_self_in_kendra', false)),
      includeJp714: pyTruthy(_get(opts, 'include_jp_7_14', false)),
    );
  }

  /// Neechabhanga (PD 7.26-7.30; JP 7.13-7.14). mode "formation": true if
  /// any debilitated graha meets a rule; "cancellation": {planet: rule ids}.
  Object checkNeechabhanga(
    Ctx ctx, {
    String mode = 'formation',
    Map<String, Object?> opts = const {},
  }) {
    final res = <String, Object?>{};
    for (final p in _core7) {
      final r = neechabhangaRulesOpts(ctx, p, opts);
      if (r.isNotEmpty) {
        res[p] = r;
      }
    }
    if (mode == 'cancellation') {
      return res;
    }
    if (mode != 'formation') {
      throw PyValueError(mode);
    }
    return res.isNotEmpty;
  }

  /// Per-planet cancellation, options from `ctx["neechabhanga_opts"]`.
  bool isNeechaBhanga(Ctx ctx, String p) {
    final o = ctx['neechabhanga_opts'];
    return neechabhangaRulesOpts(
      ctx,
      p,
      o != null && pyTruthy(o) ? o as Map<String, Object?> : const {},
    ).isNotEmpty;
  }

  /// "Debilitated" gate used by other yogas; with
  /// `ctx["neechabhanga_lifts_debility"]` a cancelled fall does not count.
  bool isDebilitated(Ctx ctx, String p, [double? lon]) {
    lon ??= _planets(ctx)[p];
    if (lon == null || getPlanetDignity(p, lon) != 'Debilitated') {
      return false;
    }
    if (pyTruthy(ctx['neechabhanga_lifts_debility']) &&
        isNeechaBhanga(ctx, p)) {
      return false;
    }
    return true;
  }

  /// "Enemy sign" (ari-griha): the occupant [p] reckons the sign lord,
  /// compound (default) or natural (`ctx["friendship_basis"]`).
  bool enemySign(Ctx ctx, String p, [double? lon]) {
    final pl = _planets(ctx);
    lon ??= pl[p];
    if (lon == null || p == 'Rahu' || p == 'Ketu') {
      return false;
    }
    final lord = getSignLord(getSign(lon))!;
    if (lord == p ||
        const ['Exalted', 'Own', 'Moolatrikona']
            .contains(getPlanetDignity(p, lon))) {
      return false;
    }
    final basis = _get(ctx, 'friendship_basis', 'compound');
    if (basis == 'natural') {
      return permanentRelation(p, lord) == 'enemy';
    }
    if (basis != 'compound') {
      throw PyValueError(pyStr(basis));
    }
    return const ['Enemy', 'GreatEnemy']
        .contains(compoundRelation(p, lord, {...pl, p: lon}));
  }

  bool checkSunapha(Ctx ctx) => checkAdjWithSubset(
        'Moon',
        2,
        const ['Sun', 'Rahu', 'Ketu', 'Moon'],
        ctx,
        const ['Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'],
      );

  bool checkAnapha(Ctx ctx) => checkAdjWithSubset(
        'Moon',
        12,
        const ['Sun', 'Rahu', 'Ketu', 'Moon'],
        ctx,
        const ['Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'],
      );

  bool checkDurudhara(Ctx ctx) => checkSunapha(ctx) && checkAnapha(ctx);

  bool checkAdjWithSubset(
    String centerP,
    int offset,
    List<String> exclude,
    Ctx ctx,
    List<String>? planetSubset,
  ) {
    final pl = _planets(ctx);
    final cLon = pl[centerP];
    if (cLon == null) {
      return false;
    }
    final target = pyIntMod(getSign(cLon) + (offset - 1), 12);
    for (final MapEntry(key: p, value: lon) in pl.entries) {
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

  // ---------------------------------------------------------------------------
  // Nabhasa (BPHS 35)
  // ---------------------------------------------------------------------------

  /// Houses of the seven grahas when all are present, else null.
  Set<int>? _core7Houses(Ctx ctx) {
    final pl = _planets(ctx);
    final out = <int>{};
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return null;
      }
      out.add(getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx)));
    }
    return out;
  }

  bool checkYupa(Ctx ctx) => check4ContinuousHouses(ctx, 1);

  bool checkShakti(Ctx ctx) => check4ContinuousHouses(ctx, 7);

  bool checkDanda(Ctx ctx) => check4ContinuousHouses(ctx, 10);

  bool check4ContinuousHouses(Ctx ctx, int startFrom) {
    final occupied = _core7Houses(ctx);
    if (occupied == null) {
      return false;
    }
    final target = {
      for (var i = 0; i < 4; i++) pyIntMod(startFrom - 1 + i, 12) + 1,
    };
    return akritiEq(occupied, target);
  }

  bool checkNala(Ctx ctx) => checkNalaRaw(ctx) && !ashrayaSuppressed(ctx);

  bool checkNalaRaw(Ctx ctx) => _core7SignsAll(checkDual, ctx);

  bool _core7SignsAll(bool Function(int) test, Ctx ctx) {
    final pl = _planets(ctx);
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      if (!test(getSign(pl[p]!))) {
        return false;
      }
    }
    return true;
  }

  bool _core7HousesIn(Iterable<int> houses, Ctx ctx) {
    final pl = _planets(ctx);
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      if (!houses.contains(
        getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx)),
      )) {
        return false;
      }
    }
    return true;
  }

  /// BPHS 35.12: all seven in kendras with all four kendras occupied.
  bool checkKamala(Ctx ctx) {
    if (!_core7HousesIn(kendraHouses, ctx)) {
      return false;
    }
    final houses = nabhasaHouses(ctx)!;
    return akritiEq(houses.values.toSet(), kendraHouses.toSet());
  }

  /// BPHS 35.11: all benefics in 1/7 and all malefics in 4/10.
  bool checkVajra(Ctx ctx) => checkVajraYava(ctx, {1, 7}, {4, 10});

  bool checkVajraYava(Ctx ctx, Set<int> beneficHouses, Set<int> maleficHouses) {
    final houses = nabhasaHouses(ctx);
    if (houses == null) {
      return false;
    }
    final (b, m) = natures(ctx);
    final ben = {for (final p in b) houses[p]!};
    final mal = {for (final p in m) houses[p]!};
    return _setEquals(ben, beneficHouses) && _setEquals(mal, maleficHouses);
  }

  bool checkHala(Ctx ctx) {
    final occupied = _core7Houses(ctx);
    if (occupied == null) {
      return false;
    }
    for (final valid in const [
      {2, 6, 10},
      {3, 7, 11},
      {4, 8, 12},
    ]) {
      if (akritiEq(occupied, valid)) {
        return true;
      }
    }
    return false;
  }

  bool checkRajju(Ctx ctx) => checkRajjuRaw(ctx) && !ashrayaSuppressed(ctx);

  bool checkRajjuRaw(Ctx ctx) => _core7SignsAll(checkMovable, ctx);

  bool checkMusala(Ctx ctx) => checkMusalaRaw(ctx) && !ashrayaSuppressed(ctx);

  bool checkMusalaRaw(Ctx ctx) => _core7SignsAll(checkFixed, ctx);

  bool checkYava(Ctx ctx) => checkVajraYava(ctx, {4, 10}, {1, 7});

  /// BPHS 35.12, BJ 12.5: all seven in the Panapharas (all four occupied)
  /// or all seven in the Apoklimas (all four occupied).
  bool checkVapi(Ctx ctx) {
    const apoklimas = [3, 6, 9, 12];
    if (!_core7HousesIn([...panaparaHouses, ...apoklimas], ctx)) {
      return false;
    }
    final occupied = nabhasaHouses(ctx)!.values.toSet();
    if (vapiRule == 'literal_bphs') {
      return true;
    }
    for (final grp in [panaparaHouses.toSet(), apoklimas.toSet()]) {
      if (grp.containsAll(occupied) &&
          (!vapiRequireAllFour || _setEquals(occupied, grp))) {
        return true;
      }
    }
    return false;
  }

  /// BPHS 35.15: six alternate signs from Lagna, all six occupied.
  bool checkChakra(Ctx ctx) {
    final pl = _planets(ctx);
    final occupiedSigns = <int>{};
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      occupiedSigns.add(getSign(pl[p]!));
    }
    final lagnaSign = _ascSign(ctx);
    final set1 = {for (var i = 0; i < 6; i++) pyIntMod(lagnaSign + i * 2, 12)};
    return akritiEq(occupiedSigns, set1);
  }

  /// BPHS 36.21 Matsya: benefics in the 1st and 9th, the 5th with a benefic
  /// and a malefic, malefics in the 4th and 8th. Options: matsya_school,
  /// matsya_chaturasra.
  Object checkMatsya(Ctx ctx) {
    final opts = bdOpts(ctx);
    final ben = bdBenefics(ctx);
    final mal = bdMalefics(ctx);
    bool has(int h, List<String> grp) =>
        bdOcc(bdHsign(h, ctx), ctx, grp).isNotEmpty;
    final g19 = _get(opts, 'matsya_school') == 'malefics_1_9' ? mal : ben;
    final c48 = [has(4, mal), has(8, mal)];
    final c48ok = _get(opts, 'matsya_chaturasra') == 'either'
        ? c48.any((x) => x)
        : c48.every((x) => x);
    if (has(1, g19) && has(9, g19) && has(5, ben) && has(5, mal) && c48ok) {
      return <String, Object?>{'is_formed': true, 'source': 'BPHS 36.21-22'};
    }
    return false;
  }

  /// BPHS 36.23 Kurma: benefics in 5/6/7 in own, exalted or friendly
  /// navamsas; malefics in 3/11/1 in own or exalted signs. Options:
  /// kurma_each_house, kurma_benefic_dignity_chart.
  Object checkKurma(Ctx ctx) {
    final opts = bdOpts(ctx);
    final ch = _get(opts, 'kurma_benefic_dignity_chart', 'D9');
    final chart = ch == 'D1' ? null : ch as String?;
    const goodB = ['Exalted', 'Moolatrikona', 'Own', 'Friend'];
    const goodM = ['Exalted', 'Moolatrikona', 'Own'];
    final bset = <int, List<String>>{};
    final mset = <int, List<String>>{};
    for (final h in const [5, 6, 7]) {
      bset[h] = bdOcc(bdHsign(h, ctx), ctx, bdBenefics(ctx));
    }
    for (final h in const [3, 11, 1]) {
      mset[h] = bdOcc(bdHsign(h, ctx), ctx, naturalMalefics);
    }
    final allb = [for (final v in bset.values) ...v];
    final allm = [for (final v in mset.values) ...v];
    if (allb.isEmpty || allm.isEmpty) {
      return false;
    }
    if (!allb.every((p) => goodB.contains(bdDig(p, ctx, chart)))) {
      return false;
    }
    if (!allm.every((p) => goodM.contains(bdDig(p, ctx)))) {
      return false;
    }
    if (pyTruthy(_get(opts, 'kurma_each_house')) &&
        !(bset.values.every((v) => v.isNotEmpty) &&
            mset.values.every((v) => v.isNotEmpty))) {
      return false;
    }
    return <String, Object?>{
      'is_formed': true,
      'benefics': allb,
      'malefics': allm,
      'source': 'BPHS 36.23-24',
    };
  }

  bool checkVihaga(Ctx ctx) {
    if (!_core7HousesIn(const [4, 10], ctx)) {
      return false;
    }
    return akritiEq(nabhasaHouses(ctx)!.values.toSet(), {4, 10});
  }

  bool checkGada(Ctx ctx) {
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
      if (akritiEq(occupied, pair)) {
        return true;
      }
    }
    return false;
  }

  /// Vibhuka: the Yavana name for the Gada form with all seven grahas in the
  /// 7th and 10th (BJ 12.6).
  bool checkVibhuka(Ctx ctx) {
    final occ = _core7Houses(ctx);
    if (occ == null) {
      return false;
    }
    return akritiEq(occ, {7, 10});
  }

  bool check7ConsecutiveHouses(Ctx ctx, int startFrom) {
    final target = {
      for (var i = 0; i < 7; i++) pyIntMod(startFrom - 1 + i, 12) + 1,
    };
    final houses = nabhasaHouses(ctx);
    if (houses == null) {
      return false;
    }
    return akritiEq(houses.values.toSet(), target);
  }

  bool checkNauka(Ctx ctx) => check7ConsecutiveHouses(ctx, 1);

  bool checkKoota(Ctx ctx) => check7ConsecutiveHouses(ctx, 4);

  bool checkChatra(Ctx ctx) => check7ConsecutiveHouses(ctx, 7);

  bool checkChapa(Ctx ctx) => check7ConsecutiveHouses(ctx, 10);

  bool checkArdhachandra(Ctx ctx) => const [2, 3, 5, 6, 8, 9, 11, 12]
      .any((start) => check7ConsecutiveHouses(ctx, start));

  bool checkSamudra(Ctx ctx) {
    final pl = _planets(ctx);
    final secondSign = pyIntMod(_ascSign(ctx) + 1, 12);
    final validSigns = {
      for (var i = 0; i < 6; i++) pyIntMod(secondSign + i * 2, 12),
    };
    final occupied = <int>{};
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      occupied.add(getSign(pl[p]!));
    }
    return akritiEq(occupied, validSigns);
  }

  bool checkSringataka(Ctx ctx) {
    if (!_core7HousesIn(trikonaHouses, ctx)) {
      return false;
    }
    return akritiEq(nabhasaHouses(ctx)!.values.toSet(), trikonaHouses.toSet());
  }

  bool checkSara(Ctx ctx) => check4ContinuousHouses(ctx, 4);

  bool checkVallaki(Ctx ctx) {
    final pl = _planets(ctx);
    final occ = <int>{};
    for (final p in _core7) {
      if (!pl.containsKey(p)) {
        return false;
      }
      occ.add(getSign(pl[p]!));
    }
    return occ.length == 7 && !hasPriorNabhasa(ctx);
  }

  bool _trimurti(int lordHouse, List<int> bphsHouses, Ctx ctx, String school) {
    final pl = _planets(ctx);
    final lord = getHouseLord(lordHouse, _ascSign(ctx));
    if (lord == null || lord.isEmpty || !pl.containsKey(lord)) {
      return false;
    }
    final ref = getSign(pl[lord]!);
    if (school == 'jataka_parijata') {
      final (grahas, hs) = _jpTrimurti[lordHouse]!;
      for (var i = 0; i < grahas.length && i < hs.length; i++) {
        final g = grahas[i];
        if (g == null) {
          continue;
        }
        if (!pl.containsKey(g) || hn(ctx, g, ref) != hs[i]) {
          return false;
        }
      }
      if (grahas[0] != null) {
        return true;
      }
    }
    for (final h in bphsHouses) {
      final t = pyIntMod(ref + h - 1, 12);
      if (!pl.entries
          .any((e) => getSign(e.value) == t && isBenefic(ctx, e.key))) {
        return false;
      }
    }
    return true;
  }

  /// BPHS 36.35-36 Brahma: benefics in the 4th, 10th and 11th from the
  /// lagna lord (school "jataka_parijata": Sun, Venus, Mars there).
  bool checkBrahmaTrimurti(Ctx ctx, [String school = 'bphs']) =>
      _trimurti(1, const [4, 10, 11], ctx, school);

  /// BPHS 36.35-36 Hari: benefics in the 2nd, 12th and 8th from the 2nd
  /// lord.
  bool checkHariTrimurti(Ctx ctx, [String school = 'bphs']) =>
      _trimurti(2, const [2, 12, 8], ctx, school);

  /// Raman 300 #62 Vishnu: 9th lord, 10th lord and the navamsa lord of the
  /// 9th lord all in the 2nd.
  Object checkVishnu(Ctx ctx) {
    final asc = _ascSign(ctx);
    final l9 = getHouseLord(9, asc);
    final l10 = getHouseLord(10, asc);
    final d9s = bdSign(l9, ctx, 'D9');
    if (d9s == null) {
      return false;
    }
    final nl = getSignLord(d9s);
    if ([l9, l10, nl].every((p) => bdHouse(p, ctx) == 2)) {
      return bdAnnotate(
        {
          'is_formed': true,
          'navamsa_lord_of_9th_lord': nl,
          'source': 'Raman 300 #62',
        },
        [l9, l10, nl],
        ctx,
      );
    }
    return false;
  }

  bool checkGola(Ctx ctx) =>
      countOccupiedSigns(ctx) == 1 && !hasPriorNabhasa(ctx);

  bool checkYuga(Ctx ctx) =>
      countOccupiedSigns(ctx) == 2 &&
      !hasPriorNabhasa(ctx) &&
      !(nabhasaPrecedence == 'bhattotpala' && ashrayaFormed(ctx));

  bool checkSoola(Ctx ctx) =>
      countOccupiedSigns(ctx) == 3 &&
      !hasPriorNabhasa(ctx) &&
      !(nabhasaPrecedence == 'bhattotpala' && ashrayaFormed(ctx));

  bool checkShoolaArishta(Ctx ctx) {
    for (final h in const [6, 8, 12]) {
      final hp = getPlanetInHouse(h, _ascSign(ctx), _planets(ctx));
      if (!hp.any(
        (p) => const ['Sun', 'Mars', 'Saturn', 'Rahu', 'Ketu'].contains(p),
      )) {
        return false;
      }
    }
    return true;
  }

  int countOccupiedSigns(Ctx ctx) {
    final pl = _planets(ctx);
    return {
      for (final p in _core7)
        if (pl.containsKey(p)) getSign(pl[p]!),
    }.length;
  }

  /// BPHS 36.11-12 Chamara: lagna lord exalted in a kendra aspected by
  /// Jupiter, or two benefics in one of the 1st/7th/9th/10th
  /// (chamara_two_benefics "across": two across those houses).
  Object checkChamara(Ctx ctx) {
    final opts = bdOpts(ctx);
    final asc = _ascSign(ctx);
    final l1 = getHouseLord(1, asc);
    final variants = <String>[];
    final res = <String, Object?>{'variants': variants};
    final h1 = bdHouse(l1, ctx);
    if (kendraHouses.contains(h1) &&
        bdDig(l1, ctx) == 'Exalted' &&
        l1 != 'Jupiter' &&
        bdAspectsSign('Jupiter', bdSign(l1, ctx), ctx)) {
      variants.add('lagna_lord_exalted_in_kendra_aspected_by_jupiter');
    }
    final mode = _get(opts, 'chamara_two_benefics', 'same_house');
    final counts = {
      for (final h in const [1, 9, 10, 7])
        h: bdOcc(bdHsign(h, ctx), ctx, bdBenefics(ctx)).length,
    };
    if (mode == 'across') {
      if (counts.values.fold(0, (a, b) => a + b) >= 2) {
        variants.add('two_benefics_in_1_7_9_10');
      }
    } else if (counts.values.any((c) => c >= 2)) {
      variants.add('two_benefics_in_one_of_1_7_9_10');
    }
    if (variants.isEmpty) {
      return false;
    }
    res['is_formed'] = true;
    res['source'] = 'BPHS 36.11-12';
    return res;
  }

  /// BPHS 36 Srinatha: 7th lord exalted in the 10th with the 9th and 10th
  /// lords together. Option srinatha_school "phaladeepika", "raman" or
  /// "jataka_parijata".
  Object checkSrinatha(Ctx ctx) {
    final asc = _ascSign(ctx);
    final l7 = getHouseLord(7, asc);
    final l9 = getHouseLord(9, asc);
    final l10 = getHouseLord(10, asc);
    final school = _get(bdOpts(ctx), 'srinatha_school');
    if (school == 'phaladeepika') {
      return bdPd28Trio(['Venus', l9, 'Mercury'], ctx, 'Srinatha');
    }
    if (bdHouse(l7, ctx) != 10) {
      return false;
    }
    if (school == 'raman') {
      return bdDig(l7, ctx) == 'Exalted' && bdHouse(l10, ctx) == 9;
    }
    if (school == 'jataka_parijata') {
      return bdDig(l10, ctx) == 'Exalted' &&
          (l9 == l10 || bdConj(l9, l10, ctx));
    }
    return bdDig(l7, ctx) == 'Exalted' && bdConj(l9, l10, ctx);
  }

  bool checkKedara(Ctx ctx) =>
      countOccupiedSigns(ctx) == 4 &&
      !hasPriorNabhasa(ctx) &&
      !(nabhasaPrecedence == 'bhattotpala' && ashrayaFormed(ctx));

  bool checkPasha(Ctx ctx) =>
      countOccupiedSigns(ctx) == 5 && !hasPriorNabhasa(ctx);

  // ---------------------------------------------------------------------------
  // Nabhasa Dala and precedence helpers
  // ---------------------------------------------------------------------------

  /// Maala (Srak), BPHS 35.8: benefics in three kendras, no malefic in any.
  bool checkMaala(Ctx ctx) {
    final (b, m) = dalaNatures(ctx);
    return checkDala(ctx, b, m);
  }

  /// Sarpa (Bhujanga), BPHS 35.8: mirror of Maala.
  bool checkSarpa(Ctx ctx) {
    final (b, m) = dalaNatures(ctx);
    return checkDala(ctx, m, b);
  }

  bool checkDala(Ctx ctx, List<String> own, List<String> other) {
    final houses = nabhasaHouses(ctx);
    if (houses == null) {
      return false;
    }
    final ownKendras = {
      for (final p in own)
        if (kendraHouses.contains(houses[p])) houses[p]!,
    };
    final otherInKendra = other.any((p) => kendraHouses.contains(houses[p]));
    if (dalaKendras == 4) {
      return _setEquals(ownKendras, kendraHouses.toSet()) && !otherInKendra;
    }
    return ownKendras.length >= 3 && !otherInKendra;
  }

  (List<String>, List<String>) dalaNatures(Ctx ctx) {
    var (b, m) = natures(ctx);
    if (dalaMoon == 'exclude' && dalaKendras != 4) {
      b = [
        for (final p in b)
          if (p != 'Moon') p,
      ];
      m = [
        for (final p in m)
          if (p != 'Moon') p,
      ];
    }
    return (b, m);
  }

  bool ashrayaSuppressed(Ctx ctx) {
    var mode = nabhasaPrecedence;
    if (ashrayaSuppressedByDalaAkriti != null) {
      mode = ashrayaSuppressedByDalaAkriti! ? 'bj_12_12' : 'none';
    }
    if (mode == 'none') {
      return false;
    }
    if (hasPriorNabhasa(ctx)) {
      return true;
    }
    return mode == 'bhattotpala' && checkGola(ctx);
  }

  bool ashrayaFormed(Ctx ctx) => [checkRajjuRaw, checkMusalaRaw, checkNalaRaw]
      .any((f) => f(ctx) && !ashrayaSuppressed(ctx));

  bool akritiEq(Iterable<int> occupied, Iterable<int> target) {
    final o = occupied.toSet();
    final t = target.toSet();
    if (akritiOccupancy == 'subset') {
      return o.isNotEmpty && t.containsAll(o);
    }
    return _setEquals(o, t);
  }

  bool moonIsWaxing(Map<String, double> pl) {
    final e = pyMod(pl['Moon']! - pl['Sun']!, 360);
    if (moonNatureRule == 'ashtami') {
      final (lo, hi) =
          moonAshtamiEdge == 'tithi_start' ? (84.0, 264.0) : (90.0, 270.0);
      return lo <= e && e < hi;
    }
    return 0.0 <= e && e < 180.0;
  }

  /// Benefic in the Moon's sign or with graha drishti on it (7th; Jupiter
  /// also 5th/9th).
  bool beneficTouchesMoon(Map<String, double> pl, List<String> benefics) {
    final ms = getSign(pl['Moon']!);
    for (final b in benefics) {
      if (!pl.containsKey(b)) {
        continue;
      }
      final d = pyIntMod(ms - getSign(pl[b]!), 12) + 1;
      if (d == 1 || d == 7 || (b == 'Jupiter' && (d == 5 || d == 9))) {
        return true;
      }
    }
    return false;
  }

  /// (benefics, malefics) among the seven grahas per
  /// [beneficClassification].
  (List<String>, List<String>) natures(Ctx ctx, {bool dala = true}) {
    // ignore: unnecessary_null_comparison, dead_code
    if (beneficClassification == 'static') {
      return ([...nabhasaBenefics], [...nabhasaMalefics]);
    }
    final pl = _planets(ctx);
    final krura = {'Sun', 'Mars', 'Saturn'};
    if (pl.containsKey('Moon') && pl.containsKey('Sun') && !moonIsWaxing(pl)) {
      krura.add('Moon');
    }
    final kruraBodies = {
      ...krura,
      for (final n in const ['Rahu', 'Ketu'])
        if (pl.containsKey(n)) n,
    };
    if (pl.containsKey('Mercury')) {
      final ms = getSign(pl['Mercury']!);
      if (kruraBodies.any((k) => pl.containsKey(k) && getSign(pl[k]!) == ms)) {
        krura.add('Mercury');
      }
    }
    if (moonBeneficAssociationOverride &&
        krura.contains('Moon') &&
        beneficTouchesMoon(pl, [
          for (final p in const ['Jupiter', 'Venus', 'Mercury'])
            if (!krura.contains(p)) p,
        ])) {
      krura.remove('Moon');
    }
    var ben = [
      for (final p in nabhasaPlanets)
        if (!krura.contains(p)) p,
    ];
    var mal = [
      for (final p in nabhasaPlanets)
        if (krura.contains(p)) p,
    ];
    if (dala && beneficClassification == 'raman_no_moon') {
      ben = [
        for (final p in ben)
          if (p != 'Moon') p,
      ];
      mal = [
        for (final p in mal)
          if (p != 'Moon') p,
      ];
    }
    return (ben, mal);
  }

  /// House (from Lagna) of each of the seven Nabhasa planets; null when one
  /// is missing.
  Map<String, int>? nabhasaHouses(Ctx ctx) {
    final pl = _planets(ctx);
    final out = <String, int>{};
    for (final p in nabhasaPlanets) {
      if (!pl.containsKey(p)) {
        return null;
      }
      out[p] = getHouseNumFromLagna(getSign(pl[p]!), _ascSign(ctx));
    }
    return out;
  }

  /// True if any Dala or Akriti yoga forms (BPHS 35.17, BJ 12.10). Ashraya
  /// yogas count only with [includeAshraya].
  bool hasPriorNabhasa(Ctx ctx, {bool includeAshraya = false}) {
    final checks = <bool Function(Ctx)>[
      if (includeAshraya) ...[checkRajju, checkMusala, checkNala],
      checkMaala,
      checkSarpa,
      checkGada,
      checkSakata,
      checkVihaga,
      checkSringataka,
      checkHala,
      checkVajra,
      checkYava,
      checkKamala,
      checkVapi,
      checkYupa,
      checkSara,
      checkShakti,
      checkDanda,
      checkNauka,
      checkKoota,
      checkChatra,
      checkChapa,
      checkArdhachandra,
      checkChakra,
      checkSamudra,
    ];
    return checks.any((c) => c(ctx));
  }

  /// Sakata (Nabhasa), BPHS 35.9: all planets in the 1st and 7th, both
  /// occupied.
  bool checkSakata(Ctx ctx) {
    final houses = nabhasaHouses(ctx);
    return houses != null && akritiEq(houses.values.toSet(), {1, 7});
  }

  // ---------------------------------------------------------------------------
  // Arudha and house helpers
  // ---------------------------------------------------------------------------

  /// Arudha lagna from the BPHS 29.1-5 count; the co-lord mode used is
  /// stored on `ctx["arudha_co_lord_mode"]`. A missing lord falls back to
  /// the ascendant sign.
  int getArudhaLagna(Ctx ctx) {
    final opts = _yopts(ctx);
    final mode =
        _get(opts, 'co_lord_mode', _get(ctx, 'co_lord_mode', 'stronger'));
    ctx['arudha_co_lord_mode'] = mode;
    final sign = ghArudhaSign(ctx, 1, mode);
    return sign ?? _ascSign(ctx);
  }

  /// House of planet [p] from [refSign] (default lagna); null if absent.
  int? hn(Ctx ctx, String? p, [int? refSign]) {
    final pl = _planets(ctx);
    if (p == null || p.isEmpty || !pl.containsKey(p)) {
      return null;
    }
    return getHouseNumFromLagna(getSign(pl[p]!), refSign ?? _ascSign(ctx));
  }

  // ---------------------------------------------------------------------------
  // BPHS 36 / PD 6 helpers (no rounding; null-safe; 0.0 deg is a valid lon)
  // ---------------------------------------------------------------------------

  /// Shukla iff 0 <= (Moon - Sun) mod 360 < 180; `moon_paksha_fn` or
  /// `ctx["moon_waxing"]` override. Null if Sun or Moon is missing.
  bool? bdMoonWaxing(Ctx ctx) {
    final fn = _get(bdOpts(ctx), 'moon_paksha_fn');
    if (fn is bool? Function(Ctx)) {
      return fn(ctx);
    }
    if (ctx['moon_waxing'] != null) {
      return pyTruthy(ctx['moon_waxing']);
    }
    final pl = _planets(ctx);
    final sun = pl['Sun'];
    final moon = pl['Moon'];
    if (sun == null || moon == null) {
      return null;
    }
    return pyMod(moon - sun, 360.0) < 180.0;
  }

  /// Moon's functional nature for yoga benefic sets (options
  /// moon_benefic_requires_waxing, moon_benefic_mode, moon_ashtami_edge,
  /// moon_benefic_aspect_override).
  bool? bdMoonBenefic(Ctx ctx) {
    final o = bdOpts(ctx);
    if (!pyTruthy(_get(o, 'moon_benefic_requires_waxing', true))) {
      return true;
    }
    bool? res;
    if (_get(o, 'moon_benefic_mode', 'paksha') == 'ashtami' &&
        _get(o, 'moon_paksha_fn') is! bool? Function(Ctx) &&
        ctx['moon_waxing'] == null) {
      final pl = _planets(ctx);
      final sun = pl['Sun'];
      final moon = pl['Moon'];
      if (sun == null || moon == null) {
        res = null;
      } else {
        final el = pyMod(moon - sun, 360.0);
        final (lo, hi) = _get(o, 'moon_ashtami_edge') == 'tithi_start'
            ? (84.0, 264.0)
            : (90.0, 270.0);
        res = lo <= el && el < hi;
      }
    } else {
      res = bdMoonWaxing(ctx);
    }
    if (res != true && pyTruthy(_get(o, 'moon_benefic_aspect_override'))) {
      final ms = bdSign('Moon', ctx);
      if (ms != null) {
        for (final b in bf(ctx, const ['Jupiter', 'Venus', 'Mercury'])) {
          final bs = bdSign(b, ctx);
          if (bs != null && (bs == ms || bdAspectsSign(b, ms, ctx))) {
            return true;
          }
        }
      }
    }
    return res;
  }

  /// Natural benefics, with the Moon only when [bdMoonBenefic] is true.
  List<String> bdBenefics(Ctx ctx) {
    if (bdMoonBenefic(ctx) != true) {
      return [
        for (final p in bf(ctx, naturalBenefics))
          if (p != 'Moon') p,
      ];
    }
    return [...bf(ctx, naturalBenefics)];
  }

  List<String> bdMalefics(Ctx ctx) {
    if (bdMoonBenefic(ctx) == false) {
      return [...naturalMalefics, 'Moon'];
    }
    return [...naturalMalefics];
  }

  /// Python `ctx.get("yoga_options", {}) or {}`.
  Map<String, Object?> bdOpts(Ctx ctx) => _yopts(ctx);

  Map<String, double> _bdSrc(Ctx ctx, String? chart) {
    if (chart == null) {
      return _planets(ctx);
    }
    final charts = (ctx['charts'] ?? const <String, Map<String, double>>{})
        as Map<String, Map<String, double>>;
    return charts[chart] ?? const <String, double>{};
  }

  int? bdSign(String? p, Ctx ctx, [String? chart]) {
    final src = _bdSrc(ctx, chart);
    final lon = p != null && p.isNotEmpty ? src[p] : null;
    return lon == null ? null : getSign(lon);
  }

  int? bdHouse(String? p, Ctx ctx, [int? refSign]) {
    final s = bdSign(p, ctx);
    if (s == null) {
      return null;
    }
    final ref = refSign ?? _ascSign(ctx);
    return pyIntMod(s - ref, 12) + 1;
  }

  String? bdDig(String? p, Ctx ctx, [String? chart]) {
    final src = _bdSrc(ctx, chart);
    final lon = p != null && p.isNotEmpty ? src[p] : null;
    return lon == null ? null : getPlanetDignity(p!, lon);
  }

  /// "Strong" in BPHS 36. Default: BPHS 27.32-33 Shadbala minimums from
  /// `yoga_options["shadbala_virupas"]`, `ctx["shadbala"]` or
  /// `planetary_states`; strength_mode "dignity" or a missing pinda uses
  /// own/MT/exalted. The basis is recorded in `ctx["_bd_strength_basis"]`.
  bool bdStrong(String? p, Ctx ctx) {
    final opts = bdOpts(ctx);
    final mode = _get(opts, 'strength_mode', 'shadbala');
    if (mode == 'shadbala') {
      final raw = _get(opts, 'shadbala_virupas');
      final sb = <String?, Object?>{
        ...((pyTruthy(raw)
                    ? raw
                    : (pyTruthy(ctx['shadbala']) ? ctx['shadbala'] : null))
                as Map<String, Object?>? ??
            const <String, Object?>{}),
      };
      if (!sb.containsKey(p)) {
        final states = (ctx['planetary_states'] as Map<String, Object?>?) ??
            const <String, Object?>{};
        final st = (states[p ?? ''] as Map<String, Object?>?) ??
            const <String, Object?>{};
        if (st['shadbala_virupas'] != null) {
          sb[p] = st['shadbala_virupas'];
        } else if (st['shadbala'] != null) {
          sb[p] = pyFloatOf(st['shadbala']) * 60.0;
        }
      }
      final basis = (ctx['_bd_strength_basis'] ??= <String?, Object?>{})
          as Map<String?, Object?>;
      if (sb.containsKey(p) && minimumShadbalaRequirements.containsKey(p)) {
        basis[p] = 'shadbala_bphs_27_32_33';
        return pyFloatOf(sb[p]) >= minimumShadbalaRequirements[p]!;
      }
      basis[p] = 'dignity_fallback';
    }
    return const ['Exalted', 'Moolatrikona', 'Own'].contains(bdDig(p, ctx));
  }

  List<String> bdOcc(int sign, Ctx ctx, [List<String>? pool]) {
    final pl = _planets(ctx);
    final src = pool ?? pl.keys.toList();
    return [
      for (final p in src)
        if (pl.containsKey(p) && getSign(pl[p]!) == sign) p,
    ];
  }

  int bdHsign(int h, Ctx ctx, [int? refSign]) {
    final ref = refSign ?? _ascSign(ctx);
    return pyIntMod(ref + h - 1, 12);
  }

  bool bdAspectsSign(String? p, int? targetSign, Ctx ctx) {
    final s = bdSign(p, ctx);
    if (s == null || !grahaDrishtiRules.containsKey(p)) {
      return false;
    }
    if (targetSign == null) {
      throw PyTypeError(
        "unsupported operand type(s) for -: 'NoneType' and 'int'",
      );
    }
    return grahaDrishtiRules[p]!.contains(pyIntMod(targetSign - s, 12) + 1);
  }

  bool bdConj(String? a, String? b, Ctx ctx) {
    final sa = bdSign(a, ctx);
    final sb = bdSign(b, ctx);
    return sa != null && sa == sb;
  }

  bool bdMutualKendra(String? a, String? b, Ctx ctx) {
    final sa = bdSign(a, ctx);
    final sb = bdSign(b, ctx);
    if (sa == null || sb == null) {
      return false;
    }
    return kendraHouses.contains(pyIntMod(sb - sa, 12) + 1);
  }

  /// Strength qualifiers (not formation conditions); reported, never
  /// rounded.
  Map<String, Object?> bdAnnotate(
    Map<String, Object?> res,
    List<String?> participants,
    Ctx ctx,
  ) {
    final st = (pyTruthy(ctx['planetary_states'])
            ? ctx['planetary_states'] as Map<String, Object?>
            : null) ??
        const <String, Object?>{};
    final seen = <String>[];
    for (final x in participants) {
      if (x != null && x.isNotEmpty && !seen.contains(x)) {
        seen.add(x);
      }
    }
    res['participants'] = {
      for (final p in seen)
        p: <String, Object?>{
          'house': bdHouse(p, ctx),
          'dignity': bdDig(p, ctx),
          'combust': pyTruthy(
            ((st[p] as Map<String, Object?>?) ?? const {})['is_combust'] ??
                false,
          ),
          'retrograde': pyTruthy(
            ((st[p] as Map<String, Object?>?) ?? const {})['is_retrograde'] ??
                false,
          ),
        },
    };
    return res;
  }

  /// PD 6.28 (Srikantha / Virinchi): each listed planet in a kendra or
  /// trikona and in exaltation, own (incl. MT) or friendly sign.
  Object bdPd28Trio(List<String?> trio, Ctx ctx, String name) {
    const good = ['Exalted', 'Moolatrikona', 'Own', 'Friend'];
    for (final p in trio) {
      if (!const [1, 4, 7, 10, 5, 9].contains(bdHouse(p, ctx))) {
        return false;
      }
      if (!good.contains(bdDig(p, ctx))) {
        return false;
      }
    }
    return bdAnnotate(
      <String, Object?>{
        'is_formed': true,
        'yoga': name,
        'source': 'Phaladeepika 6.28',
      },
      [...trio],
      ctx,
    );
  }
}
