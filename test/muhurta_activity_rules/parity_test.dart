// Python -> Dart parity of the muhurta activity-rule engine.
//
// Goldens: tool/muhurta_activity_rules/gen_parity_goldens.py (the Python
// engine's json.dumps(evaluate(...)) sha256 for the e2e cases and a sweep of
// instants x 59 activities x caller facts / config choices). Every Dart
// verdict JSON (pyJsonDumps, evidence included) must be byte-identical.
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_json.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/activity_rules.dart';

import 'support.dart';

typedef J = Map<String, Object?>;

void main() {
  ensureSpec();
  final golden = loadGz('test/fixtures/muhurta_activity_rules/'
      'parity_goldens.json.gz')! as J;
  final instants = {
    for (final i in golden['instants']! as List<Object?>)
      (i! as J)['id']! as String: i as J,
  };
  final cases = (golden['cases']! as List<Object?>).cast<J>();
  final byInstant = <String, List<J>>{};
  for (final c in cases) {
    byInstant.putIfAbsent(c['instant']! as String, () => []).add(c);
  }
  var matched = 0;
  var bytes = 0;

  test('spec version', () {
    expect(golden['spec_version'], specVersion);
  });

  for (final e in byInstant.entries) {
    test('verdicts ${e.key} (${e.value.length} cases)', () {
      final pf = (instants[e.key]!['panchang']! as J)['facts']! as J;
      final bad = <String>[];
      for (final c in e.value) {
        final facts = <String, Object?>{...pf, ...c['caller_facts']! as J};
        final cfg = buildConfig(
          switches: (c['switches']! as J).cast<String, bool>(),
          traditionSelection:
              (c['tradition_selection']! as J).cast<String, String>(),
        );
        final res = evaluate(c['activity']! as String, facts, config: cfg);
        final out = utf8.encode(pyJsonDumps(res));
        final digest = sha256.convert(out).toString();
        if (digest != c['sha256'] || out.length != c['length']) {
          bad.add('${c['activity']} ${res['status']} vs ${c['status']}');
        } else {
          matched++;
          bytes += out.length;
        }
      }
      expect(bad, isEmpty);
    });
  }

  tearDownAll(() {
    // ignore: avoid_print
    print('parity: $matched / ${cases.length} verdict JSON byte-identical '
        '($bytes bytes, ${byInstant.length} instants)');
  });
}
