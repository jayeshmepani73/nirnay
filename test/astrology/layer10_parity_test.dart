// Parity: the kernel-backed astrology modules ported after the exporters,
// against tool/astrology_parity/gen_layer10_goldens.py.
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/chart_generation.dart' as cg;

import 'package:nirnay_flutter/astrology/satyacharya/engine.dart' as sat;
import 'package:nirnay_flutter/astrology/strengths/shadbala.dart';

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

Map<String, double> pm(Object? v) => {
      for (final e in _l(_m(v)['map'])) _l(e)[0]! as String: f(_l(e)[1]),
    };

/// Generic decoder: maps (string keys), floats, lists, scalars.
Object? dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final e in _l(v['map'])) _l(e)[0]! as String: dec(_l(e)[1]),
    };
  }
  if (v is List) {
    return [for (final x in v) dec(x)];
  }
  return v;
}

void main() {
  setUpAll(() {
    expect(ensureJme(), isTrue,
        reason: 'de440.bsp not found (${kernelName()})');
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

  test('satyacharya/engine.py', () {
    final s = _m(g['satyacharya']);
    for (final r in _l(s['star'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      final asc = f(m['asc']);
      final b = birthOf(m['birth']);
      expectSame(
        m['out'],
        () => sat.determineSatyacharyaBirthStar(
            pl, asc, ShadbalaCalculator(pl, asc, f(m['jd']), b)),
        '$pl $asc $b',
      );
    }
    for (final r in _l(s['pure'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      final asc = f(m['asc']);
      final st = dec(m['st']) as Map<String, Object?>?;
      final w = '$pl $asc $st';
      expectSame(m['ra'], () => sat.calculateRashmi(pl, asc, st), w);
      expectSame(
          m['lg'], () => sat.calculateSatyacharyaLongevity(pl, asc, st), w);
    }
  });
}
