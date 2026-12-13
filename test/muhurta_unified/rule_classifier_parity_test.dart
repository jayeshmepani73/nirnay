// Python -> Dart parity of the supplement unified classifier (RULES-1.0.0) and
// its window scanner (tool/muhurta_unified/gen_supplement_goldens.py).
//
// Per scenario (place x dates x month system x caller facts x settings) the
// supplement sky timelines, every window of the 59 activities with local start /
// end, the verdicts at sample instants and the best upcoming windows must
// equal the Python output byte for byte.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_json.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/sky.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_windows.dart';

import '../astrology/parity_support.dart' show ensureJme;

typedef J = Map<String, Object?>;

Object? loadGz(String path) =>
    jsonDecode(utf8.decode(gzip.decode(File(path).readAsBytesSync())));

(int, int, int) _ymd(Object? v) {
  final l = v! as List<Object?>;
  return (l[0]! as int, l[1]! as int, l[2]! as int);
}

/// Caller facts from the golden JSON (events as civil dates).
J ctxOf(J raw) => {
      for (final e in raw.entries)
        e.key: e.key == 'events'
            ? {
                for (final ev in (e.value! as J).entries)
                  ev.key: _ymd(ev.value),
              }
            : e.value,
    };

RuleCfg cfgOf(J raw) => RuleCfg(
      switches: {
        for (final e in ((raw['switches'] as J?) ?? const {}).entries)
          e.key: e.value! as bool,
      },
      includeExtended: raw['include_extended_list_texts'] != false,
      variantSelection: {
        for (final e in ((raw['variant_selection'] as J?) ?? const {}).entries)
          e.key: e.value! as String,
      },
    );

void main() {
  final golden =
      loadGz('test/fixtures/muhurta_unified/supplement_goldens.json.gz')! as J;
  final data = UnifiedRules(
    File('assets/muhurta_unified/muhurta_activity_rules.json')
        .readAsStringSync(),
  );
  final hasKernel = ensureJme();
  final scenarios = (golden['scenarios']! as List<Object?>).cast<J>();
  var skyOk = 0;
  var windowsOk = 0;
  var windowsTotal = 0;
  var activitiesOk = 0;
  var instantsOk = 0;
  var bestOk = 0;

  test('classifier version', () {
    expect(data.version, golden['version']);
    expect(data.activities.length, 59);
  });

  for (final sc in scenarios) {
    final loc = sc['location']! as J;
    final name = '${sc['place']} ${sc['start_date']} +${sc['days']} '
        '${sc['masa_system']} ctx=${(sc['ctx']! as J).length} '
        'cfg=${(sc['cfg']! as J).length}';
    late Sky sky;
    late RuleScanner scanner;
    setUpAll(() {
      if (!hasKernel) {
        return;
      }
      sky = Sky(
        latitude: (loc['latitude']! as num).toDouble(),
        longitude: (loc['longitude']! as num).toDouble(),
        timezone: loc['timezone']! as String,
        startDate: _ymd(sc['start_date']),
        days: sc['days']! as int,
        month: defaultMonthFn(),
      );
      scanner = RuleScanner(
        data,
        sky,
        masaSystem: sc['masa_system']! as String,
        ctx: ctxOf(sc['ctx']! as J),
        cfg: cfgOf(sc['cfg']! as J),
      );
    });

    test('supplement sky $name', () {
      final g = sc['sky']! as J;
      expect(
          pyJsonDumps([
            for (final (a, b) in sky.sunNak) [a, b],
          ]),
          pyJsonDumps(g['sun_nak']));
      expect(
          pyJsonDumps([
            for (final (a, b) in sky.jupPada) [a, b],
          ]),
          pyJsonDumps(g['jup_pada']));
      skyOk++;
    }, skip: hasKernel ? false : 'de440.bsp kernel not available');

    test('supplement windows $name', () {
      final acts = sc['activities']! as J;
      for (final act in data.activities) {
        final g = acts[act]! as J;
        final ws = scanner.activity(act);
        final dj = [
          for (final w in ws)
            {
              ...w.toJson(),
              'start_local': fmtLocal(sky, w.start),
              'end_local': fmtLocal(sky, w.end),
            },
        ];
        final gw = g['windows']! as List<Object?>;
        windowsTotal += gw.length;
        expect(pyJsonDumps(dj), pyJsonDumps(gw), reason: act);
        windowsOk += gw.length;
        final best = [
          for (final w in bestUpcomingRule(ws)) [w.start, w.rite],
        ];
        expect(pyJsonDumps(best), pyJsonDumps(g['best']), reason: '$act best');
        bestOk++;
        final at = [
          for (var k = 1; k < 4; k++) scanner.at(act, sky.startJd + k * 0.37),
        ];
        expect(pyJsonDumps(at), pyJsonDumps(g['at']), reason: '$act at');
        instantsOk += 3;
        activitiesOk++;
      }
    }, skip: hasKernel ? false : 'de440.bsp kernel not available');
  }

  tearDownAll(() {
    // ignore: avoid_print
    print('supplement parity: sky $skyOk / ${scenarios.length} scenarios, '
        'activities $activitiesOk, windows $windowsOk / $windowsTotal, '
        'best lists $bestOk, instants $instantsOk identical');
  });
}
