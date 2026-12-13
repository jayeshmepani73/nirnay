part of 'natal_report.dart';

/// main.py sections that use the panchanga helpers (get_panchanga, muhurta,
/// sankranti): lines 222, 399, 1270-1446, 1862-1876 and 2328-2603.
extension NatalReportPanchanga on NatalReport {
  /// Runs every panchanga-dependent section.
  void panchangaSections() {
    final pd = pc.getPanchanga(planets['Sun']!, planets['Moon']!, birth);
    exported['panchanga_data'] = pd;
    natalHoroscopeAnalysis(pd);
    _export('Panchanga_Muhurta/Panchanga_Predictions', {
      'predictions': hs.getPanchangaPredictions(pd),
      'is_vishti_karana': pc.isVishtiKarana(planets['Sun']!, planets['Moon']!),
    });
    _export('Panchanga_Muhurta/Kunda_Lagna_Rectification',
        pc.calculateKundaLagna(asc));
    currentMomentReports(pd);
  }

  Map<String, Object?> _hinduCalendar(Map<String, Object?> pd) {
    final sunLon = planets['Sun']!;
    final months = pc.getHinduMonth(sunLon, planets['Moon']!,
        paksha: (pd['Tithi']! as Map)['paksha']! as String);
    final civil =
        (birth['year']! as int, birth['month']! as int, birth['day']! as int);
    final s = pc.resolveEraYearsFromAmantaContext(
        civil, months['Amanta_Index']! as int);
    return {
      'Ayana': pc.getAyana(sunLon),
      'Ritu': pc.getRitu(sunLon),
      'Vikram_Samvat': s['Vikram_Samvat'],
      'Gujarati_Samvat': s['Gujarati_Samvat'],
      'Saka_Samvat': s['Saka_Samvat'],
      'Kali_Samvat': s['Kali_Samvat'],
      ...pc.buildSamvatsaraCalendarFields(
          s['Vikram_Samvat']!, s['Saka_Samvat']!, s['Gujarati_Samvat']!, civil),
      'Month_Amanta': months['Amanta'],
      'Month_Purnimanta': months['Purnimanta'],
      'Calendar_Type': 'Purnimanta / Amavasyant (Calculated)',
    };
  }

  /// main.py 1270-1446.
  void natalHoroscopeAnalysis(Map<String, Object?> pd) {
    final moonLon = planets['Moon']!;
    final (nakName, nakPada, nakLord) = pc.getNakshatraInfo(moonLon);
    final nakIdx = nakshatraNames.indexOf(nakName);
    final moonSign = pyInt(moonLon / 30);
    final lagnaSign = pyInt(asc / 30);
    final avk = hs.calculateAvkahadaChakra(moonLon, moonSign, nakIdx, nakPada);
    final payaNak = hs.getPaya(nakIdx);
    final moonHouse = pyIntMod(moonSign - lagnaSign, 12) + 1;
    avk['Paya'] =
        '$payaNak (Nakshatra) / ${hs.getPaya(moonHouse, 'house')} (House)';
    final bal = de.getDashaBalance(moonLon, birthDt);
    final (ry, rm, rd) = core.getDurationYmd(bal['balance_years']! as double);
    final sunLon = planets['Sun']!;
    _export('Core_Horoscope/Natal_Horoscope_Analysis', {
      'Basic_Details': {
        'Ascendant': zodiacSigns[lagnaSign],
        'Ascendant_Lord': signLords[lagnaSign],
        'Rasi': zodiacSigns[moonSign],
        'Rasi_Lord': signLords[moonSign],
        'Nakshatra': nakName,
        'Nakshatra_Lord': nakLord,
        'Charan': nakPada,
        'Julian_Day': pyFormatF(jd, 2),
      },
      'Hindu_Calendar': _hinduCalendar(pd),
      'Chart_Auxiliary': {
        'Dasha_Balance': '${bal['lord']} $ry Y $rm M ${pyInt(rd)} D',
        'Sun_Sign': zodiacSigns[pyInt(sunLon / 30)],
        'Moon_Sign': zodiacSigns[moonSign],
      },
      'Dosha_Analysis': doshaAnalysis(),
      'Panchanga': pd,
      'Avkahada_Chakra': avk,
      'Ghatak_Chakra': hs.getGhatakDetails(moonSign),
      'Favourable_Points': hs.getFavourablePoints(lagnaSign, moonSign,
          nameStr: name,
          birthDate: [
            birth['day']! as int,
            birth['month']! as int,
            birth['year']! as int
          ]),
      'Birth_Details': {
        'Date': '${_2(birth['day']!)}-${_2(birth['month']!)}-${birth['year']}',
        'Time':
            '${_2(birth['hour']!)}:${_2(birth['minute']!)}:${_2(birth['second']!)}',
        'Place': birth['place'] ?? 'Configured birth location',
        'Latitude': birth['latitude'],
        'Longitude': birth['longitude'],
        'Timezone': birth['time_system'] ?? birth['timezone'],
      },
      'Configuration': {
        'Ayanamsa': config.ayanamsa,
        'Ayanamsa_Degree': pyFormatF(ayanamsaVal, 6),
        'Calculation_Engine':
            'JPL Moshier Ephemeris (jpl-moshier-ephemeris-python)',
      },
    });
  }

  /// main.py 2328-2603: the current-moment muhurta, svara, transit,
  /// prashna and sankranti reports.
  void currentMomentReports(Map<String, Object?> pd) {
    final (cLongs, _, _) = getFullOrbitalData(currentMundane);
    final cp = pc.getPanchanga(cLongs['Sun']!, cLongs['Moon']!, currentMundane);
    final tNow = localNow;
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
        sr, tNow, srT['index']! as int, srT['paksha']! as String);

    final ss = cp['sunset_dt']! as PyDateTime;
    final nsr = cp['next_sunrise_dt']! as PyDateTime;
    final cVaraIdx = cVara;
    final hora = mu.calculateHora(sr, ss, nsr, tNow, cVaraIdx);
    final chog = mu.calculateChogadiya(sr, ss, nsr, tNow, cVaraIdx);
    final bad = mu.calculateBadTimes(sr, ss, cVaraIdx);
    final natalNak = pyInt(pyFloorDiv(planets['Moon']! * 60, 800)) % 27 + 1;
    final tarabala = mu.calculateTarabala(natalNak, nakIdx);
    final chandrabala = mu.calculateChandrabala(
        pyInt(planets['Moon']! / 30) % 12, pyInt(cLongs['Moon']! / 30) % 12);
    final abhijit = mu.calculateAbhijitMuhurta(sr, ss);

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
    final prashna = prs.calculatePrashnaAnalysis(pAsc, pMoon,
        activeNadi: activeNadi,
        planetsInKendra: bk,
        planetsInTrikona: bt,
        maleficsInDusthana: md);

    final panchapakshi = ppk.calculatePanchapakshi(
        tNow,
        sr,
        ss,
        nsr,
        natalNak,
        (pd['Tithi']! as Map)['paksha'] == 'Shukla',
        cVaraIdx,
        cTithi['paksha'] == 'Shukla');

    _export('Dynamic_Anchors/Svara_Shastra_Report', svara);
    _export('Dynamic_Anchors/Biological_Rhythm_Report', {
      'Ayurvedic_Profile':
          ayu.calculateAyurvedicProfile(planets, asc, totalShadbala),
      'Svara_Shastra': svara,
      'Panchapakshi_Biorhythms': panchapakshi,
      'Hindu_Calendar_Ritu': pc.getRitu(planets['Sun']!),
    });
    _export('Dynamic_Anchors/Individual_Transit_Report', {
      'Bhrigu_Nandi_Nadi_Transits': bnnData,
      'Kota_Chakra_Analysis':
          calculateKotaChakra(planets['Moon'] ?? 0.0, cLongs),
      'Tarabala': tarabala,
      'Chandrabala': chandrabala,
    });
    _export('Panchanga_Muhurta/Muhurta_Report', {
      'Hora': hora,
      'Chogadiya': chog,
      'Rahu_Kaal_Gulika_Yamaganda': bad,
      'Panchaka_Rahita': panchaka,
      'Mahadoshas': mahadoshas,
      'Tarabala': tarabala,
      'Chandrabala': chandrabala,
      'Abhijit_Muhurta': abhijit,
    });
    _export('Dynamic_Anchors/Prashna_Horary_Report', prashna);
    _export(
        'Panchanga_Muhurta/Sankranti_Phala_Report',
        sk.calculateSankrantiPhala(
            currentMundane['year']! as int,
            currentMundane['timezone']! as String,
            pyFloatOf(currentMundane['latitude']),
            pyFloatOf(currentMundane['longitude'])));
  }
}

String _2(Object v) => v.toString().padLeft(2, '0');
