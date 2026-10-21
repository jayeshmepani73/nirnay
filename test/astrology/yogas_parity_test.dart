// Parity of panchanga/yogas/* against Python goldens
// (tool/astrology_parity/gen_yogas_goldens.py writes one gzip fixture per
// module under test/fixtures/astrology/yogas/).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jme;
import 'package:nirnay_flutter/astrology/astronomy/sun_service.dart';
import 'package:nirnay_flutter/astrology/astronomy/transit.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/astronomy/interval_tracker.dart';
import 'package:nirnay_flutter/astrology/panchanga/yogas/special_yoga_calculator.dart';

import 'parity_support.dart';

final Map<String, Object?> g = {
  for (final f
      in Directory('test/fixtures/astrology/yogas').listSync()
        ..sort((a, b) => a.path.compareTo(b.path)))
    if (f.path.endsWith('.json.gz')) ...loadCases(f.path),
};

List<Object?> _l(Object? v) => v! as List<Object?>;

double? _o(Object? v) => v == null ? null : f(v);

Map<String, Object?> _map(Object? v) => {
      for (final e in _l((v! as Map)['map']))
        _l(e)[0]! as String: isFloat(_l(e)[1]) ? f(_l(e)[1]) : _l(e)[1],
    };

void main() {
  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('panchanga/yogas/special_yoga_calculator.py', skip: skip, () {
    expectSame(
      g['sy_consts'],
      () => [
        SpecialYogaCalculator.sarvarthaSiddhiRules,
        SpecialYogaCalculator.amritSiddhiRules,
        SpecialYogaCalculator.dwiPushkaraNakshatras,
        SpecialYogaCalculator.triPushkaraNakshatras,
        SpecialYogaCalculator.pushkaraTithis,
        SpecialYogaCalculator.pushkaraWeekdays,
        SpecialYogaCalculator.raviYogaDistances,
        SpecialYogaCalculator.aadalCounts,
        SpecialYogaCalculator.vidaalCounts,
        SpecialYogaCalculator.jwalamukhiRules,
        SpecialYogaCalculator.abhijitOrder,
        SpecialYogaCalculator.anandadiYogaNames,
        SpecialYogaCalculator.anandadiYogaEffects,
        SpecialYogaCalculator.anandadiWeekdayStart28Index,
        SpecialYogaCalculator.amritadiYogaTable,
      ],
      'constants',
    );
    for (final c in _l(g['sy_rows'])) {
      final r = _l(c);
      final a = _l(r[0]);
      jme.setSidMode(jme.sidmTrueCitra);
      final te = TransitEngine();
      final ss = SunService();
      final calc = SpecialYogaCalculator(ss, IntervalTracker(te, ss));
      final jdA = f(a[0]);
      final jdB = f(a[1]);
      final wd = a[2]! as int;
      final tn = a[3]! as int;
      final tz = a[4]! as String;
      final cj = _o(a[5]);
      final lagna = [for (final e in _l(a[6])) _map(e)];
      final hm = _map(a[7]);
      final ymd = _l(a[8]);
      final date = PyDateTime(ymd[0]! as int, ymd[1]! as int, ymd[2]! as int);
      expectSame(
          r[1],
          () => calc.calculateMaitreyaYoga(jdA, jdB, wd, lagna, tz),
          'maitreya $a');
      expectSame(r[2], () => calc.calculateGajachchhayaYoga(jdA, jdB, hm, tz),
          'gajachchhaya $a');
      expectSame(
          r[3],
          () => calc.calculateSpecialYogas(date, jdA, jdB, tn, wd, tz),
          'special $a');
      expectSame(r[4], () => calc.calculateAnandadiYoga(jdA, jdB, wd, tz, cj),
          'anandadi $a');
      expectSame(r[5], () => calc.calculateAmritadiYoga(jdA, jdB, wd, tz, cj),
          'amritadi $a');
    }
    jme.setSidMode(jme.sidmTrueCitra);
    final te = TransitEngine();
    for (final c in _l(g['sy_gaja'])) {
      final r = _l(c);
      final a = _l(r[0]);
      final ss = SunService();
      final calc = SpecialYogaCalculator(ss, IntervalTracker(te, ss));
      expectSame(
        r[1],
        () => calc.calculateGajachchhayaYoga(
          f(a[0]),
          f(a[1]),
          _map(a[3]),
          a[2]! as String,
        ),
        'gajachchhaya hit $a',
      );
    }
  });
}
