// Parity: the kernel-backed astrology modules ported after the exporters,
// against tool/astrology_parity/gen_layer10_goldens.py.
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/chart_generation.dart' as cg;

import 'package:nirnay_flutter/astrology/satyacharya/engine.dart' as sat;
import 'package:nirnay_flutter/astrology/strengths/shadbala.dart';

import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/divination/anka_yantra.dart';
import 'package:nirnay_flutter/astrology/divination/prashna.dart';
import 'package:nirnay_flutter/astrology/medical/ayurveda.dart';
import 'package:nirnay_flutter/astrology/medical/death_prediction.dart';
import 'package:nirnay_flutter/astrology/medical/gemology.dart';
import 'package:nirnay_flutter/astrology/core/py_fraction.dart';
import 'package:nirnay_flutter/astrology/matchmaking/chart_input.dart' as ci;
import 'package:nirnay_flutter/astrology/matchmaking/engine.dart' as mm;
import 'package:nirnay_flutter/astrology/mundane/sakuna.dart';
import 'package:nirnay_flutter/astrology/transit_vedha.dart';
import 'package:nirnay_flutter/astrology/mundane/samhita.dart';
import 'package:nirnay_flutter/astrology/relationship/master_engine.dart';
import 'package:nirnay_flutter/astrology/mundane/vastu.dart';
import 'package:nirnay_flutter/astrology/core/runtime_clock.dart' as rc;
import 'package:nirnay_flutter/astrology/medical/longevity.dart';
import 'package:nirnay_flutter/astrology/medical/samudrika.dart';
import 'package:nirnay_flutter/astrology/medical/svara.dart';
import 'package:nirnay_flutter/astrology/kp/engine.dart' as kpe;
import 'package:nirnay_flutter/astrology/lalkitab/engine.dart' as le;
import 'package:nirnay_flutter/astrology/nadi/timing.dart' as nt;
import 'package:nirnay_flutter/astrology/nadi_systems/nadi_systems.dart';
import 'package:nirnay_flutter/astrology/tajika/engine.dart' as te;
import 'package:nirnay_flutter/astrology/astronomy/eclipse_service.dart';
import 'package:nirnay_flutter/astrology/main_calcs.dart' as mc;

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/layer10_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
Map<String, Object?> _m(Object? v) => v! as Map<String, Object?>;

Map<String, Object> birthOf(Object? v) {
  final out = <String, Object>{};
  for (final e in _l(_m(v)['map'])) {
    final k = _l(e)[0]! as String;
    final x = _l(e)[1];
    if (x is Map && x.containsKey('dt')) {
      out[k] = dt(x);
    } else {
      out[k] = isFloat(x) ? f(x) : x!;
    }
  }
  return out;
}

Map<String, double> pm(Object? v) => {
      for (final e in _l(_m(v)['map'])) _l(e)[0]! as String: f(_l(e)[1]),
    };

/// Generic decoder: maps (string keys), floats, lists, scalars.
Object? dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('dt')) {
    return dt(v);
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
  setUpAll(() {
    expect(ensureJme(), isTrue,
        reason: 'de440.bsp not found (${kernelName()})');
  });

  test('chart_generation.py', () {
    for (final r in _l(g['chart_generation'])) {
      final m = _m(r);
      final b = birthOf(m['birth']);
      final divs = [for (final d in _l(m['divs'])) d! as int];
      expectSame(
        m['out'],
        () => cg.generateMainEquivalentCharts(b, divs),
        '$b $divs',
      );
    }
  });

  test('satyacharya/engine.py', () {
    final s = _m(g['satyacharya']);
    for (final r in _l(s['star'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      final asc = f(m['asc']);
      final b = birthOf(m['birth']);
      expectSame(
        m['out'],
        () => sat.determineSatyacharyaBirthStar(
            pl, asc, ShadbalaCalculator(pl, asc, f(m['jd']), b)),
        '$pl $asc $b',
      );
    }
    for (final r in _l(s['pure'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      final asc = f(m['asc']);
      final st = dec(m['st']) as Map<String, Object?>?;
      final w = '$pl $asc $st';
      expectSame(m['ra'], () => sat.calculateRashmi(pl, asc, st), w);
      expectSame(
          m['lg'], () => sat.calculateSatyacharyaLongevity(pl, asc, st), w);
    }
  });

  test('kp/engine.py', () {
    final s = _m(g['kp_engine']);
    for (final r in _l(s['subs'])) {
      final t = _l(r);
      expectSame(t[1], () => kpe.kpSubAndSublord(f(t[0])), '$t');
    }
    for (final r in _l(s['sig'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      final cusps = [for (final c in _l(m['cusps'])) f(c)];
      final hm = dec(m['hm'])! as Map<String, Object?>;
      final w = '$pl $cusps $hm';
      expectSame(m['na'], () => kpe.getNodeAgents(pl, hm), w);
      final hs = kpe.calculateAllKpSignificators(pl, cusps, hm);
      expectSame(
          m['all'],
          () =>
              {for (final MapEntry(:key, :value) in hs.entries) '$key': value},
          w);
      expectSame(
          m['hs'], () => kpe.getHouseSignificators(m['hn'], hm, pl, cusps), w);
      expectSame(m['ps'], () => kpe.getPlanetarySignificators(hs), w);
      final fa = [for (final x in _l(m['fa'])) f(x)];
      expectSame(
          m['fo'], () => kpe.calculateFortuna(fa[0], fa[1], fa[2]), '$fa');
    }
    expectSame(s['table'], kpe.generateKpHoraryTable, 'table');
    for (final r in _l(s['rps'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      final asc = f(m['asc']);
      final d = dt(m['d']);
      final la = f(m['la']);
      final lo = f(m['lo']);
      final retro = (m['retro'] as List?)?.cast<String>();
      final w = '$pl $asc $d $la $lo $retro';
      expectSame(m['out'],
          () => kpe.calculateKpRulingPlanets(pl, asc, d, la, lo, retro), w);
      expectSame(
          m['ker'],
          () => kpe.getKeralaRulingPlanets({
                'date': d,
                'latitude': la,
                'longitude': lo,
                'planets': <String, Object?>{...pl},
                'ascendant': asc,
              }),
          w);
    }
    for (final r in _l(s['hor'])) {
      final m = _m(r);
      final w = '$m';
      expectSame(
          m['out'],
          () => kpe.calculateKpHoraryChart(
              m['seed']! as int, dt(m['d']), f(m['la']), f(m['lo'])),
          w);
    }
  });

  test('nadi/timing.py', () {
    final s = _m(g['nadi_timing']);
    for (final r in _l(s['hits'])) {
      final m = _m(r);
      final t = dec(m['t'])! as num;
      final d = dt(m['d']);
      final w = '${m['p']} $t $d ${m['y']}';
      expectSame(
          m['out'],
          () => nt.findNextTransitHits(m['p']! as String, t, d, m['y']! as int),
          w);
    }
    for (final r in _l(s['rep'])) {
      final m = _m(r);
      final pl = dec(m['pl'])! as Map<String, Object?>;
      expectSame(
          m['out'], () => nt.calculateNadiTimings(pl, dt(m['d'])), '$pl');
    }
  });

  test('nadi_systems/sage_nadi.py, nadi_systems/__init__.py', () {
    final sn = SageNadi();
    final nsn = NonSageNadi();
    for (final r in _l(g['sage_nadi'])) {
      final m = _m(r);
      final bd = dec(m['bd'])! as Map<String, Object?>;
      final w = '$bd';
      expectSame(m['gen'],
          () => sn.calculateGenericSageNadi(m['sage']! as String, bd), w);
      expectSame(m['ag'], () => sn.calculateAgastyaNadi(bd), w);
      expectSame(m['bh'], () => sn.calculateBhriguNadi(bd), w);
      expectSame(m['sp'], () => sn.calculateSaptarishiNadi(bd), w);
      expectSame(m['dh'], () => sn.calculateDhruvaNadi(bd), w);
      expectSame(m['ka'], () => sn.calculateKaushikaNadi(bd), w);
      expectSame(m['sh'], () => sn.calculateShukaNadi(bd), w);
      expectSame(m['cn'], () => nsn.calculateChandraKalaNadi(bd), w);
      expectSame(m['pn'],
          () => nsn.calculatePlanetaryNadi(m['piv']! as String, bd), w);
      expectSame(m['all'], () => calculateAllNadiSystems(bd), w);
    }
  });

  test('tajika/engine.py', () {
    final s = _m(g['tajika_engine']);
    for (final r in _l(s['pure'])) {
      final m = _m(r);
      final pl = dec(m['pl'])! as Map<String, Object?>;
      final asc = dec(m['asc'])! as num;
      final isd = m['isd'];
      final w = '$pl $asc $isd ${m['nm']}';
      expectSame(m['pb'], () => te.calculatePanchavargiyaBala(pl, asc), w);
      expectSame(m['ss'], () => te.calculateSahams(pl, asc, isd), w);
      expectSame(m['s1'],
          () => te.calculateSaham(m['nm']! as String, pl, asc, isd), w);
      expectSame(m['ty'], () => te.calculateTajikaYogas(pl), w);
      expectSame(m['hb'], () => te.calculateHarshaBala(pl, asc, isd), w);
      expectSame(m['yd'], () => te.calculateYoginiAnnualDasha(asc), w);
    }
    for (final r in _l(s['rel'])) {
      final t = _l(r);
      final a = t[0]! as String;
      final b = t[1]! as String;
      final la = dec(t[2])! as num;
      final lb = dec(t[3])! as num;
      final w = '$t';
      expectSame(t[4], () => te.getTemporalRelationship(a, la, b, lb), w);
      expectSame(t[5], () => te.getNaturalRelationship(a, b), w);
      expectSame(t[6], () => te.getCompoundRelationship(a, la, b, lb), w);
    }
    for (final r in _l(s['tri'])) {
      final m = _m(r);
      final nat = dec(m['nat'])! as Map<String, Object?>;
      final al = dec(m['al'])! as num;
      final by = m['by']! as int;
      final cy = m['cy']! as int;
      final w = '$by $cy $nat $al';
      expectSame(
          m['out'], () => te.calculateTripatakiVedha(by, cy, nat, al), w);
    }
    for (final r in _l(s['vp'])) {
      final m = _m(r);
      final bd = dec(m['bd'])! as Map<String, Object?>;
      expectSame(
          m['out'], () => te.calculateVarshpravesh(bd, m['ty']! as int), '$bd');
    }
    for (final r in _l(s['yl'])) {
      final m = _m(r);
      final vd = dec(m['vd'])! as Map<String, Object?>;
      expectSame(
          m['out'],
          () => te.determineYearLord(vd, m['nal'], m['ms']! as int),
          '$vd ${m['nal']} ${m['ms']}');
    }
  });

  test('lalkitab/engine.py', () {
    final s = _m(g['lalkitab_engine']);
    for (final r in _l(s['ch'])) {
      final m = _m(r);
      final pl = dec(m['pl'])! as Map<String, Object?>;
      final asc = m['asc']! as int;
      final pos = Map<String, Object?>.from(m['pos']! as Map);
      final w = '$pl $asc $pos';
      expectSame(m['lk'], () => le.calculateLkChart(pl, asc), w);
      expectSame(m['ap'], () => le.detectArtificialPlanets(pos), w);
      expectSame(m['bl'], () => le.checkBlindHoroscope(pos), w);
      expectSame(m['dt'], () => le.checkDharmiTeva(pos), w);
      expectSame(m['sl'], () => le.checkSleepingPlanetsAndHouses(pos), w);
    }
    for (final r in _l(s['cyc'])) {
      final t = _l(r);
      final v = dec(t[0])! as num;
      expectSame(t[1], () => le.calculateLk35YearCycle(v), '$v');
    }
    expectSame(
        s['rem'],
        () => [
              for (final p in [...planetNames, 'X', 'Mercury'])
                [p, le.getRemediesForPlanet(p)],
            ],
        'rem');
    for (final r in _l(s['vp'])) {
      final m = _m(r);
      final bd = dec(m['bd'])! as Map<String, Object?>;
      expectSame(
          m['out'], () => le.calculateLkVarshphal(bd, m['ty']! as int), '$bd');
    }
  });

  test('divination/anka_yantra.py', () {
    final s = _m(g['anka_yantra']);
    final ae = AnkaYantraEngine();
    for (final r in _l(s['sq'])) {
      final t = _l(r);
      final n = t[0]! as int;
      expectSame(t[1], () => [ae.generateMagicSquare(n)], '$n');
      expectSame(t[2], () => [ae.generateOddMagicSquare(n)], '$n');
      expectSame(t[3], () => [ae.generateDoublyEvenMagicSquare(n)], '$n');
      expectSame(t[4], () => [ae.generateSinglyEvenMagicSquare(n)], '$n');
    }
    for (final r in _l(s['py'])) {
      final t = _l(r);
      expectSame(
          t[1], () => [ae.generatePlanetaryYantra(t[0]! as String)], '$t');
    }
    for (final r in _l(s['kp'])) {
      final t = _l(r);
      expectSame(t[1], () => ae.katapayadiEncode(t[0]! as String), '$t');
    }
    for (final r in _l(s['fr'])) {
      final t = _l(r);
      expectSame(t[2],
          () => [ae.generateFullReport(t[0]! as int, t[1]! as String)], '$t');
    }
    expectSame(s['def'], ae.generateFullReport, 'default');
  });
  test('divination/prashna.py', () {
    final s = _m(g['prashna']);
    for (final r in _l(s['ar'])) {
      final t = _l(r);
      expectSame(t[1], () => calculateArudhaRashi(t[0]! as int), '$t');
    }
    for (final r in _l(s['ch'])) {
      final t = _l(r);
      expectSame(t[1], () => calculateChhatraRashi(t[0]! as int), '$t');
    }
    List<String>? sl(Object? v) => v == null ? null : _l(v).cast<String>();
    for (final r in _l(s['an'])) {
      final t = _l(r);
      final a = _l(t[0]);
      expectSame(
          t[1],
          () => calculatePrashnaAnalysis(a[0]! as int, a[1]! as int,
              questionNumber: a[2] as int?,
              questionDirection: a[3] as String?,
              activeNadi: a[4] as String?,
              planetsInKendra: sl(a[5]),
              planetsInTrikona: sl(a[6]),
              maleficsInDusthana: sl(a[7]),
              lagnaLordSignIdx: a[8] as int?),
          '$a');
    }
  });
  test('medical/samudrika.py', () {
    for (final r in _l(g['samudrika'])) {
      final t = _l(r);
      final m = (dec(t[0])! as Map<String, Object?>).cast<String, num>();
      final tr = (t[1]! as Map).cast<String, String>();
      expectSame(t[2], () => evaluateSamudrikaTraits(m, tr), '$m $tr');
    }
  });
  test('medical/svara.py', () {
    for (final r in _l(g['svara'])) {
      final t = _l(r);
      final a = _l(t[0]);
      expectSame(
          t[1],
          () => calculateSvaraShastra(
              dt(a[0]), dt(a[1]), a[2]! as int, a[3]! as String,
              queryDirection: a[4] as String?),
          '$a');
    }
  });
  test('medical/gemology.py', () {
    for (final r in _l(g['gemology'])) {
      final t = _l(r);
      final pl = pm(t[0]);
      final hl = <int, String>{
        for (final e in _l(_m(t[2])['map']))
          _l(e)[0]! as int: _l(e)[1]! as String,
      };
      expectSame(t[3], () => calculateComprehensiveGemstones(pl, f(t[1]), hl),
          '$pl ${t[1]} $hl');
    }
  });
  test('medical/ayurveda.py', () {
    final s = _m(g['ayurveda']);
    for (final r in _l(s['p'])) {
      final t = _l(r);
      final pl = pm(t[0]);
      final sb = t[2] == null ? null : pm(t[2]);
      expectSame(t[3], () => calculateAyurvedicProfile(pl, f(t[1]), sb),
          '$pl ${t[1]} $sb');
    }
    for (final r in _l(s['v'])) {
      final t = _l(r);
      final a = _l(t[0]);
      expectSame(
          t[1],
          () => analyzeVitalityPlanet(
              a[0]! as String, f(a[1]), a[2]! as int, f(a[3]), pm(a[4])),
          '$a');
    }
  });
  test('medical/longevity.py', () {
    Map<String, Object?>? om(Object? v) =>
        v == null ? null : dec(v)! as Map<String, Object?>;
    for (final r in _l(g['longevity'])) {
      final m = _m(r);
      final a = _l(m['a']);
      final pl = pm(a[0]);
      final asc = f(a[1]);
      final sun = f(a[2]);
      final moon = f(a[3]);
      final st = om(a[4]);
      expectSame(m['p'], () => calculatePindayu(pl, asc, sun, moon, st), '$a');
      expectSame(m['am'], () => calculateAmsayu(pl, asc), '$a');
      final sl = m['sl'] == null ? null : f(m['sl']);
      expectSame(
          m['n'],
          () => calculateNisargayu(pl, asc, sunLon: sl, planetaryStates: st),
          '$a');
      final pr = om(m['pr']);
      expectSame(
          m['v'],
          () => calculateVarahamihiraAyurdaya(pl, asc, sun, moon,
              planetaryStates: st,
              shadbala: om(m['sb']),
              lagnaBala: dec(m['lb']),
              pindayuResult: pr,
              amsayuResult: m['odd'] == true ? pr : null),
          '$a');
    }
  });
  test('medical/death_prediction.py', () {
    for (final r in _l(g['death_prediction'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      final vd = dec(m['vd']) as List<Object?>?;
      final yd = dec(m['yd']) as List<Object?>?;
      final lr = dec(m['lr']) as Map<String, Object?>?;
      final nt = dec(m['nt']) as Map<String, Object?>?;
      final birth = m['birth'] == null ? null : dt(m['birth']);
      expectSame(
          m['out'],
          () => DeathPredictionEngine(pl, f(m['asc']), f(m['moon']),
                  vimsottariDasha: vd,
                  yoginiDasha: yd,
                  longevityReport: lr,
                  nadiTransits: nt,
                  birthDatetime: birth)
              .generateFullDeathSynthesis(),
          '$pl ${m['asc']} $lr');
    }
  });
  test('mundane/vastu.py', () {
    num n(Object? v) => isFloat(v) ? f(v) : v! as int;
    for (final r in _l(g['vastu'])) {
      final t = _l(r);
      final a = n(t[0]);
      final b = n(t[1]);
      final d = t[2]! as String;
      expectSame(t[3], () => calculateAyadiVargas(a, b), '$a $b');
      expectSame(
          t[4], () => calculateVastuPurushaAnalysis(a, b, d), '$a $b $d');
      expectSame(t[5], () => calculateVastuPurushaAnalysis(a, b), '$a $b');
    }
  });
  test('mundane/samhita.py', () {
    rc.configureRun(['x', '--now', '2026-03-04T05:06:07.123456Z'], const {});
    Map<String, num>? nm(Object? v) => v == null
        ? null
        : {
            for (final e in _l(_m(v)['map']))
              _l(e)[0]! as String:
                  isFloat(_l(e)[1]) ? f(_l(e)[1]) : _l(e)[1]! as int,
          };
    for (final r in _l(g['samhita'])) {
      final t = _l(r);
      final pl = pm(t[0]);
      expectSame(t[3], () => calculateGlobalWorldStatus(pl, nm(t[1]), nm(t[2])),
          '$pl');
      expectSame(t[4], () => calculateSamhitaAnalysis(pl), '$pl');
    }
  });
  test('mundane/sakuna.py', () {
    for (final r in _l(g['sakuna'])) {
      final t = _l(r);
      final snap = dec(t[2])! as Map<String, Object?>;
      expectSame(
        t[3],
        () => evaluateOmen(t[0]! as String, t[1]! as String, snap),
        '$snap',
      );
    }
  });
  test('transit_vedha.py', () {
    Map<String, num> nm(Object? v) => {
          for (final e in _l(_m(v)['map']))
            _l(e)[0]! as String: dec(_l(e)[1])! as num,
        };
    for (final r in _l(g['transit_vedha'])) {
      final t = _l(r);
      final pp = nm(t[0]);
      final np = nm(t[1]);
      final pl = t[2]! as String;
      final h = t[3]! as int;
      final si = t[4]! as int;
      final a = dec(t[5])! as num;
      final b = dec(t[6])! as num;
      final c = dec(t[7])! as num;
      final why = '$pp $np $pl $h $si $a $b $c';
      expectSame(t[10], () => checkMoonLagnaVedha(h, pp, si), why);
      expectSame(t[11], () => checkLagnaVedha(h, pl, pp, si), why);
      expectSame(t[12], () => checkDualReferenceTransit(pl, a, b, c), why);
      expectSame(t[13], () => calculateSaptashalakaChakra(a, pp), why);
      expectSame(t[14], () => checkPrasnaGochara(a, pp), why);
      expectSame(t[15], () => getTransitMoorthy(t[8]! as String), why);
      expectSame(t[16], () => checkKakshyaTransit(pl, a, np), why);
      expectSame(
        t[17],
        () => checkAshtakavargaTransitStrength(dec(t[9])! as num),
        why,
      );
      expectSame(t[18], () => checkSaturnDestructionTransit(a, b, c), why);
    }
  });
  test('matchmaking/engine.py', () {
    encHook = (v) => v is PyFraction
        ? {
            'frac': [v.numerator.toInt(), v.denominator.toInt()],
          }
        : null;
    addTearDown(() => encHook = null);
    for (final r in _l(g['matchmaking'])) {
      final t = _l(r);
      final b = dec(t[0])! as Map<String, Object?>;
      final gl = dec(t[1])! as Map<String, Object?>;
      final c = dec(t[2])! as Map<String, Object?>;
      final why = '$b $gl $c';
      expectSame(t[3], () => mm.evaluate(b, gl, c), why);
      expectSame(t[4], () => mm.evaluateSingle(b, gl, c), why);
      if (t[5] == null) {
        continue;
      }
      expectSame(
        t[5],
        () => mm.ashtakoota(b, gl, mm.resolveConfig(c)),
        why,
      );
    }
  });
  test('matchmaking/chart_input.py', () {
    for (final r in _l(g['chart_input'])) {
      final t = _l(r);
      final pl = (dec(t[0])! as Map).map(
        (k, v) => MapEntry(k as String, (v! as num).toDouble()),
      );
      final asc = (t[1] as num?)?.toDouble();
      final o = _l(dec(t[2]));
      expectSame(
        t[3],
        () => ci.personFromChart(
          pl,
          asc,
          o[0] as bool?,
          o[1] as bool?,
          o[2] as bool?,
        ),
        '$pl $asc $o',
      );
    }
  });
  test('relationship/master_engine.py', () {
    rc.configureRun(['x', '--now', '2026-03-04T05:06:07.123456Z'], const {});
    Map<String, double>? dm(Object? v) => v == null
        ? null
        : {
            for (final e in (v as Map<String, Object?>).entries)
              e.key: e.value! as double,
          };
    MasterMarriageEngine build(Map<String, Object?> kw) => MasterMarriageEngine(
          birthData: kw['birth_data'] as Map<String, Object?>?,
          planets: dm(kw['planets']),
          ascLon: kw['asc_lon'] as double?,
          moonLon: kw['moon_lon'] as double?,
          d9Planets: dm(kw['d9_planets']),
          d9AscLon: kw['d9_asc_lon'] as double?,
          dashaData: kw['dasha_data'] as List<Object?>?,
          jaiminiData: kw['jaimini_data'] as Map<String, Object?>?,
          tajikaData: kw['tajika_data'] as Map<String, Object?>?,
          kpData: kw['kp_data'] as Map<String, Object?>?,
          planetaryStates: kw['planetary_states'] as Map<String, Object?>?,
          currentMundanePlanets:
              kw['current_mundane_planets'] as Map<String, Object?>?,
          currentYearAge: kw['current_year_age'] as num?,
          analysisWindowDays: kw['analysis_window_days'],
          analysisStartDt: kw['analysis_start_dt'],
          additionalDashas: kw['additional_dashas'] as Map<String, Object?>?,
          systemContext: kw['system_context'] as Map<String, Object?>?,
        );
    final meths = <String, Object? Function(MasterMarriageEngine)>{
      'analyze_parashari': (e) => e.analyzeParashari(),
      'analyze_jaimini': (e) => e.analyzeJaimini(),
      'analyze_nadi': (e) => e.analyzeNadi(),
      'analyze_tajika': (e) => e.analyzeTajika(),
      'analyze_kp': (e) => e.analyzeKp(),
      'analyze_horary_prasna': (e) => e.analyzeHoraryPrasna(),
      'analyze_core_classics': (e) => e.analyzeCoreClassics(),
      'analyze_additional_classics': (e) => e.analyzeAdditionalClassics(),
      'analyze_specific_nadis': (e) => e.analyzeSpecificNadis(),
      'analyze_sage_texts': (e) => e.analyzeSageTexts(),
      'analyze_biological_medical': (e) => e.analyzeBiologicalMedical(),
      'analyze_spatial_architectural': (e) => e.analyzeSpatialArchitectural(),
      'analyze_dharma_smriti': (e) => e.analyzeDharmaSmriti(),
      'analyze_samudrika_nimitta': (e) => e.analyzeSamudrikaNimitta(),
      'analyze_affair_index': (e) => e.analyzeAffairIndex(),
      'analyze_esoteric_remedial': (e) => e.analyzeEsotericRemedial(),
      'analyze_practical_synthesis': (e) => e.analyzePracticalSynthesis(),
      'analyze_scholarly_notes': (e) => e.analyzeScholarlyNotes(),
    };
    var i = 0;
    for (final r in _l(g['master_engine'])) {
      final t = _l(r);
      final kw = dec(t[0])! as Map<String, Object?>;
      final w = 'row ${i++}';
      if (t[2] == null) {
        expectSame(t[1], () => build(kw), w);
        continue;
      }
      for (final e in _l(_m(t[1])['map'])) {
        final m = _l(e)[0]! as String;
        expectSame(_l(e)[1], () => meths[m]!(build(kw)), '$w $m');
      }
      expectSame(t[2], () => build(kw).generateCompleteAnalysis(), '$w full');
    }
  });
  test('astronomy/eclipse_service.py', () {
    expect(ensureJme(), isTrue, reason: 'de440.bsp kernel required');
    final svc = EclipseService();
    var i = 0;
    for (final r in _l(g['eclipse'])) {
      final t = _l(r);
      final w = 'row ${i++} ${t[0]}';
      if (t[0] == 'year') {
        expectSame(
            t[5],
            () => svc.getEclipsesForYear(
                t[1]! as int, f(t[2]), f(t[3]), t[4]! as String),
            w);
      } else if (t[0] == 'lunar') {
        expectSame(
            t[5],
            () => svc.nextLunarEclipse(
                f(t[1]), f(t[2]), f(t[3]), t[4]! as String),
            w);
      } else {
        expectSame(
            t[5],
            () => svc.nextSolarEclipse(
                f(t[1]), f(t[2]), f(t[3]), t[4]! as String),
            w);
      }
    }
    expect(i, 44);
  });
  test('main.py inline calculations', () {
    final s = _m(g['main_inline']);
    var n = 0;
    for (final r in _l(s['kp_new'])) {
      final t = _l(r);
      expectSame(
          t[6],
          () => mc.kpNewSystem(f(t[0]), f(t[1]), f(t[2]), dt(t[3]),
              _l(t[4]).cast<String>(), t[5]! as String),
          'kp_new ${n++}');
    }
    for (final r in _l(s['varsha'])) {
      final t = _l(r);
      expectSame(t[2], () => mc.getVarshaChart(dt(t[0]), _m(dec(t[1]))),
          'varsha ${n++}');
    }
    for (final r in _l(s['bhava_ranks'])) {
      final t = _l(r);
      Map<String, Object?> build() {
        final houses = <Object?, Object?>{};
        final hm = _l(_l(_m(t[0])['map'])[0])[1];
        for (final e in _l(_m(hm)['map'])) {
          houses[_l(e)[0]] = dec(_l(e)[1]);
        }
        return {'houses': houses};
      }

      expectSame(t[1], () => mc.addBhavaBalaRanks(build()), 'bhava ${n++}');
    }
    for (final r in _l(s['tables'])) {
      final t = _l(r);
      final pl = pm(t[0]);
      final asc = f(t[1]);
      final st = t[2] == null ? null : _m(dec(t[2]));
      final w = 'tables ${n++}';
      expectSame(t[3], () => mc.dispositorChains(pl), '$w disp');
      expectSame(t[4], () => mc.argalaReport(pl), '$w argala');
      expectSame(t[5], () => mc.planetaryAnalysis(pl, asc, st), '$w pa');
      expectSame(t[6], () => mc.houseLordsTable(pl, asc), '$w lords');
      expectSame(t[7], () => mc.aspectTables(pl, asc), '$w aspects');
      expectSame(t[8], () => mc.nadiConnections(pl), '$w nadi');
      expectSame(t[9], () => mc.tajikaAspectPairs(pl), '$w tajika');
      final pt = t[12] == null ? pl : pm(t[12]);
      expectSame(t[10], () => mc.nakshatraAttributes(pt, asc), '$w nak');
      expectSame(t[11], () => mc.signAttributes(pt, asc), '$w sign');
    }
    for (final r in _l(s['horary'])) {
      final t = _l(r);
      expectSame(
          t[4],
          () => mc.kpHoraryFromMoon(f(t[0]), dt(t[1]), f(t[2]), f(t[3])),
          'horary ${n++}');
    }
    expect(n, 7 + 8 + 40 + 150 + 30);
  });
}

const planetNames = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
  'Rahu',
  'Ketu',
];
