/// Port of `astrology/panchanga/dharma_sindhu.py`.
///
/// KALA NIRNAYA ENGINE (from Nirnaya Sindhu & Dharma Sindhu)
/// Implements Viddha Tithi Boolean overlap logic, Punya Kaal computation,
/// and festival determination using strict IF-ELIF-ELSE branching.
/// All calculations are real, with 9-decimal precision.
library;

import '../core/py_compat.dart';

String _pyBool(bool b) => b ? 'True' : 'False';

/// Implements the ritual time-resolution logic from:
/// - Nirnaya Sindhu (Kamalakara Bhatta, 1612 CE)
/// - Dharma Sindhu (Kashinatha Upadhyaya, 1790 CE)
///
/// Core Calculative Systems:
/// 1. Viddha Tithi (overlapping lunar day) resolution via Boolean overlap logic
/// 2. Punya Kaal (auspicious time window) computation for Sankranti/Eclipse
/// 3. Ekadashi determination (Smarta vs Vaishnava) with Arunodaya logic
/// 4. Festival date resolution using sunrise intersection math
class KalaNirnayaEngine {
  /// Initialize with observer location (default: Ujjain, India).
  KalaNirnayaEngine(
      {this.latitude = 23.179300000, this.longitude = 75.784700000});

  final double latitude;
  final double longitude;

  // Ghati/Pala time units (1 Ghati = 24 minutes, 1 Pala = 24 seconds)
  static const double ghatiInMinutes = 24;
  static const double palaInSeconds = 24;
  static const double ghatikaPerDay = 60; // 60 ghatikas in a 24-hour day

  // Arunodaya: 4 Ghatikas (96 minutes) before sunrise (Vaishnava standard)
  static const double arunodayaGhatikas = 4;
  static const double arunodayaMinutes = 96;

  /// Punya Kaal durations for different Sankrantis (in Ghatikas), based on
  /// Nirnaya Sindhu's classification.
  static const Map<String, Map<String, Object>> sankrantiPunyaKaal = {
    'Makara': {'before': 16, 'after': 16, 'type': 'Maha_Punya_Kaal'},
    'Karka': {'before': 16, 'after': 16, 'type': 'Maha_Punya_Kaal'},
    'Mesha': {'before': 10, 'after': 10, 'type': 'Punya_Kaal'},
    'Tula': {'before': 10, 'after': 10, 'type': 'Punya_Kaal'},
    'Vrishabha': {'before': 7, 'after': 7, 'type': 'Sadharana_Punya_Kaal'},
    'Mithuna': {'before': 7, 'after': 7, 'type': 'Sadharana_Punya_Kaal'},
    'Simha': {'before': 7, 'after': 7, 'type': 'Sadharana_Punya_Kaal'},
    'Kanya': {'before': 7, 'after': 7, 'type': 'Sadharana_Punya_Kaal'},
    'Vrischika': {'before': 7, 'after': 7, 'type': 'Sadharana_Punya_Kaal'},
    'Dhanu': {'before': 7, 'after': 7, 'type': 'Sadharana_Punya_Kaal'},
    'Kumbha': {'before': 7, 'after': 7, 'type': 'Sadharana_Punya_Kaal'},
    'Meena': {'before': 7, 'after': 7, 'type': 'Sadharana_Punya_Kaal'},
  };

  /// Tithi names.
  static const List<String> tithiNames = [
    'Prathama',
    'Dvitiya',
    'Tritiya',
    'Chaturthi',
    'Panchami',
    'Shashthi',
    'Saptami',
    'Ashtami',
    'Navami',
    'Dashami',
    'Ekadashi',
    'Dvadashi',
    'Trayodashi',
    'Chaturdashi',
    'Purnima/Amavasya',
  ];

  /// Festival-Tithi mapping with Karmakala rules.
  /// karmakala_type: "sunrise" = must exist at sunrise, "madhyahna" = must
  /// exist at noon, "nishitha" = must exist at midnight, "aparahna" = must
  /// exist in afternoon.
  static const Map<String, Map<String, Object>> festivalRules = {
    'Rama_Navami': {
      'tithi': 9,
      'paksha': 'Shukla',
      'masa': 'Chaitra',
      'karmakala_type': 'madhyahna',
      'priority': 'tithi_at_karmakala',
    },
    'Krishna_Janmashtami': {
      'tithi': 8,
      'paksha': 'Krishna',
      'masa': 'Shravana',
      'karmakala_type': 'nishitha',
      'priority': 'tithi_at_karmakala',
    },
    'Maha_Shivaratri': {
      'tithi': 14,
      'paksha': 'Krishna',
      'masa': 'Magha',
      'karmakala_type': 'nishitha',
      'priority': 'tithi_at_karmakala',
    },
    'Ganesh_Chaturthi': {
      'tithi': 4,
      'paksha': 'Shukla',
      'masa': 'Bhadrapada',
      'karmakala_type': 'madhyahna',
      'priority': 'tithi_at_karmakala',
    },
    'Diwali': {
      'tithi': 15,
      'paksha': 'Krishna',
      'masa': 'Ashvina',
      'karmakala_type': 'pradosha',
      'priority': 'tithi_at_karmakala',
    },
    'Holi': {
      'tithi': 15,
      'paksha': 'Shukla',
      'masa': 'Phalguna',
      'karmakala_type': 'pradosha',
      'priority': 'tithi_at_karmakala',
    },
    'Akshaya_Tritiya': {
      'tithi': 3,
      'paksha': 'Shukla',
      'masa': 'Vaishakha',
      'karmakala_type': 'sunrise',
      'priority': 'tithi_at_karmakala',
    },
    'Vijaya_Dashami': {
      'tithi': 10,
      'paksha': 'Shukla',
      'masa': 'Ashvina',
      'karmakala_type': 'aparahna',
      'priority': 'tithi_at_karmakala',
    },
  };

  /// Converts minutes to Ghati-Pala format.
  Map<String, Object> minutesToGhatiPala(double minutes) {
    final ghati = pyInt(minutes / ghatiInMinutes);
    final remainingMinutes = minutes - (ghati * ghatiInMinutes);
    final pala = remainingMinutes * (60.0 / palaInSeconds);
    return {'ghati': ghati, 'pala': pala, 'total_minutes': minutes};
  }

  /// Determines if a Tithi is Viddha (mixed/pierced) or Shuddha (pure).
  ///
  /// - A tithi is Shuddha IF it exists at sunrise AND the previous tithi does
  ///   NOT overlap into the post-sunrise window.
  /// - A tithi is Viddha IF the previous tithi extends past sunrise,
  ///   overlapping (piercing) the target tithi's ritual window.
  ///
  /// Returns a map with the determination and the detailed logic trace.
  Map<String, Object> determineViddhaTithi({
    required int tithiNumber,
    required double tithiStartJd,
    required double tithiEndJd,
    required double sunriseDay1Jd,
    required double sunriseDay2Jd,
    required double prevTithiEndJd,
  }) {
    final trace = <String>[];
    final result = <String, Object>{
      'tithi_number': tithiNumber,
      'tithi_name': tithiNames[pyIntMod(tithiNumber - 1, 15)],
      'tithi_start_jd': tithiStartJd,
      'tithi_end_jd': tithiEndJd,
      'status': '',
      'logic_trace': trace,
      'observance_day_jd': 0.0,
    };

    // Boolean checks
    final tithiAtSunriseDay1 =
        (tithiStartJd <= sunriseDay1Jd) && (tithiEndJd > sunriseDay1Jd);
    final tithiAtSunriseDay2 =
        (tithiStartJd <= sunriseDay2Jd) && (tithiEndJd > sunriseDay2Jd);
    final prevTithiPiercesDay1 = prevTithiEndJd > sunriseDay1Jd;

    trace
      ..add('tithi_at_sunrise_day1 = (start <= sr1 AND end > sr1) = '
          '${_pyBool(tithiAtSunriseDay1)}')
      ..add('tithi_at_sunrise_day2 = (start <= sr2 AND end > sr2) = '
          '${_pyBool(tithiAtSunriseDay2)}')
      ..add('prev_tithi_pierces_day1 = (prev_end > sr1) = '
          '${_pyBool(prevTithiPiercesDay1)}');

    // Decision tree
    if (tithiAtSunriseDay1 && !prevTithiPiercesDay1) {
      result['status'] = 'Shuddha';
      result['observance_day_jd'] = sunriseDay1Jd;
      trace.add('DECISION: Shuddha on Day 1 (pure, no vedha)');
    } else if (tithiAtSunriseDay1 && prevTithiPiercesDay1) {
      result['status'] = 'Viddha';
      // Check if tithi also exists at Day 2 sunrise
      if (tithiAtSunriseDay2) {
        result['observance_day_jd'] = sunriseDay2Jd;
        trace.add('DECISION: Viddha on Day 1 -> Observe on Day 2');
      } else {
        result['observance_day_jd'] = sunriseDay1Jd;
        trace.add(
          'DECISION: Viddha but only exists Day 1 -> Observe Day 1 with vedha',
        );
      }
    } else if (tithiAtSunriseDay2 && !tithiAtSunriseDay1) {
      result['status'] = 'Shuddha';
      result['observance_day_jd'] = sunriseDay2Jd;
      trace.add('DECISION: Shuddha on Day 2 (missed Day 1 sunrise entirely)');
    } else {
      // Tithi doesn't exist at either sunrise = Kshaya Tithi scenario
      result['status'] = 'Kshaya';
      result['observance_day_jd'] = sunriseDay2Jd;
      trace.add('DECISION: Kshaya Tithi (lost) -> observe on next day');
    }

    return result;
  }

  /// Determines Ekadashi observance day using Smarta vs Vaishnava rules.
  ///
  /// Vaishnava Logic:
  /// - IF Dashami overlaps Arunodaya (96 min before sunrise) -> Ekadashi is
  ///   Viddha, THEN observe on Dvadashi (Mahadvadashi)
  ///
  /// Smarta Logic:
  /// - IF Ekadashi exists at sunrise -> valid for fasting
  /// - IF Dashami exists at sunrise -> Ekadashi is Viddha
  ///
  /// Threshold: Arunodaya = sunrise_jd - (96 / 1440)
  Map<String, Object?> determineEkadashi({
    required double ekadashiStartJd,
    required double ekadashiEndJd,
    required double dashamiEndJd,
    required double dvadashiStartJd,
    required double sunriseJd,
    required double nextSunriseJd,
    String tradition = 'Vaishnava',
    double? previousSunriseJd,
    double? dvadashiEndJd,
    double? thirdSunriseJd,
    double? dashamiStartJd,
    bool? followingPakshaEndVriddhi,
  }) {
    final arunodayaJd = sunriseJd - (arunodayaMinutes / 1440.0);

    final trace = <String>[];
    final result = <String, Object?>{
      'tradition': tradition,
      'ekadashi_start_jd': ekadashiStartJd,
      'ekadashi_end_jd': ekadashiEndJd,
      'dashami_end_jd': dashamiEndJd,
      'sunrise_jd': sunriseJd,
      'arunodaya_jd': arunodayaJd,
      'status': '',
      'fasting_day': '',
      'logic_trace': trace,
    };

    final ekadashiAtSunrise =
        (ekadashiStartJd <= sunriseJd) && (ekadashiEndJd > sunriseJd);
    final ekadashiAtNextSunrise =
        (ekadashiStartJd <= nextSunriseJd) && (ekadashiEndJd > nextSunriseJd);
    final ekadashiAtPreviousSunrise = previousSunriseJd != null &&
        ekadashiStartJd <= previousSunriseJd &&
        ekadashiEndJd > previousSunriseJd;
    final dashamiAtSunrise = dashamiEndJd > sunriseJd;
    final dashamiAtPreviousSunrise = dashamiStartJd != null &&
        previousSunriseJd != null &&
        dashamiStartJd <= previousSunriseJd &&
        dashamiEndJd > previousSunriseJd;
    final dashamiKshaya = dashamiStartJd != null &&
        previousSunriseJd != null &&
        !dashamiAtPreviousSunrise &&
        !dashamiAtSunrise;
    // Python max(0.0, x): 0.0 unless x is strictly greater.
    final gap = nextSunriseJd - sunriseJd;
    final third = thirdSunriseJd ?? nextSunriseJd + (gap > 0.0 ? gap : 0.0);
    final dvadashiAtNextSunrise = dvadashiEndJd != null &&
        dvadashiStartJd <= nextSunriseJd &&
        dvadashiEndJd > nextSunriseJd;
    final dvadashiAtThirdSunrise = dvadashiEndJd != null &&
        dvadashiStartJd <= third &&
        dvadashiEndJd > third;
    final dvadashiVriddhi = dvadashiAtNextSunrise && dvadashiAtThirdSunrise;
    final dvadashiKshaya = dvadashiEndJd != null &&
        !dvadashiAtNextSunrise &&
        !dvadashiAtThirdSunrise;

    result.addAll({
      'ekadashi_at_sunrise': ekadashiAtSunrise,
      'ekadashi_at_next_sunrise': ekadashiAtNextSunrise,
      'ekadashi_at_previous_sunrise': ekadashiAtPreviousSunrise,
      'dashami_start_jd': dashamiStartJd,
      'dashami_at_sunrise': dashamiAtSunrise,
      'dashami_at_previous_sunrise': dashamiAtPreviousSunrise,
      'is_dashami_kshaya': dashamiKshaya,
      'dvadashi_end_jd': dvadashiEndJd,
      'third_sunrise_jd': third,
      'dvadashi_at_next_sunrise': dvadashiAtNextSunrise,
      'dvadashi_at_third_sunrise': dvadashiAtThirdSunrise,
      'is_dvadashi_vriddhi': dvadashiVriddhi,
      'is_dvadashi_kshaya': dvadashiKshaya,
      'is_following_paksha_end_vriddhi': followingPakshaEndVriddhi ?? false,
    });

    if (tradition == 'Vaishnava') {
      // Vaishnava strict threshold: Dashami must NOT exist at Arunodaya
      final dashamiAtArunodaya = dashamiEndJd > arunodayaJd;
      final ekadashiVriddhi = ekadashiAtSunrise && ekadashiAtNextSunrise;
      final ekadashiKshaya = !ekadashiAtSunrise && !ekadashiAtNextSunrise;
      result['dashami_at_arunodaya'] = dashamiAtArunodaya;
      result['is_ekadashi_vriddhi'] = ekadashiVriddhi;
      result['is_ekadashi_kshaya'] = ekadashiKshaya;
      trace
        ..add('dashami_at_arunodaya = (dashami_end > arunodaya) = '
            '${_pyBool(dashamiAtArunodaya)}')
        ..add('ekadashi_at_sunrise = ${_pyBool(ekadashiAtSunrise)}');

      if (ekadashiAtPreviousSunrise && ekadashiAtSunrise) {
        result['status'] = 'Vriddhi_Ekadashi';
        result['case_key'] =
            'vaishnava_satsangijivan_ekadashi_vriddhi_second_day';
        result['fasting_day'] = 'Today';
        trace.add(
          'DECISION: Ekadashi spans two sunrises -> Vaishnava fast on second '
          'Ekadashi day',
        );
      } else if (ekadashiVriddhi && dvadashiKshaya) {
        result['status'] = 'Vriddhi_Ekadashi_Dvadashi_Kshaya';
        result['case_key'] =
            'vaishnava_satsangijivan_ekadashi_vriddhi_dwadashi_kshaya';
        result['fasting_day'] = 'Tomorrow';
        trace.add(
          'DECISION: Ekadashi-vriddhi with Dwadashi-kshaya -> fast on second '
          'Ekadashi day',
        );
      } else if (ekadashiVriddhi) {
        result['status'] = 'Vriddhi_Ekadashi';
        result['case_key'] =
            'vaishnava_satsangijivan_ekadashi_vriddhi_second_day';
        result['fasting_day'] = 'Tomorrow';
        trace.add(
          'DECISION: Ekadashi spans two sunrises -> Vaishnava fast tomorrow',
        );
      } else if (followingPakshaEndVriddhi ?? false) {
        result['status'] = 'Pakshavarddhini_Mahadvadashi';
        result['case_key'] = 'vaishnava_pakshavarddhini_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
        trace.add(
          'DECISION: Following Purnima/Amavasya spans two sunrises -> '
          'Pakshavarddhini Mahadwadashi',
        );
      } else if (dashamiAtArunodaya) {
        result['status'] = 'Viddha_Ekadashi';
        result['case_key'] = 'vaishnava_dashami_55_ghati_vedha';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
        trace.add(
          'DECISION: Dashami pierces Arunodaya -> Viddha -> Fast on Dvadashi '
          '(Mahadvadashi)',
        );
      } else if (dvadashiKshaya) {
        result['status'] = 'Trisparsha_Mahadvadashi';
        result['case_key'] = 'vaishnava_trisparsha_dwadashi_kshaya';
        result['fasting_day'] = 'Today';
        trace.add(
          'DECISION: Dwadashi lost between two sunrises -> Trisparsha '
          'Mahadwadashi',
        );
      } else if (dashamiKshaya) {
        result['status'] = 'Dashami_Kshaya';
        result['case_key'] =
            'vaishnava_satsangijivan_dashami_kshaya_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
        trace.add('DECISION: Dashami-kshaya -> fast on Dwadashi');
      } else if (ekadashiKshaya) {
        result['status'] = 'Kshaya_Ekadashi';
        result['case_key'] = 'vaishnava_kshaya_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
        trace.add('DECISION: Ekadashi lost (Kshaya) -> Unmillani Mahadvadashi');
      } else if (dvadashiVriddhi) {
        result['status'] = 'Dvadashi_Vriddhi_Mahadvadashi';
        result['case_key'] =
            'vaishnava_satsangijivan_dwadashi_vriddhi_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
        result['capable_devotee_fast_option'] = 'Today_And_Tomorrow';
        result['primary_fast_day'] = 'Tomorrow_Mahadvadashi';
        trace.add('DECISION: Dwadashi-vriddhi -> primary fast on Dwadashi');
      } else if (ekadashiAtSunrise && !dashamiAtArunodaya) {
        result['status'] = 'Shuddha_Ekadashi';
        result['case_key'] = 'vaishnava_shuddha_clean';
        result['fasting_day'] = 'Today';
        trace.add('DECISION: Pure Ekadashi (no Dashami vedha at Arunodaya)');
      } else if (ekadashiAtNextSunrise) {
        result['status'] = 'Ekadashi_Next_Day';
        result['case_key'] = 'vaishnava_ekadashi_next_sunrise';
        result['fasting_day'] = 'Tomorrow';
        trace.add(
          "DECISION: Ekadashi not at today's sunrise but at tomorrow's -> "
          'Fast tomorrow',
        );
      } else {
        result['status'] = 'Shuddha_Ekadashi';
        result['case_key'] = 'vaishnava_shuddha_clean';
        result['fasting_day'] = 'Today';
        trace.add('DECISION: Default Shuddha Ekadashi');
      }
    } else if (tradition == 'Smarta') {
      trace
        ..add('dashami_at_sunrise = (dashami_end > sunrise) = '
            '${_pyBool(dashamiAtSunrise)}')
        ..add('ekadashi_at_sunrise = ${_pyBool(ekadashiAtSunrise)}');

      if (ekadashiAtSunrise && !dashamiAtSunrise) {
        result['status'] = 'Shuddha_Ekadashi';
        result['fasting_day'] = 'Today';
        trace.add('DECISION: Shuddha Ekadashi (Smarta)');
      } else if (ekadashiAtSunrise && dashamiAtSunrise) {
        result['status'] = 'Viddha_Ekadashi';
        result['fasting_day'] = 'Today_With_Vedha';
        trace.add(
          'DECISION: Viddha Ekadashi (Dashami at sunrise, Smarta still '
          'observes)',
        );
      } else if (!ekadashiAtSunrise) {
        result['status'] = 'Ekadashi_Next_Day';
        result['fasting_day'] = 'Tomorrow';
        trace
            .add('DECISION: Ekadashi not at sunrise today -> Observe tomorrow');
      } else {
        result['status'] = 'Shuddha_Ekadashi';
        result['fasting_day'] = 'Today';
        trace.add('DECISION: Default Shuddha (Smarta)');
      }
    }

    return result;
  }

  /// Computes the Punya Kaal (auspicious time window) for a given Sankranti,
  /// using the Ghati-based durations from Nirnaya Sindhu.
  ///
  /// - IF sankranti occurs during daytime (sunrise <= jd <= sunset) -> Punya
  ///   Kaal is centered on the moment
  /// - IF sankranti occurs at night -> Punya Kaal extends from before sunrise
  ///   to after sunrise
  /// - Duration depends on Sankranti type (Maha/Sadharana)
  Map<String, Object> calculatePunyaKaal(
    String sankrantiName,
    double sankrantiJd,
    double sunriseJd,
    double sunsetJd,
  ) {
    final config = sankrantiPunyaKaal[sankrantiName];
    if (config == null) {
      return {'error': 'Unknown Sankranti: $sankrantiName'};
    }
    final ghatiBefore = config['before']! as int;
    final ghatiAfter = config['after']! as int;

    // Convert ghatikas to JD fraction (1 ghatika = 24 min = 24/1440 days)
    final jdBefore = (ghatiBefore * ghatiInMinutes) / 1440.0;
    final jdAfter = (ghatiAfter * ghatiInMinutes) / 1440.0;

    var punyaStart = sankrantiJd - jdBefore;
    var punyaEnd = sankrantiJd + jdAfter;

    // Threshold: is Sankranti during daytime?
    final isDaytime = (sankrantiJd >= sunriseJd) && (sankrantiJd <= sunsetJd);
    final isNighttime = !isDaytime;

    // IF nighttime Sankranti, the Punya Kaal window shifts relative to sunrise
    if (isNighttime) {
      if (sankrantiJd < sunriseJd) {
        // Before sunrise: starts from sankranti moment, extends past sunrise
        punyaStart = sankrantiJd - jdBefore;
        punyaEnd = sunriseJd + jdAfter;
      } else {
        // After sunset: Punya Kaal bridges to next sunrise
        final nextSunriseJd = sunriseJd + 1.0; // Approximate
        punyaStart = sankrantiJd - jdBefore;
        punyaEnd = nextSunriseJd + jdAfter;
      }
    }

    final totalDurationMinutes = (punyaEnd - punyaStart) * 1440.0;

    return {
      'sankranti_name': sankrantiName,
      'sankranti_jd': sankrantiJd,
      'punya_kaal_type': config['type']!,
      'punya_kaal_start_jd': punyaStart,
      'punya_kaal_end_jd': punyaEnd,
      'duration_ghatikas': totalDurationMinutes / ghatiInMinutes,
      'duration_minutes': totalDurationMinutes,
      'is_daytime_sankranti': isDaytime,
      'ghati_pala_duration': minutesToGhatiPala(totalDurationMinutes),
    };
  }

  /// Resolves the exact observance date for a festival using the Karmakala
  /// rules from Dharma Sindhu.
  ///
  /// - IF karmakala_type == "sunrise" -> tithi must exist at sunrise
  /// - IF karmakala_type == "madhyahna" -> tithi must exist at noon
  /// - IF karmakala_type == "nishitha" -> tithi must exist at midnight
  /// - IF karmakala_type == "aparahna" -> tithi must exist in afternoon quarter
  /// - IF karmakala_type == "pradosha" -> tithi must exist in first 3 hours
  ///   after sunset
  ///
  /// The trailing optional arguments are accepted and unused, as in Python.
  Map<String, Object> resolveFestivalDate(
    String festivalName,
    double tithiStartJd,
    double tithiEndJd,
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd, {
    double? previousSunriseJd,
    double? dvadashiEndJd,
    double? thirdSunriseJd,
    double? dashamiStartJd,
  }) {
    final rules = festivalRules[festivalName];
    if (rules == null) {
      return {'error': 'Unknown festival: $festivalName'};
    }

    // Calculate Karmakala moment based on type
    final dayDuration = sunsetJd - sunriseJd;
    final type = rules['karmakala_type']! as String;

    double karmakalaJd;
    if (type == 'sunrise') {
      karmakalaJd = sunriseJd;
    } else if (type == 'madhyahna') {
      karmakalaJd = sunriseJd + (dayDuration / 2.0);
    } else if (type == 'aparahna') {
      karmakalaJd = sunriseJd + (dayDuration * 3.0 / 4.0);
    } else if (type == 'nishitha') {
      // Midnight = midpoint between sunset and next sunrise
      final nightDuration = nextSunriseJd - sunsetJd;
      karmakalaJd = sunsetJd + (nightDuration / 2.0);
    } else if (type == 'pradosha') {
      // First 3 hours after sunset
      karmakalaJd = sunsetJd + (3.0 / 24.0);
    } else {
      karmakalaJd = sunriseJd;
    }

    // Boolean check: Does the tithi exist at the karmakala moment?
    final tithiAtKarmakala =
        (tithiStartJd <= karmakalaJd) && (tithiEndJd > karmakalaJd);
    final tithiAtSunrise =
        (tithiStartJd <= sunriseJd) && (tithiEndJd > sunriseJd);

    final trace = <String>[];
    final result = <String, Object>{
      'festival_name': festivalName,
      'required_tithi': rules['tithi']!,
      'karmakala_type': type,
      'karmakala_jd': karmakalaJd,
      'tithi_at_karmakala': tithiAtKarmakala,
      'tithi_at_sunrise': tithiAtSunrise,
      'observance_day': '',
      'logic_trace': trace,
    };

    if (tithiAtKarmakala) {
      result['observance_day'] = 'Today';
      trace.add(
        'DECISION: Tithi ${rules['tithi']} exists at $type -> Observe Today',
      );
    } else if (tithiAtSunrise && !tithiAtKarmakala) {
      // Tithi exists at sunrise but not at karmakala
      result['observance_day'] = 'Today_Partial';
      trace.add(
        'DECISION: Tithi at sunrise but NOT at $type. '
        'Observe today with partial validity.',
      );
    } else {
      result['observance_day'] = 'Tomorrow';
      trace.add(
        'DECISION: Tithi ${rules['tithi']} NOT at $type '
        'or sunrise -> Check next day',
      );
    }

    return result;
  }

  /// Generates a comprehensive Kala Nirnaya report for a given tithi and day.
  Map<String, Object?> generateKalaNirnayaReport({
    required int tithiNumber,
    required double tithiStartJd,
    required double tithiEndJd,
    required double prevTithiEndJd,
    required double sunriseJd,
    required double sunsetJd,
    required double nextSunriseJd,
    double? previousSunriseJd,
    double? dvadashiEndJd,
    double? thirdSunriseJd,
    double? dashamiStartJd,
    bool? followingPakshaEndVriddhi,
  }) {
    // 1. Viddha Tithi determination
    final viddha = determineViddhaTithi(
      tithiNumber: tithiNumber,
      tithiStartJd: tithiStartJd,
      tithiEndJd: tithiEndJd,
      sunriseDay1Jd: sunriseJd,
      sunriseDay2Jd: nextSunriseJd,
      prevTithiEndJd: prevTithiEndJd,
    );

    // 2. If Ekadashi, run specialized logic for both traditions
    Map<String, Object?>? ekadashiSmarta;
    Map<String, Object?>? ekadashiVaishnava;
    if (tithiNumber == 11) {
      final dashamiEndJd = prevTithiEndJd;
      final dvadashiStartJd = tithiEndJd;

      ekadashiSmarta = determineEkadashi(
        ekadashiStartJd: tithiStartJd,
        ekadashiEndJd: tithiEndJd,
        dashamiEndJd: dashamiEndJd,
        dvadashiStartJd: dvadashiStartJd,
        sunriseJd: sunriseJd,
        nextSunriseJd: nextSunriseJd,
        tradition: 'Smarta',
        previousSunriseJd: previousSunriseJd,
        dvadashiEndJd: dvadashiEndJd,
        thirdSunriseJd: thirdSunriseJd,
        dashamiStartJd: dashamiStartJd,
        followingPakshaEndVriddhi: followingPakshaEndVriddhi,
      );
      ekadashiVaishnava = determineEkadashi(
        ekadashiStartJd: tithiStartJd,
        ekadashiEndJd: tithiEndJd,
        dashamiEndJd: dashamiEndJd,
        dvadashiStartJd: dvadashiStartJd,
        sunriseJd: sunriseJd,
        nextSunriseJd: nextSunriseJd,
        tradition: 'Vaishnava',
        previousSunriseJd: previousSunriseJd,
        dvadashiEndJd: dvadashiEndJd,
        thirdSunriseJd: thirdSunriseJd,
        dashamiStartJd: dashamiStartJd,
        followingPakshaEndVriddhi: followingPakshaEndVriddhi,
      );
    }

    return {
      'viddha_tithi_analysis': viddha,
      'ekadashi_smarta': ekadashiSmarta,
      'ekadashi_vaishnava': ekadashiVaishnava,
      'observer_location': {'latitude': latitude, 'longitude': longitude},
    };
  }
}
