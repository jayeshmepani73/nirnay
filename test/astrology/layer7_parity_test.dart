// Parity: astrology/strengths/avasthas.py against kernel-backed Python
// goldens (tool/astrology_parity/gen_layer7_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/strengths/avasthas.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/layer7_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
Map<String, double> _pm(Object? v) => {
      for (final e in _l((v! as Map)['map'])) _l(e)[0]! as String: f(_l(e)[1]),
    };

Map<String, Object> _birth(Object? v) {
  final out = <String, Object>{};
  for (final e in _l((v! as Map)['map'])) {
    final k = _l(e)[0]! as String;
    final x = _l(e)[1];
    if (k == 'planets') {
      out[k] = _pm(x);
    } else if (x is Map && x.containsKey('dt')) {
      out[k] = dt(x);
    } else {
      out[k] = isFloat(x) ? f(x) : x!;
    }
  }
  return out;
}

void main() {
  test('baaladi, jagradadi and deeptadi', () {
    for (final r in _l(g['singles'])) {
      final row = r! as Map<String, Object?>;
      final p = row['p']! as String;
      final lon = f(row['lon']);
      final pl = _pm(row['planets']);
      final w = '$p $lon';
      expectSame(row['baaladi'], () => getBaaladiAvastha(p, lon), w);
      expectSame(row['jagradadi'], () => getJagradadiAvastha(p, lon, pl), w);
      expectSame(row['deeptadi'], () => getDeeptadiAvastha(p, lon, pl), w);
    }
  });

  test('lajjitadi', () {
    for (final r in _l(g['lajjitadi'])) {
      final row = r! as Map<String, Object?>;
      final pl = _pm(row['planets']);
      final asc = f(row['asc']);
      final out = row['out']! as Map<String, Object?>;
      for (final p in pl.keys) {
        expectSame(
          out[p],
          () => getLajjitadiAvasthas(p, pl[p]!, pl, asc),
          '$p $asc $pl',
        );
      }
    }
  });

  test('sayanaadi and calculate_all_avasthas', () {
    expect(ensureJme(), isTrue,
        reason: 'de440.bsp not found (${kernelName()})');
    const ankas = <num>[1, 0, 7, 2.5, -3];
    for (final r in _l(g['sayanaadi'])) {
      final row = r! as Map<String, Object?>;
      final b = _birth(row['birth']);
      final pl = b['planets']! as Map<String, double>;
      final one = row['one']! as Map<String, Object?>;
      for (final p in pl.keys) {
        final exp = _l(one[p]);
        for (var i = 0; i < ankas.length; i++) {
          expectSame(
            exp[i],
            () => getSayanaadiAvastha(
              p,
              pl[p]!,
              b,
              nameFirstSyllableValue: ankas[i],
            ),
            '$p ${ankas[i]} $b',
          );
        }
      }
      expectSame(row['all'], () => calculateAllAvasthas(b), 'all $b');
    }
  });

  test('graha samaya', () {
    for (final r in _l(g['samaya'])) {
      final row = r! as Map<String, Object?>;
      final dy = isFloat(row['dy']) ? f(row['dy']) : row['dy']! as int;
      expectSame(
        row['out'],
        () => calculateGrahaSamaya(
          'Sun',
          0,
          row['s']! as int,
          row['h']! as int,
          dy,
        ),
        '$row',
      );
    }
  });
}
