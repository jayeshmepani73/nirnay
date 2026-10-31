part of 'natal_report.dart';

const _stdNine = [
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

/// main.py 2025-2038: sign index -> lord.
const _lordMapping = {
  0: 'Mars',
  1: 'Venus',
  2: 'Mercury',
  3: 'Moon',
  4: 'Sun',
  5: 'Mercury',
  6: 'Venus',
  7: 'Mars',
  8: 'Jupiter',
  9: 'Saturn',
  10: 'Saturn',
  11: 'Jupiter',
};

int _floorDays(int micros) => pyIntFloorDiv(micros, 86400000000);

/// Report sections from main.py 1414-2870 that do not need the panchanga.
extension NatalReportMore on NatalReport {
  /// The relevant sunrise for the birth and the Sun's longitude at it, as
  /// get_panchanga computes them (sunrise_dt, sun_sunrise_lon).
  (PyDateTime, double) _birthSunrise() {
    final (sr, _) = getSunriseSunset(birth);
    final dt = getBirthDatetime(birth);
    var relSr = sr;
    if (pyDateTimeCompare(dt, sr) < 0) {
      final prev = pyDateAddDays(pyDateOf(dt), -1);
      (relSr, _) = getSunriseSunset({
        'year': prev.$1,
        'month': prev.$2,
        'day': prev.$3,
        'timezone': birth['timezone']!,
        'latitude': birth['latitude']!,
        'longitude': birth['longitude']!,
      });
    }
    final srPlanets = getPlanets({
      'year': relSr.year,
      'month': relSr.month,
      'day': relSr.day,
      'hour': relSr.hour,
      'minute': relSr.minute,
      'second': relSr.second,
      'timezone': birth['timezone']!,
      'latitude': birth['latitude']!,
      'longitude': birth['longitude']!,
    });
    return (relSr, srPlanets['Sun']!);
  }

  /// main.py 1414-1628.
  void transitsAndProgressions() {
    _export('Dashas/Kaala_Chakra_Dasha',
        de.calculateKaalaChakraDasha(planets['Moon']!));

    final now = astimezone(nowUtc, getTzinfo(birth));
    final tDict = <String, Object>{
      'year': now.year,
      'month': now.month,
      'day': now.day,
      'hour': now.hour,
      'minute': now.minute,
      'second': now.second,
      'microsecond': now.microsecond,
      'timezone': birth['timezone']!,
      'lat': birth['latitude']!,
      'lon': birth['longitude']!,
    };
    final ct = getPlanets(tDict);
    bnnData = nde.calculateBnnTransits(planets, ct);
    _export('Nadi/Bhrigu_Nandi_Nadi', bnnData);

    final directional = ndt.checkDirectionalTransit(ct, planets);
    final tulya = ndt.checkNavamsaTulyaRasiTransit(ct, planets, d9Planets, asc);
    final micro = ndt.check600AmshaTransit(ct, planets);
    final prog = <String, Object?>{
      for (final age in [0, 1, 12, 24, 36, 48, 60, 72, 84, 96])
        'Age_$age': {
          ...ndt.checkBhriguProgression(planets, age.toDouble()),
          'Progression_Age': age,
        },
    };
    _export('Nadi/Nadi_Directional_Transits', directional);
    _export('Nadi/Nadi_Navamsa_Tulya_Rasi', tulya);
    _export('Nadi/Nadi_600_Amsha_Micro_Transits', micro);
    _export('Nadi/Bhrigu_Annual_Progression', prog);

    final ageFloat = _floorDays(nowUtc.differenceMicros(birthDt)) / 365.25;
    _export(
        'Nadi/Nadi_600_Amsha_Progression',
        nde.calculateNadiamsa600Progression(
            {'planets': planets, 'ascendant': asc}, ageFloat));

    final al = jt.checkArudhaLagnaTransit(ct, planets, asc);
    final kl = jt.checkKarakamshaTransit(ct, planets, d9Planets);
    final ul = jt.checkUpapadaTransit(ct, planets, asc);
    final d9AscLon = divisional(asc, 9).$1 * 30.0;
    final am = jt.checkAmshaLagnaTransit(ct, d9AscLon);
    final tr = jt.checkTrinityTransit(ct, planets, asc);
    _export('Jaimini/Jaimini_AL_Transits', al);
    _export('Jaimini/Jaimini_Karakamsha_Transits', kl);
    _export('Jaimini/Jaimini_Upapada_Transits', ul);
    _export('Jaimini/Jaimini_Amsha_Lagna_Transits', am);
    _export('Jaimini/Jaimini_Trinity_Transits', tr);

    final moonSignIdx = pyInt(planets['Moon']! / 30);
    final vedha = <String, Object?>{};
    for (final MapEntry(key: p, value: lon) in ct.entries) {
      final tSign = pyInt(lon / 30);
      final h = pyIntMod(tSign - moonSignIdx + 12, 12) + 1;
      vedha[p] = tv.checkMoonLagnaVedha(h, planets, moonSignIdx);
    }
    final dual = <String, Object?>{
      for (final MapEntry(key: p, value: lon) in ct.entries)
        p: tv.checkDualReferenceTransit(p, lon, planets['Moon']!, asc),
    };
    cAsc = getAscendant(currentMundane);
    _export('Dynamic_Anchors/Transit_Vedha_Full_Report', vedha);
    _export('Dynamic_Anchors/Dual_Reference_Transits', dual);
    _export('Dynamic_Anchors/Saptashalaka_Chakra',
        tv.calculateSaptashalakaChakra(planets['Moon']!, ct));
    _export('Dynamic_Anchors/Prasna_Gochara_Transits',
        tv.checkPrasnaGochara(cAsc, ct));

    _export('Tajika_Varshphal/Tajika_Annual_Yogini_Dasha',
        tj.calculateYoginiAnnualDasha(planets['Moon']!));
    _export('Tajika_Varshphal/Tajika_Yogas', tj.calculateTajikaYogas(planets));

    _export(
        'Dashas/Conditional_Dasha_Status',
        checkConditionDashas({'ascendant_degree': pyMod(asc, 30)}, planets,
            pyInt(asc / 30), planets['Sun']!, planets['Moon']!));

    final deep = <String, Object?>{};
    final ascSign = pyInt(asc / 30);
    for (final MapEntry(key: p, value: lon) in planets.entries) {
      final sIdx = pyInt(lon / 30);
      final hNum = pyIntMod(sIdx - ascSign, 12) + 1;
      deep[p] = {
        'Mrityu_Bhaga': checkMrityuBhaga(p, lon, sIdx),
        'Pushkara_Status': checkPushkaraStatus(lon),
        'Graha_Samaya':
            avs.calculateGrahaSamaya(p, lon, sIdx, hNum, dashaYears[p] ?? 10),
      };
    }
    deep['Lagna'] = {
      'Mrityu_Bhaga': checkMrityuBhaga('Lagna', asc, ascSign),
      'Pushkara_Status': checkPushkaraStatus(asc),
    };
    _export('Core_Horoscope/BPHS_Deep_Features', deep);
  }

  /// main.py 1630-2003.
  void chartTables() {
    _export('Core_Horoscope/Planetary_Analysis',
        mc.planetaryAnalysis(planets, asc, planetaryStates));
    houseLords = mc.houseLordsTable(planets, asc);
    _export('Core_Horoscope/House_Lords', houseLords);
    final aspects = mc.aspectTables(planets, asc);
    for (final k in [
      'Graha_Drishti_Aspects',
      'Rashi_Drishti_Aspects',
      'Western_Aspects'
    ]) {
      _export('Core_Horoscope/$k', aspects[k]);
    }

    final classic = <String, Object?>{
      for (final p in _stdNine)
        if (planets.containsKey(p))
          p: {
            'Baaladi': avs.getBaaladiAvastha(p, planets[p]!),
            'Jagradadi': avs.getJagradadiAvastha(p, planets[p]!, planets),
          },
    };
    _export('Shadbala_Avasthas/Avasthas_Classic', classic);

    final retroStates = <String, bool>{
      for (final MapEntry(key: p, value: d) in planetaryStates.entries)
        p: (d['is_retrograde'] ?? false) as bool,
    };
    _export('Core_Horoscope/Combustion_Details',
        cmb.getAllCombustPlanets(planets, retroStates));
    _export('Medical_Gemology/Varahamihira_Longevity', varahamihira);
    _export('Nadi/Nadi_Connections', mc.nadiConnections(planets));
    _export(
        'Tajika_Varshphal/Tajika_Aspect_Pairs', mc.tajikaAspectPairs(planets));
    _export('Core_Horoscope/Nakshatra_Attributes',
        mc.nakshatraAttributes(planets, asc));
    _export('Core_Horoscope/Sign_Attributes', mc.signAttributes(planets, asc));
  }

  Map<String, double> _vargaOf(int n) {
    double lonOf(double l) {
      final (s, d) = divisional(l, n);
      return s * 30 + d;
    }

    return {
      for (final MapEntry(key: p, value: l) in planets.entries) p: lonOf(l),
      'Ascendant': lonOf(asc),
    };
  }

  /// main.py 2009-2245.
  void jaiminiSatyaNadi() {
    final (sunriseDt, sunSunriseLon) = _birthSunrise();
    final lagnasRaw = jlg.calculateAllJaiminiLagnas(
        asc, sunSunriseLon, planets['Moon']!, birthDt, sunriseDt);
    _export('Core_Horoscope/Special_Lagnas', lagnasRaw);

    final lagnaSignId = pyInt(asc / 30);
    final lagnaLord = _lordMapping[lagnaSignId]!;
    final tenthLord = _lordMapping[(lagnaSignId + 9) % 12]!;
    final ascSignIdx = core.getSign(asc);
    planetsHouses = {
      for (final MapEntry(key: p, value: lon) in planets.entries)
        p: core.getHouseNumFromLagna(core.getSign(lon), ascSignIdx),
    };
    final tCtx = <String, Object?>{
      'planets': planets,
      'asc_lon': asc,
      'planetary_states': planetaryStates,
      'houses': planetsHouses,
      'retrograde_list': retroList,
    };
    final tajikaAnalysis =
        tjy.TajikaYogaEngine().calculateAllYogas(lagnaLord, tenthLord, tCtx);
    final lkDebts = lkd.LalKitabDebtEngine().getDebts(planetsHouses);
    _export('Tajika_Varshphal/Tajika_Natal_Yogas', {
      'Pair': '$lagnaLord (Lagnesh) - $tenthLord (10th Lord)',
      'Yogas': tajikaAnalysis,
    });
    _export('Lal_Kitab/Lal_Kitab_Debts', lkDebts);
    _export(
        'Jaimini/Jaimini_Arudha_Padas', jm.getArudhaPadasReport(asc, planets));
    _export('Jaimini/Jaimini_Shoola_Dasha',
        calculateShoolaDasha(pyInt(asc / 30), planets));

    final ageDays = _floorDays(nowUtc.differenceMicros(birthDt));
    _export('Lal_Kitab/Lal_Kitab_35Y_Dasha',
        lk.calculateLk35YearCycle(ageDays / 365.25));

    final hlLon = lagnasRaw['Hora Lagna']!;
    final d9 = _vargaOf(9);
    final d3 = _vargaOf(3);
    _export('Jaimini/Jaimini_Advanced_Report', {
      'Brahma': jl.calculateBrahma(planets, asc),
      'Rudra': jl.calculateRudra(planets, asc),
      'Maheshwara': jl.calculateMaheshwara(planets),
      'Longevity_3Pairs':
          jl.calculateJaimini3pairLongevity(planets, asc, hlLon),
      'Karakamsha_Info': jm.getKarakamshaInfo(planets, d9),
      'Yogada': jy.calculateYogada(planets, asc,
          charts: {'D9': d9, 'D3': d3}, specialLagnas: lagnasRaw),
    });

    final satyaStar = sat.determineSatyacharyaBirthStar(planets, asc, shadCalc);
    final satyaRashmi = sat.calculateRashmi(planets, asc, planetaryStates);
    final satyaAyu =
        sat.calculateSatyacharyaLongevity(planets, asc, planetaryStates);
    final satyaTimeline = de.generateVimsottariSequence({
      'planets': {...planets, 'Moon': satyaStar['seed_longitude']! as double},
      'date': birthDt,
    }, depth: 3);
    _exportDasha(satyaTimeline, 'Satyacharya_Dasha_Timeline');
    _export('Satyacharya_Bhrigu/Satyacharya_Report', {
      'Birth_Star_Determination': satyaStar,
      'Planetary_Rays': satyaRashmi,
      'Satyacharya_Longevity_Gross': satyaAyu,
    });

    final keys = bh.getBhriguPermutationKeys(planets, asc);
    final ageYr =
        pyTotalSeconds(nowUtc.differenceMicros(birthDt)) / (365.25 * 24 * 3600);
    _export('Satyacharya_Bhrigu/Bhrigu_Keys', {
      'Permutation_Keys': keys,
      'Bhrigu_Chakra_Paddhati':
          bh.calculateBhriguChakraPaddhati(pyInt(asc / 30), ageYr),
    });

    _export(
        'Nadi/Nadi_Report',
        nss.calculateAllNadiSystems({
          'planets': planets,
          'ascendant': asc,
          'ayanamsa_value': ayanamsaVal,
        }));
  }

  /// main.py 2295-2870 (sections that do not need the panchanga).
  void occultSystems() {
    _export('Esoteric_Mystic/Sarvatobhadra_Chakra',
        calculateSarvatobhadraChakra(planets));
    _export('Esoteric_Mystic/Navagraha_Magic_Squares',
        {for (final p in _stdNine) p: generateNavagrahaYantra(p)});
    _export('Dynamic_Anchors/Prasna_Mathematics', {
      'Sample_Ashtamangala_108_Pile': hs.generateAshtamangalaNumber(33, 33, 42),
      'Navamsa_Number_Mapping': {
        for (final n in [1, 54, 108]) '$n': hs.calculateNavamsaPrasnaDegree(n),
      },
    });

    final sIdx = pyInt(asc / 30);
    final sType = const [0, 3, 6, 9].contains(sIdx)
        ? 'Movable'
        : (const [1, 4, 7, 10].contains(sIdx) ? 'Fixed' : 'Dual');
    final nadiAmsa = nsc.NadiSystem().calculateNadiAmsa(asc, sType);
    final (d150S, d150Deg) = dv.d150NadiAmsha(asc);
    final (d300S, d300Deg) = dv.d300ArdhaNadiAmsha(asc);
    _export('Nadi/Nadi_Amsa_Projections', {
      'Nadi_Amsa_D150_Chart_Projection': {
        'nadi_name': nadiAmsa['nadi_name'],
        'nadi_index': nadiAmsa['nadi_index'],
        'd150_varga_sign': zodiacSigns[d150S],
        'd150_varga_degree': d150Deg,
      },
      'Ardha_Nadi_Amsa_D300_Chart_Projection': {
        'd300_varga_sign': zodiacSigns[d300S],
        'd300_varga_degree': d300Deg,
      },
    });

    final ayurvedic =
        ayu.calculateAyurvedicProfile(planets, asc, totalShadbala);
    final mappedLords = <int, String>{
      for (var h = 1; h <= 12; h++)
        if (houseLords.containsKey('House_$h'))
          h: ((houseLords['House_$h']! as Map)['lord'] ?? '') as String,
    };
    _export('Medical_Gemology/Medical_Astrology_Report', ayurvedic);
    _export('Medical_Gemology/Gemology_Ratna_Report',
        gem.calculateComprehensiveGemstones(planets, asc, mappedLords));

    final (cLongs, cLats, cSpeeds) = getFullOrbitalData(currentMundane);
    _export('Panchanga_Muhurta/Vastu_Ayadi_Report', {
      'Ayadi_Shadvarga': vas.calculateAyadiVargas(45.0, 30.0),
      'Vastu_Purusha_Mandala':
          vas.calculateVastuPurushaAnalysis(45.0, 30.0, 'E'),
    });
    _export('Dynamic_Anchors/Samhita_Mundane_Report',
        smh.calculateGlobalWorldStatus(cLongs, cLats, cSpeeds));

    final kat = <String, Object?>{...num_.getKatapayadiNumber('Veda')};
    kat['applies_to'] = "The Sanskrit word Veda. This is not the native's name "
        'and is not a name number.';
    _export('Dynamic_Anchors/Katapayadi_Numerology_Report', kat);
    _export('Dynamic_Anchors/Sakuna_Omen_Report',
        sak.evaluateOmen('cat', 'Right', currentMundane));
    _export(
        'Dynamic_Anchors/Samudrika_Physiognomy_Report',
        sam.evaluateSamudrikaTraits({
          'face_length_angulas': 12.0,
          'forehead_height_angulas': 4.5,
          'nose_length_angulas': 4.0,
          'eye_length_angulas': 2.2,
        }, {
          'gait': 'lion',
          'complexion': 'golden',
          'voice': 'deep'
        }));
    _export('Classical_Texts/Surya_Siddhanta_Ephemeris',
        ss.generateAncientEphemeris(nowUtc));

    Map<String, Object?> eka(String tradition) => dse.dharmaSindhuEkadashi(
        2461098.3, 2461099.4, 2461098.2, 2461099.4, 2461098.75, 2461099.75,
        tradition: tradition);
    _export('Classical_Texts/Kala_Nirnaya_Report', {
      'Ekadashi_Smarta': eka('Smarta'),
      'Ekadashi_Vaishnava': eka('Vaishnava'),
      'Punya_Kaal_Makara':
          dse.dharmaSindhuPunyaKaal('Makara', 2461098.5, 2461098.75, 2461099),
    });
    _export('Classical_Texts/Vastu_Ayadi_Shadvarga_Report',
        vm.AyadiShadvargaEngine().calculateFullShadvarga(15.0, 12.0, 10.0));
    final yantra = anka.AnkaYantraEngine();
    _export('Classical_Texts/Anka_Yantra_Report', {
      'Navagraha_Yantras': {
        for (final g in _stdNine) g: yantra.generatePlanetaryYantra(g),
      },
    });
    final affliction = <Map<String, Object>>[
      for (final p in _stdNine.take(7))
        if (planets.containsKey(p))
          {
            'planet': p,
            'shadbala': totalShadbala[p] ?? 400.0,
            'house': planetsHouses[p] ?? 1,
          },
    ];
    _export('Classical_Texts/Hemadri_Remedial_Report',
        mch.HemadriRemedialEngine().generateFullRemedialReport(affliction));
  }
}

/// Files the app adds beyond main.py's tree.
extension NatalReportApp on NatalReport {
  /// The Dosha_Analysis block of main.py's Natal_Horoscope_Analysis
  /// (lines 1363-1366) on its own, since that file needs the panchanga.
  Map<String, Object?> doshaAnalysis() => {
        'Mangal_Dosha': dsh.checkMangalDosha(planets, asc),
        'Pitra_Dosha': dsh.checkPitraDosha(planets, asc, upagrahas['Mandi']),
        'Kaalsarp_Dosha': dsh.checkKaalsarp(planets, asc),
      };

  /// Runs [run] and writes the app-only files.
  void runWithAppExtras() {
    run();
    _export('Doshas/Dosha_Analysis', doshaAnalysis());
  }
}
