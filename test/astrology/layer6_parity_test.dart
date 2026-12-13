// Parity: astrology/horoscope/bhava_chalit.py, strengths/shadbala.py and
// dasha/mudda.py against kernel-backed Python
// goldens (tool/astrology_parity/gen_layer6_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/dasha/mudda.dart';
import 'package:nirnay_flutter/astrology/horoscope/bhava_chalit.dart';
import 'package:nirnay_flutter/astrology/shadbala.dart' as compat;
import 'package:nirnay_flutter/astrology/strengths/shadbala.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadCases('test/fixtures/astrology/layer6_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
List<double> _fl(Object? v) => [for (final x in _l(v)) f(x)];
Object? _dec(Object? v) => isFloat(v) ? f(v) : v;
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
      expectSame(
          r[5], () => drishtiValue(drishtiKendra(a, 0)).toDouble(), 'curve $a');
      final ps = ['Mars', 'Jupiter', 'Saturn', 'Sun'];
      for (var i = 0; i < 4; i++) {
        expectSame(
            _l(r[6])[i], () => totalDrishti(ps[i], a, 0).toDouble(), 'v $a');
      }
      expectSame(r[7], () => calculateBhavaMidpoints(a), 'mids $a');
    }
    for (final row in _l(g['visesha'])) {
      final r = _l(row);
      expectSame(
          r[2],
          () => totalDrishti(r[0]! as String, f(r[1]), 0).toDouble(),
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

  group('shadbala (${kernelName()})', () {
    final ready = ensureJme();
    test('helpers', () {
      final h = g['sb_helpers']! as Map<String, Object?>;
      for (final row in _l(h['odd'])) {
        final r = _l(row);
        expectSame(r[1], () => isOddSign(r[0]! as int), 'odd $r');
      }
      for (final row in _l(h['weekday'])) {
        final r = _l(row);
        expectSame(
            r[1], () => weekdayLordFromPythonWeekday(r[0]! as int), 'wd $r');
      }
      for (final row in _l(h['hora'])) {
        final r = _l(row);
        expectSame(
            r[2], () => horaLord(r[0]! as String, r[1]! as int), 'hora $r');
      }
      for (final row in _l(h['aspect'])) {
        final r = _l(row);
        expectSame(
            r[3],
            () => calculateAspectVirupas(f(r[0]), f(r[1]), r[2] as String?),
            'aspect $r');
      }
    });
    test('charts', () {
      expect(ready, isTrue,
          reason: 'de440.bsp not found; set JME_KERNEL_PATH to run shadbala');
      for (final row in _l(g['shadbala'])) {
        final c = row! as Map<String, Object?>;
        final jd = f(c['jd']);
        final asc = f(c['asc']);
        final planets = _pm(c['planets']);
        final birth = c['birth'] == null
            ? null
            : {
                for (final e in _l(c['birth']))
                  _l(e)[0]! as String: _dec(_l(e)[1]),
              };
        final where = '$jd $birth';
        ShadbalaCalculator mk() => ShadbalaCalculator(planets, asc, jd, birth);
        expectSame(c['init'], () {
          final sc = mk();
          return [sc.tz, sc.lat, sc.lon];
        }, '$where init');
        if (isError(c['init'])) {
          continue;
        }
        expectSame(c['all'], () => mk().calculateAll(), '$where all');
        expectSame(
            c['analysis'], () => mk().getShadbalaAnalysis(), '$where analysis');
        final methods = <String, Object? Function(ShadbalaCalculator)>{
          'sthana_bala': (s) => s.sthanaBala(),
          'dig_bala': (s) => s.digBala(),
          'naisargika_bala': (s) => s.naisargikaBala(),
          'drik_bala': (s) => s.drikBala(),
          'nathonnata_bala': (s) => s.nathonnataBala(),
          'paksha_bala': (s) => s.pakshaBala(),
          'tribhaga_bala': (s) => s.tribhagaBala(),
          'ayana_bala': (s) => s.ayanaBala(),
          'lords_strength_detailed': (s) => s.lordsStrengthDetailed(),
          'get_shodashvarga_table': (s) => s.getShodashvargaTable(),
          'get_shodashvarga_bhav_table': (s) => s.getShodashvargaBhavTable(),
          'get_permanent_table': (s) => s.getPermanentTable(),
          'get_temporal_table': (s) => s.getTemporalTable(),
          'get_friendship_table': (s) => s.getFriendshipTable(),
          'get_drig_bala_matrix': (s) => s.getDrigBalaMatrix(),
        };
        for (final MapEntry(:key, value: fn) in methods.entries) {
          expectSame(c[key], () => fn(mk()), '$where $key');
        }
        final opts = _l(c['options']);
        expectSame(
            opts[0],
            () => ShadbalaCalculator(planets, asc, jd, birth,
                    saptavargajaScheme: 'Sripati')
                .saptavargajaBala(),
            '$where sripati');
        expectSame(
            opts[1],
            () => ShadbalaCalculator(planets, asc, jd, birth,
                    drikBalaMethod: 'Raman')
                .drikBala(),
            '$where raman');
        expectSame(
            opts[2],
            () => ShadbalaCalculator(planets, asc, jd, birth,
                saptavargajaScheme: 'Other'),
            '$where bad scheme');
        expectSame(
            opts[3],
            () => ShadbalaCalculator(planets, asc, jd, birth,
                drikBalaMethod: 'Other'),
            '$where bad drik');
        final vim = c['vimsopaka']! as Map<String, Object?>;
        for (final MapEntry(key: sch, :value) in vim.entries) {
          expectSame(
              value,
              () => VimshopakaCalculator(planets).getVimsopakaBreakdown(sch),
              '$where vim $sch');
        }
        expectSame(
            c['vimsopaka_default'],
            () => VimshopakaCalculator(planets).getVimsopakaBreakdown(),
            '$where vim default');
        expectSame(c['ishta'], () => calculateIshtaKashtaPhala(planets, jd),
            '$where ishta');
      }
    });
  });

  test('mudda', () {
    for (final row in _l(g['mudda_info'])) {
      final r = _l(row);
      expectSame(r[1], () => getNakshatraInfo(f(r[0])), 'info $r');
    }
    for (final row in _l(g['mudda'])) {
      final r = _l(row);
      final y = r[2] is int ? r[2]! as int : f(r[2]);
      expectSame(r[3], () => calculateMuddaDasha(f(r[0]), dt(r[1]), y),
          'mudda ${r.take(3)}');
    }
  });

  test('astrology/shadbala.py re-exports strengths/shadbala.py', () {
    expect(compat.calculateAspectVirupas(0, 90, 'Mars'),
        calculateAspectVirupas(0, 90, 'Mars'));
  });
}
