/// supplement unified classifier (RULES-1.0.0): UC-1.0.0 plus the core-29 texts
/// and the extended list.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.py`
/// (operation for operation; the parity test compares windows and verdicts
/// byte for byte). One combined classifier per activity and rite: the
/// UC-1.0.0 clauses plus the supplement clauses, under the UC merge policy
/// (factor keys, one vote per work per key, unanimous / majority / tie /
/// fail, override, grade A/B/C).
///
/// supplement constructs: caller-declared facts are personal (missing means
/// "doable if your details fit", never pass or fail); E exemptions with tags
/// and `@when`; W suspending windows; primary / fallback windows; D default
/// support that never votes; stages; extended-list clauses (on by default
/// since RULES, note 62; off runs the core-29 texts only); variant groups, the
/// dual day-count reading and an unstated year basis are enumerated (cap
/// 16384, note 63) and give `variant` with the deciding dimensions when the
/// outcome differs. RULES nodes: fractions of the day / night (`dfrac`,
/// `dpart`, note 61 muhurtas), ghatikas of a nakshatra (`nfrac`), the Moon's
/// house from the lagna (`moonhouse`) and offsets from the birth Moon sign or
/// nakshatra (`joff`), all compared exactly.
// Three-valued logic reads clearer as `v == true` / `v == false`.
// ignore_for_file: use_if_null_to_convert_nulls_to_bools
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;

import '../../../../core/py_compat.dart' show pyStrCompare;
import '../../../../core/py_fraction.dart';
import 'exact.dart';

typedef Json = Map<String, Object?>;
typedef RuleYmd = (int, int, int);

RuleYmd ymd8Of(Object? v) {
  if (v is RuleYmd) return v;
  if (v is List) {
    return (
      (v[0]! as num).toInt(),
      (v[1]! as num).toInt(),
      (v[2]! as num).toInt(),
    );
  }
  throw ArgumentError('not a civil date: $v');
}

Map<String, RuleYmd> _eventsOf(Json ctx) {
  final raw = ctx['events'];
  if (raw is! Map || raw.isEmpty) return const {};
  return {for (final e in raw.entries) e.key as String: ymd8Of(e.value)};
}

const List<String> nak8 = [
  'Ashvini', 'Bharani', 'Krittika', 'Rohini', 'Mrigashira', 'Ardra', //
  'Punarvasu', 'Pushya', 'Ashlesha', 'Magha', 'PurvaPhalguni',
  'UttaraPhalguni', 'Hasta', 'Chitra', 'Swati', 'Vishakha', 'Anuradha',
  'Jyeshtha', 'Mula', 'PurvaAshadha', 'UttaraAshadha', 'Shravana',
  'Dhanishtha', 'Shatabhisha', 'PurvaBhadrapada', 'UttaraBhadrapada',
  'Revati',
];
final Map<String, int> _nakIndex = {
  for (var i = 0; i < nak8.length; i++) nak8[i]: i,
};
const List<String> signs8 = [
  'Aries', 'Taurus', 'Gemini', 'Cancer', 'Leo', 'Virgo', 'Libra', //
  'Scorpio', 'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces',
];
final Map<String, int> _signIndex = {
  for (var i = 0; i < signs8.length; i++) signs8[i]: i,
};
const Set<String> panchangaFamilies8 = {
  'nakshatra', 'tithi', 'vara', 'yoga', 'karana', //
};
const Map<String, String> factorOfFamily8 = {
  'masa': 'season',
  'adhika': 'season',
  'hari': 'season',
  'ayana': 'season',
  'ritu': 'season',
  'sun_sign': 'season',
  'jupiter': 'season',
  'paksha': 'tithi',
  'navamsha': 'lagna',
};
const Set<String> skyFields8 = {
  'nak', 'nq', 'panchaka', 'tord', 'tnum', 'paksha', 'karana', 'yoga', //
  'masa', 'sun', 'ayana', 'ritu', 'jup', 'vara', 'lagna', 'nav', 'sunn',
  'moon', 'jupnav', 'jupnavidx', 'jupq',
};
const Set<String> tagNames8 = {
  'guru_shukra_asta', 'guru_vakra', 'jupiter_leo', 'janma', 'pratikula', //
  'pratishukra', 'asaucha', 'galagraha', 'sopapada', 'guru_shuddhi',
};
const Map<String, String> eventOfUc = {
  'bday': 'birth',
  'bel': 'birth',
  'tdep': 'departure',
  'tret': 'return',
};
const Map<String, (String, String)> janmaPairs = {
  'nak': ('janma.nakshatra', 'nak'),
  'tithi': ('janma.tithi_number', 'tnum'),
  'rashi': ('janma.moon_sign', 'moon'),
  'masa': ('janma.masa', 'masa'),
};

/// Evaluation settings: evidence switches, extended list, variant choice.
class RuleCfg {
  RuleCfg({
    Map<String, bool>? switches,
    this.includeExtended = true, // note 62: extended list on by default
    this.includeSupplement = true,
    Map<String, String>? variantSelection,
    this.yearBasis,
    this.reading,
    this.cancellationsOn = true,
    Map<String, String>? cancellations,
  })  : switches = switches ?? const {},
        variantSelection = variantSelection ?? const {},
        cancellations = cancellations ?? const {};

  final Map<String, bool> switches;
  final bool includeExtended;
  final bool includeSupplement;
  final Map<String, String> variantSelection;

  /// When set, the year-basis dimension is pinned (panditji default: birth).
  final String? yearBasis;

  /// When set, the day-count reading is pinned (panditji default: A).
  final String? reading;

  /// Classical vivah dosha cancellations (enabled by default).
  final bool cancellationsOn;

  /// Cancellation variant options (Arsha-first defaults when absent).
  final Map<String, String> cancellations;

  bool switchOn(String flag) => switches[flag] ?? true;

  /// A copy with the vivah cancellation switch changed.
  RuleCfg withCancellations({required bool cancellationsOn}) => RuleCfg(
        switches: switches,
        includeExtended: includeExtended,
        includeSupplement: includeSupplement,
        variantSelection: variantSelection,
        yearBasis: yearBasis,
        reading: reading,
        cancellationsOn: cancellationsOn,
        cancellations: cancellations,
      );

  String get cacheKey => [
        for (final k in (switches.keys.toList()..sort())) '$k=${switches[k]}',
        'x=$includeExtended',
        'supp=$includeSupplement',
        for (final k in (variantSelection.keys.toList()..sort()))
          'v:$k=${variantSelection[k]}',
        if (yearBasis != null) 'year=$yearBasis',
        if (reading != null) 'reading=$reading',
        'canc=$cancellationsOn',
        for (final k in (cancellations.keys.toList()..sort()))
          'c:$k=${cancellations[k]}',
      ].join(';');
}

/// One clause with the annotations of `_annotate`.
class RuleClause {
  RuleClause(this.raw, this.general, this.idx, Set<String> personalFams)
      : id = raw['id']! as String,
        effect = raw['effect']! as String,
        work = raw['work']! as String,
        ast = raw['ast'] as List<Object?>?,
        when = raw['when'] as List<Object?>?,
        applicability = raw['applicability'] as List<Object?>?,
        window = raw['window'] as String?,
        origin = (raw['origin'] ?? '') as String,
        extended = raw['extended'] == true,
        variantGroup = (raw['variant'] as Json?)?['group'] as String?,
        variantOption = (raw['variant'] as Json?)?['option'] as String?,
        fams = [for (final x in (raw['fams'] as List<Object?>?) ?? []) '$x'],
        suspends = [
          for (final x in (raw['suspends'] as List<Object?>?) ?? []) '$x'
        ] {
    final fam = <String>{
      for (final x in (raw['families'] as List<Object?>?) ?? []) '$x',
    }..remove('undefined');
    famSet = fam;
    personal = fam.any(personalFams.contains) || window == 'fallback';
    final k = {for (final x in fam) factorOfFamily8[x] ?? x}.toList()
      ..sort(pyStrCompare);
    key = k;
    keyStr = k.join('+');
    tagSet = {for (final x in (raw['tags'] as List<Object?>?) ?? []) '$x'};
    voter = work + (general ? ' (general rule)' : '');
  }

  final Json raw;
  final bool general;
  final int idx;
  final String id;
  final String effect;
  final String work;
  final List<Object?>? ast;
  final List<Object?>? when;
  final List<Object?>? applicability;
  final String? window;
  final String origin;
  final bool extended;
  final String? variantGroup;
  final String? variantOption;
  final List<String> fams;
  final List<String> suspends;
  late final Set<String> famSet;
  late final bool personal;
  late final List<String> key;
  late final String keyStr;
  late final Set<String> tagSet;
  late final String voter;
  (Set<String>, Set<String>)? exemptionSplit;

  List<List<Object?>> get asts => [
        if (ast != null) ast!,
        if (when != null) when!,
        if (applicability != null) applicability!,
      ];
}

int _cmpKey(List<String> a, List<String> b) {
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    final c = pyStrCompare(a[i], b[i]);
    if (c != 0) {
      return c;
    }
  }
  return a.length.compareTo(b.length);
}

/// The vendored supplement artifact (muhurta_activity_rules_base.json), once per isolate.
class UnifiedRules {
  UnifiedRules(String text) : doc = jsonDecode(text) as Json {
    activities = (doc['activities']! as Json).keys.toList()..sort(pyStrCompare);
    personalFamilies = {
      for (final x in doc['personal_families']! as List<Object?>) '$x',
    };
    switchFlags = [
      for (final x in doc['switch_flags']! as List<Object?>) '$x',
    ];
    maxCombinations = doc['max_combinations']! as int;
    for (final g in doc['groups']! as List<Object?>) {
      final m = g! as Json;
      groups[m['id']! as String] = [
        for (final o in m['options']! as List<Object?>)
          (o! as Json)['id']! as String,
      ];
    }
  }

  final Json doc;
  late final List<String> activities;
  late final Set<String> personalFamilies;
  late final List<String> switchFlags;
  late final int maxCombinations;
  final Map<String, List<String>> groups = {};
  final Map<String, RulePlan> _plans = {};

  String get version => doc['version']! as String;

  Json activity(String act) => (doc['activities']! as Json)[act]! as Json;

  List<String> rites(String act) => [
        for (final r in activity(act)['rites']! as List<Object?>) r! as String,
      ];

  RulePlan plan(String act, String rite,
          {bool ext = false, bool supp = true}) =>
      _plans.putIfAbsent('$act\u0000$rite\u0000$ext\u0000$supp',
          () => RulePlan(this, act, rite, ext, supp));
}

// ------------------------------------------------------------- evaluation
PyFraction frac(Object? x) {
  if (x is PyFraction) {
    return x;
  }
  if (x is Map) {
    return PyFraction(
        BigInt.parse('${x['numerator']}'), BigInt.parse('${x['denominator']}'));
  }
  if (x is int) {
    return PyFraction.fromInt(x);
  }
  if (x is double) {
    return PyFraction.fromDouble(x);
  }
  throw ArgumentError(x);
}

bool _cmp(Object v, String op, Object? q) {
  final a = frac(v);
  final b = frac(q);
  switch (op) {
    case '<':
      return a < b;
    case '<=':
      return a <= b;
    case '>':
      return a > b;
  }
  return a >= b;
}

int _days(RuleYmd a, RuleYmd b) => DateTime.utc(a.$1, a.$2, a.$3)
    .difference(DateTime.utc(b.$1, b.$2, b.$3))
    .inDays;

bool _sameKind(Object a, Object b) =>
    (a is bool && b is bool) ||
    (a is int && b is int) ||
    (a is String && b is String) ||
    (a is double && b is double) ||
    (a is! bool &&
        a is! int &&
        a is! String &&
        a is! double &&
        a.runtimeType == b.runtimeType);

/// The evaluation environment of one combination.
class RuleEnv {
  RuleEnv(this.ctx, this.reading, this.basis, this.cfg, {this.memo})
      : events = _eventsOf(ctx);

  final Json ctx;
  final String? reading;
  final String? basis;
  final RuleCfg cfg;
  final Map<String, RuleYmd> events;
  bool? prescribed;

  /// Clause values shared by the combinations of one verdict.
  final Map<List<Object?>, Map<int, bool?>>? memo;
}

final Expando<int> _deps = Expando<int>();

class _Membership {
  _Membership(this.strings, this.ints);
  final Set<String> strings;
  final Set<int> ints;
}

final Expando<_Membership> _membership = Expando<_Membership>();

/// [evalRule] of a clause's own condition, memoised within one verdict on the
/// parts of the environment it reads (day-count reading, year basis,
/// prescribed window); every other input is fixed for the verdict.
bool? _cev(List<Object?>? ast, Json facts, RuleEnv env) {
  final memo = env.memo;
  if (memo == null || ast == null) {
    return evalRule(ast, facts, env);
  }
  var d = _deps[ast];
  if (d == null) {
    d = (_uses(ast, const {'dc', 'bday', 'tdep', 'tret'}) ? 1 : 0) |
        (_uses(ast, const {'yr_unstated'}) ? 2 : 0) |
        (_uses(ast, const {'prescribed'}) ? 4 : 0);
    _deps[ast] = d;
  }
  var k = 0;
  if (d & 1 != 0) {
    k = env.reading == null ? 1 : (env.reading == 'A' ? 2 : 3);
  }
  if (d & 2 != 0) {
    k += 4 * (env.basis == null ? 1 : (env.basis == 'birth' ? 2 : 3));
  }
  if (d & 4 != 0) {
    final pr = env.prescribed;
    k += 16 * (pr == null ? 1 : (pr ? 2 : 3));
  }
  final m = memo.putIfAbsent(ast, () => <int, bool?>{});
  if (m.containsKey(k)) {
    return m[k];
  }
  final v = evalRule(ast, facts, env);
  m[k] = v;
  return v;
}

bool? _and3(bool? a, bool? b) {
  if (a == false || b == false) {
    return false;
  }
  return (a == null || b == null) ? null : true;
}

/// Whether an unstated year basis can matter: without any
/// `*.year_ordinal_from_*` fact every `yr` node is unknown either way.
bool _hasYearOrdinals(Json ctx) =>
    ctx.keys.any((k) => k.contains('.year_ordinal_from_'));

bool _le(double a, double b) => a <= b;

int? _elapsed(RuleEnv env, Json facts, String ev) {
  final e = env.events[ev];
  final c = facts['civil'] as RuleYmd?;
  if (e == null || c == null) {
    return null;
  }
  return _days(c, e);
}

Object? _field(String f, Json facts, RuleEnv env) {
  if (skyFields8.contains(f)) {
    return facts[f];
  }
  final evn = eventOfUc[f];
  if (evn != null) {
    final d = _elapsed(env, facts, evn);
    if (d == null) {
      return null;
    }
    if (f == 'bel') {
      return d;
    }
    if (env.reading == null) {
      return null;
    }
    return d + (env.reading == 'A' ? 1 : 0);
  }
  return env.ctx[f];
}

bool _parity(Object v, Object? want) {
  final even = v is int ? v.isEven : frac(v).modInt(2).compareToInt(0) == 0;
  return even == (want == 'even');
}

/// Three-valued: true / false / null (unknown).
bool? evalRule(Object? node, Json facts, RuleEnv env) {
  final ast = node is String ? <Object?>[node] : node! as List<Object?>;
  final t = ast[0]! as String;
  switch (t) {
    case 'and':
      bool? res = true;
      for (final a in ast[1]! as List<Object?>) {
        final v = evalRule(a, facts, env);
        if (v == false) {
          return false;
        }
        if (v == null) {
          res = null;
        }
      }
      return res;
    case 'or':
      bool? res = false;
      for (final a in ast[1]! as List<Object?>) {
        final v = evalRule(a, facts, env);
        if (v == true) {
          return true;
        }
        if (v == null) {
          res = null;
        }
      }
      return res;
    case 'not':
      final v = evalRule(ast[1], facts, env);
      return v == null ? null : !v;
    case 'in':
      final v = _field(ast[1]! as String, facts, env);
      if (v == null) {
        return null;
      }
      final opts = ast[2]! as List<Object?>;
      if (ast[1] == 'segments') {
        final l = v as List;
        return opts.any(l.contains);
      }
      if (opts.length > 4 && (v is String || v is int)) {
        var indexed = _membership[ast];
        if (indexed == null) {
          indexed = _Membership(
            {
              for (final x in opts)
                if (x is String) x
            },
            {
              for (final x in opts)
                if (x is int) x
            },
          );
          _membership[ast] = indexed;
        }
        if (v is String) {
          return indexed.strings.contains(v);
        }
        return indexed.ints.contains(v as int);
      }
      return opts.any((x) => x != null && _sameKind(v, x) && v == x);
    case 'flag':
      if (ast[1] == 'first') {
        return env.ctx['first'] as bool?;
      }
      return facts[ast[1]] as bool?;
    case 'cmp':
      final v = _field(ast[1]! as String, facts, env);
      return v == null ? null : _cmp(v, ast[2]! as String, ast[3]);
    case 'par':
      final v = _field(ast[1]! as String, facts, env);
      return v == null ? null : _parity(v, ast[2]);
    case 'dc':
      final d = _elapsed(env, facts, ast[1]! as String);
      if (d == null) {
        return null;
      }
      if (d < 0) {
        return false; // note 44: before the event no day count holds
      }
      final kind = ast[2];
      if (kind == 'el') {
        return (ast[3]! as List<Object?>).contains(d);
      }
      if (env.reading == null) {
        return null;
      }
      final n = env.reading == 'A' ? d + 1 : d;
      if (kind == 'in') {
        return (ast[3]! as List<Object?>).contains(n);
      }
      if (kind == 'par') {
        return n.isEven == (ast[3] == 'even');
      }
      final q = ast[3]! as List<Object?>;
      return _cmp(n, q[0]! as String, q[1]);
    case 'yr':
      final who = ast[1]! as String;
      var basis = ast[2] as String?;
      final kind = ast[3];
      final arg = ast[4];
      if (basis == 'either') {
        final vs = [
          for (final b in const ['birth', 'conception'])
            evalRule(['yr', who, b, kind, arg], facts, env),
        ];
        return vs.contains(true) ? true : (vs.contains(null) ? null : false);
      }
      if (basis == 'unstated') {
        basis = env.basis;
      }
      if (basis == null) {
        return null;
      }
      final v = env.ctx['$who.year_ordinal_from_$basis'];
      if (v == null) {
        return null;
      }
      if (kind == 'in') {
        return (arg! as List<Object?>).contains(v);
      }
      if (kind == 'par') {
        return _parity(v, arg);
      }
      final q = arg! as List<Object?>;
      return _cmp(v, q[0]! as String, q[1]);
    case 'janma':
      final k = ast[1]! as String;
      if (k == 'day') {
        return env.ctx['janma.is_birthday'] as bool?;
      }
      final (a, b) = janmaPairs[k]!;
      final x = env.ctx[a];
      final y = facts[b];
      return x == null || y == null ? null : x == y;
    case 'yghat':
      if (facts['yoga'] == null) {
        return null;
      }
      if (facts['yoga'] != ast[1]) {
        return false;
      }
      return ltSum(facts['s']! as double, facts['yoga_start']! as double,
          ast[2]! as int, 60);
    case 'yfrac':
      if (facts['yoga'] == null) {
        return null;
      }
      if (facts['yoga'] != ast[1]) {
        return false;
      }
      return ltPart(facts['s']! as double, facts['yoga_start']! as double,
          facts['yoga_end']! as double, ast[2]! as int, ast[3]! as int);
    case 'tghat':
      if (facts['tithi_start'] == null) {
        return null;
      }
      return ltSum(facts['s']! as double, facts['tithi_start']! as double,
          ast[1]! as int, 60);
    case 'sunoff':
      if (facts['sunn'] == null || facts['nak'] == null) {
        return null;
      }
      final off = (_nakIndex[facts['nak']]! - _nakIndex[facts['sunn']]!) % 27;
      return (ast[1]! as int) <= off && off <= (ast[2]! as int);
    case 'dfrac': // first n/d of the day (sunrise to sunset)
      final r = facts['day_start'] as double?;
      final e = facts['day_end'] as double?;
      if (r == null || e == null) {
        return null;
      }
      final x = facts['s']! as double;
      return _le(r, x) && ltPart(x, r, e, ast[1]! as int, ast[2]! as int);
    case 'dpart': // [a/d, b/d) of the day or the night (note 61 muhurtas)
      final day = ast[1] == 'day';
      final r = facts[day ? 'day_start' : 'day_end'] as double?;
      final e = facts[day ? 'day_end' : 'next_day_start'] as double?;
      if (r == null || e == null) {
        return null;
      }
      final x = facts['s']! as double;
      if (!(_le(r, x) && x < e)) {
        return false;
      }
      final d = ast[4]! as int;
      return !ltPart(x, r, e, ast[2]! as int, d) &&
          ltPart(x, r, e, ast[3]! as int, d);
    case 'nfrac': // ghatikas a..b of 60 over the nakshatra's span
      if (facts['nak'] == null) {
        return null;
      }
      if (facts['nak'] != ast[1]) {
        return false;
      }
      final ns = facts['nak_start'] as double?;
      final ne = facts['nak_end'] as double?;
      if (ns == null || ne == null) {
        return null;
      }
      final x = facts['s']! as double;
      return !ltPart(x, ns, ne, ast[2]! as int, 60) &&
          ltPart(x, ns, ne, ast[3]! as int, 60);
    case 'moonhouse':
      final m = facts['moon'];
      final lg = facts['lagna'];
      if (m == null || lg == null) {
        return null;
      }
      final h = (_signIndex[m]! - _signIndex[lg]!) % 12 + 1;
      return (ast[1]! as List<Object?>).contains(h);
    case 'joff':
      if (ast[1] == 'rashi') {
        final b = env.ctx['janma.moon_sign'];
        final m = facts['moon'];
        if (b == null || m == null) {
          return null;
        }
        final h = (_signIndex[m]! - _signIndex[b]!) % 12 + 1;
        return (ast[2]! as List<Object?>).contains(h);
      }
      final b = env.ctx['janma.nakshatra'];
      final m = facts['nak'];
      if (b == null || m == null) {
        return null;
      }
      final t9 = ((_nakIndex[m]! - _nakIndex[b]!) % 27) % 9 + 1;
      return (ast[2]! as List<Object?>).contains(t9);
    case 'prescribed':
      return env.prescribed;
    case 'switch':
      return evalRule(
          env.cfg.switchOn(ast[1]! as String) ? ast[2] : ast[3], facts, env);
    case 'true':
      return true;
    case 'false':
      return false;
  }
  return null; // undef, cond
}

bool _uses(Object? node, Set<String> kinds) {
  if (node == null) {
    return false;
  }
  if (node is String) {
    return kinds.contains(node);
  }
  final ast = node as List<Object?>;
  final t = ast[0]! as String;
  if (kinds.contains(t)) {
    return true;
  }
  if ((t == 'in' || t == 'cmp' || t == 'par') && kinds.contains(ast[1])) {
    return true;
  }
  if (t == 'and' || t == 'or') {
    return (ast[1]! as List<Object?>).any((a) => _uses(a, kinds));
  }
  if (t == 'not') {
    return _uses(ast[1], kinds);
  }
  if (t == 'switch') {
    return _uses(ast[2], kinds) || _uses(ast[3], kinds);
  }
  if (t == 'yr') {
    return kinds.contains('yr_unstated') && ast[2] == 'unstated';
  }
  return false;
}

// ------------------------------------------------------------------ plan
/// The clauses of one activity and rite under one extended / supplement mode.
class RulePlan {
  RulePlan(this.data, this.act, this.rite, this.ext, this.supp) {
    final a = data.activity(act);
    final raw = <(Json, bool)>[];
    for (final c0 in a['clauses']! as List<Object?>) {
      final c = c0! as Json;
      final rites = c['rites'] as List<Object?>?;
      if ((rites == null || rites.contains(rite)) &&
          (ext || c['extended'] != true) &&
          (supp || !'${c['origin'] ?? ''}'.startsWith('supplement'))) {
        raw.add((c, false));
      }
    }
    for (final c in data.doc['general']! as List<Object?>) {
      raw.add((c! as Json, true));
    }
    allc = [
      for (var i = 0; i < raw.length; i++)
        RuleClause(raw[i].$1, raw[i].$2, i, data.personalFamilies),
    ];
    groups = {
      for (final c in allc)
        if (c.variantGroup != null) c.variantGroup!,
    }.toList()
      ..sort(pyStrCompare);
    outer = {
      for (final c in allc)
        if (c.variantGroup != null &&
            (const {'E', 'W', 'O'}.contains(c.effect) || c.window == 'primary'))
          c.variantGroup!,
    };
    usesReading = allc.any((c) =>
        c.asts.any((x) => _uses(x, const {'dc', 'bday', 'tdep', 'tret'})));
    usesYr =
        allc.any((c) => c.asts.any((x) => _uses(x, const {'yr_unstated'})));
    primary = [
      for (final c in allc)
        if (c.window == 'primary' && (c.effect == 'A' || c.effect == 'R')) c,
    ];
    exempt = [
      for (final c in allc)
        if (c.effect == 'E') c,
    ];
    suspend = [
      for (final c in allc)
        if (c.effect == 'W') c,
    ];
    // what the votes (A / R / F / O clauses) read of the outer choice
    final votes = [
      for (final c in allc)
        if (const {'A', 'R', 'F', 'O'}.contains(c.effect)) c,
    ];
    voteOuter = {
      for (final c in votes)
        if (c.variantGroup != null && outer.contains(c.variantGroup))
          c.variantGroup!,
    }.toList()
      ..sort(pyStrCompare);
    voteReading = votes.any((c) =>
        c.asts.any((x) => _uses(x, const {'dc', 'bday', 'tdep', 'tret'})));
    voteBasis =
        votes.any((c) => c.asts.any((x) => _uses(x, const {'yr_unstated'})));
  }

  final UnifiedRules data;
  final String act;
  final String rite;
  final bool ext;
  final bool supp;
  late final List<RuleClause> allc;
  late final List<String> groups;
  late final Set<String> outer;
  late final bool usesReading;
  late final bool usesYr;
  late final List<RuleClause> primary;
  late final List<RuleClause> exempt;
  late final List<RuleClause> suspend;
  late final List<String> voteOuter;
  late final bool voteReading;
  late final bool voteBasis;
  final Map<_SelectionKey, _Selection> _selected = {};
}

/// The variant combination and inner groups that decide which clauses apply.
@immutable
class _SelectionKey {
  _SelectionKey(Map<String, String> combo, Set<String> inner)
      : combo = Map<String, String>.of(combo),
        inner = Set<String>.of(inner) {
    var c = 0;
    for (final e in this.combo.entries) {
      c ^= Object.hash(e.key, e.value);
    }
    var i = 0;
    for (final x in this.inner) {
      i ^= x.hashCode;
    }
    hashCode = Object.hash(c, i);
  }

  final Map<String, String> combo;
  final Set<String> inner;
  @override
  late final int hashCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! _SelectionKey ||
        other.hashCode != hashCode ||
        other.combo.length != combo.length ||
        other.inner.length != inner.length) {
      return false;
    }
    for (final e in combo.entries) {
      final o = other.combo[e.key];
      if (o != e.value) {
        return false;
      }
    }
    return other.inner.containsAll(inner);
  }
}

class _Selection {
  _Selection(RulePlan p, bool Function(RuleClause) incl)
      : primary = [
          for (final c in p.primary)
            if (incl(c)) c
        ],
        exempt = [
          for (final c in p.exempt)
            if (incl(c)) c
        ],
        suspend = [
          for (final c in p.suspend)
            if (incl(c)) c
        ],
        votable = [
          for (final c in p.allc)
            if (incl(c) &&
                (c.effect == 'A' || c.effect == 'R' || c.effect == 'F'))
              c
        ],
        overriding = [
          for (final c in p.allc)
            if (incl(c) && c.effect == 'O') c
        ],
        included = [
          for (final c in p.allc)
            if (incl(c)) c
        ];

  final List<RuleClause> primary;
  final List<RuleClause> exempt;
  final List<RuleClause> suspend;
  final List<RuleClause> votable;
  final List<RuleClause> overriding;
  final List<RuleClause> included;
}

typedef Dim = (String, List<String>);

List<Dim> dimensions(RulePlan p, Json ctx, RuleCfg cfg) {
  final dims = <Dim>[];
  final events = ctx['events'] as Map?;
  if (events != null && events.isNotEmpty && p.usesReading) {
    final r = cfg.reading;
    dims.add(('reading', r != null ? [r] : const ['A', 'B']));
  }
  if (p.usesYr) {
    final y = cfg.yearBasis;
    dims.add(('year_basis', y != null ? [y] : const ['birth', 'conception']));
  }
  final sel = cfg.variantSelection;
  for (final g in p.groups) {
    final opts = p.data.groups[g]!;
    dims.add(('variant:$g', sel.containsKey(g) ? [sel[g]!] : opts));
  }
  return dims;
}

bool _off(RuleClause c, Set<String> efams, Set<String> etags) {
  if (efams.contains('*')) {
    return true;
  }
  if (c.famSet.isNotEmpty && efams.containsAll(c.famSet)) {
    return true;
  }
  return c.tagSet.isNotEmpty && etags.containsAll(c.tagSet);
}

bool? _evClause(
    RuleClause c, Json facts, RuleEnv env, Map<String, bool?> presc) {
  env.prescribed = presc[c.work];
  if (c.window == 'fallback') {
    final d = env.ctx['primary_window_impossible'];
    final g = d == null ? null : d == true;
    if (g == false) {
      return false;
    }
    final v = _cev(c.ast, facts, env);
    return (v == true && g == null) ? null : v;
  }
  if (c.applicability != null && c.effect == 'F') {
    return _and3(_cev(c.applicability, facts, env), _cev(c.ast, facts, env));
  }
  return _cev(c.ast, facts, env);
}

typedef CV = (RuleClause, bool?);
typedef Voter = (String, List<String>);

/// UC-1.0.0 classifier._vote over precomputed (clause, value) pairs.
(String?, List<String>) _voteVals(List<CV> cs) {
  final negTrue = <String>[];
  final negUnknown = <String>[];
  var hasPos = false;
  for (final (c, v) in cs) {
    if (c.effect == 'F') {
      if (v == true) {
        negTrue.add(c.id);
      } else if (v == null && c.personal) {
        negUnknown.add(c.id);
      }
    } else {
      hasPos = true;
    }
  }
  if (negTrue.isNotEmpty) {
    return ('forbid', negTrue);
  }
  if (hasPos) {
    final pt = <String>[];
    final pu = <String>[];
    final rmiss = <String>[];
    final amiss = <String>[];
    for (final (c, v) in cs) {
      if (c.effect == 'F') {
        continue;
      }
      if (v == true) {
        pt.add(c.id);
      } else if (v == null) {
        if (c.personal) {
          pu.add(c.id);
        }
      } else if (c.effect == 'R') {
        rmiss.add(c.id);
      } else {
        amiss.add(c.id);
      }
    }
    if (pt.isNotEmpty) {
      return ('allow', pt);
    }
    if (pu.isNotEmpty) {
      return ('unknown', [...pu, ...negUnknown]);
    }
    if (rmiss.isNotEmpty) {
      return ('forbid', rmiss);
    }
    if (amiss.isNotEmpty) {
      return ('unlisted', amiss);
    }
    return (null, const []);
  }
  if (negUnknown.isNotEmpty) {
    return ('unknown', negUnknown);
  }
  return ('allow', const []);
}

/// One factor row.
class ScanRow {
  ScanRow(this.key, this.result, this.allow, this.forbid, this.unknown,
      this.unlisted);

  final List<String> key;
  final String result;
  final List<Voter> allow;
  final List<Voter> forbid;
  final List<Voter> unknown;
  final List<Voter> unlisted;

  String get keyStr => key.join('+');
}

ScanRow? _row(List<String> key, List<(String, List<CV>)> voters) {
  final allow = <Voter>[];
  final forbid = <Voter>[];
  final unknown = <Voter>[];
  final unlisted = <Voter>[];
  for (final (work, cs) in voters) {
    final (kind, ids) = _voteVals(cs);
    switch (kind) {
      case 'allow':
        allow.add((work, ids));
      case 'forbid':
        forbid.add((work, ids));
      case 'unknown':
        unknown.add((work, ids));
      case 'unlisted':
        unlisted.add((work, ids));
    }
  }
  final a = allow.length;
  final f = forbid.length;
  String? result;
  if (a + f == 0) {
    result = unknown.isNotEmpty
        ? 'condition'
        : (unlisted.isNotEmpty ? 'unlisted' : null);
  } else if (f == 0 && unlisted.isEmpty) {
    result = 'unanimous';
  } else if (f == 0 || a > f) {
    result = 'majority';
  } else if (a == f) {
    result = 'tie';
  } else {
    result = 'fail';
  }
  if (result == null) {
    return null;
  }
  return ScanRow(key, result, allow, forbid, unknown, unlisted);
}

/// Everything fixed by the outer dimensions at one instant.
class _Outer {
  late RuleEnv env;
  late Map<String, bool?> presc;
  late Set<String> efams;
  late Set<String> etags;
  late Set<String> suspended;
  late List<String> notes;
  Object? override; // true, null or 'unknown'
  late List<CV> voting;
  late List<RuleClause> supports;
  late List<RuleClause> cl;
  String? bkey;
  (_Space, Set<String>)? cached;
  (List<ScanRow>, Set<String>)? rows;
  int na = 0;
}

_Outer _outer(
    RulePlan p,
    Json facts,
    Json ctx,
    RuleCfg cfg,
    Map<String, String> combo,
    String? reading,
    String? basis,
    Set<String> inner,
    [Map<List<Object?>, Map<int, bool?>>? memo,
    Map<String, (_Space, Set<String>)>? spaces]) {
  final o = _Outer();
  final env = RuleEnv(ctx, reading, basis, cfg, memo: memo);
  o.env = env;
  final notes = <String>[];
  bool incl(RuleClause c) =>
      c.variantGroup == null ||
      inner.contains(c.variantGroup) ||
      combo[c.variantGroup] == c.variantOption;
  final selected = p._selected;
  final selKey = _SelectionKey(combo, inner);
  var sel = selected[selKey];
  if (sel == null) {
    sel = _Selection(p, incl);
    if (selected.length >= 64) {
      selected.clear();
    }
    selected[selKey] = sel;
  }
  o.cl = sel.included;
  final presc = <String, bool?>{};
  for (final c in sel.primary) {
    env.prescribed = null;
    final v = _cev(c.ast, facts, env);
    final w = c.work;
    presc[w] = (v == true || presc[w] == true)
        ? true
        : ((v == null || (presc.containsKey(w) && presc[w] == null))
            ? null
            : false);
  }
  final efams = <String>{};
  final etags = <String>{};
  for (final c in sel.exempt) {
    if (c.origin == 'dsl' || c.origin == 'spec_model') {
      final a = c.ast;
      final isMasa =
          a != null && a.length == 2 && a[0] == 'flag' && a[1] == 'masa';
      efams.addAll(isMasa ? const {'masa', 'adhika'} : const {'adhika'});
      continue;
    }
    if (c.applicability != null) {
      final av = _cev(c.applicability, facts, env);
      if (av == false) {
        continue;
      }
      if (av == null) {
        notes.add('exemption ${c.id} applies if its condition holds');
        continue;
      }
    }
    if (c.when != null) {
      env.prescribed = presc[c.work];
      final v = _cev(c.when, facts, env);
      if (v == null) {
        notes.add('exemption ${c.id} applies if its condition holds');
        continue;
      }
      if (!v) {
        continue;
      }
    }
    var split = c.exemptionSplit;
    if (split == null) {
      final toks = c.fams.toSet();
      final tags = {
        for (final x in toks)
          if (tagNames8.contains(x)) x
      };
      split = c.exemptionSplit = (
        Set<String>.unmodifiable(toks.difference(tags)),
        Set<String>.unmodifiable(tags),
      );
    }
    efams.addAll(split.$1);
    etags.addAll(split.$2);
  }
  final suspended = <String>{};
  for (final c in sel.suspend) {
    env.prescribed = presc[c.work];
    final v = _cev(c.ast, facts, env);
    if (v == true) {
      suspended.addAll(c.suspends);
      notes.add('suspension ${c.id} active: ${c.suspends.join(',')}');
    } else if (v == null) {
      notes.add('suspension ${c.id} applies if its condition holds');
    }
  }

  o
    ..presc = presc
    ..efams = efams
    ..etags = etags
    ..suspended = suspended
    ..notes = notes
    ..na = notes.length;
  if (spaces != null && inner.isNotEmpty) {
    // the votes below depend only on this (the inner space is cached on it)
    String sorted(Iterable<String> xs) =>
        (xs.toList()..sort(pyStrCompare)).join(',');
    final pk = presc.keys.toList()..sort(pyStrCompare);
    o.bkey = [
      sorted(inner),
      [for (final g in p.voteOuter) combo[g] ?? ''].join(','),
      if (p.voteReading) reading ?? '-' else '',
      if (p.voteBasis && _hasYearOrdinals(ctx)) basis ?? '-' else '',
      sorted(efams),
      sorted(etags),
      sorted(suspended),
      [for (final k in pk) '$k=${presc[k]}'].join(','),
    ].join(_sep2);
    o.cached = spaces[o.bkey];
    if (o.cached != null) {
      return o;
    }
  }

  bool live(RuleClause c) {
    if (c.key.isEmpty || _off(c, efams, etags)) {
      return false;
    }
    if (suspended.isNotEmpty &&
        c.famSet.isNotEmpty &&
        suspended.containsAll(c.famSet)) {
      return false;
    }
    if (c.window == 'fallback' && presc[c.work] == true) {
      return false;
    }
    if (c.applicability != null && (c.effect == 'A' || c.effect == 'R')) {
      final av = _cev(c.applicability, facts, env);
      if (av != true) {
        if (av == null) {
          notes.add('clause ${c.id} applies if its condition holds');
        }
        return false;
      }
    }
    return true;
  }

  final voting = <CV>[];
  final supports = <RuleClause>[];
  for (final c in sel.votable) {
    if (!live(c)) {
      continue;
    }
    if (c.effect == 'A' && c.key.contains('time')) {
      supports.add(c);
      continue;
    }
    voting.add((c, _evClause(c, facts, env, presc)));
  }
  Object? override;
  for (final c in sel.overriding) {
    final v = _evClause(c, facts, env, presc);
    if (v == true) {
      override = true;
    } else if (v == null && override == null) {
      override = !c.personal ? null : 'unknown';
    }
  }
  o
    ..presc = presc
    ..efams = efams
    ..etags = etags
    ..suspended = suspended
    ..notes = notes
    ..override = override
    ..voting = voting
    ..supports = supports;
  return o;
}

bool _isPanch(List<String> key) => key.every(panchangaFamilies8.contains);

typedef _Status = (
  String,
  String?,
  List<String>,
  List<ScanRow>,
  List<ScanRow>,
  List<ScanRow>,
);

_Status _status(
    List<ScanRow> rows, Set<String> ownKeys, Object? override, String? ovId) {
  final conditions = <String>[];
  List<ScanRow> blocked(bool applyOverride) => [
        for (final r in rows)
          if ((r.result == 'fail' || r.result == 'tie') &&
              !(applyOverride && _isPanch(r.key)))
            r,
      ];
  var bad = blocked(override == true);
  if (bad.isNotEmpty && override == 'unknown' && blocked(true).isEmpty) {
    bad = [];
    conditions.add(ovId!);
  }
  final fails = [
    for (final r in bad)
      if (r.result == 'fail') r
  ];
  final ties = [
    for (final r in bad)
      if (r.result == 'tie') r
  ];
  for (final r in rows) {
    if (r.unknown.isNotEmpty &&
        const {'condition', 'unanimous', 'majority'}.contains(r.result)) {
      conditions.add([
        for (final (_, ids) in r.unknown) ...ids,
      ].join('|'));
    }
  }
  final own = [
    for (final r in rows)
      if (ownKeys.contains(r.keyStr) && r.result != 'condition') r,
  ];
  String status;
  String? grade;
  if (fails.isNotEmpty) {
    status = 'not_now';
  } else if (ties.isNotEmpty) {
    status = 'contested';
  } else {
    status = 'doable';
    if (own.isEmpty || own.any((r) => r.result == 'unlisted')) {
      grade = 'C';
    } else if (own.every((r) => r.result == 'unanimous')) {
      grade = 'A';
    } else {
      grade = 'B';
    }
  }
  return (status, grade, conditions, fails, ties, own);
}

List<String> _sortedStr(Iterable<String> xs) =>
    xs.toSet().toList()..sort(pyStrCompare);

/// Factor rows of voting clauses grouped by key then voter.
List<(List<String>, List<(String, List<CV>)>)> _grouped(Iterable<CV> voting) {
  final byKey = <String, (List<String>, Map<String, List<CV>>)>{};
  for (final cv in voting) {
    final c = cv.$1;
    final e = byKey.putIfAbsent(c.keyStr, () => (c.key, {}));
    e.$2.putIfAbsent(c.voter, () => []).add(cv);
  }
  final keys = byKey.values.toList()..sort((a, b) => _cmpKey(a.$1, b.$1));
  return [
    for (final (k, m) in keys)
      (
        k,
        [
          for (final w in (m.keys.toList()..sort(pyStrCompare))) (w, m[w]!),
        ]
      ),
  ];
}

(List<ScanRow>, Set<String>) _rowsOf(_Outer o) {
  final cached = o.rows;
  if (cached != null) {
    return cached;
  }
  final ownKeys = {
    for (final (c, _) in o.voting)
      if (!c.general) c.keyStr,
  };
  final rows = <ScanRow>[];
  for (final (key, voters) in _grouped(o.voting)) {
    final r = _row(key, voters);
    if (r != null) {
      rows.add(r);
    }
  }
  return o.rows = (rows, ownKeys);
}

Json _verdictOf(RulePlan p, Json facts, _Outer o) {
  final (rows, ownKeys) = _rowsOf(o);
  final overrides = [
    for (final c in o.cl)
      if (c.effect == 'O') c
  ];
  final ovId = overrides.isNotEmpty ? overrides.first.id : null;
  final (status, grade, conditions, fails, ties, own) =
      _status(rows, ownKeys, o.override, ovId);
  final env = o.env;
  final presc = o.presc;
  var agree = 0;
  var dissent = 0;
  for (final r in own) {
    agree += r.allow.length;
    dissent += r.forbid.length + r.unlisted.length;
  }
  final sup = [
    for (final c in o.cl)
      if (c.effect == 'S' && _evClause(c, facts, env, presc) == true) c.id,
    for (final c in o.supports)
      if (_evClause(c, facts, env, presc) == true) c.id,
  ];
  final defaults = [
    for (final c in o.cl)
      if (c.effect == 'D' &&
          c.key.isNotEmpty &&
          !ownKeys.contains(c.keyStr) &&
          _evClause(c, facts, env, presc) == true)
        c.id,
  ]..sort(pyStrCompare);
  return {
    'status': status,
    'grade': grade,
    'agree': agree,
    'dissent': dissent,
    'true': _sortedStr([
      for (final r in rows)
        for (final (_, ids) in r.allow) ...ids,
    ]),
    'supports': sup,
    'default_support': defaults,
    'vetoes': _sortedStr([
      for (final r in fails)
        for (final (_, ids) in r.forbid) ...ids,
    ]),
    'fail_factors': [for (final r in fails) r.keyStr],
    'contested': [for (final r in ties) r.keyStr],
    'conditions': conditions,
    'notes': _sortedStr(o.notes),
    'unlisted': [
      for (final r in own)
        if (r.result == 'unlisted') r.keyStr,
    ],
    'exempt': _sortedStr({...o.efams, ...o.etags}),
    'suspended': _sortedStr(o.suspended),
  };
}

Json _verdictOne(RulePlan p, Json facts, Json ctx, RuleCfg cfg,
    Map<String, String> combo, String? reading, String? basis,
    [Map<List<Object?>, Map<int, bool?>>? memo]) {
  final o = _outer(p, facts, ctx, cfg, combo, reading, basis, const {}, memo);
  return _verdictOf(p, facts, o);
}

// ----------------------------------------------------- combination space
const int _fp = 0;
const int _fn = 1;
const int _tp = 2;
const int _tn = 3;
const int _own = 4;
const int _unl = 5;
const int _nonu = 6;
const int _cond = 7;

/// Summary flags of a set of rows as an 8-bit mask, plus conditions.
(int, Set<String>) _summary(List<ScanRow> rows, Set<String> ownKeys) {
  var fl = 0;
  final conds = <String>{};
  for (final r in rows) {
    final res = r.result;
    final panch = _isPanch(r.key);
    if (res == 'fail') {
      fl |= 1 << (panch ? _fp : _fn);
    } else if (res == 'tie') {
      fl |= 1 << (panch ? _tp : _tn);
    }
    if (ownKeys.contains(r.keyStr) && res != 'condition') {
      fl |= 1 << _own;
      if (res == 'unlisted') {
        fl |= 1 << _unl;
      }
      if (res != 'unanimous') {
        fl |= 1 << _nonu;
      }
    }
    if (r.unknown.isNotEmpty &&
        const {'condition', 'unanimous', 'majority'}.contains(res)) {
      fl |= 1 << _cond;
      conds.add([
        for (final (_, ids) in r.unknown) ...ids,
      ].join('|'));
    }
  }
  return (fl, conds);
}

bool _b(int fl, int i) => fl & (1 << i) != 0;

/// ((status, grade, has conditions), override condition fired).
((String, String?, bool), bool) keyOf(int fl, Object? override) {
  final b0 = _b(fl, _fp) || _b(fl, _fn) || _b(fl, _tp) || _b(fl, _tn);
  final b1 = _b(fl, _fn) || _b(fl, _tn);
  var ovc = false;
  bool fails;
  bool ties;
  if (override == true) {
    fails = _b(fl, _fn);
    ties = _b(fl, _tn);
  } else if (b0 && override == 'unknown' && !b1) {
    fails = ties = false;
    ovc = true;
  } else {
    fails = _b(fl, _fp) || _b(fl, _fn);
    ties = _b(fl, _tp) || _b(fl, _tn);
  }
  String st;
  String? gr;
  if (fails) {
    st = 'not_now';
  } else if (ties) {
    st = 'contested';
  } else if (!_b(fl, _own) || _b(fl, _unl)) {
    (st, gr) = ('doable', 'C');
  } else if (!_b(fl, _nonu)) {
    (st, gr) = ('doable', 'A');
  } else {
    (st, gr) = ('doable', 'B');
  }
  return ((st, gr, ovc || _b(fl, _cond)), ovc);
}

class _Cluster {
  _Cluster(this.groups, this.table);
  final List<String> groups;
  final Map<String, (int, Set<String>)> table; // joined option ids ->
}

class _Space {
  Object? override;
  String? ovId;
  late int fixed;
  late Set<String> fixedConds;
  late List<_Cluster> clusters;
  late Set<String> notes;
}

List<List<String>> _product(List<List<String>> opts) {
  var out = <List<String>>[[]];
  for (final o in opts) {
    out = [
      for (final p in out)
        for (final x in o) [...p, x],
    ];
  }
  return out;
}

const String _sep = '\u0001';
const String _sep2 = '\u0002';

_Space _space(
    RulePlan p,
    Json facts,
    Json ctx,
    RuleCfg cfg,
    Map<String, String> combo,
    String? reading,
    String? basis,
    Map<String, List<String>> innerOpts,
    [Map<List<Object?>, Map<int, bool?>>? memo,
    Map<String, (_Space, Set<String>)>? spaces]) {
  final inner = innerOpts.keys.toSet();
  final o =
      _outer(p, facts, ctx, cfg, combo, reading, basis, inner, memo, spaces);
  final hit = o.cached;
  if (hit != null) {
    final (c, notesB) = hit;
    return _Space()
      ..override = c.override
      ..ovId = c.ovId
      ..fixed = c.fixed
      ..fixedConds = c.fixedConds
      ..clusters = c.clusters
      ..notes = {...o.notes, ...notesB};
  }
  final sp = _Space();
  final overrides = [
    for (final c in o.cl)
      if (c.effect == 'O') c
  ];
  sp
    ..override = o.override
    ..ovId = overrides.isNotEmpty ? overrides.first.id : null
    ..notes = o.notes.toSet();
  // factor keys -> voters -> [(clause, value)] in clause order
  final factors = <String, (List<String>, Map<String, List<CV>>)>{};
  final keyGroups = <String, Set<String>>{};
  for (final cv in o.voting) {
    final c = cv.$1;
    factors
        .putIfAbsent(c.keyStr, () => (c.key, {}))
        .$2
        .putIfAbsent(c.voter, () => [])
        .add(cv);
    if (c.variantGroup != null && inner.contains(c.variantGroup)) {
      keyGroups.putIfAbsent(c.keyStr, () => {}).add(c.variantGroup!);
    }
  }
  // union-find of inner groups over shared keys
  final parent = <String, String>{
    for (final gs in keyGroups.values)
      for (final g in gs) g: g,
  };
  String find(String g) {
    while (parent[g] != g) {
      parent[g] = parent[parent[g]!]!;
      g = parent[g]!;
    }
    return g;
  }

  for (final gs0 in keyGroups.values) {
    final gs = gs0.toList()..sort(pyStrCompare);
    for (final g in gs.skip(1)) {
      final ra = find(gs[0]);
      final rb = find(g);
      if (ra != rb) {
        parent[rb] = ra;
      }
    }
  }
  final clusters = <String, (Set<String>, Set<String>)>{};
  for (final e in keyGroups.entries) {
    final r = find(e.value.first);
    final cg = clusters.putIfAbsent(r, () => ({}, {}));
    cg.$1.addAll(e.value);
    cg.$2.add(e.key);
  }

  (List<ScanRow>, Set<String>) rowsFor(
      Iterable<String> keys, Map<String, String> assign) {
    final rows = <ScanRow>[];
    final own = <String>{};
    final ks = [for (final k in keys) factors[k]!]
      ..sort((a, b) => _cmpKey(a.$1, b.$1));
    for (final (key, m) in ks) {
      final ksStr = key.join('+');
      final voters = <(String, List<CV>)>[];
      for (final work in (m.keys.toList()..sort(pyStrCompare))) {
        final cs = [
          for (final cv in m[work]!)
            if (cv.$1.variantGroup == null ||
                !inner.contains(cv.$1.variantGroup) ||
                assign[cv.$1.variantGroup] == cv.$1.variantOption)
              cv,
        ];
        if (cs.isNotEmpty) {
          voters.add((work, cs));
          if (cs.any((cv) => !cv.$1.general)) {
            own.add(ksStr);
          }
        }
      }
      if (voters.isNotEmpty) {
        final r = _row(key, voters);
        if (r != null) {
          rows.add(r);
        }
      }
    }
    return (rows, own);
  }

  final fixedKeys = [
    for (final k in factors.keys)
      if (!keyGroups.containsKey(k)) k,
  ];
  final (rows, own) = rowsFor(fixedKeys, const {});
  final (fl, fc) = _summary(rows, own);
  sp
    ..fixed = fl
    ..fixedConds = fc
    ..clusters = [];
  final roots = clusters.keys.toList()..sort(pyStrCompare);
  for (final r in roots) {
    final (gs0, ks) = clusters[r]!;
    final gs = gs0.toList()..sort(pyStrCompare);
    final table = <String, (int, Set<String>)>{};
    for (final vals in _product([for (final g in gs) innerOpts[g]!])) {
      final (rws, ow) = rowsFor(ks, {
        for (var i = 0; i < gs.length; i++) gs[i]: vals[i],
      });
      table[vals.join(_sep)] = _summary(rws, ow);
    }
    sp.clusters.add(_Cluster(gs, table));
  }
  if (o.bkey != null) {
    spaces![o.bkey!] = (sp, o.notes.sublist(o.na).toSet());
  }
  return sp;
}

/// Every bitwise OR of one element from each set (closure, small).
Set<int> _ors(Iterable<Iterable<int>> sets) {
  var acc = <int>{0};
  for (final st in sets) {
    acc = {
      for (final a in acc)
        for (final x in st) a | x,
    };
  }
  return acc;
}

/// The flags of a cluster table entry.
Iterable<int> _flags(_Cluster cl) => cl.table.values.map((e) => e.$1);

/// Every (flags in [a], flags in [b]) pair over one shared inner assignment.
/// Clusters of the two spaces are merged where they share a group; each
/// merged cluster is enumerated over its own groups only.
Set<(int, int)> _pairOrs(_Space a, _Space b, Map<String, List<String>> opts) {
  final tabs = <(_Cluster, int)>[
    for (final c in a.clusters) (c, 0),
    for (final c in b.clusters) (c, 1),
  ];
  final parent = List<int>.generate(tabs.length, (i) => i);
  int find(int i) {
    while (parent[i] != i) {
      parent[i] = parent[parent[i]];
      i = parent[i];
    }
    return i;
  }

  final owner = <String, int>{};
  for (var i = 0; i < tabs.length; i++) {
    for (final g in tabs[i].$1.groups) {
      final o = owner[g];
      if (o != null) {
        final ra = find(o);
        final rb = find(i);
        if (ra != rb) {
          parent[rb] = ra;
        }
      } else {
        owner[g] = i;
      }
    }
  }
  final merged = <int, List<(_Cluster, int)>>{};
  for (var i = 0; i < tabs.length; i++) {
    merged.putIfAbsent(find(i), () => []).add(tabs[i]);
  }
  var acc = <(int, int)>{(0, 0)};
  for (final parts in merged.values) {
    final gs = {
      for (final (c, _) in parts) ...c.groups,
    }.toList()
      ..sort(pyStrCompare);
    final pairs = <(int, int)>{};
    for (final vals in _product([for (final g in gs) opts[g]!])) {
      final asg = {for (var i = 0; i < gs.length; i++) gs[i]: vals[i]};
      var fa = 0;
      var fb = 0;
      for (final (c, side) in parts) {
        final f = c.table[[for (final g in c.groups) asg[g]!].join(_sep)]!.$1;
        if (side == 1) {
          fb |= f;
        } else {
          fa |= f;
        }
      }
      pairs.add((fa, fb));
    }
    acc = {
      for (final (x0, y0) in acc)
        for (final (x, y) in pairs) (x0 | x, y0 | y),
    };
  }
  return acc;
}

/// Dimensions along which two otherwise equal combinations differ in
/// (status, grade, has conditions): the reference `_deciding` over every
/// combination, computed per dimension from the cluster tables.
List<String> _deciding(
    List<(List<String>, _Space)> spaces,
    List<String> outerNames,
    List<String> names,
    Map<String, List<String>> opts) {
  final res = <String>[];
  for (final name in names) {
    var hit = false;
    final i = outerNames.indexOf(name);
    if (i >= 0) {
      for (var x = 0; x < spaces.length && !hit; x++) {
        final (dk, sp) = spaces[x];
        for (var y = x + 1; y < spaces.length && !hit; y++) {
          final (dk2, sp2) = spaces[y];
          var same = true;
          for (var j = 0; j < dk.length; j++) {
            if (j != i && dk[j] != dk2[j]) {
              same = false;
              break;
            }
          }
          if (!same || dk[i] == dk2[i]) {
            continue;
          }
          for (final (fa, fb) in _pairOrs(sp, sp2, opts)) {
            if (_keyCode(sp.fixed | fa, sp.override) !=
                _keyCode(sp2.fixed | fb, sp2.override)) {
              hit = true;
              break;
            }
          }
        }
      }
    } else {
      final g = name.substring(8);
      for (final (_, sp) in spaces) {
        if (hit) {
          break;
        }
        for (var ci = 0; ci < sp.clusters.length; ci++) {
          final cl = sp.clusters[ci];
          final j = cl.groups.indexOf(g);
          if (j < 0) {
            continue;
          }
          final rest = _ors([
            for (var cj = 0; cj < sp.clusters.length; cj++)
              if (cj != ci) _flags(sp.clusters[cj]).toSet(),
          ]);
          final byRest = <String, Set<int>>{};
          for (final e in cl.table.entries) {
            final vals = e.key.split(_sep)..removeAt(j);
            byRest.putIfAbsent(vals.join(_sep), () => {}).add(e.value.$1);
          }
          for (final fls in byRest.values) {
            if (fls.length < 2) {
              continue;
            }
            for (final r in rest) {
              final ks = {
                for (final f in fls) _keyCode(sp.fixed | f | r, sp.override),
              };
              if (ks.length > 1) {
                hit = true;
                break;
              }
            }
            if (hit) {
              break;
            }
          }
          break;
        }
      }
    }
    if (hit) {
      res.add(name);
    }
  }
  return res;
}

const List<String> _statusOfCode = ['doable', 'contested', 'not_now'];
final List<int> _keyCache = List<int>.filled(256 * 3, -1);

/// [keyOf] as an int: status index * 8 + grade index * 2 + has conditions.
int _keyCode(int fl, Object? override) {
  final o = override == true ? 1 : (override == 'unknown' ? 2 : 0);
  final at = o * 256 + fl;
  final c = _keyCache[at];
  if (c >= 0) {
    return c;
  }
  final ((st, gr, cond), _) = keyOf(fl, override);
  final v = _statusOfCode.indexOf(st) * 8 +
      (gr == null ? 0 : 'ABC'.indexOf(gr) + 1) * 2 +
      (cond ? 1 : 0);
  _keyCache[at] = v;
  return v;
}

/// One combined verdict for an activity / rite at one instant.
Json unifiedVerdict(UnifiedRules data, String act, String rite, Json facts,
    Json ctx, RuleCfg cfg) {
  final p = data.plan(act, rite,
      ext: cfg.includeExtended, supp: cfg.includeSupplement);
  return verdictOfPlan(p, facts, ctx, cfg);
}

/// [unifiedVerdict] plus the voting rows of a unique combination.
///
/// Rows are empty when the combination space is unenumerated or when
/// variants still disagree. The panditji path pins every group, so a
/// typical call has rows. The verdict of a unique combination matches
/// [unifiedVerdict].
(Json, List<ScanRow>) unifiedVerdictExplained(UnifiedRules data, String act,
    String rite, Json facts, Json ctx, RuleCfg cfg) {
  final p = data.plan(act, rite,
      ext: cfg.includeExtended, supp: cfg.includeSupplement);
  final dims = dimensions(p, ctx, cfg);
  final names = [for (final (k, _) in dims) k];
  var n = 1;
  for (final (_, o) in dims) {
    n *= o.length;
  }
  if (n > p.data.maxCombinations) {
    return (
      {
        'status': 'variant_unenumerated',
        'grade': null,
        'combinations': n,
        'dimensions': names,
      },
      <ScanRow>[],
    );
  }
  if (n != 1) {
    return (verdictOfPlan(p, facts, ctx, cfg), <ScanRow>[]);
  }
  final d0 = {for (final (k, o) in dims) k: o[0]};
  final combo0 = {
    for (final e in d0.entries)
      if (e.key.startsWith('variant:')) e.key.substring(8): e.value,
  };
  final o = _outer(p, facts, ctx, cfg, combo0, d0['reading'], d0['year_basis'],
      const {}, <List<Object?>, Map<int, bool?>>{});
  final v = _verdictOf(p, facts, o);
  final (rows, _) = _rowsOf(o);
  return (
    {
      ...v,
      'rite': rite,
      'combinations': n,
      'dimensions': names,
    },
    rows,
  );
}

Json verdictOfPlan(RulePlan p, Json facts, Json ctx, RuleCfg cfg) {
  final dims = dimensions(p, ctx, cfg);
  final names = [for (final (k, _) in dims) k];
  var n = 1;
  for (final (_, o) in dims) {
    n *= o.length;
  }
  if (n > p.data.maxCombinations) {
    return {
      'status': 'variant_unenumerated',
      'grade': null,
      'combinations': n,
      'dimensions': names,
    };
  }
  final d0 = {for (final (k, o) in dims) k: o[0]};
  final combo0 = {
    for (final e in d0.entries)
      if (e.key.startsWith('variant:')) e.key.substring(8): e.value,
  };
  final memo = <List<Object?>, Map<int, bool?>>{};
  final v0 = _verdictOne(
      p, facts, ctx, cfg, combo0, d0['reading'], d0['year_basis'], memo);
  final base = <String, Object?>{
    ...v0,
    'rite': p.rite,
    'combinations': n,
    'dimensions': names,
  };
  if (n == 1) {
    return base;
  }
  final outerDims = [
    for (final (k, o) in dims)
      if (!k.startsWith('variant:') || p.outer.contains(k.substring(8))) (k, o),
  ];
  final innerOpts = <String, List<String>>{
    for (final (k, o) in dims)
      if (k.startsWith('variant:') && !p.outer.contains(k.substring(8)))
        k.substring(8): o,
  };
  final spaces = <(Map<String, String>, _Space)>[];
  final spaceCache = <String, (_Space, Set<String>)>{};
  final outerNames = [for (final (k, _) in outerDims) k];
  final outerVals = <(List<String>, _Space)>[];
  for (final vals in _product([for (final (_, o) in outerDims) o])) {
    final d = {
      for (var i = 0; i < outerDims.length; i++) outerDims[i].$1: vals[i],
    };
    final combo = {
      for (final e in d.entries)
        if (e.key.startsWith('variant:')) e.key.substring(8): e.value,
    };
    final sp = _space(p, facts, ctx, cfg, combo, d['reading'], d['year_basis'],
        innerOpts, memo, spaceCache);
    spaces.add((d, sp));
    outerVals.add((vals, sp));
  }
  final keyset = <(String, String?, bool)>{};
  final conds = <String>{};
  final notes = <String>{};
  for (final (_, sp) in spaces) {
    notes.addAll(sp.notes);
    conds.addAll(sp.fixedConds);
    for (final cl in sp.clusters) {
      for (final (_, cc) in cl.table.values) {
        conds.addAll(cc);
      }
    }
    for (final x in _ors([for (final cl in sp.clusters) _flags(cl).toSet()])) {
      final (k, ovc) = keyOf(sp.fixed | x, sp.override);
      keyset.add(k);
      if (ovc) {
        conds.add(sp.ovId!);
      }
    }
  }
  if (keyset.length == 1) {
    base['conditions'] = _sortedStr(conds);
    base['notes'] = _sortedStr(notes);
    return base;
  }
  // the combinations disagree: statuses and deciding dimensions
  return {
    ...base,
    'status': 'variant',
    'grade': null,
    'variant_statuses': _sortedStr({for (final k in keyset) k.$1}),
    'deciding_dimensions': _deciding(outerVals, outerNames, names, innerOpts),
  };
}
