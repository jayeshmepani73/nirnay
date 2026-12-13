part of 'natal_report.dart';

/// The sections of the report that depend only on a moment and a place
/// (no birth data): muhurta windows, svara, prashna, sankranti, mundane
/// samhita, the Surya Siddhanta ephemeris and sakuna. Same helpers and
/// arguments as [NatalReportPanchanga.currentMomentReports] and
/// [NatalReport] core, keyed like the report files.
///
/// [place] holds `latitude`, `longitude`, `altitude` and `timezone`.
Map<String, Object?> electionalSections({
  required Map<String, Object> place,
  required PyDateTime nowUtc,
}) {
  final localNow =
      astimezone(nowUtc, getTzinfo({'timezone': place['timezone']!}));
  final currentMundane = <String, Object>{
    'year': localNow.year,
    'month': localNow.month,
    'day': localNow.day,
    'hour': localNow.hour,
    'minute': localNow.minute,
    'second': localNow.second,
    'microsecond': localNow.microsecond,
    'timezone': place['timezone']!,
    'latitude': place['latitude']!,
    'longitude': place['longitude']!,
    'altitude': place['altitude']!,
  };
  final (cLongs, cLats, cSpeeds) = getFullOrbitalData(currentMundane);
  final cAsc = getAscendant(currentMundane);
  final cp = pc.getPanchanga(cLongs['Sun']!, cLongs['Moon']!, currentMundane);
  final cTithi = cp['Tithi']! as Map;
  final cVara = (cp['Vara']! as Map)['index']! as int;
  final nakIdx = pyInt(pyFloorDiv(cLongs['Moon']! * 60, 800)) % 27 + 1;
  final lagnaIdx = pyInt(cAsc / 30) % 12 + 1;
  final panchaka = pc.calculatePanchakaRahita(
      cTithi['index']! as int, cVara + 1, nakIdx, lagnaIdx);
  final mahadoshas = pc.check21Mahadoshas(cLongs, cAsc, pyInt(cAsc / 30));

  final sr = cp['sunrise_dt']! as PyDateTime;
  final srUtc = sr.toUtc();
  final srDict = <String, Object>{
    'year': srUtc.year,
    'month': srUtc.month,
    'day': srUtc.day,
    'hour': srUtc.hour,
    'minute': srUtc.minute,
    'second': srUtc.second,
    'timezone': 'UTC',
    'latitude': currentMundane['latitude']!,
    'longitude': currentMundane['longitude']!,
  };
  final srLongs = getPlanets(srDict);
  final srp = pc.getPanchanga(srLongs['Sun']!, srLongs['Moon']!, srDict);
  final srT = srp['Tithi']! as Map;
  final svara = svr.calculateSvaraShastra(
      sr, localNow, srT['index']! as int, srT['paksha']! as String);

  final ss_ = cp['sunset_dt']! as PyDateTime;
  final nsr = cp['next_sunrise_dt']! as PyDateTime;
  final pAsc = pyInt(cAsc / 30) % 12;
  final pMoon = pyInt(cLongs['Moon']! / 30) % 12;
  final bk = <String>[];
  final bt = <String>[];
  final md = <String>[];
  for (final p in const ['Jupiter', 'Venus', 'Mercury', 'Moon']) {
    if (cLongs.containsKey(p)) {
      final h = pyIntMod(pyInt(cLongs[p]! / 30) % 12 - pAsc, 12) + 1;
      if (const [1, 4, 7, 10].contains(h)) bk.add(p);
      if (const [1, 5, 9].contains(h)) bt.add(p);
    }
  }
  for (final p in const ['Saturn', 'Mars', 'Rahu', 'Ketu']) {
    if (cLongs.containsKey(p)) {
      final h = pyIntMod(pyInt(cLongs[p]! / 30) % 12 - pAsc, 12) + 1;
      if (const [6, 8, 12].contains(h)) md.add(p);
    }
  }
  final dom = svara['system_1_nadi_dominance'];
  final activeNadi = dom is Map ? dom['current_dominance'] as String? : null;

  return {
    'Panchanga_Muhurta/Muhurta_Report': {
      'Hora': mu.calculateHora(sr, ss_, nsr, localNow, cVara),
      'Chogadiya': mu.calculateChogadiya(sr, ss_, nsr, localNow, cVara),
      'Rahu_Kaal_Gulika_Yamaganda': mu.calculateBadTimes(sr, ss_, cVara),
      'Panchaka_Rahita': panchaka,
      'Mahadoshas': mahadoshas,
      'Abhijit_Muhurta': mu.calculateAbhijitMuhurta(sr, ss_),
    },
    'Dynamic_Anchors/Svara_Shastra_Report': svara,
    'Dynamic_Anchors/Prashna_Horary_Report': prs.calculatePrashnaAnalysis(
        pAsc, pMoon,
        activeNadi: activeNadi,
        planetsInKendra: bk,
        planetsInTrikona: bt,
        maleficsInDusthana: md),
    'Panchanga_Muhurta/Sankranti_Phala_Report': sk.calculateSankrantiPhala(
        currentMundane['year']! as int,
        currentMundane['timezone']! as String,
        pyFloatOf(currentMundane['latitude']),
        pyFloatOf(currentMundane['longitude'])),
    'Dynamic_Anchors/Samhita_Mundane_Report':
        smh.calculateGlobalWorldStatus(cLongs, cLats, cSpeeds),
    'Classical_Texts/Surya_Siddhanta_Ephemeris':
        ss.generateAncientEphemeris(nowUtc),
    'Dynamic_Anchors/Sakuna_Omen_Report':
        sak.evaluateOmen('cat', 'Right', currentMundane),
  };
}

/// Report sections computed from fixed classical inputs, independent of the
/// birth chart and of the moment (vastu sample plot, the word Veda for
/// katapayadi, sample physiognomy, Kala Nirnaya sample days, yantras).
Map<String, Object?> referenceSections() {
  Map<String, Object?> eka(String tradition) => dse.dharmaSindhuEkadashi(
      2461098.3, 2461099.4, 2461098.2, 2461099.4, 2461098.75, 2461099.75,
      tradition: tradition);
  final yantra = anka.AnkaYantraEngine();
  return {
    'Dynamic_Anchors/Prasna_Mathematics': {
      'Sample_Ashtamangala_108_Pile': hs.generateAshtamangalaNumber(33, 33, 42),
      'Navamsa_Number_Mapping': {
        for (final n in [1, 54, 108]) '$n': hs.calculateNavamsaPrasnaDegree(n),
      },
    },
    'Panchanga_Muhurta/Vastu_Ayadi_Report': {
      'Ayadi_Shadvarga': vas.calculateAyadiVargas(45.0, 30.0),
      'Vastu_Purusha_Mandala':
          vas.calculateVastuPurushaAnalysis(45.0, 30.0, 'E'),
    },
    'Dynamic_Anchors/Katapayadi_Numerology_Report': <String, Object?>{
      ...num_.getKatapayadiNumber('Veda'),
      'applies_to': "The Sanskrit word Veda. This is not the native's name "
          'and is not a name number.',
    },
    'Dynamic_Anchors/Samudrika_Physiognomy_Report':
        sam.evaluateSamudrikaTraits({
      'face_length_angulas': 12.0,
      'forehead_height_angulas': 4.5,
      'nose_length_angulas': 4.0,
      'eye_length_angulas': 2.2,
    }, {
      'gait': 'lion',
      'complexion': 'golden',
      'voice': 'deep'
    }),
    'Classical_Texts/Kala_Nirnaya_Report': {
      'Ekadashi_Smarta': eka('Smarta'),
      'Ekadashi_Vaishnava': eka('Vaishnava'),
      'Punya_Kaal_Makara':
          dse.dharmaSindhuPunyaKaal('Makara', 2461098.5, 2461098.75, 2461099),
    },
    'Classical_Texts/Vastu_Ayadi_Shadvarga_Report':
        vm.AyadiShadvargaEngine().calculateFullShadvarga(15.0, 12.0, 10.0),
    'Classical_Texts/Anka_Yantra_Report': {
      'Navagraha_Yantras': {
        for (final g in _stdNine) g: yantra.generatePlanetaryYantra(g),
      },
    },
  };
}
