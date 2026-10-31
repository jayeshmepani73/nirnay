part of 'natal_report.dart';

/// main.py 2714-2867: the Master Marriage Prediction Engine.
extension NatalReportMarriage on NatalReport {
  /// Writes Relationship/Master_Marriage_Analysis.json (indent 4,
  /// `default=str`).
  void masterMarriage() {
    Object? e(String k) => exported[k];
    final d9Planets = <String, double>{
      for (final MapEntry(key: p, value: lon) in planets.entries)
        p: () {
          final (ds, dd) = divisional(lon, 9);
          return ds * 30.0 + dd;
        }(),
    };
    final (aS, aD) = divisional(asc, 9);
    final ageSeconds = pyTotalSeconds(nowUtc.differenceMicros(birthDt));
    final age = pyInt(ageSeconds / (365.25 * 24 * 3600));
    final kpSys = (kpData['KP_System'] ?? <String, Object?>{}) as Map;
    final horaryKey = exported.keys.firstWhere(
        (k) => k.startsWith('KP/KP_Horary_Seed_'),
        orElse: () => '');

    final engine = mme.MasterMarriageEngine(
      // The marriage rules compare the lower-case sex.
      birthData: {
        ...birth,
        if (birth['gender'] is String)
          'gender': (birth['gender']! as String).toLowerCase(),
      },
      planets: planets,
      ascLon: asc,
      moonLon: planets['Moon'] ?? 0.0,
      d9Planets: d9Planets,
      d9AscLon: aS * 30.0 + aD,
      dashaData: vSeq,
      planetaryStates: planetaryStates,
      kpData: {
        'Ruling_Planets': kpSys['Ruling_Planets'],
        'House_Significators': kpSys['House_Significators'],
        'Planetary_Significators': kpSys['Planetary_Significators'],
        // calculate_all_kp_significators' A-D levels, which main.py
        // renamed I-IV for House_Significators.
        'significators': {
          for (final MapEntry(key: h, value: lv)
              in ((kpSys['House_Significators'] ?? const <Object?, Object?>{})
                      as Map)
                  .entries)
            h: {
              for (final MapEntry(key: k, value: v) in (lv as Map).entries)
                const {'I': 'A', 'II': 'B', 'III': 'C', 'IV': 'D'}[k]: v,
            },
        },
        'Cusps': kpData['cusps'],
        'Cusps_Detailed': kpData['KP_Cusps_Detailed'],
        'Planetary_Details': kpSys['Planetary_Details'],
      },
      tajikaData: e('Tajika_Varshphal/Tajika_Sahams') as Map<String, Object?>?,
      jaiminiData: {
        'Chara_Karakas': jm.charaKarakas(planets),
        'Arudha_Lagnas': jm.allArudhas(asc, planets),
        'Chara_Dasha': e('Dashas/Jaimini_Chara_Dasha'),
      },
      currentMundanePlanets: currentMundane,
      currentYearAge: age,
      additionalDashas: {
        'Kaala_Chakra_Dasha': e('Dashas/Kaala_Chakra_Dasha'),
        'Yogini_Dasha': yoginiSeq,
        'Narayana_Dasha': e('Dashas/Jaimini_Narayana_Dasha'),
        'Jaimini_Sthira_Dasha': e('Dashas/Jaimini_Sthira_Dasha'),
        'Ashtakavarga_Dasha': e('Dashas/Ashtakavarga_Dasha'),
      },
      systemContext: {
        'master_md_path': 'tests/docs/vivah_researches/master.md',
        'panchanga_data': e('panchanga_data'),
        'prashna_report': e('Dynamic_Anchors/Prashna_Horary_Report'),
        'kp_horary_chart': horaryKey.isEmpty ? null : e(horaryKey),
        'tajika_yogas': e('Tajika_Varshphal/Tajika_Yogas'),
        'tajika_annual_yogini':
            e('Tajika_Varshphal/Tajika_Annual_Yogini_Dasha'),
        'tajika_patyayini': e('Tajika_Varshphal/Tajika_Patyayini_Dasha'),
        'lal_kitab_debts': e('Lal_Kitab/Lal_Kitab_Debts'),
        'lal_kitab_35y': e('Lal_Kitab/Lal_Kitab_35Y_Dasha'),
        'jaimini_advanced': e('Jaimini/Jaimini_Advanced_Report'),
        'nadi_report': e('Nadi/Nadi_Report'),
        'nadi_timings': nadiTimings,
        'nadi_bnn': bnnData,
        'nadi_directional_transits': e('Nadi/Nadi_Directional_Transits'),
        'nadi_600_micro_transits': e('Nadi/Nadi_600_Amsha_Micro_Transits'),
        'nadi_600_progression': e('Nadi/Nadi_600_Amsha_Progression'),
        'bhrigu_annual_progression': e('Nadi/Bhrigu_Annual_Progression'),
        'jaimini_al_transit': e('Jaimini/Jaimini_AL_Transits'),
        'jaimini_karakamsha_transit': e('Jaimini/Jaimini_Karakamsha_Transits'),
        'jaimini_upapada_transit': e('Jaimini/Jaimini_Upapada_Transits'),
        'jaimini_amsha_transit': e('Jaimini/Jaimini_Amsha_Lagna_Transits'),
        'jaimini_trinity_transit': e('Jaimini/Jaimini_Trinity_Transits'),
        'transit_vedha_report': e('Dynamic_Anchors/Transit_Vedha_Full_Report'),
        'dual_reference_transits': e('Dynamic_Anchors/Dual_Reference_Transits'),
        'saptashalaka_chakra': e('Dynamic_Anchors/Saptashalaka_Chakra'),
        'prasna_gochara_transits': e('Dynamic_Anchors/Prasna_Gochara_Transits'),
        'medical_report': e('Medical_Gemology/Medical_Astrology_Report'),
        'gemology_report': e('Medical_Gemology/Gemology_Ratna_Report'),
        'longevity_report': longevityReport,
        'samudrika_report': e('Dynamic_Anchors/Samudrika_Physiognomy_Report'),
        'svara_report': e('Dynamic_Anchors/Svara_Shastra_Report'),
        'muhurta_report': e('Panchanga_Muhurta/Muhurta_Report'),
        'vastu_report': e('Panchanga_Muhurta/Vastu_Ayadi_Report'),
        'world_status': e('Dynamic_Anchors/Samhita_Mundane_Report'),
        'sankranti_report': e('Panchanga_Muhurta/Sankranti_Phala_Report'),
        'sakuna_report': e('Dynamic_Anchors/Sakuna_Omen_Report'),
        'classical_texts': {
          'surya_siddhanta_ephemeris':
              e('Classical_Texts/Surya_Siddhanta_Ephemeris'),
          'kala_nirnaya': e('Classical_Texts/Kala_Nirnaya_Report'),
          'vastu_ayadi_shadvarga':
              e('Classical_Texts/Vastu_Ayadi_Shadvarga_Report'),
          'anka_yantra': e('Classical_Texts/Anka_Yantra_Report'),
          'hemadri_remedial': e('Classical_Texts/Hemadri_Remedial_Report'),
        },
      },
    );
    final analysis = engine.generateCompleteAnalysis();
    final path = pyOsPathJoin(
        pyOsPathJoin(outDir, 'Relationship'), 'Master_Marriage_Analysis.json');
    Directory(pyOsPathDirname(path)).createSync(recursive: true);
    exported['Relationship/Master_Marriage_Analysis'] = analysis;
    pyJsonDumpFile(path, analysis, indent: 4, defaultFn: (o) => '$o');
  }
}
