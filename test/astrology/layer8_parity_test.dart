// Parity: astrology/jaimini/engine.py against Python goldens
// (tool/astrology_parity/gen_layer8_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/jaimini/engine.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/layer8_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
Map<String, double> _pm(Object? v) => {
      for (final e in _l((v! as Map)['map'])) _l(e)[0]! as String: f(_l(e)[1]),
    };

void main() {
  test('jaimini engine', () {
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final pl = _pm(row['planets']);
      final d9 = _pm(row['d9']);
      final asc = f(row['asc']);
      final hpm = <int, List<String>>{
        for (final e in _l(row['hpm']))
          _l(e)[0]! as int: [for (final p in _l(_l(e)[1])) p! as String],
      };
      final sidx = row['sidx']! as int;
      final w = '$asc $pl';
      expectSame(row['ck7'], () => charaKarakas(pl), w);
      expectSame(row['ck8'], () => charaKarakas(pl, scheme: '8'), w);
      expectSame(row['sthira'], () => sthiraKarakas(pl), w);
      expectSame(row['arudhas'], () => allArudhas(asc, pl), w);
      expectSame(row['fmt'], () {
        final m = getFormattedArudhas(asc, pl);
        return {
          for (final e in m.entries) e.key: [e.value.$1, e.value.$2, e.value.$3]
        };
      }, w);
      expectSame(row['report'], () => getArudhaPadasReport(asc, pl), w);
      expectSame(row['argala'], () => calculateArgala(hpm, sidx), '$hpm $sidx');
      expectSame(row['karakamsha'], () => getKarakamshaInfo(pl, d9), w);
      expectSame(row['chara'], () => calculateJaiminiCharaParyaya(asc, pl), w);
      expectSame(row['moola'], () => calculateMoolaDasha(asc, pl), w);
      expectSame(row['surya'], () => calculateSuryaDasha(pl), w);
      expectSame(
          row['trikona'], () => calculateJaiminiTrikonaDasha(asc, pl), w);
      expectSame(
        row['drekkana'],
        () => calculateJaiminiDrekkanaDasha({'ascendant': asc}),
        w,
      );
    }
  });
}
