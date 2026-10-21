// Parity: astronomy/surya_siddhanta.py, astronomy/service.py and
// astronomy/retro_combust.py, panchanga/dharma_sindhu.py,
// panchanga/mahadiksha_guidance.py, panchanga/shraddha/* and
// panchanga/muhurta_chintamani.py and panchanga/festival_engine.py against Python goldens
// (tool/astrology_parity/gen_layer4_goldens.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jme;
import 'package:nirnay_flutter/astrology/astronomy/retro_combust.dart' as rc;
import 'package:nirnay_flutter/astrology/astronomy/service.dart';
import 'package:nirnay_flutter/astrology/astronomy/surya_siddhanta.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/panchanga/dharma_sindhu.dart';
import 'package:nirnay_flutter/astrology/panchanga/festival_engine.dart';
import 'package:nirnay_flutter/astrology/panchanga/festival_family_orchestrator.dart';
import 'package:nirnay_flutter/astrology/panchanga/mahadiksha_guidance.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/chogadiya_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/daily_periods_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/hora_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta_chintamani.dart';
import 'package:nirnay_flutter/astrology/panchanga/pc_string_en.dart';
import 'package:nirnay_flutter/astrology/panchanga/shraddha/shannavati_category.dart';
import 'package:nirnay_flutter/astrology/panchanga/shraddha/shannavati_tradition_profile.dart';
import 'package:nirnay_flutter/astrology/panchanga/shraddha/shraddha_kala_calculator.dart';

import 'parity_support.dart';

final Map<String, Object?> g = (jsonDecode(
  File('test/fixtures/astrology/layer4_goldens.json').readAsStringSync(),
) as Map<String, Object?>)['cases']! as Map<String, Object?>;

List<Object?> _l(Object? v) => v! as List<Object?>;

Map<String, Object> _birth(Object? v) => {
      for (final e in _l((v! as Map)['map']))
        _l(e)[0]! as String: isFloat(_l(e)[1]) ? f(_l(e)[1]) : _l(e)[1]!,
    };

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

  test('panchanga/dharma_sindhu.py', () {
    expectSame(
        g['ds_consts'],
        () => [
              KalaNirnayaEngine.ghatiInMinutes,
              KalaNirnayaEngine.palaInSeconds,
              KalaNirnayaEngine.ghatikaPerDay,
              KalaNirnayaEngine.arunodayaGhatikas,
              KalaNirnayaEngine.arunodayaMinutes,
              KalaNirnayaEngine.sankrantiPunyaKaal,
              KalaNirnayaEngine.tithiNames,
              KalaNirnayaEngine.festivalRules,
            ],
        'consts');
    double? od(Object? v) => v == null ? null : f(v);
    for (final c in _l(g['ds'])) {
      final r = _l(c);
      final i = _l(r[0]);
      final lat = f(i[0]);
      final lon = f(i[1]);
      final eng = KalaNirnayaEngine(latitude: lat, longitude: lon);
      final tn = i[2]! as int;
      final ts = f(i[3]);
      final te = f(i[4]);
      final pe = f(i[5]);
      final sr = f(i[6]);
      final ss = f(i[7]);
      final nsr = f(i[8]);
      final psr = od(i[9]);
      final de = od(i[10]);
      final tsr = od(i[11]);
      final ps = od(i[12]);
      final fv = i[13] as bool?;
      final trad = i[14]! as String;
      final sname = i[15]! as String;
      final sj = f(i[16]);
      final fname = i[17]! as String;
      final mins = f(i[18]);
      expectSame(r[1], () => eng.minutesToGhatiPala(mins), 'ghati $mins');
      expectSame(
        r[2],
        () => eng.determineEkadashi(
          ekadashiStartJd: ts,
          ekadashiEndJd: te,
          dashamiEndJd: pe,
          dvadashiStartJd: te,
          sunriseJd: sr,
          nextSunriseJd: nsr,
          tradition: trad,
          previousSunriseJd: psr,
          dvadashiEndJd: de,
          thirdSunriseJd: tsr,
          dashamiStartJd: ps,
          followingPakshaEndVriddhi: fv,
        ),
        'ekadashi $i',
      );
      expectSame(
          r[3], () => eng.calculatePunyaKaal(sname, sj, sr, ss), 'pk $i');
      expectSame(
        r[4],
        () => eng.resolveFestivalDate(fname, ts, te, sr, ss, nsr,
            previousSunriseJd: psr,
            dvadashiEndJd: de,
            thirdSunriseJd: tsr,
            dashamiStartJd: ps),
        'fest $i',
      );
      expectSame(
        r[5],
        () => eng.generateKalaNirnayaReport(
          tithiNumber: tn,
          tithiStartJd: ts,
          tithiEndJd: te,
          prevTithiEndJd: pe,
          sunriseJd: sr,
          sunsetJd: ss,
          nextSunriseJd: nsr,
          previousSunriseJd: psr,
          dvadashiEndJd: de,
          thirdSunriseJd: tsr,
          dashamiStartJd: ps,
          followingPakshaEndVriddhi: fv,
        ),
        'report $i',
      );
    }
  });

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

  test('panchanga/mahadiksha_guidance.py', () {
    expectSame(g['mg_rules'], MahadikshaGuidance.rules, 'rules');
    for (final c in _l(g['mg_eval'])) {
      final r = _l(c);
      final ctx = dec(r[0])! as Map<String, Object?>;
      expectSame(r[1], () => MahadikshaGuidance.evaluate(ctx), 'eval $ctx');
    }
  });

  test('panchanga/shraddha enums and kala calculator', () {
    final en = g['enums_shr']! as Map<String, Object?>;
    expectSame(
      en['ShannavatiCategory'],
      () => [
        for (final m in ShannavatiCategory.values) [m.name_, m.value, '$m'],
      ],
      'ShannavatiCategory',
    );
    expectSame(
      en['ShannavatiTraditionProfile'],
      () => [
        for (final m in ShannavatiTraditionProfile.values)
          [m.name_, m.value, '$m'],
      ],
      'ShannavatiTraditionProfile',
    );
    for (final c in _l(g['enums_shr_of'])) {
      final r = _l(c);
      final v = r[0]! as String;
      expectSame(r[1], () => ShannavatiCategory.of(v).value, 'cat $v');
      expectSame(r[2], () => ShannavatiTraditionProfile.of(v).value, 'tp $v');
    }
    final calc = ShraddhaKalaCalculator();
    for (final c in _l(g['shr_kala'])) {
      final r = _l(c);
      final det = dec(r[0])! as Map<String, Object?>;
      expectSame(r[1], () => calc.kutapa(det), 'kutapa $det');
      expectSame(r[2], () => calc.rauhina(det), 'rauhina $det');
      expectSame(r[3], () => calc.aparahna(det), 'aparahna $det');
      expectSame(
        r[4],
        () => calc.shraddhaMuhurtaPanchaka(det),
        'panchaka $det',
      );
    }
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

  test('panchanga/festival_engine.py', () {
    final fe = FestivalRuleEngine();
    for (final c in _l(g['festival_engine'])) {
      final r = _l(c);
      final rule = dec(r[0])! as Map<String, Object?>;
      final d = _l(r[1]);
      final date = (d[0]! as int, d[1]! as int, d[2]! as int);
      final today = dec(r[2])! as Map<String, Object?>;
      final tomorrow = dec(r[3])! as Map<String, Object?>;
      expectSame(
        r[4],
        () => fe.resolveMajorFestival('Fest', rule, date, today, tomorrow),
        'major $rule $date',
      );
      expectSame(
        r[5],
        () => fe.resolveNakshatraBasedFestival(
          'Fest',
          rule,
          date,
          today,
          tomorrow,
        ),
        'nak $rule $date',
      );
    }
  });

  test('panchanga/pc_string_en.py', () {
    expectSame(g['pc_string_en'], () => pcStringEn, 'PC_STRING_EN');
  });

  test('panchanga/festival_family_orchestrator.py', () {
    expectSame(
      g['ffo_consts'],
      () => [
        FestivalFamilyOrchestrator.festivalFamilies,
        FestivalFamilyOrchestrator.exceptionLogic,
      ],
      'constants',
    );
    for (final c in _l(g['ffo_family'])) {
      final r = _l(c);
      final obj =
          r[0]! as bool ? _FfoWithRules() : FestivalFamilyOrchestrator();
      final days = [
        for (final d in _l(dec(r[2]))) d as Map<String, Object?>?,
      ];
      expectSame(
        r[5],
        () => obj.resolveFestivalFamily(
          r[1]! as String,
          <String, Object?>{},
          days,
          tradition: r[3] as String?,
          region: r[4] as String?,
        ),
        'family $r',
      );
    }
    final ffo = FestivalFamilyOrchestrator();
    for (final c in _l(g['ffo_misc'])) {
      final r = _l(c);
      final ti = r[0]! as int;
      final ca = dec(r[3])! as Map<String, Object?>;
      final cb = dec(r[4])! as Map<String, Object?>;
      final rule = dec(r[5])! as Map<String, Object?>;
      final evs = [
        for (final e in _l(dec(r[6]))) e! as Map<String, Object?>,
      ];
      expectSame(
        r[7],
        () => ffo.isPurnimaActiveDuringNight(
            ti, r[1]! as int, r[2]! as String, ca, cb),
        'purnima $r',
      );
      expectSame(
          r[8], () => ffo.checkTithiMatch(rule, 8, 'Krishna'), 'match $r');
      expectSame(r[9], () => ffo.buildCelebrationSummary(evs), 'summary $r');
      expectSame(
        r[10],
        () => ffo.getPanchangForOffset(
          [
            for (final v in [1, 2, 3]) {'v': v},
          ],
          ti - 15,
        )?['v'],
        'offset $r',
      );
    }
  });

  test('panchanga/muhurta/chogadiya_calculator.py', () {
    final cc = ChogadiyaCalculator();
    for (final c in _l(g['chogadiya'])) {
      final r = _l(c);
      final sr = dt(r[0]);
      final ss = dt(r[1]);
      final nsr = dt(r[2]);
      final cur = dt(r[3]);
      final vara = r[4]! as int;
      expectSame(
        r[5],
        () => cc.calculateChogadiya(sr, ss, nsr, cur, vara),
        'current $r',
      );
      expectSame(
        r[6],
        () => cc.calculateChogadiyaTable(sr, ss, nsr, vara),
        'table $r',
      );
    }
  });

  test('panchanga/muhurta/daily_periods_calculator.py', () {
    final dp = DailyPeriodsCalculator();
    for (final c in _l(g['daily_periods'])) {
      final r = _l(c);
      final sr = dt(r[0]);
      final ss = dt(r[1]);
      final nsr = dt(r[2]);
      final pss = dt(r[3]);
      final noon = dt(r[4]);
      final vara = r[5]! as int;
      final calls = <Object? Function()>[
        () => dp.calculateAbhijitMuhurta(sr, ss),
        () => dp.calculateBrahmaMuhurta(pss, sr),
        () => dp.calculateMuhurtaTable(sr, ss, nsr),
        () => dp.calculateDurMuhurta(sr, ss, nsr, vara),
        () => dp.calculateNishitaMuhurta(ss, nsr),
        () => dp.calculateVijayaMuhurta(sr, ss),
        () => dp.calculateGodhuliMuhurta(ss, nsr),
        () => dp.calculateSandhya(sr, ss, nsr, noon),
        () => dp.calculateDaylightFivefoldDivision(sr, ss),
        () => dp.calculateNighttimeFivefoldDivision(ss, nsr),
        () => dp.calculateTenKalaDivision(sr, ss, nsr),
        () => dp.calculatePrahara(sr, ss, nsr),
      ];
      final want = _l(r[6]);
      for (var i = 0; i < calls.length; i++) {
        expectSame(want[i], calls[i], 'call $i $r');
      }
    }
  });

  test('panchanga/muhurta/hora_calculator.py', () {
    final hc = HoraCalculator();
    for (final c in _l(g['hora'])) {
      final r = _l(c);
      final sr = dt(r[0]);
      final ss = dt(r[1]);
      final nsr = dt(r[2]);
      final cur = dt(r[3]);
      final vara = r[4]! as int;
      expectSame(
        r[5],
        () => hc.calculateHora(sr, ss, nsr, cur, vara),
        'current $r',
      );
      expectSame(
        r[6],
        () => hc.calculateHoraTable(sr, ss, nsr, vara),
        'table $r',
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

const Map<String, Map<String, Object>> _ffoRules = {
  'holika_dahan': {'tithi': 15, 'paksha': 'Shukla', 'karmakala_type': 'night'},
  'holi': {'tithi': 1, 'paksha': 'Krishna'},
  'janmashtami': {'tithi': 8, 'paksha': 'Krishna'},
  'dahi_handi': {},
  'dhanteras': {
    'tithi': '13',
    'paksha': 'Krishna',
    'karmakala_type': 'pradosha',
  },
  'diwali': {'tithi': 15.0, 'paksha': 'Krishna'},
  'chhath_day1': {'paksha': 'Shukla'},
};

class _FfoWithRules extends FestivalFamilyOrchestrator {
  @override
  Map<String, Object?>? getEventRule(
    String ruleKey,
    String tradition,
    String region,
  ) =>
      _ffoRules[ruleKey];

  @override
  Map<String, Object?>? getDefaultRuleForTradition(
    String ruleKey,
    String tradition,
  ) =>
      tradition == 'Bengali' ? {'tithi': 8} : null;
}
