class CivilCalendarService {
  /// Civil Gregorian approximation only (month ≥ April).
  ///
  /// **Do not use for day/month Hindu_Calendar labels.** Prefer:
  /// - [resolveEraYearsFromAmantaContext] when Amānta start is known
  /// - [eraYearsFromHinduCalendar] when a day/month payload is available
  /// - [yearLabelFromEraYears] for UI year strings
  static Map<String, dynamic> getSamvat(int year, int month) {
    int vikramSamvat = (month < 4) ? (year + 56) : (year + 57);
    int sakaSamvat = (month < 4) ? (year - 79) : (year - 78);
    return {'Vikram_Samvat': vikramSamvat, 'Saka_Samvat': sakaSamvat};
  }

  /// Chaitradi Vikram from current Amānta month start (local).
  ///
  /// Māgha–Phālguna (index ≥ 9) starting in Jan–Mar → year+56; else year+57.
  /// Matches panchang-core 11.0.0 / calendar-period windows.
  static int resolveChaitradiVikramSamvat(
    DateTime amantaMonthStartLocal,
    int amantaIndex,
  ) {
    if (amantaIndex >= 9 && amantaMonthStartLocal.month <= 3) {
      return amantaMonthStartLocal.year + 56;
    }
    return amantaMonthStartLocal.year + 57;
  }

  /// Full era-year block for day/month Hindu_Calendar (period-window parity).
  static Map<String, int> resolveEraYearsFromAmantaContext(
    DateTime amantaMonthStartLocal,
    int amantaIndex,
  ) {
    final vikram =
        resolveChaitradiVikramSamvat(amantaMonthStartLocal, amantaIndex);
    return {
      'Vikram_Samvat': vikram,
      'Saka_Samvat': vikram - 135,
      'Kali_Samvat': getKaliSamvat(vikram),
      'Gujarati_Samvat': getGujaratiSamvat(vikram, amantaIndex),
    };
  }

  /// Read Amānta-resolved era years from a Hindu_Calendar / hindu_calendar map.
  ///
  /// Returns null if Vikram is missing so callers can avoid the civil April fallback
  /// when real engine values exist.
  static Map<String, int>? eraYearsFromHinduCalendar(
    Map<String, dynamic>? hinduCalendar,
  ) {
    if (hinduCalendar == null) return null;
    final vikram = _asInt(hinduCalendar['Vikram_Samvat']);
    if (vikram == null) return null;
    final saka = _asInt(hinduCalendar['Saka_Samvat']) ?? (vikram - 135);
    final kali = _asInt(hinduCalendar['Kali_Samvat']) ?? getKaliSamvat(vikram);
    final gujarati = _asInt(hinduCalendar['Gujarati_Samvat']) ??
        getGujaratiSamvat(
          vikram,
          _asInt(hinduCalendar['Amanta_Index']) ?? 0,
        );
    return {
      'Vikram_Samvat': vikram,
      'Saka_Samvat': saka,
      'Kali_Samvat': kali,
      'Gujarati_Samvat': gujarati,
    };
  }

  /// Prefer Hindu_Calendar era years; only if absent, civil April [getSamvat].
  static Map<String, int> eraYearsPreferringHinduCalendar(
    Map<String, dynamic>? hinduCalendar, {
    int? civilYear,
    int? civilMonth,
    int amantaIndexFallback = 0,
  }) {
    final fromHindu = eraYearsFromHinduCalendar(hinduCalendar);
    if (fromHindu != null) return fromHindu;

    final year = civilYear ?? DateTime.now().year;
    final month = civilMonth ?? DateTime.now().month;
    final civil = getSamvat(year, month);
    final vikram = civil['Vikram_Samvat'] as int;
    final amantaIndex =
        _asInt(hinduCalendar?['Amanta_Index']) ?? amantaIndexFallback;
    return {
      'Vikram_Samvat': vikram,
      'Saka_Samvat': civil['Saka_Samvat'] as int,
      'Kali_Samvat': getKaliSamvat(vikram),
      'Gujarati_Samvat': getGujaratiSamvat(vikram, amantaIndex),
    };
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// UI year label from resolved era years (no April recompute).
  static String yearLabelForType(
    String yearType, // vikram | gujarati | saka | kali
    Map<String, int> eraYears,
  ) {
    final vikram = eraYears['Vikram_Samvat']!;
    final saka = eraYears['Saka_Samvat']!;
    final kali = eraYears['Kali_Samvat']!;
    final gujarati = eraYears['Gujarati_Samvat']!;
    switch (yearType) {
      case 'gujarati':
        return 'Gujarati Samvat $gujarati';
      case 'saka':
        return 'Saka Samvat $saka';
      case 'kali':
        return 'Kali Samvat $kali';
      case 'vikram':
      default:
        return 'Vikram Samvat $vikram';
    }
  }

  static int getKaliSamvat(int vikramSamvat) {
    return vikramSamvat + 3044;
  }

  static int getGujaratiSamvat(int vikramSamvat, int amantaMonthIndex) {
    return amantaMonthIndex >= 7
        ? vikramSamvat
        : vikramSamvat - 1; // Kartika (7) is New Year
  }

  // Bārhaspatya model keys (panchang-core 11.0.0 parity).
  static const String modelClassicalSs = 'classical_ss';
  static const String modelGrahalaghava = 'grahalaghava';
  static const String modelMakaranda = 'makaranda';
  static const String modelModernEphemeris = 'modern_ephemeris';
  static const String defaultBrihaspatiModel = modelClassicalSs;
  static const String statusCanonical = 'canonical';
  static const String statusExperimental = 'experimental';
  static const String statusAstronomicalComparator = 'astronomical_comparator';
  static const String familyTraditionalBarhaspatya = 'traditional_barhaspatya';
  static const String familyTraditionalMeanJupiter = 'traditional_mean_jupiter';
  static const String familyModernEphemeris = 'modern_ephemeris';

  static const List<String> samvatsaraNames = [
    'Prabhava',
    'Vibhava',
    'Shukla',
    'Pramoda',
    'Prajapati',
    'Angirasa',
    'Shrimukha',
    'Bhava',
    'Yuva',
    'Dhatri',
    'Ishvara',
    'Bahudhanya',
    'Pramathi',
    'Vikrama',
    'Vrusha',
    'Chitrabhanu',
    'Subhanu',
    'Tarana',
    'Parthiva',
    'Vyaya',
    'Sarvajit',
    'Sarvadhari',
    'Virodhi',
    'Vikruti',
    'Khara',
    'Nandana',
    'Vijaya',
    'Jaya',
    'Manmatha',
    'Durmukha',
    'Hevilambi',
    'Vilambi',
    'Vikari',
    'Sharvari',
    'Plava',
    'Shubhakrut',
    'Shobhakrut',
    'Krodhi',
    'Vishvavasu',
    'Parabhava',
    'Plavanga',
    'Kilaka',
    'Saumya',
    'Sadharana',
    'Virodhikrut',
    'Paridhavi',
    'Pramadi',
    'Ananda',
    'Rakshasa',
    'Nala',
    'Pingala',
    'Kalayukti',
    'Siddharthi',
    'Raudri',
    'Durmati',
    'Dundubhi',
    'Rudhirodgari',
    'Raktaksha',
    'Krodhana',
    'Akshaya'
  ];

  /// Southern continuous 60-name cycle (Shaka / Ugadi-linked).
  /// Bare name kept for festival rules; use [getSamvatsaraSouth] for clarity.
  static String getSamvatsara(int vikramSamvat) {
    return getSamvatsaraSouth(vikramSamvat);
  }

  static String getSamvatsaraSouth(int vikramSamvat) {
    // Equivalent to (Saka + 11) % 60 because Vikram − Saka = 135.
    final index = ((vikramSamvat - 135 + 11) % 60 + 60) % 60;
    return samvatsaraNames[index];
  }

  /// Northern Chaitradi Vikram era-linked name (VS 2083 → Siddharthi).
  static String getSamvatsaraNorth(int vikramSamvat) {
    final index = ((vikramSamvat + 9) % 60 + 60) % 60;
    return samvatsaraNames[index];
  }

  /// Gujarati Kartika New Year year-name (Gujarati 2082 → Pingala).
  static String getSamvatsaraGujarati(int gujaratiSamvat) {
    final index = ((gujaratiSamvat + 8) % 60 + 60) % 60;
    return samvatsaraNames[index];
  }

  /// Mean-Bṛhaspati (mean-Jovian) name for a civil date.
  /// Transition ≈ 21 April (md ≥ 421); epoch year 1973 → index 0 of cycle
  /// such that 2026 after 21 Apr → Raudri, before → Siddharthi.
  ///
  /// Optional [model] accepted for panchang-core 11.0.0 API parity; non-classical
  /// projection engines live in PHP. Name spine currently shared.
  static String getSamvatsaraBrihaspati(DateTime date, {String? model}) {
    // ignore: unused_local_variable
    final resolved = (model ?? defaultBrihaspatiModel).toLowerCase();
    final monthDay = date.month * 100 + date.day;
    final effectiveYear = monthDay >= 421 ? date.year : date.year - 1;
    final index = ((effectiveYear - 1973) % 60 + 60) % 60;
    return samvatsaraNames[index];
  }

  /// Full regional Saṃvatsara block for Hindu_Calendar payloads (11.0.0 parity).
  static Map<String, dynamic> buildSamvatsaraCalendarFields({
    required int vikramSamvat,
    required int sakaSamvat,
    required int gujaratiSamvat,
    DateTime? date,
    String? model,
  }) {
    var brihaspatiModel =
        (model ?? defaultBrihaspatiModel).trim().toLowerCase();
    if (brihaspatiModel.isEmpty ||
        brihaspatiModel == 'classical' ||
        brihaspatiModel == 'ss' ||
        brihaspatiModel == 'default') {
      brihaspatiModel = modelClassicalSs;
    }
    final south = getSamvatsaraSouth(vikramSamvat);
    final north = getSamvatsaraNorth(vikramSamvat);
    final gujarati = getSamvatsaraGujarati(gujaratiSamvat);
    final brihaspati = date != null
        ? getSamvatsaraBrihaspati(date, model: brihaspatiModel)
        : null;
    final northDisplay = brihaspati == null || north == brihaspati
        ? north
        : '$north / $brihaspati';

    var modelStatus = statusCanonical;
    var modelFamily = familyTraditionalBarhaspatya;
    if (brihaspatiModel == modelMakaranda ||
        brihaspatiModel == modelGrahalaghava) {
      modelStatus = statusExperimental;
      modelFamily = familyTraditionalMeanJupiter;
    } else if (brihaspatiModel == modelModernEphemeris) {
      modelStatus = statusAstronomicalComparator;
      modelFamily = familyModernEphemeris;
    }

    return {
      'Samvatsara': south,
      'Samvatsara_South': south,
      'Samvatsara_South_Prefix': 'South',
      'Samvatsara_North': north,
      'Samvatsara_Brihaspati': brihaspati,
      'Samvatsara_Brihaspati_Model': brihaspatiModel,
      'Samvatsara_Brihaspati_Model_Status': modelStatus,
      'Samvatsara_North_Display': northDisplay,
      'Samvatsara_Gujarati': gujarati,
      'Samvatsara_Systems': {
        'south_shaka': {
          'region': 'South',
          'era': 'Shaka',
          'era_year': sakaSamvat,
          'name': south,
          'system': 'south_lunisolar_continuous',
        },
        'north_vikram': {
          'region': 'North',
          'era': 'Vikram_Chaitradi',
          'era_year': vikramSamvat,
          'name': north,
          'system': 'north_lunisolar',
        },
        'north_brihaspati': {
          'region': 'North/Classical',
          'era': 'Barhaspatya_Mean_Sign',
          'era_year': null,
          'name': brihaspati,
          'system': 'barhaspatya_mean_sign',
          'model': brihaspatiModel,
          'model_status': modelStatus,
          'model_family': modelFamily,
        },
        'gujarati_vikram': {
          'region': 'Gujarat',
          'era': 'Gujarati_Vikram',
          'era_year': gujaratiSamvat,
          'name': gujarati,
          'system': 'gujarati_lunisolar',
        },
      },
    };
  }

  static String getAyana(double sunLon) {
    if (sunLon >= 90.0 && sunLon < 270.0) {
      return 'Dakshinayana';
    } else {
      return 'Uttarayana';
    }
  }

  static String getRitu(double sunLon) {
    final normalized = sunLon % 360.0;
    final longitude = normalized < 0.0 ? normalized + 360.0 : normalized;
    final rituIndex = (((longitude + 30.0) % 360.0) / 60.0).floor();
    switch (rituIndex) {
      case 0:
        return 'Vasanta';
      case 1:
        return 'Grishma';
      case 2:
        return 'Varsha';
      case 3:
        return 'Sharad';
      case 4:
        return 'Hemanta';
      case 5:
        return 'Shishira';
      default:
        return '';
    }
  }
}
