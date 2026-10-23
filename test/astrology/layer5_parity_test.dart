// Parity: astrology/dasha_transit_integration.py and doshas/engine.py against Python goldens
// (tool/astrology_parity/gen_layer5_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/dasha_transit_integration.dart';
import 'package:nirnay_flutter/astrology/doshas/engine.dart' as doshas;

import 'parity_support.dart';

final Map<String, Object?> g =
    loadCases('test/fixtures/astrology/layer5_goldens.json.gz');

List<Object?> _l(Object? v) => v! as List<Object?>;

Object? _dec(Object? v) {
  if (isFloat(v)) return f(v);
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final e in _l(v['map'])) _l(e)[0]! as String: _dec(_l(e)[1]),
    };
  }
  return v;
}

void main() {
  test('dasha_transit_integration.py', () {
    final rows = _l(g['dti']);
    expect(rows, hasLength(600));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final chart = _dec(row['chart'])! as Map<String, Object?>;
      final transit = (_dec(row['transit'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final lord = row['lord']! as String;
      final moon = _dec(row['moon'])! as num;
      final house = row['house']! as int;
      final w = '$chart $transit $lord $moon $house';
      final e = DashaTransitIntegrationEngine(chart);
      expectSame(row['activation'],
          () => e.checkActivationPrinciple(lord, transit, house), w);
      expectSame(row['enhancement'],
          () => e.checkEnhancementPrinciple(lord, transit), w);
      expectSame(
          row['saravali'], () => e.evaluateSaravaliDirective(lord, moon), w);
      expectSame(row['matrix'],
          () => e.masterIntegrationMatrix(lord, transit, moon, house), w);
    }
  });

  test('doshas/engine.py', () {
    final rows = _l(g['doshas']);
    expect(rows, hasLength(1500));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final planets = (_dec(row['planets'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final asc = _dec(row['asc'])! as num;
      final w = '$planets $asc';
      expectSame(row['kaalsarp'], () => doshas.checkKaalsarp(planets, asc), w);
      expectSame(row['mangal'], () => doshas.checkMangalDosha(planets, asc), w);
      expectSame(row['pitra'], () => doshas.checkPitraDosha(planets, asc), w);
    }
  });
}
