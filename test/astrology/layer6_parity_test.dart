// Parity: astrology/horoscope/bhava_chalit.py against kernel-backed Python
// goldens (tool/astrology_parity/gen_layer6_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/horoscope/bhava_chalit.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadCases('test/fixtures/astrology/layer6_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
List<double> _fl(Object? v) => [for (final x in _l(v)) f(x)];
Map<String, double> _pm(Object? v) => {
      for (final e in _l(v)) _l(e)[0]! as String: f(_l(e)[1]),
    };

void main() {
  test('bhava_chalit helpers', () {
    for (final row in _l(g['unary'])) {
      final r = _l(row);
      final a = f(r[0]);
      expectSame(r[1], () => norm360(a), 'norm360 $a');
      expectSame(r[2], () => signIndex(a), 'signIndex $a');
      expectSame(r[3], () => degInSign(a), 'degInSign $a');
      expectSame(r[4], () => bhavaSignType(a), 'signType $a');
      expectSame(r[5], () => drishtiValueCurve(a), 'curve $a');
      final ps = ['Mars', 'Jupiter', 'Saturn', 'Sun'];
      for (var i = 0; i < 4; i++) {
        expectSame(_l(r[6])[i], () => viseshaDrishtiBonus(ps[i], a), 'v $a');
      }
      expectSame(r[7], () => calculateBhavaMidpoints(a), 'mids $a');
    }
    for (final row in _l(g['visesha'])) {
      final r = _l(row);
      expectSame(r[2], () => viseshaDrishtiBonus(r[0]! as String, f(r[1])),
          'visesha $r');
    }
    for (final row in _l(g['binary'])) {
      final r = _l(row);
      expectSame(r[2], () => forwardArc(f(r[0]), f(r[1])), 'arc $r');
      expectSame(r[3], () => midpointCircular(f(r[0]), f(r[1])), 'mid $r');
    }
    for (final row in _l(g['interval'])) {
      final r = _l(row);
      expectSame(
          r[3], () => angleInInterval(f(r[0]), f(r[1]), f(r[2])), 'in $r');
    }
    for (final row in _l(g['degenerate'])) {
      final r = _l(row);
      expectSame(
          r[3],
          () => calculateBhavaBala(f(r[2]), 1, _fl(r[0]), _fl(r[1])),
          'degenerate $r');
    }
    for (final row in _l(g['mercury'])) {
      final r = _l(row);
      final pl = _pm(r[0]);
      expectSame(r[1], () => isMercuryBenefic(pl), 'mercury $r');
      expectSame(
          r[2],
          () => calculateBhavaDrishtiBala(
              [for (var i = 0; i < 12; i++) 15.0 + 30 * i], pl),
          'drishti $r');
    }
    for (final row in _l(g['dig'])) {
      final r = _l(row);
      expectSame(r[1], () => calculateBhavaDigBala(_fl(r[0])), 'dig $r');
    }
  });

  group('bhava_chalit charts (${kernelName()})', () {
    final ready = ensureJme();
    test('cusps, mapping, strength and breakdown', () {
      expect(ready, isTrue,
          reason: 'de440.bsp not found; set JME_KERNEL_PATH to run the charts');
      for (final row in _l(g['charts'])) {
        final c = row! as Map<String, Object?>;
        final jd = f(c['jd']);
        final lat = f(c['lat']);
        final lon = f(c['lon']);
        final where = '$jd $lat $lon ${c['hsys']}';
        expectSame(c['cusps'],
            () => bhavaChalitCusps(jd, lat, lon, c['hsys']! as String), where);
        if (!c.containsKey('planets')) {
          continue;
        }
        final bhava = bhavaChalitCusps(jd, lat, lon);
        final (sandhis, mids) = bhava;
        final planets = _pm(c['planets']);
        expectSame(c['mapping'], () => getHousePlanetMapping(planets, bhava),
            '$where mapping');
        for (final s in _l(c['strength'])) {
          final r = _l(s);
          final h = r[1]! as int;
          if (r[0] == 'edge') {
            continue;
          }
          final p = r[0]! as String;
          expectSame(
              r[2],
              () => calculateBhavaBala(planets[p]!, h, sandhis, mids),
              '$where $p');
          expectSame(
              r[3],
              () => calculateBhavaBala(planets[p]!, h % 12 + 1, sandhis, mids),
              '$where $p next');
        }
        final edges = [
          (sandhis[0], 1),
          (mids[3], 4),
          (sandhis[5], 5),
          (0.0, 0),
          (0.0, 13),
        ];
        final edgeRows = [
          for (final s in _l(c['strength']))
            if (_l(s)[0] == 'edge') _l(s),
        ];
        expect(edgeRows.length, edges.length, reason: where);
        for (var i = 0; i < edges.length; i++) {
          final (x, h) = edges[i];
          expect(edgeRows[i][1], h, reason: where);
          expectSame(edgeRows[i][2],
              () => calculateBhavaBala(x, h, sandhis, mids), '$where edge $i');
        }
        expectSame(
            c['breakdown'],
            () => calculateBhavaBalaBreakdown(mids, planets, 0, _pm(c['shad'])),
            '$where breakdown');
      }
    });
  });
}
