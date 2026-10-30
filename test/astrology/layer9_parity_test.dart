// Parity: the smaller astrology modules ported after the yoga engine,
// against Python goldens (tool/astrology_parity/gen_layer9_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/core/core.dart' as core;
import 'package:nirnay_flutter/astrology/dasha/dasha.dart' as dd;
import 'package:nirnay_flutter/astrology/dasha/engine.dart' as de;
import 'package:nirnay_flutter/astrology/dasha/mudda.dart' as mu;
import 'package:nirnay_flutter/astrology/jaimini/longevity.dart' as jl;
import 'package:nirnay_flutter/astrology/jaimini/strength.dart' as js;
import 'package:nirnay_flutter/astrology/jaimini/yogas.dart' as jy;

import 'package:nirnay_flutter/astrology/divination/numerology.dart' as nu;
import 'package:nirnay_flutter/astrology/nadi_systems/core.dart' as nc;
import 'package:nirnay_flutter/astrology/tajika/patyayini.dart' as tp;
import 'package:nirnay_flutter/astrology/tajika/sahams.dart' as ts;
import 'package:nirnay_flutter/astrology/lalkitab/debts.dart' as lkd;
import 'package:nirnay_flutter/astrology/nadi/panchapakshi.dart' as ppk;
import 'package:nirnay_flutter/astrology/tajika/yogas.dart' as tyg;
import 'package:nirnay_flutter/astrology/bhrigu/engine.dart' as bhe;
import 'package:nirnay_flutter/astrology/jaimini/lagnas.dart' as jlg;
import 'package:nirnay_flutter/astrology/kp/aspects.dart' as kpa;
import 'package:nirnay_flutter/astrology/nadi_systems/non_sage_nadi.dart'
    as nsn;
import 'package:nirnay_flutter/astrology/jaimini/transits.dart' as jtr;
import 'package:nirnay_flutter/astrology/nadi/transits.dart' as ntr;
import 'package:nirnay_flutter/astrology/jaimini/engine.dart' as jen;
import 'package:nirnay_flutter/astrology/jaimini/jaimini.dart' as jpk;
import 'package:nirnay_flutter/astrology/nadi/engine.dart' as nen;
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

/// Kuttha contact lists sorted, as the fixture stores them (Python builds
/// them from set iteration, whose order is per process).
Object? _sortContacts(Object? v) {
  if (v is Map<String, Object?>) {
    return {
      for (final MapEntry(:key, :value) in v.entries)
        key: (key == 'benefic_contacts' || key == 'malefic_contacts') &&
                value is List
            ? ([...value.cast<String>()]..sort())
            : _sortContacts(value),
    };
  }
  if (v is List) {
    return [for (final x in v) _sortContacts(x)];
  }
  return v;
}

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

  test('dasha/engine.py', () {
    final s = _m(g['dasha_engine']);
    for (final r in _l(s['rows'])) {
      final row = _m(r);
      final pl = pm(row['pl']);
      final asc = f(row['asc']);
      final d = dt(row['date']);
      final bd = <String, Object>{'planets': pl, 'ascendant': asc, 'date': d};
      if (row['ad'] != null) {
        bd['ascendant_degree'] = f(row['ad']);
      }
      if (row['gender'] != null) {
        bd['gender'] = row['gender']!;
      }
      final moon = pl['Moon']!;
      final sun = pl['Sun']!;
      final ascS = pyInt(asc / 30);
      final w = '${row['pl']} ${row['asc']} ${row['date']}';
      final sa = _l(row['sub_args']);
      expectSame(
        row['sub'],
        () => de.subtractPeriod(
          d,
          sa[0]! as int,
          sa[1]! as int,
          isFloat(sa[2]) ? f(sa[2]) : sa[2]! as int,
        ),
        'sub $w',
      );
      expectSame(row['bal'], () => de.getDashaBalance(moon, d), 'bal $w');
      final k = _l(s['rows']).indexOf(r);
      expectSame(
        row['vim'],
        () => de.generateVimsottariSequence(
          bd,
          depth: k < 2 ? 5 : (k % 3) + 1,
        ),
        'vim $w',
      );
      expectSame(row['yog_bal'], () => de.getYoginiBalance(moon, d), w);
      expectSame(
        row['yog'],
        () => de.generateYoginiSequence(bd, depth: (k % 3) + 1),
        'yog $w',
      );
      expectSame(
        row['chara'],
        () => de.getCharaDashaSequence(bd, depth: (k % 3) + 1),
        'chara $w',
      );
      expectSame(row['nar'], () => de.calculateNarayanaDasha(ascS, pl), w);
      expectSame(row['drig'], () => de.calculateDrigDasha(ascS, pl), w);
      expectSame(row['shoola'], () => de.calculateShoolaDasha(ascS, pl), w);
      expectSame(row['kcd'], () => de.calculateKaalaChakraDasha(moon), w);
      expectSame(
        row['cond'],
        () => de.checkConditionDashas(bd, pl, ascS, sun, moon),
        'cond $w',
      );
      expectSame(row['sthira0'], () => de.getSthiraDasha(bd), w);
      expectSame(row['nav'], () => de.calculateNavamshaDasha(asc, pl), w);
      expectSame(row['mand'], () => de.calculateMandookaDasha(ascS, pl), w);
      final named = <String, Object Function(Map<String, Object>)>{
        'ashtottari': de.calculateAshtottariDasha,
        'shodashottari': de.calculateShodashottariDasha,
        'dwisaptati': de.calculateDwisaptatiDasha,
        'dwadashottari': de.calculateDwadashottariDasha,
        'shat_trimshat': de.calculateShatTrimshatDasha,
        'panchottari': de.calculatePanchottariDasha,
        'shatabdika': de.calculateShatabdikaDasha,
        'chaturashiti': de.calculateChaturashitiDasha,
        'shastihayani': de.calculateShastihayaniDasha,
        'saptashiti': de.calculateSaptashitiDasha,
        'sthira': de.calculateSthiraDasha,
        'kendra': de.calculateKendraDasha,
        'karaka': de.calculateKarakaDasha,
        'yogardha': de.calculateYogardhaDasha,
        'naisargika': de.calculateNaisargikaDasha,
        'panchasvara': de.calculatePanchasvaraDasha,
        'sandhya': de.calculateSandhyaDasha,
        'trikona': de.calculateTrikonaDasha,
        'tara': de.calculateTaraDasha,
        'shishu': de.calculateShishuDasha,
        'chakra': de.calculateChakraDasha,
      };
      for (final MapEntry(key: n, value: fn) in named.entries) {
        expectSame(row[n], () => fn(bd), '$n $w');
      }
      final bb = <String, List<num>>{
        for (final (p, x) in _entries(row['bb']))
          p! as String: [for (final v in _l(x)) v! as int],
      };
      expectSame(
        row['avd'],
        () => de.calculateAshtakavargaDasha(bd, bb),
        'avd $w',
      );
      final ly = <String, num>{
        for (final (p, x) in _entries(row['ly']))
          p! as String: isFloat(x) ? f(x) : x! as int,
      };
      expectSame(row['ayur'], () => de.calculateAyurDasha(bd, ly), 'ayur $w');
      final pa = row['pa'];
      expectSame(
        row['pachaka'],
        () => de.calculatePachakaDasha(isFloat(pa) ? f(pa) : pa! as int),
        'pachaka $w',
      );
    }
    for (final r in _l(s['sign_rows'])) {
      final row = _m(r);
      final pl = pm(row['pl']);
      final sIdx = row['s']! as int;
      final occ = <int, List<String>>{};
      for (final MapEntry(key: p, value: lon) in pl.entries) {
        (occ[pyInt(lon / 30)] ??= []).add(p);
      }
      final w = '${row['pl']} $sIdx';
      final planets = [
        'Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', //
        'Rahu', 'Ketu',
      ];
      final sc = _l(row['score']);
      for (var i = 0; i < planets.length; i++) {
        expectSame(
          sc[i],
          () => de.getPlanetStrengthScore(planets[i], pl, occ),
          'score $w',
        );
      }
      expectSame(
        row['lord'],
        () {
          final (lon, name) = de.getStrongerLordSign(sIdx, pl, occ);
          return [lon, name];
        },
        'lord $w',
      );
      expectSame(row['cy'], () => de.calculateCharaYears(sIdx, pl, occ), w);
      expectSame(row['np'], () => de.getNarayanaPeriod(sIdx, pl), w);
      expectSame(row['ra'], () => de.getRashiAspects(sIdx), w);
    }
  });

  test('dasha/__init__.py exports', () {
    expect(
        identical(dd.calculateAshtakavargaDasha, de.calculateAshtakavargaDasha),
        isTrue);
    expect(identical(dd.calculateAshtottariDasha, de.calculateAshtottariDasha),
        isTrue);
    expect(identical(dd.calculateAyurDasha, de.calculateAyurDasha), isTrue);
    expect(identical(dd.calculateChakraDasha, de.calculateChakraDasha), isTrue);
    expect(
        identical(dd.calculateChaturashitiDasha, de.calculateChaturashitiDasha),
        isTrue);
    expect(identical(dd.calculateDrigDasha, de.calculateDrigDasha), isTrue);
    expect(
        identical(
            dd.calculateDwadashottariDasha, de.calculateDwadashottariDasha),
        isTrue);
    expect(identical(dd.calculateDwisaptatiDasha, de.calculateDwisaptatiDasha),
        isTrue);
    expect(
        identical(dd.calculateKaalaChakraDasha, de.calculateKaalaChakraDasha),
        isTrue);
    expect(identical(dd.calculateKarakaDasha, de.calculateKarakaDasha), isTrue);
    expect(identical(dd.calculateKendraDasha, de.calculateKendraDasha), isTrue);
    expect(identical(dd.calculateMandookaDasha, de.calculateMandookaDasha),
        isTrue);
    expect(identical(dd.calculateNaisargikaDasha, de.calculateNaisargikaDasha),
        isTrue);
    expect(identical(dd.calculateNarayanaDasha, de.calculateNarayanaDasha),
        isTrue);
    expect(identical(dd.calculateNavamshaDasha, de.calculateNavamshaDasha),
        isTrue);
    expect(
        identical(dd.calculatePachakaDasha, de.calculatePachakaDasha), isTrue);
    expect(
        identical(dd.calculatePanchasvaraDasha, de.calculatePanchasvaraDasha),
        isTrue);
    expect(
        identical(dd.calculatePanchottariDasha, de.calculatePanchottariDasha),
        isTrue);
    expect(
        identical(dd.calculateSandhyaDasha, de.calculateSandhyaDasha), isTrue);
    expect(identical(dd.calculateSaptashitiDasha, de.calculateSaptashitiDasha),
        isTrue);
    expect(
        identical(dd.calculateShastihayaniDasha, de.calculateShastihayaniDasha),
        isTrue);
    expect(
        identical(dd.calculateShatTrimshatDasha, de.calculateShatTrimshatDasha),
        isTrue);
    expect(identical(dd.calculateShatabdikaDasha, de.calculateShatabdikaDasha),
        isTrue);
    expect(identical(dd.calculateShishuDasha, de.calculateShishuDasha), isTrue);
    expect(
        identical(
            dd.calculateShodashottariDasha, de.calculateShodashottariDasha),
        isTrue);
    expect(identical(dd.calculateShoolaDasha, de.calculateShoolaDasha), isTrue);
    expect(identical(dd.calculateSthiraDasha, de.calculateSthiraDasha), isTrue);
    expect(identical(dd.calculateTaraDasha, de.calculateTaraDasha), isTrue);
    expect(
        identical(dd.calculateTrikonaDasha, de.calculateTrikonaDasha), isTrue);
    expect(
        identical(dd.calculateVarnadaDasha, de.calculateVarnadaDasha), isTrue);
    expect(identical(dd.calculateYogardhaDasha, de.calculateYogardhaDasha),
        isTrue);
    expect(identical(dd.checkConditionDashas, de.checkConditionDashas), isTrue);
    expect(
        identical(dd.generateVimsottariSequence, de.generateVimsottariSequence),
        isTrue);
    expect(identical(dd.generateYoginiSequence, de.generateYoginiSequence),
        isTrue);
    expect(
        identical(dd.getCharaDashaSequence, de.getCharaDashaSequence), isTrue);
    expect(identical(dd.getDashaBalance, de.getDashaBalance), isTrue);
    expect(identical(dd.getDurationYmd, core.getDurationYmd), isTrue);
    expect(identical(dd.getSthiraDasha, de.getSthiraDasha), isTrue);
    expect(identical(dd.calculateMuddaDasha, mu.calculateMuddaDasha), isTrue);
  });

  test('tajika/patyayini.py, tajika/sahams.py', () {
    final s = _m(g['tajika_small']);
    for (final r in _l(s['rows'])) {
      final m = _m(r);
      expectSame(
          m['out'],
          () => tp.calculatePatyayiniDasha(pm(m['pl']), f(m['asc'])),
          '${m['pl']}');
    }
    expectSame(s['sahams'], () => ts.sahams, 'SAHAMS');
  });

  test('divination/numerology.py, nadi_systems/core.py', () {
    final s = _m(g['numerology_nadi_core']);
    final old = encHook;
    encHook = (v) => v is BigInt ? {'bigint': v.toString()} : null;
    try {
      for (final r in _l(s['nums'])) {
        final m = _m(r);
        final w = m['in']! as String;
        expectSame(m['enc'], () => nu.katapayadiEncode(w), 'enc $w');
        expectSame(m['num'], () => nu.getKatapayadiNumber(w), 'num $w');
      }
    } finally {
      encHook = old;
    }
    final ns = nc.NadiSystem();
    for (final r in _l(s['amsa'])) {
      final m = _m(r);
      expectSame(
          m['out'],
          () => ns.calculateNadiAmsa(f(m['lon']), m['st']! as String),
          '${m['lon']} ${m['st']}');
    }
  });

  test('lalkitab/debts.py, nadi/panchapakshi.py', () {
    final s = _m(g['debts_panchapakshi']);
    final eng = lkd.LalKitabDebtEngine();
    for (final r in _l(s['debts'])) {
      final m = _m(r);
      final inp = dec(m['in'])! as Map<String, Object?>;
      expectSame(m['out'], () => eng.getDebts(inp), '$inp');
    }
    for (final r in _l(s['jan'])) {
      final t = _l(r);
      expectSame(
          t[2], () => ppk.getJanmaPakshi(t[0]! as int, t[1]! as bool), '$t');
    }
    for (final r in _l(s['rows'])) {
      final m = _m(r);
      final a = _l(m['a']);
      expectSame(
          m['out'],
          () => ppk.calculatePanchapakshi(
              dt(a[0]),
              dt(a[1]),
              dt(a[2]),
              dt(a[3]),
              a[4]! as int,
              a[5]! as bool,
              a[6]! as int,
              a[7] as bool?),
          '$a');
    }
  });

  test('tajika/yogas.py', () {
    final s = _m(g['tajika_yogas']);
    final eng = tyg.TajikaYogaEngine();
    final methods =
        <String, Object? Function(String, String, Map<String, Object?>)>{
      'check_ithasala': eng.checkIthasala,
      'check_easarpha': eng.checkEasarpha,
      'check_nakta': eng.checkNakta,
      'check_yamaya': eng.checkYamaya,
      'check_manau': eng.checkManau,
      'check_kamboola': eng.checkKamboola,
      'check_gairi_kamboola': eng.checkGairiKamboola,
      'check_rudda': eng.checkRudda,
      'check_duhphali_kutth': eng.checkDuhphaliKutth,
      'check_dutthota_davira': eng.checkDutthotaDavira,
      'check_tambira': eng.checkTambira,
      'check_kutta': eng.checkKutta,
      'check_durapha': eng.checkDurapha,
      'calculate_all_yogas': eng.calculateAllYogas,
      'analyze': (l, k, c) => _sortContacts(eng.analyze(l, k, c)),
    };
    for (final r in _l(s['rows'])) {
      final m = _m(r);
      final ctx = dec(m['ctx'])! as Map<String, Object?>;
      for (final p in _l(m['pairs'])) {
        final t = _l(p);
        final lg = t[0]! as String;
        final ky = t[1]! as String;
        for (final MapEntry(key: name, value: want) in _m(t[2]).entries) {
          expectSame(
              want, () => methods[name]!(lg, ky, ctx), '$name $lg $ky $ctx');
        }
      }
      final gl = _m(m['glob']);
      expectSame(gl['khallasara'], () => eng.checkKhallasara(ctx), 'kh $ctx');
      expectSame(gl['ikkavala'], () => eng.checkIkkavala(ctx), 'ik $ctx');
      expectSame(gl['induvara'], () => eng.checkInduvara(ctx), 'in $ctx');
    }
    final misc = _m(s['misc']);
    for (final a in _l(misc['aspect'])) {
      final t = _l(a);
      expect(eng.getTajikaAspect(t[0]! as int, t[1]! as int), t[2],
          reason: '$t');
    }
    for (final a in _l(misc['rank'])) {
      final t = _l(a);
      expect(eng.getPlanetSpeedRank(t[0]! as String), t[1], reason: '$t');
    }
    for (final a in _l(misc['orb'])) {
      final t = _l(a);
      expectSame(t[2],
          () => eng.getMeanDeeptamsha(t[0]! as String, t[1]! as String), '$t');
    }
    final kh = _l(misc['kh_none']);
    expectSame(kh[0], eng.checkKhallasara, 'kh none');
    expectSame(kh[1], () => eng.checkKhallasara({}), 'kh empty');
  });

  test(
      'bhrigu/engine.py, jaimini/lagnas.py, kp/aspects.py, '
      'nadi_systems/non_sage_nadi.py', () {
    final s = _m(g['small4']);
    for (final r in _l(s['bh'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      expectSame(
          m['out'], () => bhe.getBhriguPermutationKeys(pl, f(m['asc'])), '$pl');
    }
    for (final r in _l(s['bcp'])) {
      final t = _l(r);
      expectSame(t[2],
          () => bhe.calculateBhriguChakraPaddhati(t[0]! as int, f(t[1])), '$t');
    }
    for (final r in _l(s['vl'])) {
      final t = _l(r);
      expect(jlg.getVarnadaLagnaSign(t[0]! as int, t[1]! as int), t[2],
          reason: '$t');
    }
    for (final r in _l(s['lg'])) {
      final m = _m(r);
      final a = _l(m['a']);
      expectSame(
          m['out'],
          () => jlg.calculateAllJaiminiLagnas(
              f(a[0]), f(a[1]), f(a[2]), dt(a[3]), dt(a[4])),
          '$a');
    }
    for (final r in _l(s['tb'])) {
      final t = _l(r);
      final (s0, d, rt) = (f(t[0]), f(t[1]), f(t[2]));
      final w = '$t';
      expectSame(t[3], () => jlg.calculateTimeBasedLagna(s0, d, rt), w);
      expectSame(t[4], () => jlg.calculatePranapadaLagnaLongitude(s0, d), w);
      expectSame(t[5], () => jlg.calculateSreeLagnaProportional(s0, d), w);
      expectSame(t[6], () => jlg.calculateInduLagna(s0, d), w);
      expect(jlg.isOddSign(pyIntMod(pyInt(d), 50) - 25), t[7], reason: w);
    }
    for (final r in _l(s['kp'])) {
      final m = _m(r);
      final pl = pm(m['pl']);
      final cusps = [for (final c in _l(m['cusps'])) f(c)];
      final orb = f(m['orb']);
      final w = '$pl $cusps $orb';
      expectSame(m['pa'], () => kpa.calculatePlanetaryAspects(pl), w);
      expectSame(m['pao'], () => kpa.calculatePlanetaryAspects(pl, orb), w);
      expectSame(m['ha'], () => kpa.calculateHouseAspects(cusps, pl), w);
      expectSame(m['hao'], () => kpa.calculateHouseAspects(cusps, pl, orb), w);
    }
    final nn = nsn.NonSageNadi();
    for (final r in _l(s['ns'])) {
      final m = _m(r);
      final bd = dec(m['bd'])! as Map<String, Object?>;
      final t = m['t']! as String;
      expectSame(m['ck'], () => nn.calculateChandraKalaNadi(bd), '$bd');
      expectSame(m['pn'], () => nn.calculatePlanetaryNadi(t, bd), '$t $bd');
    }
  });

  test('nadi/transits.py, jaimini/transits.py', () {
    final s = _m(g['transits']);
    for (final r in _l(s['dirs'])) {
      final t = _l(r);
      expect(ntr.getDirection(t[0]! as int), t[1], reason: '$t');
    }
    for (final r in _l(s['rows'])) {
      final m = _m(r);
      final nat = pm(m['nat']);
      final tr = pm(m['tr']);
      final d9 = pm(m['d9']);
      final asc = f(m['asc']);
      final w = '$nat $tr $d9 $asc';
      expectSame(m['bnn'], () => ntr.analyzeBnnTransits(nat, tr), w);
      expectSame(m['dir'], () => ntr.checkDirectionalTransit(tr, nat), w);
      expectSame(m['ntr'],
          () => ntr.checkNavamsaTulyaRasiTransit(tr, nat, d9, asc), w);
      expectSame(m['a600'], () => ntr.check600AmshaTransit(tr, nat), w);
      expectSame(
          m['prog'], () => ntr.checkBhriguProgression(nat, f(m['age'])), w);
      expectSame(m['al'], () => jtr.checkArudhaLagnaTransit(tr, nat, asc), w);
      expectSame(m['kl'], () => jtr.checkKarakamshaTransit(tr, nat, d9), w);
      expectSame(m['ul'], () => jtr.checkUpapadaTransit(tr, nat, asc), w);
      expectSame(
          m['am'], () => jtr.checkAmshaLagnaTransit(tr, f(m['ascd9'])), w);
      expectSame(m['tri'], () => jtr.checkTrinityTransit(tr, nat, asc), w);
      expectSame(m['trig'],
          () => jtr.checkTrinityTransit(tr, nat, asc, m['g']! as String), w);
    }
  });

  test('nadi/engine.py', () {
    final s = _m(g['nadi_engine']);
    for (final r in _l(s['prog'])) {
      final t = _l(r);
      expectSame(
          t[3],
          () => nen.calculateNadiProgression(t[0]! as String, f(t[1]), f(t[2])),
          '$t');
    }
    for (final r in _l(s['d150'])) {
      final t = _l(r);
      expectSame(t[1], () => nen.calculateD150Nadiamsa(f(t[0])), '$t');
    }
    for (final r in _l(s['p600'])) {
      final t = _l(r);
      final bd = dec(t[0])! as Map<String, Object?>;
      expectSame(
          t[2], () => nen.calculateNadiamsa600Progression(bd, f(t[1])), '$t');
    }
    const n = {'Sun': 10.0, 'Moon': 130.0, 'Jupiter': 190.5};
    const t = {'Jupiter': 15.0, 'Saturn': 250.0, 'Uranus': 3.0};
    expect(nen.calculateBnnTransits(n, t), ntr.analyzeBnnTransits(n, t));
  });

  test('jaimini/__init__.py exports', () {
    expect(identical(jpk.allArudhas, jen.allArudhas), isTrue);
    expect(identical(jpk.calculateArgala, jen.calculateArgala), isTrue);
    expect(identical(jpk.calculateArudha, jen.calculateArudha), isTrue);
    expect(
        identical(
            jpk.calculateJaiminiCharaParyaya, jen.calculateJaiminiCharaParyaya),
        isTrue);
    expect(
        identical(jpk.calculateJaiminiDrekkanaDasha,
            jen.calculateJaiminiDrekkanaDasha),
        isTrue);
    expect(
        identical(
            jpk.calculateJaiminiTrikonaDasha, jen.calculateJaiminiTrikonaDasha),
        isTrue);
    expect(identical(jpk.calculateMoolaDasha, jen.calculateMoolaDasha), isTrue);
    expect(identical(jpk.calculateSuryaDasha, jen.calculateSuryaDasha), isTrue);
    expect(identical(jpk.charaKarakas, jen.charaKarakas), isTrue);
    expect(
        identical(jpk.getArudhaPadasReport, jen.getArudhaPadasReport), isTrue);
    expect(identical(jpk.getFormattedArudhas, jen.getFormattedArudhas), isTrue);
    expect(identical(jpk.getKarakamshaInfo, jen.getKarakamshaInfo), isTrue);
    expect(identical(jpk.sthiraKarakas, jen.sthiraKarakas), isTrue);
    expect(identical(jpk.checkAmshaLagnaTransit, jtr.checkAmshaLagnaTransit),
        isTrue);
    expect(identical(jpk.checkArudhaLagnaTransit, jtr.checkArudhaLagnaTransit),
        isTrue);
    expect(identical(jpk.checkKarakamshaTransit, jtr.checkKarakamshaTransit),
        isTrue);
    expect(identical(jpk.checkTrinityTransit, jtr.checkTrinityTransit), isTrue);
    expect(identical(jpk.checkUpapadaTransit, jtr.checkUpapadaTransit), isTrue);
  });
}
