// Parity: constants.py, utils.py, horoscope/divisional.py,
// horoscope/aspects.py and knowledge/* against Python goldens.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/constants.dart' as c;
import 'package:nirnay_flutter/astrology/horoscope/aspects.dart' as asp;
import 'package:nirnay_flutter/astrology/horoscope/divisional.dart';
import 'package:nirnay_flutter/astrology/utils.dart' as u;

import 'layer2_data_index.dart';
import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/layer2_goldens.json.gz');

List<Object?> sec(String k) => g[k]! as List<Object?>;

Object? dec(Object? v) {
  if (v is Map) {
    if (v.containsKey('f')) {
      return f(v);
    }
    if (v.containsKey('dt')) {
      return dt(v);
    }
    if (v.containsKey('map')) {
      return {
        for (final e in v['map'] as List) dec((e as List)[0]): dec(e[1]),
      };
    }
  }
  if (v is List) {
    return [for (final x in v) dec(x)];
  }
  return v;
}

Map<String, double> pm(Object? v) => (dec(v)! as Map).cast<String, double>();
Map<String, double?> pmn(Object? v) => (dec(v)! as Map).cast<String, double?>();
num? numOrNull(Object? v) => dec(v) as num?;

Map<String, Object?> birth(Object? v) {
  final m = (dec(v)! as Map).cast<String, Object?>();
  m['planets'] = (m['planets']! as Map).cast<String, double>();
  return m;
}

void main() {
  encHook = (v) => v is c.LalKitabRemedy ? v.toDict() : null;

  test('data constants (constants.py + knowledge/*)', () {
    final data = g['data']! as Map<String, Object?>;
    var n = 0;
    for (final MapEntry(key: mod, value: items) in data.entries) {
      final idx = dataIndex[mod]!;
      final names = [for (final it in items! as List) (it as List)[0]];
      expect(idx.keys.toList(), names, reason: '$mod names');
      for (final it in items as List) {
        final name = (it as List)[0] as String;
        expectSame(it[1], () => idx[name], '$mod.$name');
        n++;
      }
    }
    expect(n, greaterThan(240));
  });

  test('divisional (all charts, edge longitudes, invalid n)', () {
    var bigInt = 0;
    for (final x in sec('divisional')) {
      final l = x! as List;
      final lon = f(l[0]);
      final n = l[1] as int;
      final exp = l[2];
      if (lon.abs() >= 30 * 9223372036854775808.0 && !isError(exp)) {
        // int(lon / 30) >= 2**63 here: Python carries an arbitrary-precision
        // int, Dart's int is 64-bit, so py_compat.pyInt refuses instead of
        // saturating. Known limit, see docs/PORTING_TRACKER.md. Charts whose
        // sign comes from the exact zodiac division normalise first and match.
        final Division actual;
        try {
          actual = divisional(lon, n);
        } on UnsupportedError {
          bigInt++;
          continue;
        }
        expectSame(exp, () => actual, 'D$n($lon)');
        continue;
      }
      expectSame(l[2], () => divisional(lon, n), 'D$n($lon)');
    }
    expect(bigInt, lessThan(60));
  });

  test('aspects', () {
    final st = g['aspects_static']! as Map<String, Object?>;
    for (final x in st['drishti']! as List) {
      final l = x as List;
      expectSame(l[1], () => asp.getGrahaDrishtiHouses(l[0] as String), 'gd');
    }
    for (final x in st['drishtiModes']! as List) {
      final l = x as List;
      expectSame(
        l[3],
        () => asp.getGrahaDrishtiHouses(
          l[0] as String,
          l[1] as String?,
          l[2] as bool?,
        ),
        'gdm ${l[0]} ${l[1]} ${l[2]}',
      );
    }
    for (final x in st['rashi']! as List) {
      final l = x as List;
      expectSame(l[1], () => asp.getRashiAspects(l[0] as int), 'ra ${l[0]}');
    }
    var i = 0;
    for (final x in sec('aspects')) {
      final e = x! as Map<String, Object?>;
      final p = pm(e['p']);
      final q = pm(e['q']);
      final asc = e['asc']! as int;
      final h = e['h']! as int;
      final t = e['t']! as String;
      final a = e['a']! as String;
      final mo = f(e['mo']);
      final w = '#$i';
      expectSame(e['houses'], () => asp.getAspectsToHouse(h, asc, p), w);
      expectSame(e['toPlanet'], () => asp.getAspectsToPlanet(t, p), w);
      final nm = e['nm']! as String;
      expectSame(
        e['housesNm'],
        () => asp.getAspectsToHouse(h, asc, p, nm),
        '$w $nm',
      );
      expectSame(
        e['toPlanetNm'],
        () => asp.getAspectsToPlanet(t, p, nm),
        '$w $nm',
      );
      expectSame(e['mutual'], () => asp.hasMutualAspect(a, t, p), w);
      expectSame(e['byPlanet'], () => asp.checkAspectByPlanet(a, p, t, q), w);
      expectSame(e['western'], () => asp.calculateWesternAspects(p, mo), w);
      expectSame(
        e['wtype'],
        () => asp.getWesternAspectType(f(e['wd']), mo),
        w,
      );
      i++;
    }
  });

  test('utils', () {
    var i = 0;
    for (final x in sec('utils')) {
      final e = x! as Map<String, Object?>;
      final p = pm(e['p']);
      final d9 = pm(e['d9']);
      final pl = e['pl']! as String;
      final p2 = e['p2']! as String;
      final s = e['s']! as int;
      final h = e['h']! as int;
      final xx = f(e['x']);
      final yy = f(e['y']);
      final orb = numOrNull(e['orb']);
      final strict = e['strict']! as bool;
      final sys = e['sys']! as String;
      final pll = pmn(e['pll']);
      final w = '#$i';
      expectSame(e['rel'], () => u.getPlanetaryRelationship(pl, p2), w);
      expectSame(
        e['node'],
        () => u.getNodeSignQualityBphs(pl, s, useSomeSages: strict),
        w,
      );
      expectSame(e['enemySign'], () => u.isEnemySign(pl, s), w);
      expectSame(e['yoga'], () => u.checkYogaCondition(pl, s, h), w);
      expectSame(e['signRel'], () => u.getSignRelationshipForPlanet(pl, s), w);
      final hf = <Object? Function(int)>[
        u.checkKendra,
        u.checkTrikona,
        u.checkPanapara,
        u.checkApoklima,
        u.checkDusthana,
        u.checkTrik,
        u.checkUpachaya,
        u.checkTrishadaya,
        u.checkMaraka,
        u.isEnemyHouse,
        u.checkPurushartha,
      ];
      final hs = e['houses']! as List;
      for (var k = 0; k < hf.length; k++) {
        expectSame(hs[k], () => hf[k](h), '$w house fn $k');
      }
      expectSame(e['badhaka'], () => u.checkBadhaka(h, s), w);
      final sf = <Object? Function(int)>[
        u.checkCharaRashi,
        u.checkSthiraRashi,
        u.checkDwiswabhavaRashi,
        u.getSignLord,
        u.getRashiAspects,
      ];
      final ss = e['signs']! as List;
      for (var k = 0; k < sf.length; k++) {
        expectSame(ss[k], () => sf[k](s), '$w sign fn $k');
      }
      expectSame(e['nak'], () => u.getNakshatra(xx), w);
      expectSame(e['nakLord'], () => u.getNakshatraLord(xx), w);
      expectSame(e['disp'], () => u.getDispositor(pl, p, sys), '$w disp');
      expectSame(e['dignity'], () => u.getPlanetDignity(pl, xx), w);
      expectSame(
        e['conj'],
        () => u.isConjunct(pl, p2, p, orbDeg: orb, strict: strict),
        w,
      );
      expectSame(e['inHouse'], () => u.getPlanetInHouse(h, s, p), w);
      expectSame(e['mt'], () => u.getMoolatrikonaStatus(pl, xx), w);
      expectSame(e['func'], () => u.getFunctionalNature(pl, s), w);
      expectSame(e['chain'], () => u.getDispositorChain(pl, p, sys), w);
      expectSame(e['houseLord'], () => u.getHouseLord(h, s), w);
      expectSame(e['varg'], () => u.isVargottama(pl, p, d9), w);
      expectSame(e['nav'], () => u.getNavamsaSign(xx), w);
      expectSame(e['aspBy'], () => u.checkAspectByPlanet(pl, p, p2, d9), w);
      expectSame(e['trine'], () => u.checkNadiTrineConnection(pl, p2, p), w);
      expectSame(e['opp'], () => u.checkNadiOpposition(pl, p2, p), w);
      expectSame(e['tajAsp'], () => u.getTajikaAspect(xx, yy), w);
      expectSame(e['tajOrb'], () => u.checkTajikaOrb(pl, xx, p2, yy), w);
      expectSame(
        e['tajOrbDiff'],
        () => u.checkTajikaOrbDiff(pl, p2, (xx - yy).abs() % 30),
        w,
      );
      expectSame(e['faster'], () => u.getFasterPlanet(pl, p2), w);
      expectSame(e['ith'], () => u.checkIthasala(pl, p2, pll), w);
      expectSame(e['esh'], () => u.checkEshapha(pl, p2, pll), w);
      i++;
    }
  });

  test('utils: panchanga and electional helpers', () {
    for (final x in sec('moorthy')) {
      final l = x! as List;
      expectSame(l[1], () => u.calculateTransitMoorthy(l[0] as String), '$l');
    }
    for (final x in sec('panchaka')) {
      final l = x! as List;
      final a = (l[0] as List).cast<int>();
      expectSame(
          l[1], () => u.calculatePanchakaDosha(a[0], a[1], a[2], a[3]), '$a');
      expectSame(l[2], () => u.calculateDagdhaTithi(a[0], a[3]), '$a');
      expectSame(l[3], () => u.calculateBhadraStatus(a[3]), '$a');
    }
    for (final x in sec('viddha')) {
      final l = x! as List;
      final a = dec(l[0])! as List;
      expectSame(
        l[1],
        () => u.determineViddhaTithi(
          a[0] as int,
          a[1] as double,
          a[2] as double,
          a[3] as double,
          a[4] as double,
          a[5] as double,
        ),
        '$a',
      );
    }
    for (final x in sec('ekadashi')) {
      final l = x! as List;
      final a = (dec(l[0])! as List).cast<double>();
      final kw = {
        for (final e in l[2] as List) (e as List)[0] as String: dec(e[1]),
      };
      expectSame(
        l[3],
        () => u.determineEkadashi(
          a[0],
          a[1],
          a[2],
          a[3],
          a[4],
          a[5],
          tradition: l[1] as String,
          previousSunriseJd: kw['previous_sunrise_jd'] as double?,
          dvadashiEndJd: kw['dvadashi_end_jd'] as double?,
          thirdSunriseJd: kw['third_sunrise_jd'] as double?,
          dashamiStartJd: kw['dashami_start_jd'] as double?,
          followingPakshaEndVriddhi:
              kw['following_paksha_end_vriddhi'] as bool?,
        ),
        '$a $kw',
      );
    }
    for (final x in sec('punya')) {
      final l = x! as List;
      final a = dec(l[0])! as List;
      expectSame(
        l[1],
        () => u.calculatePunyaKaal(
          a[0] as String,
          a[1] as double,
          a[2] as double,
          a[3] as double,
        ),
        '$a',
      );
    }
    for (final x in sec('abhijit')) {
      final l = x! as List;
      final a = dec(l[0])! as List;
      expectSame(
        l[1],
        () => u.calculateAbhijitCancellation(
          a[0] as double,
          a[1] as double,
          a[2] as int,
          a[3] as double,
        ),
        '$a',
      );
    }
  });

  test('constants.py dasha functions', () {
    var i = 0;
    for (final x in sec('constants_fns')) {
      final e = x! as Map<String, Object?>;
      final bd = birth(e['bd']);
      final p = bd['planets']! as Map<String, double>;
      final occ = {
        for (final MapEntry(:key, :value) in (dec(e['occ'])! as Map).entries)
          key as int: (value as List).cast<String>(),
      };
      final s = e['s']! as int;
      final md = e['md']! as int;
      final sd = dt(e['sd']);
      final sun = f(e['sun']);
      final moon = f(e['moon']);
      final w = '#$i';
      const grahas = [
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
      expectSame(
        e['strength'],
        () => [for (final n in grahas) c.getPlanetStrengthScore(n, p, occ)],
        w,
      );
      expectSame(e['stronger'], () => c.getStrongerLordSign(s, p, occ), w);
      expectSame(e['charaYears'], () => c.calculateCharaYears(s, p, occ), w);
      expectSame(
        e['charaSub'],
        () => c.generateCharaSubPeriods(sd, s, 9, 1, md, p, occ),
        '$w charaSub',
      );
      expectSame(e['charaSeq'], () => c.getCharaDashaSequence(bd, md), w);
      expectSame(e['narayanaPeriod'], () => c.getNarayanaPeriod(s, p), w);
      expectSame(e['narayana'], () => c.calculateNarayanaDasha(s, p), w);
      expectSame(e['rashiAsp'], () => c.getRashiAspects(s), w);
      expectSame(e['drig'], () => c.calculateDrigDasha(s, p), w);
      expectSame(e['shoola'], () => c.calculateShoolaDasha(s, p), w);
      expectSame(e['kaala'], () => c.calculateKaalaChakraDasha(moon), w);
      expectSame(
        e['cond'],
        () => c.checkConditionDashas(bd, p, s, sun, moon),
        '$w cond',
      );
      expectSame(e['sthira'], () => c.getSthiraDasha(bd), w);
      expectSame(
        e['navamsha'],
        () => c.calculateNavamshaDasha(bd['ascendant']! as double, p),
        w,
      );
      expectSame(e['mandooka'], () => c.calculateMandookaDasha(s, p), w);
      final fns = {
        'ashtottari': c.calculateAshtottariDasha,
        'shodashottari': c.calculateShodashottariDasha,
        'dwisaptati': c.calculateDwisaptatiDasha,
        'dwadashottari': c.calculateDwadashottariDasha,
        'shatTrimshat': c.calculateShatTrimshatDasha,
        'panchottari': c.calculatePanchottariDasha,
        'shatabdika': c.calculateShatabdikaDasha,
        'chaturashiti': c.calculateChaturashitiDasha,
      };
      for (final MapEntry(key: k, value: fn) in fns.entries) {
        expectSame(e[k], () => fn(bd), '$w $k');
      }
      i++;
    }
  });
}
