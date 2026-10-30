// Parity: the smaller astrology modules ported after the yoga engine,
// against Python goldens (tool/astrology_parity/gen_layer9_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/jaimini/longevity.dart' as jl;
import 'package:nirnay_flutter/astrology/jaimini/strength.dart' as js;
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

  test('jaimini/strength.py and jaimini/longevity.py', () {
    final s = _m(g['jaimini_strength_longevity']);
    for (final r in _l(s['rows'])) {
      final row = _m(r);
      final pl = pm(row['pl']);
      final asc = f(row['asc']);
      final kar = row['kar'] == null
          ? null
          : {
              for (final (k, x) in _entries(row['kar']))
                k! as String: x! as String,
            };
      final karOr = kar ?? <String, String>{};
      final w = '${row['pl']} ${row['asc']} ${row['kar']}';
      final occ = _l(row['occ']);
      final det = _l(row['det']);
      for (var i = 0; i < 12; i++) {
        expectSame(occ[i], () => js.getSignOccupants(i, pl), 'occ $i $w');
        expectSame(
          det[i],
          () => js.getSignStrengthDetails(i, pl, karOr),
          'det $i $w',
        );
      }
      final dig = _l(row['dig']);
      var j = 0;
      for (final MapEntry(key: p, value: lon) in pl.entries) {
        expectSame(dig[j++], () => js.getJaiminiDignityScore(p, lon), 'dig $p');
      }
      final rank = _l(row['rank']);
      const planets = [
        'Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', //
        'Rahu', 'Ketu',
      ];
      for (var i = 0; i < planets.length; i++) {
        expectSame(
            rank[i], () => js.getCharaKarakaRank(planets[i], karOr), 'rank');
      }
      final strong = _l(row['strong']);
      for (var a = 0; a < 12; a++) {
        for (var b = 0; b < 12; b++) {
          expectSame(
            strong[a * 12 + b],
            () => js.findStrongerSign(a, b, pl, kar),
            'strong $a $b $w',
          );
        }
      }
      expectSame(
        row['brahma'],
        () => jl.calculateBrahma(
          pl,
          asc,
          gender: row['gender']! as String,
          karakas: kar,
        ),
        'brahma $w',
      );
      expectSame(
        row['mahesh'],
        () => jl.calculateMaheshwara(pl, karakas: kar),
        'mahesh $w',
      );
      expectSame(
        row['rudra'],
        () => jl.calculateRudra(pl, asc, karakas: kar),
        'rudra $w',
      );
      expectSame(
        row['pair3'],
        () => jl.calculateJaimini3pairLongevity(pl, asc, f(row['hl'])),
        'pair3 $w',
      );
    }
  });
}
