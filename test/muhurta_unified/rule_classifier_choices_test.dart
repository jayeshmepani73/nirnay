// "Your details" and "where the texts differ" settle supplement results:
// a chosen reading turns "depends on the text" into windows, and a
// personal fact given drops the condition it answers.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/sky.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_windows.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/unified_worker.dart'
    show ctxOf, listedWindow;

import '../astrology/parity_support.dart' show ensureJme;

void main() {
  final hasKernel = ensureJme();
  late UnifiedRules data;
  late Map<String, Object?> doc;
  late Sky sky;
  setUpAll(() {
    if (!hasKernel) {
      return;
    }
    final text = File('assets/muhurta_unified/muhurta_activity_rules.json')
        .readAsStringSync();
    data = UnifiedRules(text);
    doc = jsonDecode(text) as Map<String, Object?>;
    sky = Sky(
      latitude: 23.2472446,
      longitude: 69.668339,
      timezone: 'Asia/Kolkata',
      startDate: (2026, 11, 27),
      days: 3,
      month: defaultMonthFn(),
    );
  });

  test('a chosen reading settles "depends on the text"', () {
    final all = RuleScanner(data, sky).activity('vivah');
    expect(all.where((w) => w.status == 'variant'), isNotEmpty);
    final groups = [
      for (final g in (doc['groups']! as List).cast<Map<String, Object?>>())
        if ((g['activity_ids']! as List).contains('vivah')) g,
    ];
    expect(groups, isNotEmpty);
    final sel = <String, String>{
      for (final g in groups)
        '${g['id']}': '${((g['options']! as List).last as Map)['id']}',
    };
    final chosen = RuleScanner(data, sky, cfg: RuleCfg(variantSelection: sel))
        .activity('vivah');
    expect(chosen.where((w) => w.status.startsWith('variant')), isEmpty);
    expect(chosen.where(listedWindow), isNotEmpty);
  }, skip: hasKernel ? false : 'de440.bsp kernel not available');

  test('facts given drop the conditions they answer', () {
    final info = doc['caller_field_info']! as Map<String, Object?>;
    final fields = doc['activity_fields']! as Map<String, Object?>;
    var checked = 0;
    for (final act in ['keshanta', 'dviragamana', 'cradling', 'vastu_shanti']) {
      final none = RuleScanner(data, sky, ctx: ctxOf(const {}, null))
          .activity(act)
          .where((w) => w.status == 'doable' && w.conditions.isNotEmpty)
          .length;
      if (none == 0) {
        continue;
      }
      checked++;
      // Every detail this activity reads, given some value.
      final details = <String, Object?>{
        for (final f in ((fields[act]! as Map)['core']! as List).cast<String>())
          f: switch ((info[f]! as Map)['kind']) {
            'bool' => false,
            'int' => (info[f]! as Map)['min'] ?? 1,
            'choice' => ((info[f]! as Map)['options']! as Map).keys.first,
            _ => '2026-11-01',
          },
      };
      final given =
          RuleScanner(data, sky, ctx: ctxOf(details, null)).activity(act);
      final left = given
          .where((w) => w.status == 'doable' && w.conditions.isNotEmpty)
          .map((w) => w.conditions.join(','))
          .toSet();
      expect(left, isEmpty, reason: '$act $left');
    }
    expect(checked, greaterThan(0));
    // Legacy entries still count where the details leave them out.
    final legacy = ctxOf(const {}, const {
      'pregnancy.month_ordinal': 6,
      'travel.direction': 'east',
      'birth.civil_date': '2026-11-20',
    });
    expect(legacy['pm'], 6);
    expect(legacy['dir'], 'east');
    expect((legacy['events']! as Map).containsKey('birth'), isTrue);
  }, skip: hasKernel ? false : 'de440.bsp kernel not available');
}
