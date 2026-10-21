// Parity: astronomy/sun_times.py, horoscope/points.py and
// constants.calculate_varnada_dasha against Python goldens
// (tool/astrology_parity/gen_layer3_goldens.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/sun_times.dart' as st;
import 'package:nirnay_flutter/astrology/core/constants.dart' as c;
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/horoscope/points.dart' as pt;
import 'package:nirnay_flutter/astrology/points.dart' as compat;

import 'parity_support.dart';

final Map<String, Object?> g = (jsonDecode(
  File('test/fixtures/astrology/layer3_goldens.json').readAsStringSync(),
) as Map<String, Object?>)['cases']! as Map<String, Object?>;

List<Object?> sec(String k) => g[k]! as List<Object?>;

List<Object?> _l(Object? v) => v! as List<Object?>;

Object _val(Object? v) => isFloat(v) ? f(v) : v!;

Map<String, Object> birthOf(Object? v) => {
      for (final e in _l((v! as Map)['map']))
        _l(e)[0]! as String: _val(_l(e)[1]),
    };

Map<String, double> planetsOf(Object? v) => {
      for (final e in _l((v! as Map)['map'])) _l(e)[0]! as String: f(_l(e)[1]),
    };

void main() {
  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('sun_times.py and the time-based points.py functions', () {
    for (final r in sec('rows')) {
      final row = r! as Map<String, Object?>;
      final b = birthOf(row['birth']);
      final sun = f(row['sun']);
      final moon = f(row['moon']);
      final asc = f(row['asc']);
      final pp = f(row['pp']);
      final w = '$b';
      expectSame(row['sunrise_sunset'], () => st.getSunriseSunset(b), w);
      expectSame(row['birth_dt'], () => st.getBirthDatetime(b), w);
      expectSame(row['is_day'], () => st.isDayBirth(b), w);
      expectSame(row['interval'], () => st.getIntervalAndStart(b), w);
      expectSame(row['ishta'], () => pt.getIshtaGhati(b), w);
      expectSame(row['hora'], () => pt.horaLagna(b, sun), w);
      expectSame(row['ghati'], () => pt.ghatiLagna(b, sun), w);
      expectSame(row['vighati'], () => pt.vighatiLagna(b, sun), w);
      expectSame(row['bhava'], () => pt.bhavaLagna(b, sun), w);
      expectSame(row['sree'], () => pt.sreeLagna(b, moon, asc), w);
      expectSame(row['prana_natal'], () => pt.computePranapada(b), w);
      expectSame(
        row['prana_sunrise'],
        () => pt.computePranapada(b, 'sunrise'),
        w,
      );
      expectSame(row['upagrahas'], () => pt.computeAllUpagrahas(sun, b), w);
      expectSame(
        row['special_raw'],
        () => pt.getAllSpecialLagnasRaw(b, sun, moon, asc, pp),
        w,
      );
      expectSame(
        row['special'],
        () => compat.getAllSpecialLagnas(b, sun, moon, asc, pp),
        w,
      );
      if (row.containsKey('varnada_dasha')) {
        final planets = planetsOf(row['planets']);
        final bdt = st.getBirthDatetime(b);
        final naive = PyDateTime(
          bdt.year,
          bdt.month,
          bdt.day,
          bdt.hour,
          bdt.minute,
          bdt.second,
          bdt.microsecond,
        );
        final bd = <String, Object?>{
          ...b,
          'planets': planets,
          'ascendant': asc,
          'date': naive,
        };
        expectSame(row['varnada_dasha'], () => c.calculateVarnadaDasha(bd), w);
        final bd2 = <String, Object?>{...bd, 'date': bdt};
        expectSame(
          row['varnada_dasha_aware'],
          () => c.calculateVarnadaDasha(bd2),
          w,
        );
      }
    }
  }, skip: skip);

  test('pure points.py functions', () {
    for (final r in sec('pure')) {
      final row = r! as Map<String, Object?>;
      final a = f(row['a']);
      final name = row['name']! as String;
      final si = row['si'] as int?;
      expectSame(row['mrityu'], () => pt.checkMrityuBhaga(name, a, si), '$row');
      expectSame(row['pushkara'], () => pt.checkPushkaraStatus(a), '$row');
      if (!row.containsKey('indu')) {
        continue;
      }
      final m = f(row['m']);
      final rl = f(row['r']);
      final h = f(row['h']);
      final pl = planetsOf(row['pl']);
      expectSame(row['indu'], () => pt.induLagna(a, m), '$row');
      expectSame(row['varnada'], () => pt.varnadaLagna(a, h), '$row');
      expectSame(row['sree'], () => pt.sreeLagna({}, m, a), '$row');
      expectSame(row['bindu'], () => pt.calculateBhriguBindu(m, rl), '$row');
      expectSame(
        row['bindu_info'],
        () => pt.getBhriguBinduInfo(rl, a),
        '$row',
      );
      expectSame(row['sphutas'], () => pt.calculateSphutas(pl, a, h), '$row');
      expectSame(
        row['fsphutas'],
        () => pt.getFormattedSphutas(pl, a, h),
        '$row',
      );
      expectSame(row['nak28'], () => pt.get28Nakshatra(a), '$row');
      expectSame(row['yantra'], () => pt.generateNavagrahaYantra(name), '$row');
    }
    for (final r in sec('varnada_pairs')) {
      final v = _l(r);
      expectSame(v[2], () => pt.varnadaLagna(f(v[0]), f(v[1])), '$v');
    }
  });
}
