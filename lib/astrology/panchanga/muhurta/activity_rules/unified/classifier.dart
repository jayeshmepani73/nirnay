/// Unified per-activity classifier: one merged gate pipeline per activity.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/unified/classifier.py`
/// (see that module and docs/Muhurta_Activity_Unified_Classifier.md for the
/// merge policy). Every clause is grouped by the factor it reads; each text
/// (work) casts one vote per factor: forbid, allow, unlisted or unknown.
/// Gates: exemptions, override, per-factor vote (unanimous / majority /
/// tie = texts disagree / fail = not now), grade A / B / C.
// Three-valued logic reads clearer as `v == true` / `v == false`.
// ignore_for_file: use_if_null_to_convert_nulls_to_bools
library;

import 'dart:convert';

import '../../../../core/py_compat.dart' show pyStrCompare;
import 'exact.dart';

typedef Json = Map<String, Object?>;

const Set<String> personalFamilies = {
  'pregnancy', 'birth_day', 'journey_day', 'direction', 'condition', //
};
const Set<String> panchangaFamilies = {
  'nakshatra', 'tithi', 'vara', 'yoga', 'karana', //
};
const Map<String, String> factorOfFamily = {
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
const Set<String> dayCountFields = {'bday', 'tdep', 'tret'};
const Set<String> personalFields = {
  'pm', 'first', 'bday', 'bel', 'tdep', 'tret', 'dir', //
};

/// The compiled classifier (unified_classifier.json), once per isolate.
class UnifiedData {
  UnifiedData(String text) : doc = jsonDecode(text) as Json {
    final acts = (doc['activities']! as Json).keys.toList()..sort(pyStrCompare);
    activities = acts;
  }

  final Json doc;
  late final List<String> activities;
  final Map<String, Plan> _plans = {};

  Json activity(String act) => (doc['activities']! as Json)[act]! as Json;

  List<String> rites(String act) =>
      (activity(act)['rites']! as Json).keys.toList();

  Plan plan(String act, String rite) =>
      _plans.putIfAbsent('$act\u0000$rite', () => Plan(this, act, rite));
}

/// Three-valued evaluation: true, false or null (unknown).
bool? ev(List<Object?> ast, Json facts, Json ctx) {
  final t = ast[0]! as String;
  switch (t) {
    case 'and':
      bool? res = true;
      for (final a in ast[1]! as List<Object?>) {
        final v = ev(a! as List<Object?>, facts, ctx);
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
        final v = ev(a! as List<Object?>, facts, ctx);
        if (v == true) {
          return true;
        }
        if (v == null) {
          res = null;
        }
      }
      return res;
    case 'not':
      final v = ev(ast[1]! as List<Object?>, facts, ctx);
      return v == null ? null : !v;
    case 'in':
      final f = ast[1]! as String;
      final v = (personalFields.contains(f) ? ctx : facts)[f];
      if (v == null) {
        return null;
      }
      return (ast[2]! as List<Object?>).contains(v);
    case 'flag':
      if (ast[1] == 'first') {
        return ctx['first'] as bool?;
      }
      return facts[ast[1]]! as bool;
    case 'yghat':
      if (facts['yoga'] != ast[1]) {
        return false;
      }
      return ltSum(facts['s']! as double, facts['yoga_start']! as double,
          ast[2]! as int, 60);
    case 'yfrac':
      if (facts['yoga'] != ast[1]) {
        return false;
      }
      return ltPart(facts['s']! as double, facts['yoga_start']! as double,
          facts['yoga_end']! as double, ast[2]! as int, ast[3]! as int);
    case 'true':
      return true;
    case 'false':
      return false;
  }
  return null; // cond, undef
}

bool _uses(List<Object?> ast, Set<String> fields) {
  final t = ast[0];
  if (t == 'and' || t == 'or') {
    return (ast[1]! as List<Object?>)
        .any((a) => _uses(a! as List<Object?>, fields));
  }
  if (t == 'not') {
    return _uses(ast[1]! as List<Object?>, fields);
  }
  if (t == 'in' || t == 'flag') {
    return fields.contains(ast[1]);
  }
  return false;
}

int _cmpKey(List<String> a, List<String> b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    final c = pyStrCompare(a[i], b[i]);
    if (c != 0) {
      return c;
    }
  }
  return a.length.compareTo(b.length);
}

/// One clause with its derived attributes.
class Clause {
  Clause(this.j, {required this.general}) {
    id = j['id']! as String;
    effect = j['effect']! as String;
    ast = j['ast']! as List<Object?>;
    work = j['work']! as String;
    final fam = {for (final f in j['families']! as List<Object?>) f! as String}
      ..remove('undefined');
    families = fam;
    personal = fam.any(personalFamilies.contains);
    key = ({for (final f in fam) factorOfFamily[f] ?? f}.toList()
      ..sort(pyStrCompare));
    voter = work + (general ? ' (general rule)' : '');
  }

  final Json j;
  final bool general;
  late final String id;
  late final String effect;
  late final List<Object?> ast;
  late final String work;
  late final Set<String> families;
  late final bool personal;
  late final List<String> key;
  late final String voter;
}

/// The clause plan of one activity and rite.
class Plan {
  Plan(UnifiedData data, this.act, this.rite) {
    final a = data.activity(act);
    final own = <Json>[];
    for (final x in a['clauses']! as List<Object?>) {
      final c = x! as Json;
      final rs = c['rites'] as List<Object?>?;
      if (rs == null || rs.contains(rite)) {
        own.add(c);
      }
    }
    final exempt = <String>{};
    for (final c in own) {
      if (c['effect'] == 'E') {
        final ast = c['ast']! as List<Object?>;
        if (ast.length == 2 && ast[0] == 'flag' && ast[1] == 'masa') {
          exempt.addAll(['masa', 'adhika']);
        } else {
          exempt.add('adhika');
        }
      }
    }
    final allc = [
      for (final c in own) Clause(c, general: false),
      for (final c in data.doc['general']! as List<Object?>)
        Clause(c! as Json, general: true),
    ];
    clauses = {for (final c in allc) c.id: c};
    bool live(Clause c) =>
        c.key.isNotEmpty && !c.families.every(exempt.contains);
    overrides = [
      for (final c in allc)
        if (c.effect == 'O') c
    ];
    supports = [
      for (final c in allc)
        if (c.effect == 'S') c
    ];
    final voting = <Clause>[];
    for (final c in allc) {
      if (!const {'A', 'R', 'F'}.contains(c.effect) || !live(c)) {
        continue;
      }
      if (c.effect == 'A' && c.key.contains('time')) {
        supports.add(c);
        continue;
      }
      voting.add(c);
    }
    final factorsMap = <String, (List<String>, Map<String, List<Clause>>)>{};
    for (final c in voting) {
      final k = c.key.join('\u0000');
      final e =
          factorsMap.putIfAbsent(k, () => (c.key, <String, List<Clause>>{}));
      e.$2.putIfAbsent(c.voter, () => []).add(c);
    }
    factors = [
      for (final e in factorsMap.values)
        (
          e.$1,
          (e.$2.keys.toList()..sort(pyStrCompare))
              .map((w) => (w, e.$2[w]!))
              .toList()
        ),
    ]..sort((x, y) => _cmpKey(x.$1, y.$1));
    ownFactorKeys = {
      for (final c in voting)
        if (!c.general) c.key.join('\u0000')
    };
    dayCount = allc.any((c) => _uses(c.ast, dayCountFields));
  }

  final String act;
  final String rite;
  late final Map<String, Clause> clauses;
  late final List<Clause> overrides;
  late final List<Clause> supports;
  late final List<(List<String>, List<(String, List<Clause>)>)> factors;
  late final Set<String> ownFactorKeys;
  late final bool dayCount;
}

(String?, List<String>) _vote(List<Clause> cs, Json facts, Json ctx) {
  final pos = [
    for (final c in cs)
      if (c.effect != 'F') c
  ];
  final neg = [
    for (final c in cs)
      if (c.effect == 'F') c
  ];
  final negTrue = <String>[];
  final negUnknown = <String>[];
  for (final c in neg) {
    final v = ev(c.ast, facts, ctx);
    if (v == true) {
      negTrue.add(c.id);
    } else if (v == null && c.personal) {
      negUnknown.add(c.id);
    }
  }
  if (negTrue.isNotEmpty) {
    return ('forbid', negTrue);
  }
  if (pos.isNotEmpty) {
    final pt = <String>[];
    final pu = <String>[];
    final rmiss = <String>[];
    final amiss = <String>[];
    for (final c in pos) {
      final v = ev(c.ast, facts, ctx);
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

class _Row {
  _Row(this.key, this.result, this.allow, this.forbid, this.unknown,
      this.unlisted);
  final List<String> key;
  final String result;
  final List<(String, List<String>)> allow;
  final List<(String, List<String>)> forbid;
  final List<(String, List<String>)> unknown;
  final List<(String, List<String>)> unlisted;
}

List<String> _sortedSet(Iterable<String> xs) =>
    (xs.toSet().toList()..sort(pyStrCompare));

/// Evaluate one activity plan at one sky segment.
Json verdict(Plan p, Json facts, Json ctx) {
  final rows = <_Row>[];
  for (final (key, voters) in p.factors) {
    final allow = <(String, List<String>)>[];
    final forbid = <(String, List<String>)>[];
    final unknown = <(String, List<String>)>[];
    final unlisted = <(String, List<String>)>[];
    for (final (work, cs) in voters) {
      final (kind, ids) = _vote(cs, facts, ctx);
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
    } else if (f == 0) {
      result = 'majority';
    } else if (a > f) {
      result = 'majority';
    } else if (a == f) {
      result = 'tie';
    } else {
      result = 'fail';
    }
    if (result == null) {
      continue;
    }
    rows.add(_Row(key, result, allow, forbid, unknown, unlisted));
  }
  Object? override; // true, 'unknown' or null
  for (final c in p.overrides) {
    final v = ev(c.ast, facts, ctx);
    if (v == true) {
      override = true;
    } else if (v == null && override == null) {
      override = c.personal ? 'unknown' : null;
    }
  }
  final conditions = <String>[];
  List<_Row> blocked(List<_Row> rs, bool applyOverride) => [
        for (final r in rs)
          if ((r.result == 'fail' || r.result == 'tie') &&
              !(applyOverride && r.key.every(panchangaFamilies.contains)))
            r,
      ];
  var bad = blocked(rows, override == true);
  if (bad.isNotEmpty && override == 'unknown' && blocked(rows, true).isEmpty) {
    bad = [];
    conditions.add(p.overrides[0].id);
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
      conditions.add([for (final (_, ids) in r.unknown) ...ids].join('|'));
    }
  }
  final own = [
    for (final r in rows)
      if (p.ownFactorKeys.contains(r.key.join('\u0000')) &&
          r.result != 'condition')
        r,
  ];
  var agree = 0;
  var dissent = 0;
  for (final r in own) {
    agree += r.allow.length;
    dissent += r.forbid.length + r.unlisted.length;
  }
  final supports = [
    for (final c in p.supports)
      if (ev(c.ast, facts, ctx) == true) c.id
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
  return {
    'status': status,
    'grade': grade,
    'agree': agree,
    'dissent': dissent,
    'true': _sortedSet([
      for (final r in rows)
        for (final (_, ids) in r.allow) ...ids
    ]),
    'supports': supports,
    'vetoes': _sortedSet([
      for (final r in fails)
        for (final (_, ids) in r.forbid) ...ids
    ]),
    'fail_factors': [for (final r in fails) r.key.join('+')],
    'contested': [for (final r in ties) r.key.join('+')],
    'dissent_ids': _sortedSet([
      for (final r in rows)
        if (r.result == 'majority' || r.result == 'tie')
          for (final (_, ids) in r.forbid) ...ids,
    ]),
    'conditions': conditions,
    'unlisted': [
      for (final r in own)
        if (r.result == 'unlisted') r.key.join('+')
    ],
  };
}
