// Parity of panchanga/vrata/* against Python goldens
// (tool/astrology_parity/gen_vrata_goldens.py writes one gzip fixture per
// module under test/fixtures/astrology/vrata/).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jme;
import 'package:nirnay_flutter/astrology/astronomy/sun_service.dart';
import 'package:nirnay_flutter/astrology/astronomy/transit.dart';
import 'package:nirnay_flutter/astrology/panchanga/vrata/ekadashi_parana_calculator.dart';

import 'parity_support.dart';

final Map<String, Object?> g = {
  for (final f
      in Directory('test/fixtures/astrology/vrata').listSync()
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

  test('panchanga/vrata/ekadashi_parana_calculator.py', skip: skip, () {
    expectSame(
      g['ep_consts'],
      () => EkadashiParanaCalculator.nirnayParanaRestrictedNakshatraPadas,
      'constants',
    );
    EkadashiParanaCalculator fresh() {
      jme.setSidMode(jme.sidmTrueCitra);
      return EkadashiParanaCalculator(TransitEngine(), SunService());
    }

    for (final c in _l(g['ep_observance'])) {
      final r = _l(c);
      final a = _l(r[0]);
      final calc = fresh();
      expectSame(
        r[1],
        () => calc.buildEkadashiObservance(
          a[0]! as int,
          f(a[1]),
          f(a[2]),
          f(a[3]),
          f(a[4]),
          f(a[5]),
          a[6]! as String,
          f(a[7]),
          f(a[8]),
          previousSunriseJd: _o(a[9]),
          monthAmanta: a[10] as String?,
          paksha: a[11] as String?,
        ),
        'observance $r',
      );
    }
    final calc = fresh();
    for (final c in _l(g['ep_parana'])) {
      final r = _l(c);
      final a = _l(r[0]);
      expectSame(
        r[1],
        () => calc.buildParanaPayload(
          f(a[0]),
          f(a[1]),
          f(a[2]),
          a[3]! as String,
          a[4]! as bool,
          monthAmanta: a[5] as String?,
          paksha: a[6] as String?,
          paranaDaySunsetJd: _o(a[7]),
        ),
        'parana $r',
      );
    }
    for (final c in _l(g['ep_subtract'])) {
      final r = _l(c);
      final a = _l(r[0]);
      expectSame(
        r[1],
        () => calc.subtractRestrictedWindows(
          f(a[0]),
          f(a[1]),
          [for (final w in _l(a[2])) _map(w)],
          a[3]! as String,
        ),
        'subtract $r',
      );
    }
  });
}
