// Parity: astronomy/sun_times.py, horoscope/points.py and
// constants.calculate_varnada_dasha against Python goldens
// (tool/astrology_parity/gen_layer3_goldens.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/advanced_transit_dasha.dart';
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
      expectSame(
          row['sudarshana'], () => pt.getSudarshanaChakra(a, pl), '$row');
      expectSame(row['sbc'], () => pt.calculateSarvatobhadraChakra(pl), '$row');
      expectSame(row['kota'], () => pt.calculateKotaChakra(m, pl), '$row');
    }
    for (final r in sec('varnada_pairs')) {
      final v = _l(r);
      expectSame(v[2], () => pt.varnadaLagna(f(v[0]), f(v[1])), '$v');
    }
  });

  test('advanced_transit_dasha.py', () {
    final a = g['atd']! as Map<String, Object?>;
    num age(Object? v) => isFloat(v) ? f(v) : v! as int;
    expectSame(
      a['consts'],
      () => {
        'SBC_NAKSHATRAS': SarvatobhadraChakra.SBC_NAKSHATRAS,
        'SBC_VOWELS': SarvatobhadraChakra.SBC_VOWELS,
        'SBC_CONSONANTS': SarvatobhadraChakra.SBC_CONSONANTS,
        'SBC_VEDHA_MAP': SarvatobhadraChakra.SBC_VEDHA_MAP,
        'ZONE_OFFSETS': KotaChakra.ZONE_OFFSETS,
        'ZONE_MEANINGS': KotaChakra.ZONE_MEANINGS,
        'SHOOLA_SEQUENCE': NiryanaShoolaDasha.SHOOLA_SEQUENCE,
        'JUPITER_ASPECTS': DoubleTransitAnalyzer.JUPITER_ASPECTS,
        'SATURN_ASPECTS': DoubleTransitAnalyzer.SATURN_ASPECTS,
      },
      'constants',
    );
    for (final e in _l(a['sbc'])) {
      final m = e! as Map<String, Object?>;
      final c = SarvatobhadraChakra(m['j']! as int);
      expect(c.janmaNakshatraIdx, m['janma']);
      expectSame(m['grid'], () => c.chakraGrid, 'grid ${m['j']}');
      for (final r in _l(m['checks'])) {
        final v = _l(r);
        final t = v[0]! as int;
        final n = v[1]! as int;
        final pl = v[2]! as String;
        expectSame(v[3], () => c.checkVedha(t, n), 'vedha $v');
        expectSame(v[4], () => c.analyzePlanetTransit(pl, t, n), 'sbc $v');
      }
      for (final r in _l(m['names'])) {
        final v = _l(r);
        expect(c.getNakshatraIndex(v[0]! as String), v[1]);
      }
    }
    for (final e in _l(a['kota'])) {
      final m = e! as Map<String, Object?>;
      final k = KotaChakra(m['j']! as int);
      expect(k.janmaNakshatraIdx, m['janma']);
      expectSame(m['zones'], () => k.zones, 'zones');
      expect(k.ingressRel, m['ingress']);
      expect(k.egressRel, m['egress']);
      for (final r in _l(m['rows'])) {
        final v = _l(r);
        final t = v[0]! as int;
        final pl = v[1]! as String;
        expect(k.getZone(t), v[3]);
        expectSame(
          v[4],
          () => k.analyzeTransit(pl, t, isRetro: v[2]! as bool),
          'kota $v',
        );
        expectSame(v[5], () => k.getKotaSwamiPaala(t), 'swami $v');
      }
    }
    for (final e in _l(a['scd'])) {
      final m = e! as Map<String, Object?>;
      final args = _l(m['args']);
      final pp = m['pp'] == null ? null : planetsOf(m['pp']);
      final tp = {
        for (final kv in _l((m['tp']! as Map)['map']))
          _l(kv)[0]! as String: _l(kv)[1]! as int,
      };
      final d = SudarshanaChakraDasha(
        lagnaIdx: args[0]! as int,
        moonIdx: args[1]! as int,
        sunIdx: args[2]! as int,
        planetPositions: pp,
      );
      expectSame(m['wheels'], d.buildWheels, 'wheels $args');
      for (final r in _l(m['ages'])) {
        final v = _l(r);
        final y = age(v[0]);
        expectSame(v[1], () => d.getCurrentDasha(y), 'scd $args $y');
        expectSame(v[2], () => d.getAnnualPrediction(y, tp), 'annual $y');
      }
    }
    for (final e in _l(a['nsd'])) {
      final m = e! as Map<String, Object?>;
      final args = _l(m['args']);
      final d = NiryanaShoolaDasha(args[0]! as int, args[1]! as int);
      expect(d.dashaSequence, m['seq']);
      expect(d.startingHouse, m['start']);
      expect(d.seventhHouseIdx, m['seventh']);
      expectSame(m['longevity'], d.getLongevityIndicators, 'longevity');
      for (final r in _l(m['ages'])) {
        final v = _l(r);
        final y = age(v[0]);
        expectSame(v[1], () => d.getCurrentDasha(y), 'nsd $args $y');
      }
    }
    for (final e in _l(a['dta'])) {
      final m = e! as Map<String, Object?>;
      final v = _l(m['args']);
      final d = DoubleTransitAnalyzer(v[0]! as int, v[1]! as int);
      expect(d.jupiterAspectedHouses, m['jup']);
      expect(d.saturnAspectedHouses, m['sat']);
      expect(d.commonAspectedHouses, m['common'], reason: '$v');
      expect(d.isConjunction, m['conj']);
      expectSame(m['double'], () => d.analyzeDoubleTransit(v[2]! as int), '$v');
      expectSame(
        m['with_dasha'],
        () => d.analyzeWithDasha(v[3]! as String, v[4]! as int),
        '$v',
      );
    }
  });
}
