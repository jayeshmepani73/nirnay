class CivilCalendarService {
  static Map<String, dynamic> getSamvat(int year, int month) {
    int vikramSamvat = (month < 4) ? (year + 56) : (year + 57);
    int sakaSamvat = (month < 4) ? (year - 79) : (year - 78);
    return {'Vikram_Samvat': vikramSamvat, 'Saka_Samvat': sakaSamvat};
  }

  static int getKaliSamvat(int vikramSamvat) {
    return vikramSamvat + 3044;
  }

  static int getGujaratiSamvat(int vikramSamvat, int amantaMonthIndex) {
    return amantaMonthIndex >= 7
        ? vikramSamvat
        : vikramSamvat - 1; // Kartika (7) is New Year
  }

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
  static String getSamvatsaraBrihaspati(DateTime date) {
    final monthDay = date.month * 100 + date.day;
    final effectiveYear = monthDay >= 421 ? date.year : date.year - 1;
    final index = ((effectiveYear - 1973) % 60 + 60) % 60;
    return samvatsaraNames[index];
  }

  /// Full regional Saṃvatsara block for Hindu_Calendar payloads.
  static Map<String, dynamic> buildSamvatsaraCalendarFields({
    required int vikramSamvat,
    required int sakaSamvat,
    required int gujaratiSamvat,
    DateTime? date,
  }) {
    final south = getSamvatsaraSouth(vikramSamvat);
    final north = getSamvatsaraNorth(vikramSamvat);
    final gujarati = getSamvatsaraGujarati(gujaratiSamvat);
    final brihaspati = date != null
        ? getSamvatsaraBrihaspati(date)
        : north;
    final northDisplay =
        north == brihaspati ? north : '$north / $brihaspati';

    return {
      'Samvatsara': south,
      'Samvatsara_South': south,
      'Samvatsara_South_Prefix': 'South',
      'Samvatsara_North': north,
      'Samvatsara_Brihaspati': brihaspati,
      'Samvatsara_North_Display': northDisplay,
      'Samvatsara_Gujarati': gujarati,
      'Samvatsara_Systems': {
        'south_shaka': {
          'region': 'South',
          'era': 'Shaka',
          'era_year': sakaSamvat,
          'name': south,
          'system': 'continuous_60',
        },
        'north_vikram': {
          'region': 'North',
          'era': 'Vikram_Chaitradi',
          'era_year': vikramSamvat,
          'name': north,
          'system': 'vikram_era_linked_60',
        },
        'north_brihaspati': {
          'region': 'North',
          'era': 'Mean_Brihaspati',
          'era_year': null,
          'name': brihaspati,
          'system': 'mean_jovian_60',
        },
        'gujarati_vikram': {
          'region': 'Gujarat',
          'era': 'Gujarati_Vikram',
          'era_year': gujaratiSamvat,
          'name': gujarati,
          'system': 'gujarati_kartika_60',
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
