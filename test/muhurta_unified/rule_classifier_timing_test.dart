// Timing of a 7-day all-activities RULES scan (Bhuj), extended list on
// (the default) and off; prints the numbers, vivah separately.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/sky.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_windows.dart';

import '../astrology/parity_support.dart' show ensureJme;

void main() {
  final hasKernel = ensureJme();
  test('7-day scan timing', () {
    final data = UnifiedRules(
        File('assets/muhurta_unified/muhurta_activity_rules.json')
            .readAsStringSync());
    for (var round = 0; round < 2; round++) {
      for (final ext in [true, false]) {
        final t0 = Stopwatch()..start();
        final sky = Sky(
          latitude: 23.2472446,
          longitude: 69.668339,
          timezone: 'Asia/Kolkata',
          startDate: (2026, 11, 27),
          days: 7,
          month: defaultMonthFn(),
        );
        final tSky = t0.elapsedMilliseconds;
        final sc = RuleScanner(data, sky, cfg: RuleCfg(includeExtended: ext));
        var n = 0;
        var vivah = 0;
        final per = <String, int>{};
        for (final a in data.activities) {
          final t = Stopwatch()..start();
          final e0 = sc.evaluations;
          n += sc.activity(a).length;
          per['$a(${sc.evaluations - e0})'] = t.elapsedMilliseconds;
          if (a == 'vivah') {
            vivah = t.elapsedMilliseconds;
          }
        }
        final top = per.entries.toList()
          ..sort((x, y) => y.value.compareTo(x.value));
        // ignore: avoid_print
        print(top.take(8).map((e) => '${e.key}=${e.value}').join(' '));
        // ignore: avoid_print
        print('round $round extended=$ext: sky ${tSky}ms classify '
            '${t0.elapsedMilliseconds - tSky}ms (vivah ${vivah}ms) total '
            '${t0.elapsedMilliseconds}ms windows $n evaluations '
            '${sc.evaluations}');
        expect(n, greaterThan(0));
      }
    }
  }, skip: hasKernel ? false : 'de440.bsp kernel not available');
}
