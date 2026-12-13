// Parity: astrology/dasha_transit_integration.py, doshas/engine.py and
// horoscope/varga_deities.py, horoscope/vastu_math.py and
// ashtakavarga/engine.py, horoscope/relationships.py and
// strengths/combustion.py, horoscope/horoscope.py, planetary_status.py and
// rashmi/engine.py against Python goldens
// (tool/astrology_parity/gen_layer5_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/dasha_transit_integration.dart';
import 'package:nirnay_flutter/astrology/ashtakavarga/engine.dart';
import 'package:nirnay_flutter/astrology/doshas/engine.dart' as doshas;
import 'package:nirnay_flutter/astrology/horoscope/horoscope.dart';
import 'package:nirnay_flutter/astrology/horoscope/relationships.dart';
import 'package:nirnay_flutter/astrology/horoscope/varga_deities.dart';
import 'package:nirnay_flutter/astrology/planetary_status.dart';
import 'package:nirnay_flutter/astrology/rashmi/engine.dart';
import 'package:nirnay_flutter/astrology/strengths/combustion.dart';
import 'package:nirnay_flutter/astrology/horoscope/vastu_math.dart';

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

  test('doshas/engine.py options and Mandi', () {
    final rows = _l(g['dosha_options']);
    expect(rows, hasLength(2000));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final planets = (_dec(row['planets'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final asc = _dec(row['asc'])! as num;
      final mandi = _dec(row['mandi']) as num?;
      final mo = row['mo'] as Map<String, Object?>?;
      final po = row['po'] as Map<String, Object?>?;
      final w = '$planets $asc $mandi $mo $po';
      expectSame(
          row['mangal'], () => doshas.checkMangalDosha(planets, asc, mo), w);
      expectSame(row['pitra'],
          () => doshas.checkPitraDosha(planets, asc, mandi, po), w);
    }
  });

  test('horoscope/varga_deities.py', () {
    final rows = _l(g['varga']);
    expect(rows, hasLength(4000));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final v = row['v']! as int;
      final lon = _dec(row['lon'])! as num;
      expectSame(row['deity'], () => getVargaDeity(v, lon), 'D$v $lon');
    }
    final all = _l(g['varga_all']);
    expect(all, hasLength(60));
    for (final r in all) {
      final row = r! as Map<String, Object?>;
      final planets = (_dec(row['planets'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final asc = _dec(row['asc'])! as num;
      expectSame(row['report'], () => calculateAllVargaDeities(planets, asc),
          '$planets $asc');
    }
  });

  test('horoscope/vastu_math.py', () {
    final rows = _l(g['vastu']);
    expect(rows, hasLength(3000));
    final engine = AyadiShadvargaEngine();
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final l = _dec(row['l'])! as num;
      final b = _dec(row['b'])! as num;
      final h = _dec(row['h'])! as num;
      expectSame(row['full'], () => engine.calculateFullShadvarga(l, b, h),
          '$l $b $h');
    }
  });

  test('ashtakavarga/engine.py', () {
    final rows = _l(g['ashtaka']);
    expect(rows, hasLength(1500));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final planets = (_dec(row['planets'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final asc = _dec(row['asc'])! as num;
      final p = row['p']! as String;
      final where = '$p $planets $asc';
      expectSame(row['bav'], () => calculateBav(p, planets, asc), where);
      expectSame(row['sav'], () => calculateSav(planets, asc), where);
      expectSame(row['pav'],
          () => calculatePrastaraAshtakavarga(p, planets, asc), where);
      final bav = calculateBav(p, planets, asc);
      expectSame(row['pinda'],
          () => calculateShodhyaPinda(p, bav, planets, asc), where);
    }
    final kak = _l(g['kakshya']);
    expect(kak, hasLength(800));
    for (final r in kak) {
      final row = r! as Map<String, Object?>;
      final d = _dec(row['d'])! as num;
      expectSame(row['lord'], () => getKakshyaLord(d), '$d');
    }
  });

  test('horoscope/relationships.py', () {
    final rows = _l(g['rel']);
    expect(rows, hasLength(2000));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final p1 = row['p1']! as String;
      final p2 = row['p2']! as String;
      final planets = (_dec(row['planets'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final where = '$p1 $p2 $planets';
      expectSame(row['perm'], () => permanentRelation(p1, p2), where);
      expectSame(row['temp'], () => temporaryRelation(p1, p2, planets), where);
      expectSame(row['comp'], () => compoundRelation(p1, p2, planets), where);
      expectSame(row['view'], () => getPlanetaryRelationship(p1, p2), where);
      expectSame(row['own'], () => ownSignsOf(p1), where);
    }
    final signs = _l(g['sign_index']);
    expect(signs, hasLength(600));
    for (final r in signs) {
      final row = r! as Map<String, Object?>;
      final x = _dec(row['x'])! as num;
      expectSame(row['s'], () => signIndex(x), '$x');
    }
  });

  test('strengths/combustion.py', () {
    final rows = _l(g['combustion']);
    expect(rows, hasLength(2500));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final planets = (_dec(row['planets'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final retroRaw = _dec(row['retro']) as Map<String, Object?>?;
      final retro = retroRaw?.map((k, v) => MapEntry(k, v! as bool));
      final p = row['p']! as String;
      final pl = _dec(row['pl'])! as num;
      final sl = _dec(row['sl'])! as num;
      final retrograde = row['r']! as bool;
      final where = '$p $pl $sl $retrograde $planets $retro';
      expectSame(row['one'],
          () => isCombust(p, pl, sl, isRetrograde: retrograde), where);
      expectSame(row['simple'], () => checkCombustionSimple(p, pl, sl), where);
      expectSame(row['orb'],
          () => getCombustionOrb(p, isRetrograde: retrograde), where);
      expectSame(row['all'], () => getAllCombustPlanets(planets, retro), where);
    }
  });

  test('horoscope/horoscope.py', () {
    final rows = _l(g['horoscope']);
    expect(rows, hasLength(2500));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final ml = _dec(row['ml'])! as num;
      final sig = row['sig']! as int;
      final nak = row['nak']! as int;
      final pada = row['pada']! as int;
      final lag = row['lag']! as int;
      final bd = (_dec(row['bd']) as List<Object?>?)?.cast<int>();
      final name = row['name']! as String;
      final pd = _dec(row['pd'])! as Map<String, Object?>;
      final piles = _l(row['piles']).cast<int>();
      final nn = _dec(row['nn'])! as num;
      final where = '$ml $sig $nak $pada $lag $bd $name $pd $piles $nn';
      expectSame(
          row['avk'], () => calculateAvkahadaChakra(ml, sig, nak, pada), where);
      expectSame(row['paya'],
          () => getPaya(row['pidx']! as int, row['method']! as String), where);
      expectSame(row['ghatak'], () => getGhatakDetails(sig), where);
      expectSame(
          row['fav'],
          () => getFavourablePoints(lag, sig, nameStr: name, birthDate: bd),
          where);
      expectSame(row['pred'], () => getPanchangaPredictions(pd), where);
      expectSame(
          row['ashta'],
          () => generateAshtamangalaNumber(piles[0], piles[1], piles[2]),
          where);
      expectSame(row['nav'], () => calculateNavamsaPrasnaDegree(nn), where);
    }
  });

  test('planetary_status.py', () {
    final rows = _l(g['planetary_status']);
    expect(rows, hasLength(2500));
    Map<String, double>? dmap(Object? v) => (_dec(v) as Map<String, Object?>?)
        ?.map((k, x) => MapEntry(k, x! as double));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final chart = (_dec(row['chart'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final natal = _dec(row['natal']) as Map<String, Object?>?;
      final p = row['p']! as String;
      final lon = _dec(row['lon'])! as num;
      final states = _dec(row['states']) as Map<String, Object?>?;
      final d1 = dmap(row['d1']);
      final d9 = dmap(row['d9']);
      final where = '$p $lon $chart $natal $states $d1 $d9';
      expectSame(
          row['build'], () => buildChartPlanetaryStates(chart, natal), where);
      expectSame(row['dig'], () => getSignDignity(p, lon), where);
      expectSame(
          row['status'],
          () => getPlanetStatus(p, lon,
              planetaryStates: states, d1Planets: d1, d9Planets: d9),
          where);
    }
  });

  test('rashmi/engine.py', () {
    final rows = _l(g['rashmi']);
    expect(rows, hasLength(1500));
    for (final r in rows) {
      final row = r! as Map<String, Object?>;
      final chart = (_dec(row['chart'])! as Map<String, Object?>)
          .map((k, v) => MapEntry(k, v! as num));
      final states = _dec(row['states']) as Map<String, Object?>?;
      expectSame(row['r'], () => calculateRashmiSystems(chart, states),
          '$chart $states');
    }
  });
}
