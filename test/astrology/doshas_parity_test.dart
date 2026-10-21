// Parity of panchanga/doshas/* against Python goldens
// (tool/astrology_parity/gen_doshas_goldens.py writes one gzip fixture per
// module under test/fixtures/astrology/doshas/).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/interval_tracker.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jme;
import 'package:nirnay_flutter/astrology/astronomy/sun_service.dart';
import 'package:nirnay_flutter/astrology/astronomy/transit.dart';
import 'package:nirnay_flutter/astrology/panchanga/doshas/panchak_calculator.dart';

import 'parity_support.dart';

final Map<String, Object?> g = {
  for (final f
      in Directory('test/fixtures/astrology/doshas').listSync()
        ..sort((a, b) => a.path.compareTo(b.path)))
    if (f.path.endsWith('.json.gz')) ...loadCases(f.path),
};

List<Object?> _l(Object? v) => v! as List<Object?>;

void main() {
  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('panchanga/doshas/panchak_calculator.py', skip: skip, () {
    expectSame(
      g['panchak_consts'],
      () => PanchakCalculator.weekdayTypes,
      'constants',
    );
    for (final c in _l(g['panchak'])) {
      final r = _l(c);
      jme.setSidMode(jme.sidmTrueCitra);
      final pc =
          PanchakCalculator(IntervalTracker(TransitEngine(), SunService()));
      expectSame(
        r[3],
        () => pc.calculatePanchak(f(r[0]), f(r[1]), r[2]! as String),
        'panchak $r',
      );
    }
  });
}
