// Parity: the smaller astrology modules ported after the yoga engine,
// against Python goldens (tool/astrology_parity/gen_layer9_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/jaimini/yogas.dart' as jy;

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/layer9_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
Map<String, Object?> _m(Object? v) => v! as Map<String, Object?>;
Iterable<(Object?, Object?)> _entries(Object? v) => [
      for (final e in _l((v! as Map)['map'])) (_l(e)[0], _l(e)[1]),
    ];

/// Generic decoder: maps (string keys), floats, lists, scalars.
Object? dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final (k, x) in _entries(v)) k! as String: dec(x),
    };
  }
  if (v is List) {
    return [for (final x in v) dec(x)];
  }
  return v;
}

Map<String, double> pm(Object? v) => {
      for (final (k, x) in _entries(v)) k! as String: f(x),
    };

void main() {
  test('jaimini/yogas.py', () {
    final s = _m(g['jaimini_yogas']);
    for (final a in _l(s['asp'])) {
      final t = _l(a);
      expect(jy.checkRashiAspect(t[0]! as int, t[1]! as int), t[2],
          reason: '$t');
    }
    for (final r in _l(s['rows'])) {
      final row = _m(r);
      final w = '${row['pl']} ${row['asc']}';
      expectSame(
        row['out'],
        () => jy.calculateYogada(
          pm(row['pl']),
          f(row['asc']),
          charts: row['charts'] == null
              ? null
              : {
                  for (final (k, c) in _entries(row['charts']))
                    k! as String: {
                      for (final (p, x) in _entries(c))
                        p! as String: x == null ? null : f(x),
                    },
                },
          specialLagnas: row['sl'] == null ? null : pm(row['sl']),
        ),
        w,
      );
    }
  });
}
