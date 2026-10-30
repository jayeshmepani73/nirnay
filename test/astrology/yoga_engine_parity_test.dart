// Parity: astrology/yogas/engine.py (the sections ported so far) against
// Python goldens (tool/astrology_parity/gen_yoga_engine_goldens.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/yogas/engine.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/yoga_engine_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
Iterable<(String, Object?)> _entries(Object? v) => [
      for (final e in _l((v! as Map)['map'])) (_l(e)[0]! as String, _l(e)[1]),
    ];
Map<String, double> _pm(Object? v) => {
      for (final (k, x) in _entries(v)) k: f(x),
    };

/// Generic decoder for encoded option values: maps, floats, lists, scalars.
Object? _dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{for (final (k, x) in _entries(v)) k: _dec(x)};
  }
  if (v is List) {
    return [for (final x in v) _dec(x)];
  }
  return v;
}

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
    yogaOptions: kw['yoga_options'] == null
        ? null
        : _dec(kw['yoga_options'])! as Map<String, Object?>,
  );
}

/// Python iterates a set for the Shankha (Phaladeepika) lord pair, so the
/// order of "pair" follows hash order; the field is left out of the
/// comparison.
Object? _noPairGolden(Object? v) {
  if (v is Map && v.containsKey('map')) {
    return {
      'map': [
        for (final e in _l(v['map']))
          if (_l(e)[0] != 'pair') e,
      ],
    };
  }
  return v;
}

Object? _noPair(Object? r) {
  if (r is Map<String, Object?>) {
    return Map.of(r)..remove('pair');
  }
  return r;
}

Map<String, Object?> _extra(Object? e) {
  final out = <String, Object?>{};
  for (final (k, x) in _entries(e)) {
    out[k] = switch (k) {
      'charts' => <String, Map<String, double>>{
          for (final (d, m) in _entries(x)) d: _pm(m),
        },
      'arudhas' => _pm(x),
      'planetary_states' => <String, Map<String, Object?>>{
          for (final (p, m) in _entries(x))
            p: {for (final (a, b) in _entries(m)) a: _dec(b)},
        },
      _ => _dec(x),
    };
  }
  return out;
}

typedef _Check = Object? Function(YogaVerifier, Map<String, Object?>);

final Map<String, _Check> _s9 = {
  'sreemanta': (v, c) => v.checkSreemanta(c),
  'lakshmi_narayana': (v, c) => v.checkLakshmiNarayana(c),
  'karmadhipati': (v, c) => v.checkKarmadhipati(c),
  'bhagya_yoga': (v, c) => v.checkBhagyaYoga(c),
  'vidya_yoga': (v, c) => v.checkVidyaYoga(c),
  'indra_yoga': (v, c) => v.checkIndraYoga(c),
  'shakra_yoga': (v, c) => v.checkShakraYoga(c),
  'vishwa_yoga': (v, c) => v.checkVishwaYoga(c),
  'kala_yoga': (v, c) => v.checkKalaYoga(c),
  'subhapada': (v, c) => v.checkSubhapada(c),
  'narayana_angular': (v, c) => v.checkNarayanaAngular(c),
  'shiva_yoga_raj': (v, c) => v.checkShivaYogaRaj(c),
  'brahma_specific': (v, c) => v.checkBrahmaSpecific(c),
  'hara_bphs': (v, c) => v.checkHaraBphs(c),
  'kashyapa_dhana': (v, c) => v.checkKashyapaDhana(c),
  'sivaraja': (v, c) => v.checkSivaraja(c),
  'parama_raja': (v, c) => v.checkParamaRaja(c),
  'viparita_uk': (v, c) => v.checkViparitaUk(c),
  'vasumati_yoga': (v, c) => v.checkVasumatiYoga(c),
  'devaloka_yoga': (v, c) => v.checkDevalokaYoga(c),
  'gopura_yoga': (v, c) => v.checkGopuraYoga(c),
  'simhasana_yoga': (v, c) => v.checkSimhasanaYoga(c),
  'rashmi_yoga': (v, c) => v.checkRashmiYoga(c),
  'paramparagat_vivah': (v, c) => v.checkParamparagatVivah(c),
  'satkalatra_yoga': (v, c) => v.checkSatkalatraYoga(c),
  'subharya_yoga': (v, c) => v.checkSubharyaYoga(c),
  'kamboola': (v, c) => v.checkKamboola(c),
  'gairi_kamboola': (v, c) => v.checkGairiKamboola(c),
  'duphali_kuttha': (v, c) => v.checkDuphaliKuttha(c),
  'dhenu': (v, c) => v.checkDhenu(c),
  'saurya': (v, c) => v.checkSaurya(c),
  'jaladhi': (v, c) => v.checkJaladhi(c),
  'astra': (v, c) => v.checkAstra(c),
  'kama': (v, c) => v.checkKama(c),
  'asura': (v, c) => v.checkAsura(c),
  'khyati': (v, c) => v.checkKhyati(c),
  'subhakartari': (v, c) => v.checkSubhakartari(c),
  'parijata_yoga': (v, c) => v.checkParijataYoga(c),
  'dharma_karmadhipati_bhrigu': (v, c) => v.checkDharmaKarmadhipatiBhrigu(c),
  'kantaka_nadi': (v, c) => v.checkKantakaNadi(c),
  'saraswati_nadi': (v, c) => v.checkSaraswatiNadi(c),
  'ashta_lakshmi': (v, c) => v.checkAshtaLakshmi(c),
  'venus_node_raja': (v, c) => v.checkVenusNodeRaja(c),
  'garga_arishta_mars_jup': (v, c) => v.checkGargaArishtaMarsJup(c),
  'garga_arishta_rahu_moon': (v, c) => v.checkGargaArishtaRahuMoon(c),
  'garga_dhana_4planets': (v, c) => v.checkGargaDhana4planets(c),
  'garga_raja_jup_ven12': (v, c) => v.checkGargaRajaJupVen12(c),
  'garga_raja_jup8_ven3': (v, c) => v.checkGargaRajaJup8Ven3(c),
  'garga_raja_libra': (v, c) => v.checkGargaRajaLibra(c),
  'garga_raja_moon_mer_gem9': (v, c) => v.checkGargaRajaMoonMerGem9(c),
  'garga_raja_moon_sat2_jup_ari': (v, c) => v.checkGargaRajaMoonSat2JupAri(c),
  'garga_raja_sat6_libra': (v, c) => v.checkGargaRajaSat6Libra(c),
  'garga_raja_sun9_leo': (v, c) => v.checkGargaRajaSun9Leo(c),
  'garga_raja_ven_jup_moon_pisces': (v, c) =>
      v.checkGargaRajaVenJupMoonPisces(c),
  'garga_shubha_jiva_lagna': (v, c) => v.checkGargaShubhaJivaLagna(c),
  'chandratreya': (v, c) => v.checkChandratreya(c),
  'pushkala_bharadvaja': (v, c) => v.checkPushkalaBharadvaja(c),
  'brihaspati_raja': (v, c) => v.checkBrihaspatiRaja(c),
  'gurumangala': (v, c) => v.checkGurumangala(c),
  'kashyapa_dharma_karma': (v, c) => v.checkKashyapaDharmaKarma(c),
  'jivatma': (v, c) => v.checkJivatma(c),
  'karma_klesha': (v, c) => v.checkKarmaKlesha(c),
  'kashyapa_pitra_dosha': (v, c) => v.checkKashyapaPitraDosha(c),
  'pitra_matra': (v, c) => v.checkPitraMatra(c),
  'brahmaloka': (v, c) => v.checkBrahmaloka(c),
  'paravata_lomasa': (v, c) => v.checkParavataLomasa(c),
  'parijata_lomasa': (v, c) => v.checkParijataLomasa(c),
  'shakravahana': (v, c) => v.checkShakravahana(c),
  'shridhama': (v, c) => v.checkShridhama(c),
  'gauri': (v, c) => v.checkGauri(c),
};

final Map<String, _Check> _s9x = {
  for (final h in const [6, 8, 12, 5])
    'vn$h': (v, c) => v.checkViparitaNamed(h, c),
  for (final h in const [6, 8, 12])
    'vnm$h': (v, c) => v.checkViparitaNamed(h, c, requireMaleficOnBhava: true),
  for (final h in const [6, 8, 12])
    'vnu$h': (v, c) => v.checkViparitaNamed(h, c, school: 'uttara_kalamrita'),
  for (final h in const [6, 8, 12]) 'vuk$h': (v, c) => v.checkViparitaUk(c, h),
  for (var h = 1; h <= 12; h++) 'bg$h': (v, c) => v.checkBhavaYogaGeneric(h, c),
  'gauri_alt': (v, c) => v.checkGauri(c, school: 'raman_alternate'),
};

final Map<String, _Check> _s8 = {
  'jaimini_kemadruma': (v, c) => v.checkJaiminiKemadruma(c),
  'brihat_dhana': (v, c) => v.checkBrihatDhana(c),
  'brahmanda_buddhi': (v, c) => v.checkBrahmandaBuddhi(c),
  'chandra_mouleeswara': (v, c) => v.checkChandraMouleeswara(c),
  'dattatreya': (v, c) => v.checkDattatreya(c),
  'dharma_karma_saptarishi': (v, c) => v.checkDharmaKarmaSaptarishi(c),
  'guru_chandra': (v, c) => v.checkGuruChandra(c),
  'sthira_rashi_raja': (v, c) => v.checkSthiraRashiRaja(c),
  'chatra_garga': (v, c) => v.checkChatraGarga(c),
  'surya_vyaya_daridra_garga': (v, c) => v.checkSuryaVyayaDaridraGarga(c),
  'garga_mula_raja': (v, c) => v.checkGargaMulaRaja(c),
  'tejo_agni': (v, c) => v.checkTejoAgni(c),
  'vishesha_raja_garga': (v, c) => v.checkVisheshaRajaGarga(c),
  'vimsati_dina_mrityu': (v, c) => v.checkVimsatiDinaMrityu(c),
  'makuta': (v, c) => v.checkMakuta(c),
  'suki_nadi': (v, c) => v.checkSukiNadi(c),
  'nihsva': (v, c) => v.checkNihsva(c),
  'mrityu': (v, c) => v.checkMrityu(c),
  'kuhu': (v, c) => v.checkKuhu(c),
  'pamara': (v, c) => v.checkPamara(c),
  'duskrti': (v, c) => v.checkDuskrti(c),
  'nirbhagya': (v, c) => v.checkNirbhagya(c),
  'dur': (v, c) => v.checkDur(c),
  'daridra_phaladeepika': (v, c) => v.checkDaridraPhaladeepika(c),
  'daridra_11th_lord': (v, c) => v.checkDaridra11thLord(c),
  'goluka_pravrajya': (v, c) => v.checkGolukaPravrajya(c),
  'hamsa_pravrajya': (v, c) => v.checkHamsaPravrajya(c),
  'shakti_pravrajya': (v, c) => v.checkShaktiPravrajya(c),
  'muni_ayu': (v, c) => v.checkMuniAyu(c),
  'bhadra_dosha': (v, c) => v.checkBhadraDosha(c),
  'gulika_dosha': (v, c) => v.checkGulikaDosha(c),
  'jaimini_ayu': (v, c) => v.checkJaiminiAyu(c),
  'parajata': (v, c) => v.checkParajata(c),
  'shashta_varsha_mrityu': (v, c) => v.checkShashtaVarshaMrityu(c),
  'kaalsarp': (v, c) => v.checkKaalsarp(c),
  'bahistree': (v, c) => v.checkBahistree(c),
  'suka_housing_deprivation': (v, c) => v.checkSukaHousingDeprivation(c),
  'suka_residence_ownership': (v, c) => v.checkSukaResidenceOwnership(c),
  'arishta_bhanga_kendra_shubha': (v, c) => v.checkArishtaBhangaKendraShubha(c),
  'jaimini_daridra': (v, c) => v.checkJaiminiDaridra(c),
};

void main() {
  final maha = [for (final n in _l(g['maha'])) n! as String];
  final planets = [for (final n in _l(g['planets'])) n! as String];

  void runChecks(String sec, Map<String, _Check> checks,
      {bool hitAll = false}) {
    expect([for (final n in _l(g[sec])) n], checks.keys.toList());
    final hits = <String, int>{};
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row[sec]! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']} ${row['kw']}';
      for (final MapEntry(key: n, value: fn) in checks.entries) {
        final want = s[n];
        if (want != false && want != null && !isError(want)) {
          hits[n] = (hits[n] ?? 0) + 1;
        }
        if (n == 'shankha') {
          expectSame(_noPairGolden(want), () => _noPair(fn(v, ctx)), '$n $w');
        } else {
          expectSame(want, () => fn(v, ctx), '$n $w');
        }
      }
    }
    if (hitAll) {
      for (final n in checks.keys) {
        expect(hits[n] ?? 0, greaterThan(0), reason: n);
      }
    }
  }

  test('sections 2-4: Lakshmi to Kalpadruma', () {
    runChecks(
      's2',
      {
        'lakshmi': (v, c) => v.checkLakshmi(c),
        'shankha': (v, c) => v.checkShankha(c),
        'bheri': (v, c) => v.checkBheri(c),
        'mridanga': (v, c) => v.checkMridanga(c),
        'chandra_mangala': (v, c) => v.checkChandraMangala(c),
        'shakata': (v, c) => v.checkShakata(c),
        'subha': (v, c) => v.checkSubha(c),
        'kahala': (v, c) => v.checkKahala(c),
        'parvata': (v, c) => v.checkParvata(c),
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
      },
      hitAll: true,
    );
  });

  test('checks with non-default arguments', () {
    final checks = <String, _Check>{
      'senadhipa_l1l7': (v, c) =>
          v.checkSenadhipa(c, refs: const ['L1', 'L7'], needBoth: false),
      'dharma_karmadhipati_strict': (v, c) =>
          v.checkDharmaKarmadhipati(c, oneSidedOccupation: false),
      'neechabhanga_cancellation': (v, c) =>
          v.checkNeechabhanga(c, mode: 'cancellation'),
      'brahma_trimurti_jp': (v, c) =>
          v.checkBrahmaTrimurti(c, 'jataka_parijata'),
      'hari_trimurti_jp': (v, c) => v.checkHariTrimurti(c, 'jataka_parijata'),
    };
    expect([for (final n in _l(g['extra'])) n], checks.keys.toList());
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['sx']! as Map<String, Object?>;
      for (final MapEntry(key: n, value: fn) in checks.entries) {
        expectSame(s[n], () => fn(v, ctx), '$n ${row['planets']} ${row['kw']}');
      }
    }
  });

  test('section 3: house helpers', () {
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s3']! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']}';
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
      final w = '${row['planets']} ${row['asc']} ${row['kw']}';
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
    runChecks('s5', {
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
      'vibhuka': (v, c) => v.checkVibhuka(c),
      'nauka': (v, c) => v.checkNauka(c),
      'koota': (v, c) => v.checkKoota(c),
      'chatra': (v, c) => v.checkChatra(c),
    });
    final adj = _l(g['adj']);
    const subs = <List<String>?>[
      null,
      [],
      ['Mars', 'Jupiter'],
    ];
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final x = row['s5x']! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']}';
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

  test('section 6: Chapa to Sakata', () {
    runChecks('s6', {
      'chapa': (v, c) => v.checkChapa(c),
      'ardhachandra': (v, c) => v.checkArdhachandra(c),
      'samudra': (v, c) => v.checkSamudra(c),
      'sringataka': (v, c) => v.checkSringataka(c),
      'sara': (v, c) => v.checkSara(c),
      'vallaki': (v, c) => v.checkVallaki(c),
      'brahma_trimurti': (v, c) => v.checkBrahmaTrimurti(c),
      'hari_trimurti': (v, c) => v.checkHariTrimurti(c),
      'vishnu': (v, c) => v.checkVishnu(c),
      'gola': (v, c) => v.checkGola(c),
      'yuga': (v, c) => v.checkYuga(c),
      'soola': (v, c) => v.checkSoola(c),
      'shoola_arishta': (v, c) => v.checkShoolaArishta(c),
      'chamara': (v, c) => v.checkChamara(c),
      'srinatha': (v, c) => v.checkSrinatha(c),
      'kedara': (v, c) => v.checkKedara(c),
      'pasha': (v, c) => v.checkPasha(c),
      'maala': (v, c) => v.checkMaala(c),
      'sarpa': (v, c) => v.checkSarpa(c),
      'sakata': (v, c) => v.checkSakata(c),
    });
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s6']! as Map<String, Object?>;
      expectSame(
          s['count'], () => v.countOccupiedSigns(ctx), '${row['planets']}');
    }
  });

  test('verify_chart context', () {
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      expectSame(row['ctx'], () => _ctx(YogaVerifier(), row), '${row['kw']}');
    }
  });

  test('section 1: Mahapurusha and planet conditions', () {
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final s = row['s1']! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']} ${row['kw']}';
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

  test('section 7: khadga to kalanidhi, argala, jaimini rajayoga', () {
    runChecks('s7', {
      'khadga': (v, c) => v.checkKhadga(c),
      'mahabhagya': (v, c) => v.checkMahabhagya(c),
      'shrapit': (v, c) => v.checkShrapit(c),
      'kusuma': (v, c) => v.checkKusuma(c),
      'vahan': (v, c) => v.checkVahan(c),
      'jaimini_rajayoga': (v, c) => v.checkJaiminiRajayoga(c),
      'jaimini_ak_amk': (v, c) => v.checkJaiminiAkAmk(c),
      'jaimini_ak_dk': (v, c) => v.checkJaiminiAkDk(c),
      'jaimini_ak_pk': (v, c) => v.checkJaiminiAkPk(c),
      'jaimini_amk_pk': (v, c) => v.checkJaiminiAmkPk(c),
      'parijata_classic': (v, c) => v.checkParijataClassic(c),
      'sharada': (v, c) => v.checkSharada(c),
      'srikantha': (v, c) => v.checkSrikantha(c),
      'virinchi': (v, c) => v.checkVirinchi(c),
      'karakamsa_guru_krishi': (v, c) => v.checkKarakamsaGuruKrishi(c),
      'sanjeevani': (v, c) => v.checkSanjeevani(c),
      'upapada': (v, c) => v.checkUpapada(c),
      'subhargala': (v, c) => v.checkSubhargala(c),
      'poornargala': (v, c) => v.checkPoornargala(c),
      'tripadargala': (v, c) => v.checkTripadargala(c),
      'ardhargala': (v, c) => v.checkArdhargala(c),
      'padargala': (v, c) => v.checkPadargala(c),
      'argala': (v, c) => v.checkArgala(c),
      'kendra_kona_rajayoga': (v, c) => v.checkKendraKonaRajayoga(c),
      'sarada': (v, c) => v.checkSarada(c),
      'guru_gangadhara': (v, c) => v.checkGuruGangadhara(c),
      'amitayu': (v, c) => v.checkAmitayu(c),
      'amsavatara': (v, c) => v.checkAmsavatara(c),
      'budhaditya': (v, c) => v.checkBudhaditya(c),
      'devendra': (v, c) => v.checkDevendra(c),
      'kalanidhi': (v, c) => v.checkKalanidhi(c),
    });
  });

  test('section 7: argument variants', () {
    runChecks('s7x', {
      'jaimini_rajayoga_any': (v, c) => v.checkJaiminiRajayoga(c, mode: 'any'),
      'jaimini_rajayoga_vargas': (v, c) =>
          v.checkJaiminiRajayoga(c, vargas: const ['D1', 'D9', 'D3']),
      'jaimini_rajayoga_split': (v, c) => v.checkJaiminiRajayoga(
            c,
            samePlanet: false,
            occupationCounts: true,
            vargas: const ['D1', 'D9'],
          ),
      'jaimini_ak_pk_39_6': (v, c) =>
          v.checkJaiminiAkPk(c, school: 'bphs_39_6'),
      'parijata_own_d1': (v, c) =>
          v.checkParijataClassic(c, allowOwnSign: true, navamsaOf: 'D1'),
      'subhargala_legacy': (v, c) => v.checkSubhargala(c, school: 'legacy'),
      'subhargala_strict': (v, c) => v.checkSubhargala(
            c,
            minOrder: 4,
            reverseEven: 'only',
            strictVacant: true,
            rahuSpoils: false,
          ),
      'subhargala_never': (v, c) =>
          v.checkSubhargala(c, minOrder: 2, reverseEven: 'never'),
      'poornargala_legacy': (v, c) => v.checkPoornargala(c, school: 'legacy'),
      'poornargala_any': (v, c) => v.checkPoornargala(c, minOrder: 1),
      'tripadargala_legacy': (v, c) => v.checkTripadargala(c, school: 'legacy'),
      'tripadargala_any': (v, c) =>
          v.checkTripadargala(c, minOrder: 1, rahuSpoils: false),
      'ardhargala_legacy': (v, c) => v.checkArdhargala(c, school: 'legacy'),
      'ardhargala_any': (v, c) =>
          v.checkArdhargala(c, minOrder: 1, reverseEven: 'only'),
      'ardhargala_bad': (v, c) => v.checkArdhargala(c, school: 'x'),
      'padargala_legacy': (v, c) => v.checkPadargala(c, school: 'legacy_ak'),
      'padargala_any': (v, c) =>
          v.checkPadargala(c, minOrder: 1, strictVacant: true),
      'kendra_kona_placement': (v, c) => v.checkKendraKonaRajayoga(
            c,
            usePlacement: true,
            evilHouses: const [3, 6, 8, 11, 12],
            oneSidedOccupation: false,
          ),
      'kendra_kona_no_one_sided': (v, c) =>
          v.checkKendraKonaRajayoga(c, oneSidedOccupation: false),
    });
  });

  test('section 7: birth-time and gender context', () {
    final names = [for (final n in _l(g['s7c'])) n! as String];
    final extras = [
      for (final e in _l(g['s7ctx']))
        {for (final (k, x) in _entries(e)) k: _dec(x)},
    ];
    final checks = <String, _Check>{
      'mahabhagya': (v, c) => v.checkMahabhagya(c),
      'kalanidhi': (v, c) => v.checkKalanidhi(c),
      'upapada': (v, c) => v.checkUpapada(c),
    };
    expect(names, checks.keys.toList());
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final v = YogaVerifier();
      final ctx = _ctx(v, row);
      final want = _l(row['s7c']);
      for (var i = 0; i < extras.length; i++) {
        final s = want[i]! as Map<String, Object?>;
        for (final MapEntry(key: n, value: fn) in checks.entries) {
          final c = {...ctx, ...extras[i]};
          expectSame(s[n], () => fn(v, c), '$n $i ${row['planets']}');
        }
      }
    }
  });

  test('section 8: arishta, pravrajya, ayu and daridra checks', () {
    expect([for (final n in _l(g['s8'])) n], _s8.keys.toList());
    final opts = [
      for (final o in _l(g['s8opts']))
        (_dec(o) ?? <String, Object?>{}) as Map<String, Object?>,
    ];
    final vs = [for (final o in opts) YogaVerifier(null, o)];
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']} ${row['kw']}';
      final want = _l(row['s8']);
      for (var i = 0; i < vs.length; i++) {
        final s = want[i]! as Map<String, Object?>;
        for (final MapEntry(key: n, value: fn) in _s8.entries) {
          expectSame(s[n], () => fn(vs[i], _ctx(vs[i], row)), '$n v$i $w');
        }
      }
      final extras = [for (final e in _l(row['s8ctx'])) _extra(e)];
      final wantC = _l(row['s8c']);
      for (var j = 0; j < extras.length; j++) {
        final perV = _l(wantC[j]);
        for (var i = 0; i < vs.length; i++) {
          final s = perV[i]! as Map<String, Object?>;
          for (final MapEntry(key: n, value: fn) in _s8.entries) {
            expectSame(
              s[n],
              () => fn(vs[i], {..._ctx(vs[i], row), ...extras[j]}),
              '$n v$i x$j $w',
            );
          }
        }
      }
    }
  });

  test('section 9: named raja, dhana, tajika, bhava, garga and varga checks',
      () {
    expect([for (final n in _l(g['s9'])) n], _s9.keys.toList());
    expect([for (final x in _l(g['s9x'])) _l(x).first], _s9x.keys.toList());
    final base = [for (final e in _l(g['s9ctx'])) _extra(e)];
    final v = YogaVerifier();
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']} ${row['kw']}';
      final extras = [
        ...base,
        for (final e in _l(row['s8ctx']).skip(2)) _extra(e),
      ];
      final want = _l(row['s9']);
      final wantX = _l(row['s9x']);
      expect(want.length, extras.length);
      for (var j = 0; j < extras.length; j++) {
        final s = want[j]! as Map<String, Object?>;
        final sx = wantX[j]! as Map<String, Object?>;
        for (final MapEntry(key: n, value: fn) in _s9.entries) {
          expectSame(
              s[n], () => fn(v, {..._ctx(v, row), ...extras[j]}), '$n x$j $w');
        }
        for (final MapEntry(key: n, value: fn) in _s9x.entries) {
          expectSame(
              sx[n], () => fn(v, {..._ctx(v, row), ...extras[j]}), '$n x$j $w');
        }
      }
    }
  });

  test('Tajika configurations for the natal significators', () {
    final keys = [for (final k in _l(g['tj'])) k! as String];
    final v = YogaVerifier();
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']} ${row['kw']}';
      final extras = [
        <String, Object?>{},
        _extra(_l(row['s8ctx'])[3]),
      ];
      final want = _l(row['tj']);
      for (var j = 0; j < extras.length; j++) {
        final s = want[j]! as Map<String, Object?>;
        for (final k in keys) {
          expectSame(
            s[k],
            () => _contactsSorted(
              v.tajikaCanonical({..._ctx(v, row), ...extras[j]}, k),
            ),
            '$k x$j $w',
          );
        }
      }
    }
  });
  test('verify_chart over the catalog and check_library', () {
    const asset = 'assets/astrology/yogas_merged_comprehensive.json';
    final db = (jsonDecode(File(asset).readAsStringSync())
        as Map<String, Object?>)['yogas']! as List<Object?>;
    final allow = _l(g['vcAllow']);
    final names = [for (final n in _l(g['libNames'])) n as String?];
    var formed = 0;
    for (final r in _l(g['rows'])) {
      final row = r! as Map<String, Object?>;
      final w = '${row['planets']} ${row['asc']} ${row['kw']}';
      final kw = {for (final (k, x) in _entries(row['kw'])) k: x};
      final vc = _l(row['vc']);
      for (var j = 0; j < vc.length; j++) {
        final want = vc[j]! as Map<String, Object?>;
        var opts = kw['yoga_options'] == null
            ? null
            : _dec(kw['yoga_options'])! as Map<String, Object?>;
        if (allow[j] != null) {
          opts = {...?opts, 'allow_unsourced_rules': allow[j]};
        }
        final v = YogaVerifier()..yogas = db;
        final res = want['res'];
        if (res is List) {
          formed += res.length;
        }
        expectSame(
          _withDescriptions(res, db),
          () => [
            for (final x in v.verifyChart(
              _pm(row['planets']),
              f(row['asc']),
              allBodies:
                  kw['all_bodies'] == null ? null : _pm(kw['all_bodies']),
              specialLagnas: kw['special_lagnas'] == null
                  ? null
                  : _pm(kw['special_lagnas']),
              externalCharts: kw['external_charts'] == null
                  ? null
                  : {
                      for (final (k, x) in _entries(kw['external_charts']))
                        k: _pm(x),
                    },
              arudhas: kw['arudhas'] == null ? null : _pm(kw['arudhas']),
              planetaryStates: kw['planetary_states'] == null
                  ? null
                  : {
                      for (final (k, x) in _entries(kw['planetary_states']))
                        k: {for (final (a, b) in _entries(x)) a: _dec(b)},
                    },
              chartType: (kw['chart_type'] ?? 'D1') as String,
              yogaOptions: opts,
            ))
              _vcNormal(x),
          ],
          'vc$j $w',
        );
        expectSame(want['ne'], () => v.notEvaluated, 'ne$j $w');
      }
      final v = YogaVerifier();
      final lib = _l(row['lib']);
      for (var i = 0; i < names.length; i++) {
        expectSame(
          lib[i],
          () => _contactsSorted(v.checkLibrary(names[i], _ctx(v, row))),
          'lib ${names[i]} $w',
        );
      }
    }
    expect(formed, greaterThan(0));
  });
}

/// Golden results carry the catalog index in place of the description.
Object? _withDescriptions(Object? res, List<Object?> db) {
  if (res is! List) {
    return res;
  }
  return [
    for (final e in res)
      {
        'map': [
          for (final kv in _l((e! as Map)['map']))
            _l(kv)[0] == 'description'
                ? [
                    'description',
                    (db[(_l(kv)[1]! as Map)['desc']! as int]!
                        as Map)['description'],
                  ]
                : kv,
        ],
      },
  ];
}

/// The Shankha lord pair comes from a Python set and is left out; the
/// kuttha contact lists are sorted.
Object? _vcNormal(Map<String, Object?> r) {
  final out = _contactsSorted(r)! as Map<String, Object?>;
  final sa = out['strength_analysis'];
  if (pyLowerName(out['name']).startsWith('shankha') &&
      sa is Map<String, Object?>) {
    sa.remove('pair');
  }
  return out;
}

String pyLowerName(Object? n) => (n as String? ?? '').toLowerCase();

/// The kuttha contact lists come from Python sets; the goldens store them
/// sorted.
Object? _contactsSorted(Object? r) {
  if (r is Map<String, Object?>) {
    return {
      for (final MapEntry(key: k, value: x) in r.entries)
        k: (k == 'benefic_contacts' || k == 'malefic_contacts') && x is List
            ? ([...x.cast<String>()]..sort())
            : _contactsSorted(x),
    };
  }
  return r;
}
