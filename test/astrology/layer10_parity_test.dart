// Parity: the kernel-backed astrology modules ported after the exporters,
// against tool/astrology_parity/gen_layer10_goldens.py.
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/chart_generation.dart' as cg;

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/layer10_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
Map<String, Object?> _m(Object? v) => v! as Map<String, Object?>;

Map<String, Object> birthOf(Object? v) {
  final out = <String, Object>{};
  for (final e in _l(_m(v)['map'])) {
    final k = _l(e)[0]! as String;
    final x = _l(e)[1];
    if (x is Map && x.containsKey('dt')) {
      out[k] = dt(x);
    } else {
      out[k] = isFloat(x) ? f(x) : x!;
    }
  }
  return out;
}

void main() {
  setUpAll(() {
    expect(ensureJme(), isTrue, reason: 'de440.bsp not found (${kernelName()})');
  });

  test('chart_generation.py', () {
    for (final r in _l(g['chart_generation'])) {
      final m = _m(r);
      final b = birthOf(m['birth']);
      final divs = [for (final d in _l(m['divs'])) d! as int];
      expectSame(
        m['out'],
        () => cg.generateMainEquivalentCharts(b, divs),
        '$b $divs',
      );
    }
  });
}
