// Parity: astronomy/surya_siddhanta.py, astronomy/service.py and
// astronomy/retro_combust.py, py_compat float parsing and
// panchanga/muhurta_chintamani.py against Python goldens
// (tool/astrology_parity/gen_layer4_goldens.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jme;
import 'package:nirnay_flutter/astrology/astronomy/retro_combust.dart' as rc;
import 'package:nirnay_flutter/astrology/astronomy/service.dart';
import 'package:nirnay_flutter/astrology/astronomy/surya_siddhanta.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta_chintamani.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadCases('test/fixtures/astrology/layer4_goldens.json.gz');

List<Object?> _l(Object? v) => v! as List<Object?>;

Map<String, Object> _birth(Object? v) => {
      for (final e in _l((v! as Map)['map']))
        _l(e)[0]! as String: isFloat(_l(e)[1]) ? f(_l(e)[1]) : _l(e)[1]!,
    };

// Golden-encoded value -> the Dart value the ported code receives.
Object? dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final e in _l(v['map'])) _l(e)[0]! as String: dec(_l(e)[1]),
    };
  }
  if (v is List) {
    return [for (final x in v) dec(x)];
  }
  return v;
}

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

  test('py_compat float parsing', () {
    for (final c in _l(g['py_float'])) {
      final r = _l(c);
      expectSame(r[1], () => pyFloatOf(dec(r[0])), 'float ${r[0]}');
    }
  });

  test('panchanga/muhurta_chintamani.py', () {
    expectSame(
      g['mc_consts'],
      () => [
        AshtakootaEngine.nakshatraRashi,
        AshtakootaEngine.nakshatraToRashi,
        AshtakootaEngine.rashiVarna,
        AshtakootaEngine.rashiVashya,
        AshtakootaEngine.nakshatraYoni,
        [
          for (final p
              in AshtakootaEngine.yoniEnemyPairs.toList()
                ..sort((x, y) => x.$1 != y.$1 ? x.$1 - y.$1 : x.$2 - y.$2))
            [p.$1, p.$2],
        ],
        AshtakootaEngine.nakshatraGana,
        AshtakootaEngine.nakshatraNadi,
        AshtakootaEngine.rashiLord,
        [
          for (final e in AshtakootaEngine.grahaMaitri.entries)
            [
              [e.key.$1, e.key.$2],
              e.value,
            ],
        ],
        AshtakootaEngine.bhakootDoshaOffsets.toList()..sort(),
        HemadriRemedialEngine.shadbalaThresholds,
        HemadriRemedialEngine.dusthanaHouses.toList()..sort(),
        HemadriRemedialEngine.danaPrescriptions,
        [
          for (final e in HemadriRemedialEngine.tithiVratas.entries)
            [e.key, e.value],
        ],
      ],
      'consts',
    );
    final ae = AshtakootaEngine();
    for (final c in _l(g['mc_ashta'])) {
      final r = _l(c);
      final b = r[0]! as int;
      final gr = r[1]! as int;
      expectSame(r[2], () => ae.getRashi(b), 'rashi $b');
      expectSame(r[3], () => ae.calculateAshtakoota(b, gr), 'ashta $b $gr');
    }
    final he = HemadriRemedialEngine();
    for (final c in _l(g['mc_hemadri'])) {
      final r = _l(c);
      final pdata = [
        for (final p in _l(r[0]))
          (dec(p)! as Map<String, Object?>).cast<String, Object>(),
      ];
      final t = dec(r[1])! as num;
      expectSame(
        r[2],
        () => he.generateFullRemedialReport(pdata, currentTithi: t),
        'hemadri $pdata $t',
      );
    }
  });

  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';
  test('astronomy/service.py', skip: skip, () {
    for (final c in _l(g['svc'])) {
      final r = _l(c);
      final b = _birth(r[0]);
      final mode = r[1]! as String;
      final tol = f(r[2]);
      final s = AstronomyService();
      expectSame(r[3], () => s.toJulianDayUtc(b), 'jd $b');
      expectSame(r[4], () => s.getPlanets(b), 'planets $b');
      expectSame(
        r[5],
        () => s.getPlanetaryStates(b, nodeMode: mode, stationTolerance: tol),
        'states $b $mode $tol',
      );
      expectSame(r[6], () => s.getAscendant(b), 'asc $b');
      expectSame(r[7], () => s.birthCacheKey(b), 'key $b');
      expectSame(r[8], () => s.planetaryStateCache.keys.toList(), 'pkeys $b');
      expectSame(r[9], () => s.ayanamsaCache.keys.toList(), 'akeys $b');
    }
    final t = _l(g['svc_trim']);
    final s = AstronomyService();
    for (final b in _l(t[0])) {
      s.toJulianDayUtc(_birth(b));
    }
    final keys = s.julianDayCache.keys.toList();
    expect(keys.length, t[1]);
    expect(keys.sublist(0, 3), t[2]);
    expect(keys.last, t[3]);
  });

  test('astronomy/retro_combust.py', skip: skip, () {
    expectSame(g['rc_planet_ids'], () => rc.planetIds, 'PLANET_IDS');
    for (final c in _l(g['rc_sep'])) {
      final r = _l(c);
      expectSame(
        r[2],
        () => rc.minimalAngularSeparation(f(r[0]), f(r[1])),
        'sep $r',
      );
    }
    for (final c in _l(g['rc'])) {
      final r = _l(c);
      final jd = f(r[0]);
      jme.setSidMode(r[4]! as int);
      expectSame(
        r[5],
        () => rc.computeRetrogradeAndCombust(
          jd,
          useNodes: r[1]! as String,
          stationTol: f(r[2]),
          flags: r[3] as int?,
        ),
        'rc $r',
      );
    }
  });
}
