// Parity: astrology/yogas/engine.py (the sections ported so far) against
// Python goldens (tool/astrology_parity/gen_yoga_engine_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/yogas/engine.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/yoga_engine_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
Object? _dec(Object? v) => isFloat(v) ? f(v) : v;
Iterable<(String, Object?)> _entries(Object? v) => [
      for (final e in _l((v! as Map)['map'])) (_l(e)[0]! as String, _l(e)[1]),
    ];
Map<String, double> _pm(Object? v) => {
      for (final (k, x) in _entries(v)) k: f(x),
    };

Map<String, Object?> _ctx(YogaVerifier v, Map<String, Object?> row) {
  final kw = {for (final (k, x) in _entries(row['kw'])) k: x};
  return v.buildContext(
    _pm(row['planets']),
    f(row['asc']),
    allBodies: kw['all_bodies'] == null ? null : _pm(kw['all_bodies']),
    specialLagnas:
        kw['special_lagnas'] == null ? null : _pm(kw['special_lagnas']),
    externalCharts: kw['external_charts'] == null
        ? null
        : {for (final (k, x) in _entries(kw['external_charts'])) k: _pm(x)},
    arudhas: kw['arudhas'] == null ? null : _pm(kw['arudhas']),
    planetaryStates: kw['planetary_states'] == null
        ? null
        : {
            for (final (k, x) in _entries(kw['planetary_states']))
              k: {for (final (a, b) in _entries(x)) a: _dec(b)},
          },
    chartType: (kw['chart_type'] ?? 'D1') as String,
  );
}

void main() {
  final names = [for (final n in _l(g['names'])) n! as String];
  final maha = [for (final n in _l(g['maha'])) n! as String];
  final planets = [for (final n in _l(g['planets'])) n! as String];

  test('sections 2-4: Lakshmi to Kalpadruma', () {
    final checks = <String, bool Function(YogaVerifier, Map<String, Object?>)>{
      'lakshmi': (v, c) => v.checkLakshmi(c),
      'gouri': (v, c) => v.checkGouri(c),
      'saraswati': (v, c) => v.checkSaraswati(c),
      'shankha': (v, c) => v.checkShankha(c),
      'bheri': (v, c) => v.checkBheri(c),
      'mridanga': (v, c) => v.checkMridanga(c),
      'budha_aditya': (v, c) => v.checkBudhaAditya(c),
      'chandra_mangala': (v, c) => v.checkChandraMangala(c),
      'guru_mangala': (v, c) => v.checkGuruMangala(c),
      'shakata': (v, c) => v.checkShakata(c),
      'parajata': (v, c) => v.checkParajata(c),
      'subha': (v, c) => v.checkSubha(c),
      'kahala': (v, c) => v.checkKahala(c),
      'parvata': (v, c) => v.checkParvata(c),
      'chatussagara': (v, c) => v.checkChatussagara(c),
      'rajalakshana': (v, c) => v.checkRajalakshana(c),
      'harihara_brahma': (v, c) => v.checkHarihara(c),
      'adhi_yoga': (v, c) => v.checkAdhiYoga(c),
      'lagnadhi': (v, c) => v.checkLagnadhi(c),
      'gaja_kesari': (v, c) => v.checkGajaKesari(c),
      'kemadruma': (v, c) => v.checkKemadruma(c),
      'senadhipa': (v, c) => v.checkSenadhipa(c),
      'amala': (v, c) => v.checkAmala(c),
      'asubha': (v, c) => v.checkAsubha(c),
      'dharma_karmadhipati': (v, c) => v.checkDharmaKarmadhipati(c),
      'ubhayachari': (v, c) => v.checkUbhayachari(c),
      'vesi': (v, c) => v.checkVesi(c),
      'vasi': (v, c) => v.checkVasi(c),
      'kalpadruma': (v, c) => v.checkKalpadruma(c),
    };
    expect([for (final n in _l(g['s2'])) n], checks.keys.toList());
    final hits = <String, int>{};
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s2']! as Map<String, Object?>;
      for (final MapEntry(key: n, value: fn) in checks.entries) {
        if (s[n] == true) {
          hits[n] = (hits[n] ?? 0) + 1;
        }
        expectSame(
            s[n], () => fn(v, ctx), '$n ${row['planets']} ${row['asc']}');
      }
    }
    // Every check fires at least once.
    for (final n in checks.keys) {
      expect(hits[n] ?? 0, greaterThan(0), reason: n);
    }
  });

  test('section 3: Parivartana and house helpers', () {
    final pariv = [for (final n in _l(g['pariv'])) n! as String];
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s3']! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']}';
      for (final (i, n) in pariv.indexed) {
        expectSame(
            _l(s['pariv'])[i], () => v.checkParivartana(n, ctx), '$n $w');
      }
      for (var h = 0; h < 14; h++) {
        expectSame(
            _l(s['benefic'])[h], () => v.hasBeneficInHouse(h, ctx), '$h $w');
        expectSame(_l(s['safe'])[h], () => v.isHouseSafe(h, ctx), '$h $w');
      }
    }
  });

  test('section 4: adjacency and Arudha Lagna helpers', () {
    final adj = _l(g['adj']);
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s4']! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']}';
      for (final (i, a) in adj.indexed) {
        final t = a! as List<Object?>;
        final ex = [for (final e in t[2]! as List<Object?>) e! as String];
        expectSame(
          _l(s['adj'])[i],
          () => v.checkAdj(t[0]! as String, t[1]! as int, ex, ctx),
          '$t $w',
        );
      }
      expectSame(s['al'], () => v.getArudhaLagna(ctx), w);
    }
  });

  test('section 5: Neechabhanga to Chatra', () {
    final checks = <String, bool Function(YogaVerifier, Map<String, Object?>)>{
      'neechabhanga': (v, c) => v.checkNeechabhanga(c),
      'sunapha': (v, c) => v.checkSunapha(c),
      'anapha': (v, c) => v.checkAnapha(c),
      'durudhara': (v, c) => v.checkDurudhara(c),
      'yupa': (v, c) => v.checkYupa(c),
      'shakti': (v, c) => v.checkShakti(c),
      'danda': (v, c) => v.checkDanda(c),
      'nala': (v, c) => v.checkNala(c),
      'kamala': (v, c) => v.checkKamala(c),
      'vajra': (v, c) => v.checkVajra(c),
      'hala': (v, c) => v.checkHala(c),
      'rajju': (v, c) => v.checkRajju(c),
      'musala': (v, c) => v.checkMusala(c),
      'yava': (v, c) => v.checkYava(c),
      'vapi': (v, c) => v.checkVapi(c),
      'chakra': (v, c) => v.checkChakra(c),
      'matsya': (v, c) => v.checkMatsya(c),
      'kurma': (v, c) => v.checkKurma(c),
      'vihaga': (v, c) => v.checkVihaga(c),
      'gada': (v, c) => v.checkGada(c),
      'nauka': (v, c) => v.checkNauka(c),
      'koota': (v, c) => v.checkKoota(c),
      'chatra': (v, c) => v.checkChatra(c),
    };
    expect([for (final n in _l(g['s5'])) n], checks.keys.toList());
    final adj = _l(g['adj']);
    const subs = <List<String>?>[
      null,
      [],
      ['Mars', 'Jupiter']
    ];
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s5']! as Map<String, Object?>;
      final x = row['s5x']! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']}';
      for (final MapEntry(key: n, value: f) in checks.entries) {
        expectSame(s[n], () => f(v, ctx), '$n $w');
      }
      var k = 0;
      for (final a in adj) {
        final t = a! as List<Object?>;
        final ex = [for (final e in t[2]! as List<Object?>) e! as String];
        for (final sub in subs) {
          expectSame(
            _l(x['adjSub'])[k++],
            () => v.checkAdjWithSubset(
              t[0]! as String,
              t[1]! as int,
              ex,
              ctx,
              sub,
            ),
            '$t $sub $w',
          );
        }
      }
      for (var h = -1; h < 14; h++) {
        expectSame(_l(x['c4'])[h + 1], () => v.check4ContinuousHouses(ctx, h),
            '$h $w');
        expectSame(_l(x['c7'])[h + 1], () => v.check7ConsecutiveHouses(ctx, h),
            '$h $w');
      }
    }
  });

  test('section 6: Chapa to Pasha', () {
    final checks = <String, bool Function(YogaVerifier, Map<String, Object?>)>{
      'chapa': (v, c) => v.checkChapa(c),
      'ardhachandra': (v, c) => v.checkArdhachandra(c),
      'samudra': (v, c) => v.checkSamudra(c),
      'sringataka': (v, c) => v.checkSringataka(c),
      'sara': (v, c) => v.checkSara(c),
      'vallaki': (v, c) => v.checkVallaki(c),
      'brahma_trimurti': (v, c) => v.checkBrahmaTrimurti(c),
      'hari_trimurti': (v, c) => v.checkHariTrimurti(c),
      'hara': (v, c) => v.checkHara(c),
      'vishnu': (v, c) => v.checkVishnu(c),
      'bhrigu_mangala': (v, c) => v.checkBhriguMangala(c),
      'gola': (v, c) => v.checkGola(c),
      'yuga': (v, c) => v.checkYuga(c),
      'soola': (v, c) => v.checkSoola(c),
      'shoola_arishta': (v, c) => v.checkShoolaArishta(c),
      'chamara': (v, c) => v.checkChamara(c),
      'srinatha': (v, c) => v.checkSrinatha(c),
      'mala': (v, c) => v.checkMala(c),
      'siva': (v, c) => v.checkSiva(c),
      'garga_moon_mercury_gemini': (v, c) => v.checkGargaMoonMercuryGemini(c),
      'garga_sun_leo': (v, c) => v.checkGargaSunLeo(c),
      'garga_saturn_libra': (v, c) => v.checkGargaSaturnLibra(c),
      'kedara': (v, c) => v.checkKedara(c),
      'pasha': (v, c) => v.checkPasha(c),
    };
    expect([for (final n in _l(g['s6'])) n], checks.keys.toList());
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s6']! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']}';
      for (final MapEntry(key: n, value: f) in checks.entries) {
        expectSame(s[n], () => f(v, ctx), '$n $w');
      }
      expectSame(s['count'], () => v.countOccupiedSigns(ctx), w);
    }
  });

  test('verify_chart context', () {
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      expectSame(row['ctx'], () => _ctx(YogaVerifier(), row), '${row['kw']}');
    }
  });

  test('section 1: Mahapurusha, Nabhasa and planet conditions', () {
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s1']! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']}';
      expectSame(s['bhadra'], () => v.checkBhadra(ctx), w);
      expectSame(s['hamsa'], () => v.checkHamsa(ctx), w);
      expectSame(s['malavya'], () => v.checkMalavya(ctx), w);
      expectSame(s['sasa'], () => v.checkSasa(ctx), w);
      expectSame(s['ruchaka'], () => v.checkRuchaka(ctx), w);
      for (final (i, p) in maha.indexed) {
        expectSame(_l(s['maha'])[i], () => v.checkMahapurusha(p, ctx), '$p $w');
      }
      expect(
        v.getOccupiedHouses(ctx).toList()..sort(),
        (s['occupied']! as Map)['set'],
        reason: w,
      );
      for (final (i, n) in names.indexed) {
        final x = '$n $w';
        expectSame(_l(s['sankhya'])[i], () => v.checkNabhasaSankhya(n, ctx), x);
        expectSame(_l(s['ashraya'])[i], () => v.checkNabhasaAshraya(n, ctx), x);
        expectSame(_l(s['dala'])[i], () => v.checkNabhasaDala(n, ctx), x);
        expectSame(_l(s['akriti'])[i], () => v.checkNabhasaAkriti(n, ctx), x);
      }
      final pl = _pm(row['planets']);
      for (final (i, p) in planets.indexed) {
        final x = '$p $w';
        expectSame(_l(s['strong'])[i], () => v.isStrong(p, ctx), x);
        expectSame(_l(s['retro'])[i], () => v.isRetrograde(p, ctx), x);
        expectSame(_l(s['combust'])[i], () => v.isCombust(p, ctx), x);
        expectSame(_l(s['weak'])[i], () => v.isWeak(p, ctx), x);
        if (i < 9) {
          expectSame(
            _l(s['dignity'])[i],
            () => v.getDignity(p, pl[p] ?? 10.0, ctx),
            x,
          );
        }
      }
      final defs = <(Map<String, Object?>, Object?)>[
        ({'name': 'A'}, null),
        (
          {
            'name': 'B',
            'system': 'Jaimini',
            'rule': 'r',
            'cancellation_rules': ['x'],
            'strength_conditions': <Object?>[],
          },
          {'score': 1},
        ),
        (<String, Object?>{}, <String, Object?>{}),
        ({'description': 'd'}, true),
      ];
      for (final (i, (d, si)) in defs.indexed) {
        expectSame(
          _l(s['format'])[i],
          () => v.formatResult(d, ctx, strengthInfo: si),
          '$d',
        );
      }
    }
  });
}
