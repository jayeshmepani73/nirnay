// The spec's 2,157 conformance fixtures, replayed on the Dart engine.
//
// tool/muhurta_activity_rules/gen_conformance_calls.py runs the fixture
// synthesis of the research validate.py (as ported to the astrology repo)
// and records every engine call each fixture makes with the sha256 of the
// Python result. Here every call is made again on the Dart engine and must
// give a byte-identical result; then each fixture's own pass rule (`fx` in
// validate.py) is applied to the Dart value it judged.
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/activity_rules.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/py_values.dart';

import 'support.dart';

const _params = <String, List<String>>{
  'certificate': ['prof', 'flags'],
  'compare_candidates': ['activity', 'candidates', 'cfg'],
  'derive': ['facts', 'reading'],
  'elapsed_days': ['facts', 'd'],
  'ev': ['n', 'f'],
  'evaluate_activity': ['activity', 'facts', 'cfg'],
  'evaluate_combination': [
    'prof',
    'facts',
    'cfg',
    'disabled',
    'alts',
    'edge_option',
    'reading',
  ],
  'evaluate_profile': ['pid', 'facts', 'cfg'],
  'evaluate_rule': ['rid', 'facts', 'alternative', 'flags', 'reading'],
  'factor_status': ['activity', 'factor'],
  'fields_in': ['n', 'acc'],
  'gating_ids': ['prof', 'flags'],
  'is_dual': ['rid'],
  'parse_civil_date': ['v'],
  'rec_role_state': ['rid', 'flags'],
  'record_status': ['rid'],
  'resolve_griha_subtype': ['term'],
  'result': ['status', 'reason', 'valid', 'value', 'rejected'],
  'select_profiles': ['activity', 'cfg'],
  'specialize': ['n', 'flags'],
  'switch_key': ['flags'],
  'to_exact': ['v'],
  'validate_config': ['cfg'],
  'validate_facts': ['facts'],
  'variant_dimensions': ['prof', 'cfg'],
};

const _absent = Object();

Object? _invoke(String fn, List<Object?> args, Map<String, Object?> kwargs) {
  final names = _params[fn]!;
  final p = <Object?>[for (final _ in names) _absent];
  for (var i = 0; i < args.length; i++) {
    p[i] = args[i];
  }
  final extra = <String, Object?>{};
  for (final e in kwargs.entries) {
    final i = names.indexOf(e.key);
    if (i < 0) {
      extra[e.key] = e.value;
    } else {
      p[i] = e.value;
    }
  }
  Object? a(int i, [Object? dflt]) => identical(p[i], _absent) ? dflt : p[i];
  return switch (fn) {
    'certificate' => certificate(a(0), a(1)),
    'compare_candidates' => compareCandidates(a(0), a(1), a(2)),
    'derive' => derive(a(0), a(1)),
    'elapsed_days' => elapsedDays(a(0), a(1)),
    'ev' => ev(a(0), a(1)),
    'evaluate_activity' => evaluateActivity(a(0), a(1), a(2)),
    'evaluate_combination' => evaluateCombination(
        a(0),
        a(1),
        a(2),
        a(3)! as Set<Object?>,
        (a(4)! as Map).cast<Object?, Object?>(),
        a(5),
        a(6),
      ),
    'evaluate_profile' => evaluateProfile(a(0), a(1), a(2)),
    'evaluate_rule' => evaluateRule(a(0), a(1), a(2), a(3), a(4)),
    'factor_status' => factorStatus(a(0), a(1)),
    'fields_in' => fieldsIn(a(0), a(1) as Set<Object?>?),
    'gating_ids' => gatingIds(a(0), a(1)),
    'is_dual' => isDual(a(0)),
    'parse_civil_date' => parseCivilDate(a(0)),
    'rec_role_state' => recRoleState(a(0), a(1)),
    'record_status' => recordStatus(a(0)),
    'resolve_griha_subtype' => resolveGrihaSubtype(a(0)),
    'result' => result(
        a(0)! as String,
        a(1)! as String,
        valid: a(2, true)! as bool,
        value: a(3),
        rejected: a(4) as List<Object?>?,
        extra: extra,
      ),
    'select_profiles' => selectProfiles(a(0), a(1)),
    'specialize' => specialize(a(0), a(1)),
    'switch_key' => switchKey(a(0)),
    'to_exact' => toExact(a(0)),
    'validate_config' => validateConfig(a(0)),
    'validate_facts' => validateFacts(a(0)),
    'variant_dimensions' => variantDimensions(a(0), a(1)),
    _ => throw ArgumentError(fn),
  };
}

/// Applies a recorded state patch (spec-table entries a fixture swapped for
/// a synthetic copy); returns the undo.
void Function() _patch(Map<String, Object?>? st) {
  if (st == null) {
    return () {};
  }
  final undo = <void Function()>[];
  void swap(Map<String, Object?> table, String id, Object? value) {
    final had = table.containsKey(id);
    final old = table[id];
    table[id] = value;
    undo.add(() => had ? table[id] = old : table.remove(id));
  }

  for (final e in ((st['REC'] as Map?) ?? const {}).entries) {
    swap(rec, e.key as String, dec(e.value));
  }
  for (final e in ((st['PROFILES'] as Map?) ?? const {}).entries) {
    swap(profiles, e.key as String, dec(e.value));
  }
  for (final e in ((st['PROFILE_KEYS'] as Map?) ?? const {}).entries) {
    final id = e.key as String;
    final cur = profiles[id]! as Map<String, Object?>;
    swap(profiles, id, {...cur, ...dec(e.value)! as Map<String, Object?>});
  }
  return () {
    for (final u in undo.reversed) {
      u();
    }
  };
}

void main() {
  ensureSpec();
  final data =
      loadGz('test/fixtures/muhurta_activity_rules/conformance_calls.json.gz')!
          as Map<String, Object?>;
  final calls = data['calls']! as List<Object?>;
  final fixtures = data['fixtures']! as List<Object?>;
  final results = List<Object?>.filled(calls.length, null);
  final shaOk = List<bool>.filled(calls.length, false);
  final why = List<String>.filled(calls.length, '');

  setUpAll(() {
    for (var i = 0; i < calls.length; i++) {
      final c = calls[i]! as Map<String, Object?>;
      final undo = _patch(c['state_patch'] as Map<String, Object?>?);
      try {
        final r = _invoke(
          c['fn']! as String,
          dec(c['args'])! as List<Object?>,
          dec(c['kwargs'])! as Map<String, Object?>,
        );
        results[i] = r;
        shaOk[i] = c['raises'] == null && canonSha(r) == c['sha256'];
        if (!shaOk[i]) {
          why[i] = '${c['fn']} -> ${canon(r)}';
        }
      } on Object catch (e) {
        shaOk[i] = c['raises'] != null && '$e'.startsWith('${c['raises']}:');
        if (!shaOk[i]) {
          why[i] = '${c['fn']} raised $e (python: ${c['raises']})';
        }
      } finally {
        undo();
      }
    }
  });

  test('spec version and validate.py match the vendored spec', () {
    expect(data['spec_version'], specVersion);
    expect(data['validate_py_sha256'], manifest['validate_py_sha256']);
    expect(fixtures, hasLength(2157));
  });

  test('every recorded engine call is byte-identical in Dart', () {
    final bad = [
      for (var i = 0; i < calls.length; i++)
        if (!shaOk[i]) '#$i ${why[i]}',
    ];
    expect(bad.take(5).toList(), isEmpty, reason: '${bad.length} differ');
    expect(calls, hasLength(46149));
  });

  for (var i = 0; i < fixtures.length; i++) {
    final f = fixtures[i]! as Map<String, Object?>;
    test('fixture ${i + 1}: ${f['category']}: ${f['name']}', () {
      expect(f['python_ok'], isTrue);
      for (final c in (f['calls']! as List<Object?>).cast<int>()) {
        expect(shaOk[c], isTrue, reason: why[c]);
      }
      final gc = f['got_call'] as int?;
      if (gc == null) {
        // judged on a value the fixture code derived from the calls above
        return;
      }
      final got = results[gc]! as Map;
      final st = got.containsKey('status') ? got['status'] : got['outcome'];
      final ok = pyEq(st, f['expect_status']) &&
          (f['expect_reason'] == null ||
              pyEq(got['reason'], f['expect_reason']));
      expect(ok, isTrue, reason: 'got $st ${got['reason']}');
    });
  }
}
