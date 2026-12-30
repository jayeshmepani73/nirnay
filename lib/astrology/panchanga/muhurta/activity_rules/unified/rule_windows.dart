/// Exact time windows from the supplement unified classifier ([unifiedVerdict]).
///
/// Port of `astrology/panchanga/muhurta/activity_rules/unified/rule_windows.py`.
/// Per activity and rite the range is cut only at the transitions the rite's
/// clauses can see (the elements, sky flags, ghatika and fraction cut points
/// they read), so the classifier runs once per segment boundary; inside a
/// segment every fact it reads is constant and verdicts are memoised on
/// exactly those facts. Neighbouring segments with the same outcome merge
/// into `[start, end)` windows (Julian days, UT).
library;

import 'dart:convert';

import '../../../../core/py_compat.dart' show pyStrCompare;
import 'rule_classifier.dart';
import 'exact.dart';
import 'sky.dart';
import 'windows.dart' show factsAt, fmtLocal, kindsOfField, nakNames, signNames;

export 'windows.dart' show fmtLocal;

const Map<String, int> ruleStatusRank = {
  'doable': 0,
  'variant': 1,
  'contested': 2,
  'not_now': 3,
  'variant_unenumerated': 4,
};
int ruleGradeRank(Object? g) => const {'A': 0, 'B': 1, 'C': 2}[g] ?? 3;

final Map<String, Set<String>> kinds8 = {
  ...kindsOfField,
  'sunn': {'sun_nak'},
  'moon': {'pada'},
  'jupnav': {'jup_pada'},
  'jupnavidx': {'jup_pada'},
  'jupq': {'jup_pada'},
  'civil': {'sun_events'},
};
const Set<String> _exactFactKeys = {
  's', 'yoga_start', 'yoga_end', 'tithi_start', 'day_start', 'day_end', //
  'next_day_start', 'nak_start', 'nak_end',
};
const Set<String> _fracNodes = {'dfrac', 'dpart', 'nfrac'};

/// UC facts plus the supplement sky fields (note 48).
Json ruleFacts(Sky sky, double s, String masaSystem) {
  final f = factsAt(sky, s, masaSystem);
  f['sunn'] = nakNames[Sky.at(sky.sunNak, s)];
  f['moon'] = signNames[Sky.at(sky.pada, s) ~/ 9];
  final jp = Sky.at(sky.jupPada, s);
  f['jupnav'] = signNames[jp % 12];
  f['jupnavidx'] = '${signNames[jp ~/ 9]}:${jp % 9 + 1}';
  f['jupq'] = '${nakNames[jp ~/ 4]}:${jp % 4 + 1}';
  f['tithi_start'] = sky.tithi[Sky.index(sky.tithi, s)].$1;
  // RULES: the sunrise-day and the nakshatra span holding s
  final (r, st, nx, _) = sky.dayOf(s);
  f['day_start'] = r;
  f['day_end'] = st;
  f['next_day_start'] = nx;
  final ns = sky.nakSpan(s);
  if (ns != null) {
    f['nak_start'] = ns.$1;
    f['nak_end'] = ns.$2;
  }
  return f;
}

/// What one plan reads from the sky: fields, exact atoms, cut kinds.
class PlanScan {
  PlanScan(RulePlan p) {
    final fields = <String>{};
    final atoms = <String, List<Object?>>{};
    final yg = <int>{};
    final yfr = <(int, int)>{};
    final tg = <int>{};
    final frac = <String, List<Object>>{};

    void walk(Object? node) {
      if (node == null) {
        return;
      }
      final a = node is String ? <Object?>[node] : node as List<Object?>;
      final t = a[0];
      if (t == 'and' || t == 'or') {
        for (final x in a[1]! as List<Object?>) {
          walk(x);
        }
      } else if (t == 'not') {
        walk(a[1]);
      } else if (t == 'switch') {
        walk(a[2]);
        walk(a[3]);
      } else if (t == 'in' || t == 'cmp' || t == 'par' || t == 'flag') {
        fields.add(a[1]! as String);
      } else if (t == 'dc') {
        fields.add('civil');
      } else if (t == 'janma') {
        if (a[1] != 'day') {
          fields.add(janmaPairs[a[1]]!.$2);
        }
      } else if (t == 'sunoff') {
        fields.addAll(const ['nak', 'sunn']);
      } else if (t == 'yghat') {
        fields.add('yoga');
        yg.add(a[2]! as int);
        atoms['yghat\u0001${a[1]}\u0001${a[2]}'] = ['yghat', a[1], a[2]];
      } else if (t == 'yfrac') {
        fields.add('yoga');
        yfr.add((a[2]! as int, a[3]! as int));
        atoms['yfrac\u0001${a[1]}\u0001${a[2]}\u0001${a[3]}'] = [
          'yfrac',
          a[1],
          a[2],
          a[3],
        ];
      } else if (t == 'tghat') {
        tg.add(a[1]! as int);
        atoms['tghat\u0001${a[1]}'] = ['tghat', a[1]];
      } else if (_fracNodes.contains(t)) {
        atoms[a.join('\u0001')] = a;
        if (t == 'nfrac') {
          fields.add('nak');
          frac['nfrac\u0001${a[1]}\u0001${a[2]}\u0001${a[3]}'] = [
            'nfrac',
            nakNames.indexOf(a[1]! as String),
            a[2]!,
            a[3]!,
          ];
        } else {
          frac[a.join('\u0001')] = [for (final x in a) x!];
        }
      } else if (t == 'moonhouse') {
        fields.addAll(const ['moon', 'lagna']);
      } else if (t == 'joff') {
        fields.add(a[1] == 'rashi' ? 'moon' : 'nak');
      }
    }

    for (final c in p.allc) {
      for (final x in c.asts) {
        walk(x);
      }
    }
    if (fields.any(eventOfUc.containsKey)) {
      fields.add('civil');
    }
    final k = <String>{'karana', 'yoga'};
    for (final f in fields) {
      k.addAll(kinds8[f] ?? const {});
    }
    if (yg.isNotEmpty || yfr.isNotEmpty) {
      k.add('yoga_parts');
    }
    if (tg.isNotEmpty) {
      k.add('tithi_parts');
    }
    kinds = k;
    yghat = yg.toList()..sort();
    yfrac = yfr.toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    tghat = tg.toList()..sort();
    this.frac = frac.values.toList();
    if (frac.isNotEmpty) {
      k.add('sun_events');
    }
    this.fields = [
      for (final f in fields)
        if (!_exactFactKeys.contains(f)) f,
    ]..sort(pyStrCompare);
    this.atoms = atoms.values.toList();
  }

  late final Set<String> kinds;
  late final List<int> yghat;
  late final List<(int, int)> yfrac;
  late final List<int> tghat;
  late final List<List<Object>> frac;
  late final List<String> fields;
  late final List<List<Object?>> atoms;

  static final RuleEnv _env = RuleEnv(const {}, null, null, RuleCfg());

  String memoKey(Json f) => [
        for (final x in fields) '${f[x]}',
        for (final a in atoms) '${evalRule(a, f, _env)}',
      ].join('\u0001');
}

/// One window: `[start, end)` Julian days (UT) with its outcome.
class RuleWindow {
  RuleWindow(this.start, this.end, Json v, this.rite)
      : status = v['status']! as String,
        grade = v['grade'] as String?,
        conditions = _strs(v['conditions']),
        notes = _strs(v['notes']),
        variantStatuses = _strs(v['variant_statuses']),
        decidingDimensions = _strs(v['deciding_dimensions']),
        trueIds = _strs(v['true']),
        vetoes = _strs(v['vetoes']),
        contested = _strs(v['contested']),
        failFactors = _strs(v['fail_factors']),
        supports = _strs(v['supports']),
        defaultSupport = _strs(v['default_support']),
        exempt = _strs(v['exempt']),
        suspended = _strs(v['suspended']),
        score = ((v['agree'] ?? 0) as int, (v['dissent'] ?? 0) as int);

  final double start;
  double end;
  final String status;
  final String? grade;
  final List<String> conditions;
  final List<String> notes;
  final List<String> variantStatuses;
  final List<String> decidingDimensions;
  List<String> trueIds;
  final List<String> vetoes;
  final List<String> contested;
  final List<String> failFactors;
  final List<String> supports;
  final List<String> defaultSupport;
  final List<String> exempt;
  final List<String> suspended;
  final String rite;
  (int, int) score;

  Json toJson() => {
        'start': start,
        'end': end,
        'status': status,
        'grade': grade,
        'conditions': conditions,
        'notes': notes,
        'variant_statuses': variantStatuses,
        'deciding_dimensions': decidingDimensions,
        'true': trueIds,
        'vetoes': vetoes,
        'contested': contested,
        'fail_factors': failFactors,
        'supports': supports,
        'default_support': defaultSupport,
        'exempt': exempt,
        'suspended': suspended,
        'rite': rite,
        'support': [score.$1, score.$2],
      };
}

List<String> _strs(Object? v) =>
    [for (final x in (v as List<Object?>?) ?? const []) x! as String];

String _key(Json v) => [
      v['status'],
      v['grade'],
      ..._strs(v['conditions']),
      '\u0002',
      ..._strs(v['variant_statuses']),
      '\u0002',
      ..._strs(v['deciding_dimensions']),
    ].join('\u0001');

bool _ratioLt((int, int) a, (int, int) b) =>
    a.$1 * (b.$1 + b.$2) < b.$1 * (a.$1 + a.$2);

List<T> _stableSort<T>(List<T> xs, int Function(T, T) cmp) {
  final idx = List<int>.generate(xs.length, (i) => i);
  idx.sort((a, b) {
    final c = cmp(xs[a], xs[b]);
    return c != 0 ? c : a.compareTo(b);
  });
  return [for (final i in idx) xs[i]];
}

class RuleScanner {
  RuleScanner(this.data, this.sky,
      {this.masaSystem = 'amanta', Json? ctx, RuleCfg? cfg})
      : ctx = ctx ?? const {},
        cfg = cfg ?? RuleCfg();

  final UnifiedRules data;
  final Sky sky;
  final String masaSystem;
  final Json ctx;
  final RuleCfg cfg;
  final Map<double, Json> _facts = {};
  final Map<RulePlan, PlanScan> _scans = Map.identity();
  final Map<RulePlan, List<double>> _cuts = Map.identity();
  int evaluations = 0;

  Json facts(double s) =>
      _facts.putIfAbsent(s, () => ruleFacts(sky, s, masaSystem));

  RulePlan plan(String act, String rite) => data.plan(act, rite,
      ext: cfg.includeExtended, supp: cfg.includeSupplement);

  static final Expando<PlanScan> _sharedScans = Expando<PlanScan>();

  PlanScan scanOf(RulePlan p) =>
      _scans.putIfAbsent(p, () => _sharedScans[p] ??= PlanScan(p));

  List<double> cuts(PlanScan ps, RulePlan p) => _cuts.putIfAbsent(p, () {
        final cache = sky.cutsCache;
        final key = jsonEncode([
          ps.kinds.toList()..sort(),
          ps.yghat,
          [
            for (final (a, b) in ps.yfrac) [a, b]
          ],
          ps.tghat,
          ps.frac,
        ]);
        final hit = cache.putIfAbsent(
            key,
            () => [
                  sky.startJd,
                  ...sky.boundaries(ps.kinds,
                      yghat: ps.yghat,
                      yfrac: ps.yfrac,
                      tghat: ps.tghat,
                      frac: ps.frac),
                  sky.endJd,
                ]);
        return List<double>.of(hit);
      });

  List<RuleWindow> windows(String act, String rite) {
    final p = plan(act, rite);
    final ps = scanOf(p);
    final cs = cuts(ps, p);
    final memo = <String, Json>{};
    final out = <RuleWindow>[];
    final keys = <String>[];
    for (var i = 0; i < cs.length - 1; i++) {
      final a = cs[i];
      final b = cs[i + 1];
      final f = facts(a);
      final mk = ps.memoKey(f);
      var v = memo[mk];
      if (v == null) {
        v = verdictOfPlan(p, f, ctx, cfg);
        evaluations++;
        memo[mk] = v;
      }
      final k = _key(v);
      final sc = ((v['agree'] ?? 0) as int, (v['dissent'] ?? 0) as int);
      if (out.isNotEmpty && keys.last == k && out.last.end == a) {
        final w = out.last
          ..end = b
          ..trueIds = ({...out.last.trueIds, ..._strs(v['true'])}.toList()
            ..sort(pyStrCompare));
        if (_ratioLt(sc, w.score)) {
          w.score = sc;
        }
        for (final x in _strs(v['vetoes'])) {
          if (!w.vetoes.contains(x)) {
            w.vetoes.add(x);
          }
        }
        for (final x in _strs(v['contested'])) {
          if (!w.contested.contains(x)) {
            w.contested.add(x);
          }
        }
        continue;
      }
      out.add(RuleWindow(a, b, v, rite));
      keys.add(k);
    }
    return out;
  }

  List<RuleWindow> activity(String act) {
    final res = <RuleWindow>[];
    for (final rite in data.rites(act)) {
      res.addAll(windows(act, rite));
    }
    return _stableSort(res, (x, y) {
      var c = x.start.compareTo(y.start);
      if (c != 0) return c;
      c = ruleStatusRank[x.status]!.compareTo(ruleStatusRank[y.status]!);
      if (c != 0) return c;
      c = ruleGradeRank(x.grade).compareTo(ruleGradeRank(y.grade));
      if (c != 0) return c;
      return pyStrCompare(x.rite, y.rite);
    });
  }

  /// Best verdict over rites for the instant [jd].
  Json at(String act, double jd) {
    Json? best;
    for (final rite in data.rites(act)) {
      final p = plan(act, rite);
      final cs = cuts(scanOf(p), p);
      var lo = 0;
      var hi = cs.length - 1;
      while (lo < hi) {
        final mid = (lo + hi) ~/ 2;
        if (cs[mid] <= jd) {
          lo = mid + 1;
        } else {
          hi = mid;
        }
      }
      final f = facts(cs[lo - 1]);
      final v = {...verdictOfPlan(p, f, ctx, cfg), 'rite': rite};
      if (best == null || _rankLt(v, best)) {
        best = v;
      }
    }
    return best!;
  }
}

List<int> _rank(Json v) => [
      ruleStatusRank[v['status']]!,
      ruleGradeRank(v['grade']),
      _strs(v['conditions']).length,
      -_strs(v['true']).length,
    ];

bool _rankLt(Json a, Json b) {
  final x = _rank(a);
  final y = _rank(b);
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) {
      return x[i] < y[i];
    }
  }
  return false;
}

/// Doable windows: unconditional first, then grade, exact support share,
/// length and start.
List<RuleWindow> bestUpcomingRule(List<RuleWindow> windows, [int limit = 5]) {
  final ok = [
    for (final w in windows)
      if (w.status == 'doable') w,
  ];
  final sorted = _stableSort(ok, (a, b) {
    final ca = a.conditions.isNotEmpty ? 1 : 0;
    final cb = b.conditions.isNotEmpty ? 1 : 0;
    if (ca != cb) return ca.compareTo(cb);
    final g = ruleGradeRank(a.grade).compareTo(ruleGradeRank(b.grade));
    if (g != 0) return g;
    final s = shareCompare(b.score, a.score);
    if (s != 0) return s;
    final l = (-(a.end - a.start)).compareTo(-(b.end - b.start));
    if (l != 0) return l;
    return a.start.compareTo(b.start);
  });
  return sorted.take(limit).toList();
}

String fmtLocalRule(Sky sky, double jd) => fmtLocal(sky, jd);
