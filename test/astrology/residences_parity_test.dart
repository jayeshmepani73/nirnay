// Parity of panchanga/residences/* against Python goldens
// (tool/astrology_parity/gen_residences_goldens.py writes one gzip fixture
// per module under test/fixtures/astrology/residences/).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/sun_service.dart';
import 'package:nirnay_flutter/astrology/panchanga/residences/shoola_calculator.dart';

import 'parity_support.dart';

final Map<String, Object?> g = {
  for (final f
      in Directory('test/fixtures/astrology/residences').listSync()
        ..sort((a, b) => a.path.compareTo(b.path)))
    if (f.path.endsWith('.json.gz')) ...loadCases(f.path),
};

List<Object?> _l(Object? v) => v! as List<Object?>;

// Golden-encoded value -> the Dart value the ported code receives.
Object? _dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final e in _l(v['map'])) _l(e)[0]! as String: _dec(_l(e)[1]),
    };
  }
  if (v is List) {
    return [for (final x in v) _dec(x)];
  }
  return v;
}

void main() {
  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('panchanga/residences/shoola_calculator.py', skip: skip, () {
    final sc = ShoolaCalculator(SunService());
    expectSame(
      g['shoola_consts'],
      () => [
        ShoolaCalculator.nakshatraShoolDirections,
        ShoolaCalculator.yatraDirectionRules,
        ShoolaCalculator.yatraAuspiciousNakshatras,
        ShoolaCalculator.yatraAuspiciousTithis,
      ],
      'constants',
    );
    for (final c in _l(g['shoola_disha'])) {
      final r = _l(c);
      expectSame(r[1], () => sc.calculateDishaShool(r[0]! as int), 'disha $r');
    }
    for (final c in _l(g['shoola_yatra'])) {
      final r = _l(c);
      expectSame(
        r[4],
        () => sc.calculateYatraScreening(
          r[0]! as int,
          r[1]! as int,
          r[2]! as int,
          r[3]! as int,
        ),
        'yatra $r',
      );
    }
    for (final c in _l(g['shoola_nakshatra'])) {
      final r = _l(c);
      final ivs = [
        for (final m in _l(_dec(r[0]))) m! as Map<String, Object?>,
      ];
      expectSame(
        r[2],
        () => sc.calculateNakshatraShool(ivs, r[1]! as String),
        'nakshatra $r',
      );
    }
  });
}
