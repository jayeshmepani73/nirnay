/// The astrology `main.py` integration run as a library: every section
/// writes the same JSON file as Python into [NatalReport.outDir].
///
/// Sections that depend on the panchanga modules served by `lib/src`
/// (`panchanga.py`, muhurta, sankranti, dharma_sindhu) and the CLI-only
/// panchanga parity outputs are not part of this report.
library;

import 'dart:convert';
import 'dart:io';

import '../ashtakavarga/engine.dart' as av;
import '../astronomy/ephemeris.dart';
import '../astronomy/jme_compat.dart' as jme;
import '../astronomy/retro_combust.dart' show computeRetrogradeAndCombust;
import '../astronomy/sun_times.dart'
    show
        astimezone,
        getBirthDatetime,
        getSunriseSunset,
        pyDateAddDays,
        pyDateOf,
        pyDateTimeCompare;
import '../core/config.dart' as config;
import '../core/constants.dart';
import '../core/core.dart' show toDms;
import '../core/py_compat.dart';
import '../dasha/engine.dart' as de;
import '../dasha/mudda.dart' show calculateMuddaDasha;
import '../exporters/json_exporter.dart';
import '../horoscope/bhava_chalit.dart';
import '../horoscope/divisional.dart' show divisional;
import '../horoscope/points.dart';
import '../horoscope/varga_deities.dart' show calculateAllVargaDeities;
import '../jaimini/engine.dart' as jm;
import '../jaimini/jaimini.dart' as jdm;
import '../jaimini/longevity.dart' as jl;
import '../kp/engine.dart' as kp;
import '../lalkitab/engine.dart' as lk;
import '../main_calcs.dart' as mc;
import '../medical/death_prediction.dart' show DeathPredictionEngine;
import '../medical/longevity.dart' as ml;
import '../nadi/timing.dart' show calculateNadiTimings;
import '../planetary_status.dart' show buildChartPlanetaryStates;
import '../strengths/avasthas.dart' as avs;
import '../strengths/shadbala.dart';
import '../tajika/engine.dart' as tj;
import '../tajika/patyayini.dart' show calculatePatyayiniDasha;
import '../utils.dart' as u;
import '../yogas/engine.dart';
import '../astronomy/surya_siddhanta.dart' as ss;
import '../bhrigu/engine.dart' as bh;
import '../core/core.dart' as core;
import '../divination/anka_yantra.dart' as anka;
import '../divination/numerology.dart' as num_;
import '../horoscope/divisional.dart' as dv;
import '../horoscope/horoscope.dart' as hs;
import '../horoscope/vastu_math.dart' as vm;
import '../jaimini/lagnas.dart' as jlg;
import '../jaimini/transits.dart' as jt;
import '../jaimini/yogas.dart' as jy;
import '../lalkitab/debts.dart' as lkd;
import '../medical/ayurveda.dart' as ayu;
import '../medical/gemology.dart' as gem;
import '../medical/samudrika.dart' as sam;
import '../mundane/sakuna.dart' as sak;
import '../mundane/samhita.dart' as smh;
import '../mundane/vastu.dart' as vas;
import '../nadi/engine.dart' as nde;
import '../nadi/transits.dart' as ndt;
import '../nadi_systems/core.dart' as nsc;
import '../nadi_systems/nadi_systems.dart' as nss;
import '../panchanga/muhurta_chintamani.dart' as mch;
import '../panchanga/muhurta.dart' as mu;
import '../panchanga/panchanga.dart' as pc;
import '../panchanga/sankranti.dart' as sk;
import '../divination/prashna.dart' as prs;
import '../medical/svara.dart' as svr;
import '../nadi/panchapakshi.dart' as ppk;
import '../satyacharya/engine.dart' as sat;
import '../strengths/combustion.dart' as cmb;
import '../tajika/yogas.dart' as tjy;
import '../transit_vedha.dart' as tv;
import '../doshas/engine.dart' as dsh;
import '../panchanga/dharma_sindhu_ekadashi.dart' as dse;
import '../relationship/master_engine.dart' as mme;
import '../core/py_json.dart' show pyJsonDumpFile;

part 'natal_report_more.dart';
part 'natal_report_panchanga.dart';
part 'natal_report_marriage.dart';
part 'electional_report.dart';

const List<String> _seven = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn',
];

/// Inputs and shared state of one integration run (main.py `main()`).
class NatalReport {
  NatalReport({
    required Map<String, Object> birth,
    required this.current,
    required this.nowUtc,
    required this.outDir,
    required this.yogaDbPath,
    this.name = config.name,
    this.divisions = config.divisions,
  }) : birth = {...birth};

  /// Python's module-level BIRTH dict; later sections add keys to it.
  final Map<String, Object> birth;

  /// The native's sex for the gender-dependent rules (Jaimini Brahma,
  /// Sthira dasha); the engines' 'Male' default when the profile has none.
  String get gender => (birth['gender'] as String?) ?? 'Male';
  final Map<String, Object> current;
  final PyDateTime nowUtc;
  final String outDir;
  final String yogaDbPath;
  final String name;
  final List<int> divisions;

  late final PyDateTime localNow;
  late final Map<String, double> planets;
  late final double asc;
  late final double jd;
  late final PyDateTime birthDt;
  late final double ayanamsaVal;
  late final Map<String, Object> currentMundane;
  late final Map<String, Map<String, Object?>> planetaryStates;
  late final List<String> retroList;
  late final Map<String, double> upagrahas;
  late final double ppLon;
  late final Map<String, double> allBodiesD1;
  late final Map<String, double> specialLagnasRaw;
  late final Map<String, Object?> yogaRules;
  late final YogaVerifier verifier;
  late final Map<String, Object?> yogaOptions;
  Map<String, double> d9Planets = {};
  double d9Asc = 0;
  late final List<Map<String, Object>> vSeq;
  late final List<Map<String, Object>> yoginiSeq;
  late final List<double> sandhis;
  late final List<double> midpoints;
  late final Map<String, int> mapping;
  late final Map<String, Object?> varshaEntry;
  late final Map<String, Object?> varshaChart;
  late final Map<String, double> totalShadbala;
  late final Map<String, Object?> bhavaBala;
  late final Map<String, Object?> longevityReport;
  late final Map<String, Object?> nadiTimings;
  late final ShadbalaCalculator shadCalc;
  late final Object? varahamihira;
  late final Map<String, int> planetsHouses;
  late final Map<String, Object?> houseLords;
  late final double cAsc;
  Map<String, Object?> bnnData = {};

  /// Every value written so far, by file name (dasha timelines under
  /// `Dashas/<name>`), so later sections reuse main.py's locals.
  final Map<String, Object?> exported = {};

  /// The KP system result (main.py's kp_* locals).
  Map<String, Object?> kpData = {};

  void _export(String filename, Object? data) {
    exported[filename] = data;
    exportGenericData(filename, data, outDir: outDir);
  }

  void _exportDasha(Object? seq, String filename) {
    exported['Dashas/$filename'] = seq;
    exportDashaTimeline(seq, filename: filename, outDir: outDir);
  }

  /// Runs every ported section in main.py order.
  void run() {
    runPrimary();
    masterMarriage();
  }

  /// Report files written by [runDeferred] (the app shows the rest first).
  static const deferredSections = [
    'Relationship/Master_Marriage_Analysis',
    'Doshas/Dosha_Analysis',
  ];

  /// Every section of [run] before the marriage analysis, in order.
  void runPrimary() {
    core();
    yogasAndCharts();
    dashas();
    kpSystem();
    bhavaChalit();
    ashtakavarga();
    tajikaElements();
    shadbalaAndLalKitab();
    conditionalDashas();
    longevity();
    pointsAndKarakas();
    transitsAndProgressions();
    chartTables();
    jaiminiSatyaNadi();
    occultSystems();
    panchangaSections();
  }

  /// main.py 196-244.
  void core() {
    localNow =
        astimezone(nowUtc, getTzinfo({'timezone': current['timezone']!}));
    planets = getPlanets(birth);
    asc = getAscendant(birth);
    jd = getJulianDay(birth);
    birthDt = getBirthDatetime(birth);
    ayanamsaVal = getAyanamsa(jd);
    currentMundane = {
      'year': localNow.year,
      'month': localNow.month,
      'day': localNow.day,
      'hour': localNow.hour,
      'minute': localNow.minute,
      'second': localNow.second,
      'microsecond': localNow.microsecond,
      'timezone': current['timezone']!,
      'latitude': current['latitude']!,
      'longitude': current['longitude']!,
      'altitude': current['altitude']!,
    };
    planetaryStates = computeRetrogradeAndCombust(jd, useNodes: 'mean');
    retroList = [
      for (final e in planetaryStates.entries)
        if (pyTruthy(e.value['is_retrograde'])) e.key,
    ];
    _export('Core_Horoscope/Planetary_States', planetaryStates);

    final sunLon = planets['Sun']!;
    upagrahas = computeAllUpagrahas(sunLon, birth);
    final ppData = computePranapada(birth, 'natal');
    ppLon = ppData['pranapada_deg']! as double;
    allBodiesD1 = {...planets, ...upagrahas};
    allBodiesD1['Pranapada'] = ppLon;
    specialLagnasRaw = getAllSpecialLagnasRaw(
        birth, planets['Sun']!, planets['Moon']!, asc, ppLon);
    allBodiesD1.addAll(specialLagnasRaw);
  }

  void _attachRules(List<Map<String, Object?>> yogas) {
    for (final y in yogas) {
      final n = y.containsKey('name') ? y['name'] : '';
      if (yogaRules.containsKey(n)) {
        y['rule'] = yogaRules[n];
      }
    }
  }

  /// main.py 249-396.
  void yogasAndCharts() {
    yogaRules = loadYogaRules(yogaDbPath);
    verifier = YogaVerifier(yogaDbPath);
    final (totals, _) =
        ShadbalaCalculator(planets, asc, jd, birth).calculateAll();
    yogaOptions = {
      'shadbala_virupas': {...totals}
    };

    final d1Yogas = verifier.verifyChart(
      planets,
      asc,
      allBodies: allBodiesD1,
      specialLagnas: specialLagnasRaw,
      planetaryStates: planetaryStates,
      chartType: 'D1',
      yogaOptions: yogaOptions,
    );
    _attachRules(d1Yogas);

    for (final d in divisions) {
      final planetsD = <String, double>{};
      for (final e in allBodiesD1.entries) {
        final (ds, ddeg) = divisional(e.value, d);
        planetsD[e.key] = ds * 30.0 + ddeg;
      }
      final (das, dadeg) = divisional(asc, d);
      final ascD = das * 30.0 + dadeg;
      if (d == 9) {
        d9Planets = planetsD;
        d9Asc = ascD;
      }
      final chartYogas = verifier.verifyChart(
        planetsD,
        ascD,
        allBodies: planetsD,
        planetaryStates: buildChartPlanetaryStates(planetsD, planetaryStates),
        chartType: 'D$d',
        yogaOptions: yogaOptions,
      );
      _attachRules(chartYogas);
      exportChart(
        d,
        allBodiesD1,
        asc,
        planetaryStates: planetaryStates,
        d1Planets: allBodiesD1,
        d9Planets: d9Planets,
        yogas: chartYogas,
        outDir: outDir,
      );
    }

    for (final (body, file, chartName) in [
      ('Sun', 'Sun_Chart', 'Surya Lagna (Sun Chart)'),
      ('Moon', 'Moon_Chart', 'Chandra Lagna (Moon Chart)'),
    ]) {
      final yogas = verifier.verifyChart(
        planets,
        planets[body]!,
        allBodies: allBodiesD1,
        planetaryStates: buildChartPlanetaryStates(planets, planetaryStates),
        yogaOptions: yogaOptions,
      );
      _attachRules(yogas);
      exportChart(
        1,
        allBodiesD1,
        planets[body]!,
        planetaryStates: planetaryStates,
        d1Planets: allBodiesD1,
        d9Planets: d9Planets,
        yogas: yogas,
        filename: 'Divisional_Charts/$file',
        chartName: chartName,
        outDir: outDir,
      );
    }
  }

  /// main.py 406-546.
  void dashas() {
    final pd = <String, Object>{'planets': planets, 'date': birthDt};
    final pad = <String, Object>{
      'planets': planets,
      'ascendant': asc,
      'date': birthDt
    };
    final ascSign = pyInt(asc / 30);
    vSeq = de.generateVimsottariSequence(pd, depth: 5);
    _exportDasha(vSeq, 'Vimsottari_Dasha_Timeline');
    _exportDasha(
        de.getCharaDashaSequence(pad, depth: 3), 'Jaimini_Chara_Dasha');
    yoginiSeq = de.generateYoginiSequence(pd, depth: 3);
    _exportDasha(yoginiSeq, 'Yogini_Dasha_Timeline');
    _exportDasha(
        de.calculateNarayanaDasha(ascSign, planets), 'Jaimini_Narayana_Dasha');
    _exportDasha(de.calculateDrigDasha(ascSign, planets), 'Jaimini_Drig_Dasha');
    _exportDasha(
        de.calculateNavamshaDasha(asc, planets), 'Jaimini_Navamsha_Dasha');
    _exportDasha(
        de.calculateMandookaDasha(ascSign, planets), 'Jaimini_Mandooka_Dasha');

    _export('Dashas/BPHS_Shishu_Dasha', de.calculateShishuDasha(pd));
    _export(
        'Dashas/BPHS_Shastihayani_Dasha', de.calculateShastihayaniDasha(pd));
    _export('Dashas/BPHS_Saptashiti_Dasha', de.calculateSaptashitiDasha(pd));
    _export('Dashas/BPHS_Sthira_Dasha', de.calculateSthiraDasha(pad));
    _export('Dashas/BPHS_Kendra_Dasha', de.calculateKendraDasha(pad));
    _export('Dashas/BPHS_Karaka_Dasha', de.calculateKarakaDasha(pd));
    _export('Dashas/BPHS_Yogardha_Dasha', de.calculateYogardhaDasha(pd));
    _export('Dashas/BPHS_Naisargika_Dasha', de.calculateNaisargikaDasha(pd));
    _export('Dashas/BPHS_Chakra_Dasha', de.calculateChakraDasha(pad));
    _export('Dashas/BPHS_Panchasvara_Dasha', de.calculatePanchasvaraDasha(pd));
    _export('Dashas/BPHS_Sandhya_Dasha', de.calculateSandhyaDasha(pad));
    _export('Dashas/BPHS_Tara_Dasha', de.calculateTaraDasha(pd));
    _export('Dashas/BPHS_Trikona_Dasha', de.calculateTrikonaDasha(pad));

    _export('Dashas/Jaimini_Chara_Paryaya',
        jdm.calculateJaiminiCharaParyaya(asc, planets));
    _export(
        'Dashas/Jaimini_Moola_Dasha', jdm.calculateMoolaDasha(asc, planets));
    _export('Dashas/Jaimini_Surya_Dasha', jdm.calculateSuryaDasha(planets));
    _export('Dashas/Jaimini_Trikona_Dasha',
        jdm.calculateJaiminiTrikonaDasha(asc, planets));
    _export(
        'Dashas/Jaimini_Drekkana_Dasha',
        jdm.calculateJaiminiDrekkanaDasha(
            {'planets': planets, 'ascendant': asc}));

    // Python indexes the {0..11: count} dict by sign, as a list would.
    final allBavs = <String, List<num>>{
      for (final p in shadbalaGrahas)
        p: _bavList(av.calculateBav(p, planets, asc)),
    };
    _export('Dashas/Ashtakavarga_Dasha',
        de.calculateAshtakavargaDasha(pad, allBavs));
  }

  /// main.py 548-666.
  void kpSystem() {
    final r = mc.kpNewSystem(
      jd,
      pyFloatOf(birth['latitude']),
      pyFloatOf(birth['longitude']),
      birthDt,
      retroList,
      config.ayanamsa,
    );
    kpData = r;
    _export('KP/KP_System', r['KP_System']);
    _export('KP/KP_Cusps_Detailed', r['KP_Cusps_Detailed']);
  }

  /// main.py 667-676.
  void bhavaChalit() {
    final (s, m) = bhavaChalitCusps(
        jd, pyFloatOf(birth['latitude']), pyFloatOf(birth['longitude']));
    sandhis = s;
    midpoints = m;
    mapping = getHousePlanetMapping(planets, (sandhis, midpoints));
    exportBhavaChart(sandhis, mapping, planets,
        midpoints: midpoints, outDir: outDir);
  }

  /// main.py 678-718.
  void ashtakavarga() {
    final savRes = av.calculateSav(planets, asc);
    final sav = savRes[0];
    final allBavs = savRes[1]! as Map;
    final shodhya = <String, Object?>{};
    for (final p in _seven) {
      final sp = av.calculateShodhyaPinda(
          p, allBavs[p]! as Map<int, int>, planets, asc);
      shodhya[p] = sp['shodhya_pinda'];
    }
    final prasthara = <String, Object?>{};
    for (final p in _seven) {
      final res = av.calculatePrastaraAshtakavarga(p, planets, asc);
      if (pyTruthy(res) && res.containsKey('grid')) {
        final table = <Object?, Object?>{...res['grid']! as Map};
        table['Total'] =
            res.containsKey('totals') ? res['totals'] : <String, Object?>{};
        prasthara[p] = table;
      }
    }
    _export('Ashtakavarga/Ashtakavarga', {
      'Sarvashtakavarga': sav,
      'Bhinnashtakavarga': allBavs,
      'Shodhya_Pindas': shodhya,
      'Prastharashtakavarga': prasthara,
    });
  }

  /// main.py 720-836.
  void tajikaElements() {
    final panchaBala = tj.calculatePanchavargiyaBala(planets, asc);
    final muntha0 = tj.calculateMuntha(pyInt(asc / 30), 0);
    final (sunrise, sunset) = getSunriseSunset(birth);
    final isDay = pyDateTimeCompare(sunrise, birthDt) <= 0 &&
        pyDateTimeCompare(birthDt, sunset) <= 0;
    final sahams = tj.calculateSahams(planets, asc, isDay);
    final harsha = tj.calculateHarshaBala(planets, asc, isDay);
    _export('Tajika_Varshphal/Tajika_Elements', {
      'Pancha_Vergiya_Bala': panchaBala,
      'Harsha_Bala': harsha,
      'Muntha_Natal_Age_0': muntha0,
    });
    _export('Tajika_Varshphal/Tajika_Sahams', sahams);

    final currentYear = localNow.year;
    birth['planets'] = planets;
    birth['date'] = birthDt;
    varshaEntry = tj.calculateVarshpravesh(birth, currentYear);
    varshaChart =
        mc.getVarshaChart(varshaEntry['datetime']! as PyDateTime, birth);
    final munthaCur = tj.calculateMuntha(
        pyInt(asc / 30), currentYear - (birth['year']! as int));
    final natalAscLord = u.getSignLord(pyInt(asc / 30));
    final yearLord =
        tj.determineYearLord(varshaChart, natalAscLord, pyIntOf(munthaCur));
    _export('Tajika_Varshphal/Year_Lord', {
      'Year': currentYear,
      'Varsha_Pravesh': varshaEntry['datetime'],
      'Muntha': munthaCur,
      'Year_Lord_Data': yearLord,
    });

    final natalSignMap = <String, Object?>{
      for (final e in planets.entries) e.key: pyInt(e.value / 30),
    };
    final tripataki = tj.calculateTripatakiVedha(
        birth['year']! as int, localNow.year, natalSignMap, pyInt(asc / 30));
    exportTripataki(tripataki, outDir: outDir);
  }

  /// main.py 838-981.
  void shadbalaAndLalKitab() {
    final calc = ShadbalaCalculator(planets, asc, jd, birth);
    shadCalc = calc;
    final (total, breakdown) = calc.calculateAll();
    totalShadbala = total;
    final shodashvarga = calc.getShodashvargaTable();
    final shodashvargaBhav = calc.getShodashvargaBhavTable();
    final fc = calc.getFriendshipTable();
    final fp = calc.getPermanentTable();
    final ft = calc.getTemporalTable();
    bhavaBala = mc.addBhavaBalaRanks(
        calculateBhavaBalaBreakdown(midpoints, planets, asc, totalShadbala));
    _export('Shadbala_Avasthas/Shadbala_Report', {
      'Breakdown': breakdown,
      'Totals': totalShadbala,
      'Analysis': calc.getShadbalaAnalysis(),
      'Drig_Bala_Matrix': calc.getDrigBalaMatrix(),
      'Shodashvarga': shodashvarga,
      'Shodashvarga_Bhav': shodashvargaBhav,
      'Friendship_Compound': fc,
      'Friendship_Permanent': fp,
      'Friendship_Temporal': ft,
      'Bhava_Bala': bhavaBala,
    });

    final lkChart = lk.calculateLkChart(planets, pyInt(asc / 30));
    _export('Lal_Kitab/Lal_Kitab_Report', {
      'Chart_Houses': lkChart,
      'Blind_Horoscope': lk.checkBlindHoroscope(lkChart),
      'Dharmi_Teva': lk.checkDharmiTeva(lkChart),
      'Artificial_Planets': lk.detectArtificialPlanets(lkChart),
      'Sleeping_Condition': lk.checkSleepingPlanetsAndHouses(lkChart),
    });

    final vim = VimshopakaCalculator(planets);
    _export('Shadbala_Avasthas/Vimshopaka_Bala', {
      'Shadvarga': vim.getVimsopakaBreakdown('Shadvarga'),
      'Saptavarga': vim.getVimsopakaBreakdown('Saptavarga'),
      'Dashavarga': vim.getVimsopakaBreakdown('Dashavarga'),
      'Shodashavarga': vim.getVimsopakaBreakdown('Shodashavarga'),
    });
    _export('Shadbala_Avasthas/Ishta_Kashta_Phala',
        calculateIshtaKashtaPhala(planets, jd));

    final sayanaCtx = <String, Object>{
      ...birth,
      'ascendant': asc,
      'planets': planets
    };
    final enhanced = <String, Object?>{};
    for (final p in planets.keys) {
      enhanced[p] = {
        'Lajjitadi': avs.getLajjitadiAvasthas(p, planets[p]!, planets, asc),
        'Deeptadi': avs.getDeeptadiAvastha(p, planets[p]!, planets),
        'Sayanaadi': avs.getSayanaadiAvastha(p, planets[p]!, sayanaCtx),
      };
    }
    _export('Shadbala_Avasthas/Planetary_Avasthas_Enhanced', enhanced);
  }

  /// main.py 983-1062.
  void conditionalDashas() {
    final ctx = <String, Object?>{
      ...birth,
      'planets': planets,
      'date': birthDt,
      'ascendant': asc
    };
    _export('Dashas/Conditional_Dashas_Full', {
      'Ashtottari': calculateAshtottariDasha(ctx),
      'Shodashottari': calculateShodashottariDasha(ctx),
      'Dwisaptati_Sama': calculateDwisaptatiDasha(ctx),
      'Dwadashottari': calculateDwadashottariDasha(ctx),
      'Shat_Trimshat_Sama': calculateShatTrimshatDasha(ctx),
      'Panchottari': calculatePanchottariDasha(ctx),
      'Shatabdika': calculateShatabdikaDasha(ctx),
      'Chaturashiti_Sama': calculateChaturashitiDasha(ctx),
      'Varnada': calculateVarnadaDasha(ctx),
    });
    _exportDasha(getSthiraDasha(ctx), 'Jaimini_Sthira_Dasha');
    final vPlanets = varshaChart['planets']! as Map<String, double>;
    _exportDasha(
      calculateMuddaDasha(
          vPlanets['Moon']!, varshaEntry['datetime']! as PyDateTime),
      'Tajika_Mudda_Dasha',
    );
    _export('Tajika_Varshphal/Tajika_Patyayini_Dasha',
        calculatePatyayiniDasha(vPlanets, varshaChart['ascendant']! as double));

    final cMoonNow = getFullOrbitalData(currentMundane).$1['Moon']!;
    final h = mc.kpHoraryFromMoon(cMoonNow, nowUtc,
        pyFloatOf(current['latitude']), pyFloatOf(current['longitude']));
    _export('KP/KP_Horary_Seed_${h['seed']}', h['chart']);
    _export('Jaimini/Varga_Deities', calculateAllVargaDeities(planets, asc));
  }

  /// main.py 1073-1147.
  void longevity() {
    final brahma = jl.calculateBrahma(planets, asc, gender: gender);
    final rudra = jl.calculateRudra(planets, asc);
    final maheshwara = jl.calculateMaheshwara(planets);
    final pindayu = ml.calculatePindayu(
        planets, asc, planets['Sun']!, planets['Moon']!, planetaryStates);
    final amsayu = ml.calculateAmsayu(planets, asc);
    final nisargayu =
        ml.calculateNisargayu(planets, asc, sunLon: planets['Sun'] ?? 0.0);
    final houses = bhavaBala['houses']! as Map;
    final lagnaBala = (houses[1]! as Map)['bhava_bala_total'];
    final varaha = ml.calculateVarahamihiraAyurdaya(
      planets,
      asc,
      planets['Sun']!,
      planets['Moon']!,
      planetaryStates: planetaryStates,
      shadbala: totalShadbala,
      lagnaBala: lagnaBala,
      pindayuResult: pindayu,
      amsayuResult: amsayu,
      nisargayuResult: nisargayu,
    );
    varahamihira = varaha;
    longevityReport = {
      'Pindayu': pindayu,
      'Amsayu': amsayu,
      'Nisargayu': nisargayu,
      'BPHS_Selection': varaha,
      'Shadbala_Virupas': {
        for (final p in _seven)
          if (totalShadbala.containsKey(p)) p: totalShadbala[p],
      },
      'Jaimini_Lung_Factors': {
        'Brahma': brahma,
        'Rudra': rudra,
        'Maheshwara': maheshwara,
      },
    };
    final pad = <String, Object>{
      'planets': planets,
      'ascendant': asc,
      'date': birthDt
    };
    final pd = de.calculateAyurDasha(
        pad, (pindayu['Contributions']! as Map).cast<String, num>());
    final ad = de.calculateAyurDasha(
        pad, (amsayu['Contributions']! as Map).cast<String, num>(),
        systemName: 'Amsha');
    _export('Dashas/BPHS_Pindayu_Ayur_Dasha', pd);
    _export('Dashas/BPHS_Amshayu_Ayur_Dasha', ad);
    _export('Medical_Gemology/Longevity_Report', longevityReport);
  }

  /// main.py 1149-1268.
  void pointsAndKarakas() {
    final bb = calculateBhriguBindu(planets['Moon']!, planets['Rahu']!);
    final bbInfo = <String, Object?>{...getBhriguBinduInfo(bb, asc)};
    bbInfo['longitude_dms'] = toDms(bb);
    _export('Satyacharya_Bhrigu/Bhrigu_Bindu', bbInfo);
    _export('Jaimini/Chara_Karakas', jm.charaKarakas(planets));
    _export('Jaimini/Jaimini_Sthira_Karakas', jm.sthiraKarakas(planets));
    _export('Jaimini/Arudha_Padas', jm.getFormattedArudhas(asc, planets));
    _export('Core_Horoscope/Sphutas',
        getFormattedSphutas(planets, asc, upagrahas['Gulika'] ?? 0.0));

    nadiTimings = calculateNadiTimings(planets, nowUtc);
    _export('Nadi/Nadi_Transit_Timing', nadiTimings);
    final death = DeathPredictionEngine(
      planets,
      asc,
      planets['Moon'] ?? 0.0,
      vimsottariDasha: vSeq,
      yoginiDasha: yoginiSeq,
      longevityReport: longevityReport,
      nadiTransits: nadiTimings,
      bhavaChalitMapping: mapping,
      birthDatetime: birthDt,
    );
    _export('Medical_Gemology/Death_and_Longevity_Prediction',
        death.generateFullDeathSynthesis());
    _export('Core_Horoscope/Dispositors', mc.dispositorChains(planets));
    exportSudarshana(getSudarshanaChakra(asc, planets), outDir: outDir);
    exportArgala(mc.argalaReport(planets), outDir: outDir);
  }
}

List<num> _bavList(Map<int, int> b) =>
    [for (var i = 0; i < b.length; i++) b[i]!];

/// main.py 252-266: yoga name -> rule text from the catalog.
Map<String, Object?> loadYogaRules(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    return {};
  }
  final f = jsonDecode(file.readAsStringSync());
  List<Object?> list;
  if (f is Map && f.containsKey('yogas')) {
    list = f['yogas']! as List<Object?>;
  } else if (f is List) {
    list = f.cast<Object?>();
  } else {
    list = [];
  }
  return {
    for (final y in list.cast<Map<String, Object?>>())
      (y.containsKey('name') ? y['name'] : '')! as String:
          y.containsKey('rule') ? y['rule'] : 'No specific rule defined',
  };
}
