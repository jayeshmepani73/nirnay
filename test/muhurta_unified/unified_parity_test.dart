// Python -> Dart parity of the unified muhurta classifier and the exact
// window scanner (tool/muhurta_unified/gen_unified_goldens.py).
//
// Per scenario (place x dates x month system x personal facts) the Dart sky
// timelines (every transition instant), every window of the 59 activities
// with local start / end, the verdicts at sample instants and the best
// upcoming windows must equal the Python output byte for byte.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_json.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/classifier.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/sky.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/windows.dart';

import '../astrology/parity_support.dart' show ensureJme;

typedef J = Map<String, Object?>;

Object? loadGz(String path) =>
    jsonDecode(utf8.decode(gzip.decode(File(path).readAsBytesSync())));

Ymd? _ymd(Object? v) {
  if (v == null) {
    return null;
  }
  final l = v as List<Object?>;
  return (l[0]! as int, l[1]! as int, l[2]! as int);
}

List<List<Object?>> _tl<T>(List<(double, T)> tl) => [
      for (final (a, b) in tl) [a, b],
    ];

void main() {
  final golden =
      loadGz('test/fixtures/muhurta_unified/unified_goldens.json.gz')! as J;
  final data = UnifiedData(
    File('assets/muhurta_unified/unified_classifier.json').readAsStringSync(),
  );
  final hasKernel = ensureJme();
  final scenarios = (golden['scenarios']! as List<Object?>).cast<J>();
  var skyOk = 0;
  var windowsOk = 0;
  var windowsTotal = 0;
  var activitiesOk = 0;
  var instantsOk = 0;

  test('classifier version', () {
    expect(data.doc['version'], golden['version']);
    expect(data.activities.length, 59);
  });

  for (final sc in scenarios) {
    final loc = sc['location']! as J;
    final pers = sc['personal']! as J;
    final name = '${sc['place']} ${sc['start_date']} +${sc['days']} '
        '${pers.isEmpty ? '' : 'personal'}';
    late Sky sky;
    late Scanner scanner;
    setUpAll(() {
      if (!hasKernel) {
        return;
      }
      sky = Sky(
        latitude: (loc['latitude']! as num).toDouble(),
        longitude: (loc['longitude']! as num).toDouble(),
        timezone: loc['timezone']! as String,
        startDate: _ymd(sc['start_date'])!,
        days: sc['days']! as int,
        month: defaultMonthFn(),
      );
      scanner = Scanner(
        data,
        sky,
        masaSystem: sc['masa_system']! as String,
        personal: Personal(
          birthDate: _ymd(pers['birth_date']),
          pregnancyMonth: pers['pregnancy_month'] as int?,
          pregnancyFirst: pers['pregnancy_first'] as bool?,
          direction: pers['direction'] as String?,
          departureDate: _ymd(pers['departure_date']),
          returnDate: _ymd(pers['return_date']),
        ),
      );
    });

    test('sky $name', () {
      final g = sc['sky']! as J;
      final d = <String, Object?>{
        'start_jd': sky.startJd,
        'end_jd': sky.endJd,
        'karana': _tl(sky.karana),
        'pada': _tl(sky.pada),
        'yoga': _tl(sky.yoga),
        'asc': _tl(sky.asc!),
        'sun_sign': _tl(sky.sunSign),
        'jup_sign': _tl(sky.jupSign),
        'events': [
          for (final (j, k, (y, m, dd)) in sky.events)
            [
              j,
              k,
              [y, m, dd]
            ],
        ],
        'months': [
          for (final (j, (a, p, ad)) in sky.months)
            [
              j,
              [a, p, ad]
            ],
        ],
      };
      for (final k in g.keys) {
        expect(pyJsonDumps(d[k]), pyJsonDumps(g[k]), reason: k);
      }
      skyOk++;
    }, skip: hasKernel ? false : 'de440.bsp kernel not available');

    test('windows $name', () {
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
          for (final w in bestUpcoming(ws)) [w.start, w.rite, w.reading],
        ];
        expect(pyJsonDumps(best), pyJsonDumps(g['best']), reason: '$act best');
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
    print('unified parity: sky $skyOk / ${scenarios.length} scenarios, '
        'activities $activitiesOk, windows $windowsOk / $windowsTotal, '
        'instants $instantsOk identical');
  });
}
