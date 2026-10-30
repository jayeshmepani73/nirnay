// Parity: astrology/tajika/configurations.py against Python goldens
// (tool/astrology_parity/gen_tajika_config_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/tajika/configurations.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/tajika_config_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;

Object? _dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final e in _l(v['map'])) _l(e)[0]! as String: _dec(_l(e)[1]),
    };
  }
  if (v is List) {
    return [for (final x in v) _dec(x)];
  }
  return v;
}

/// The kuttha contact lists come from Python sets; the goldens store them
/// sorted.
Object? _norm(Object? r) {
  if (r is Map<String, Object?>) {
    return {
      for (final MapEntry(key: k, value: v) in r.entries)
        k: (k == 'benefic_contacts' || k == 'malefic_contacts') && v is List
            ? ([...v.cast<String>()]..sort())
            : _norm(v),
    };
  }
  return r;
}

void main() {
  test('tajika_aspect', () {
    final a = _l(g['aspects']);
    for (var i = -2; i < 14; i++) {
      for (var j = -2; j < 14; j++) {
        expectSame(_l(a[i + 2])[j + 2], () => tajikaAspect(i, j), '$i $j');
      }
    }
  });

  test('configurations, relations and dignities', () {
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final pl = (_dec(row['planets'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as double));
      final kw = _dec(row['kw'])! as Map<String, Object?>;
      TajikaChart make() => TajikaChart(
            pl,
            ascLon: kw['asc_lon'] as double?,
            states: kw['states'] as Map<String, Object?>?,
            houses: kw['houses'] as Map<String, Object?>?,
            retrogradeList: (kw['retrograde_list'] as List?)?.cast<String>(),
            orbMode: (kw['orb_mode'] as String?) ?? 'swifter_own',
            friendship: (kw['friendship'] as String?) ?? 'aspect',
            sandhiArcsec: kw.containsKey('sandhi_arcsec')
                ? kw['sandhi_arcsec'] as double?
                : 1.0,
            ikkavalaMode: (kw['ikkavala_mode'] as String?) ?? 'samjnatantra',
          );
      final w = '${row['planets']} ${row['kw']}';
      for (final p in _l(row['pairs'])) {
        final m = p! as Map<String, Object?>;
        final a = _l(m['pair'])[0]! as String;
        final b = _l(m['pair'])[1]! as String;
        expectSame(
            m['analyze'], () => _norm(analyze(make(), a, b)), '$a $b $w');
        expectSame(m['rel'], () => make().relation(a, b), 'rel $a $b $w');
        if (m['swifter'] != null) {
          expectSame(m['swifter'], () => make().swifter(a, b), 'sw $a $b $w');
        }
      }
      final ch = make();
      final per = row['per']! as Map<String, Object?>;
      for (final p in planets7) {
        final s = per[p]! as Map<String, Object?>;
        Object? e(String k) => s[k];
        expectSame(e('dignity'), () => ch.dignity(p), 'dig $p $w');
        expectSame(e('weak'), () => ch.weak(p), 'weak $p $w');
        expectSame(e('house'), () => ch.house(p), 'house $p $w');
        expectSame(e('combust'), () => ch.isCombust(p), 'comb $p $w');
        expectSame(e('speed'), () => ch.speed(p), 'speed $p $w');
      }
      final lords = _l(row['lords']);
      final lons = pl.values.toList();
      for (var i = 0; i < lons.length; i++) {
        final l = _l(lords[i]);
        expectSame(l[0], () => haddaLord(lons[i]), 'hadda ${lons[i]}');
        expectSame(l[1], () => decanLord(lons[i]), 'decan ${lons[i]}');
        expectSame(l[2], () => navamsaLord(lons[i]), 'navamsa ${lons[i]}');
      }
      expectSame(row['ikk0'], () => ikkavalaInduvara(make()), 'ikk $w');
      expectSame(
        row['unverified'],
        () => make().unverified.toList()..sort(),
        'unv $w',
      );
    }
  });
}
