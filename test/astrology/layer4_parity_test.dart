// Parity: astronomy/surya_siddhanta.py against Python goldens
// (tool/astrology_parity/gen_layer4_goldens.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/surya_siddhanta.dart';

import 'parity_support.dart';

final Map<String, Object?> g = (jsonDecode(
  File('test/fixtures/astrology/layer4_goldens.json').readAsStringSync(),
) as Map<String, Object?>)['cases']! as Map<String, Object?>;

List<Object?> _l(Object? v) => v! as List<Object?>;

void main() {
  test('surya_siddhanta', () {
    final e = SuryaSiddhantaEngine();
    final vj = VedangaJyotishaEngine();
    expectSame(
        g['ss_consts'],
        () => {
              'REVOLUTIONS_MAHAYUGA': SuryaSiddhantaEngine.revolutionsMahayuga,
              'MANDOCCA': SuryaSiddhantaEngine.mandocca,
              'DAYS_IN_MAHAYUGA': SuryaSiddhantaEngine.daysInMahayuga,
              'MANDA_PARIDHI': SuryaSiddhantaEngine.mandaParidhi,
              'SHIGHRA_PARIDHI': SuryaSiddhantaEngine.shighraParidhi,
              'KALI_EPOCH_JD': e.kaliEpochJd,
              'JYA_TABLE': e.jyaTable,
            },
        'consts');
    expectSame(
        g['vj_consts'],
        () => [
              vj.solarYearsPerYuga,
              vj.civilDaysPerYuga,
              vj.lunarMonthsPerYuga,
              vj.tithisPerYuga,
              vj.siderealMonthsPerYuga,
              vj.nakshatraSectorsMoon,
              vj.nakshatraSectorsSun,
              vj.adhikaMasaPerYuga,
              vj.tithiDurationDays,
              vj.kshayaTithiInterval,
              vj.nakshatraDurationDays,
            ],
        'vj consts');
    for (final c in _l(g['jya'])) {
      final r = _l(c);
      expectSame(r[1], () => e.getJya(f(r[0])), 'jya ${r[0]}');
    }
    for (final c in _l(g['ss_ahargana'])) {
      final r = _l(c);
      final a = f(r[0]);
      expectSame(r[1], () => e.calculateAhargana(a), 'ahargana $a');
      for (final p in _l(r[2])) {
        final q = _l(p);
        final n = q[0]! as String;
        expectSame(q[1], () => e.calculateMeanLongitude(n, a), 'mean $n $a');
        expectSame(q[2], () => e.calculateTrueLongitude(n, a), 'true $n $a');
      }
      expectSame(r[3], () => vj.generateFullReport(a), 'vj $a');
    }
    for (final c in _l(g['ss_eq'])) {
      final r = _l(c);
      final n = r[0]! as String;
      final x = f(r[1]);
      final y = f(r[2]);
      expectSame(r[3], () => e.mandaEquation(n, x, y), 'manda $n $x $y');
      expectSame(r[4], () => e.shighraEquation(n, x, y), 'shighra $n $x $y');
      expectSame(r[5], () => e.interpolateParidhi(x, y, x - y), 'paridhi');
    }
    for (final c in _l(g['ss_ephemeris'])) {
      final r = _l(c);
      expectSame(r[1], () => generateAncientEphemeris(dt(r[0])), 'eph ${r[0]}');
    }
  });
}
