import 'dart:math' as math;

class KalaNirnayaEngine {
  KalaNirnayaEngine(this.latitude, this.longitude);
  static const double ghatiInMinutes = 24;
  static const double palaInSeconds = 24;
  static const double ghatikaPerDay = 60;
  static const double arunodayaGhatikas = 4;
  static const double arunodayaMinutes = 96;
  static const double arunodayaMinGhatikas = 4;
  static const double arunodayaMaxGhatikas = 5;
  static const double dashamiVedhaThresholdGhatikasFromPreviousSunrise = 55;
  static const double dashamiVedhaThresholdMinutesFromPreviousSunrise = 1320;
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
  static const Map<String, List<int>> nirnayParanaRestrictedNakshatraPadas = {
    'Anuradha': [1],
    'Shravana': [2, 3],
    'Revati': [4],
  };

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
    'Purnima/Amavasya'
  ];

  final double latitude;
  final double longitude;

  Map<String, dynamic> determineViddhaTithi(
    int tithiNumber,
    double tithiStartJd,
    double tithiEndJd,
    double sunriseDay1Jd,
    double sunriseDay2Jd,
    double prevTithiEndJd,
  ) {
    final result = <String, dynamic>{
      'tithi_number': tithiNumber,
      'tithi_name': tithiNames[(tithiNumber - 1) % 15],
      'tithi_start_jd': tithiStartJd,
      'tithi_end_jd': tithiEndJd,
      'status': '',
      'observance_day_jd': 0.0,
    };

    final tithiAtSunriseDay1 =
        (tithiStartJd <= sunriseDay1Jd) && (tithiEndJd > sunriseDay1Jd);
    final tithiAtSunriseDay2 =
        (tithiStartJd <= sunriseDay2Jd) && (tithiEndJd > sunriseDay2Jd);
    final prevTithiPiercesDay1 = prevTithiEndJd > sunriseDay1Jd;

    if (tithiAtSunriseDay1 && !prevTithiPiercesDay1) {
      result['status'] = 'Shuddha';
      result['observance_day_jd'] = sunriseDay1Jd;
    } else if (tithiAtSunriseDay1) {
      result['status'] = 'Viddha';
      result['observance_day_jd'] =
          tithiAtSunriseDay2 ? sunriseDay2Jd : sunriseDay1Jd;
    } else if (tithiAtSunriseDay2) {
      result['status'] = 'Shuddha';
      result['observance_day_jd'] = sunriseDay2Jd;
    } else {
      result['status'] = 'Kshaya';
      result['observance_day_jd'] = sunriseDay2Jd;
    }

    return result;
  }

  Map<String, dynamic> buildParanaPayload(
    double dvadashiStartJd,
    double dvadashiEndJd,
    double sunriseJd, {
    bool startsTomorrow = true,
    String? monthAmanta,
    String? paksha,
    List<Map<String, dynamic>> restrictedWindows = const [],
    double? paranaDaySunsetJd,
  }) {
    final hariVasaraEndJd =
        dvadashiStartJd + ((dvadashiEndJd - dvadashiStartJd) / 4.0);
    final paranaStartJd = math.max(sunriseJd, hariVasaraEndJd);
    final dayDurationJd =
        (paranaDaySunsetJd != null && paranaDaySunsetJd > sunriseJd)
            ? paranaDaySunsetJd - sunriseJd
            : 0.5;
    // Dynamic day-ghati: one thirtieth of the parana-day dinamana.
    // A 12-hour day makes this 24 minutes, which matches the fixed ghati.
    final dynamicGhatiMinutes =
        dayDurationJd > 0 ? (dayDurationJd * 1440.0) / 30.0 : ghatiInMinutes;
    final dvadashiDurationGhatikas =
        ((dvadashiEndJd - dvadashiStartJd) * 1440.0) / dynamicGhatiMinutes;
    final shortDvadashi = shortDvadashiRule(
      dvadashiDurationGhatikas,
      sunriseJd,
      dvadashiEndJd,
    );
    final activeRestrictions =
        activeRestrictedNakshatraPadas(monthAmanta, paksha);
    final daytimePreferenceRule = buildDaytimePreferenceRule(
      sunriseJd,
      dvadashiEndJd,
      paranaStartJd,
      dvadashiEndJd,
      dayDurationJd,
    );
    final resolvedWindows = resolveParanaWindows(
      paranaStartJd,
      dvadashiEndJd,
      restrictedWindows,
      daytimePreferenceRule['preferred_end_jd'] as double?,
    );
    restrictedWindows = resolvedWindows['restricted_windows']!;
    final allowedWindows = resolvedWindows['allowed_windows']!;
    final paranaBasis =
        classifyParanaBasis(activeRestrictions, restrictedWindows);
    final preferredParanaWindows = applyPreferredWindowCap(
      allowedWindows,
      daytimePreferenceRule['preferred_end_jd'] as double?,
    );

    return {
      'hari_vasara_start_jd': dvadashiStartJd,
      'hari_vasara_end_jd': hariVasaraEndJd,
      'hari_vasara_classification_key': paranaBasis['basis_key'],
      'hari_vasara_classification': paranaBasis['basis_label'],
      'has_nakshatra_restrictions': paranaBasis['has_nakshatra_restrictions'],
      'parana_day': startsTomorrow ? 'Next Day' : 'Today',
      'parana_day_key': startsTomorrow ? 'next_day' : 'today',
      'parana_available': allowedWindows.isNotEmpty,
      'parana_start_jd':
          allowedWindows.isNotEmpty ? allowedWindows.first['start_jd'] : null,
      'parana_end_jd':
          allowedWindows.isNotEmpty ? allowedWindows.last['end_jd'] : null,
      'raw_parana_start_jd': paranaStartJd,
      'raw_parana_end_jd': dvadashiEndJd,
      'dvadashi_duration_ghatikas': dvadashiDurationGhatikas,
      'dynamic_ghati_minutes': dynamicGhatiMinutes,
      'ghati_basis': 'dynamic_dinamana_30_ghati_day',
      'parana_day_dinamana_minutes': dayDurationJd * 1440.0,
      'short_dvadashi_rule': shortDvadashi,
      'symbolic_water_parana_allowed':
          shortDvadashi['symbolic_water_parana_allowed'],
      'daytime_preference_rule': daytimePreferenceRule,
      'preferred_parana_start_jd': preferredParanaWindows.isNotEmpty
          ? preferredParanaWindows.first['start_jd']
          : null,
      'preferred_parana_end_jd': preferredParanaWindows.isNotEmpty
          ? preferredParanaWindows.last['end_jd']
          : null,
      'nirnay_restricted_nakshatra_padas': nirnayParanaRestrictedNakshatraPadas,
      'nirnay_restricted_nakshatra_scope':
          restrictedNakshatraScope(monthAmanta, paksha),
      'restricted_windows': restrictedWindows,
      'parana_windows': allowedWindows,
      'preferred_parana_windows': preferredParanaWindows,
    };
  }

  Map<String, List<int>> activeRestrictedNakshatraPadas(
    String? monthAmanta,
    String? paksha,
  ) {
    if (monthAmanta == null || paksha == null) {
      return nirnayParanaRestrictedNakshatraPadas;
    }
    if (paksha != 'Shukla') {
      return const {};
    }

    switch (_normalizeMonthName(monthAmanta)) {
      case 'ashadha':
        return const {
          'Anuradha': [1]
        };
      case 'bhadrapada':
      case 'bhadarva':
        return const {
          'Shravana': [2, 3]
        };
      case 'kartika':
      case 'kartik':
        return const {
          'Revati': [4]
        };
      default:
        return const {};
    }
  }

  Map<String, dynamic> restrictedNakshatraScope(
    String? monthAmanta,
    String? paksha,
  ) =>
      {
        'profile': monthAmanta == null || paksha == null
            ? 'global_nirnay_fallback'
            : 'gujarati_month_paksha_specific',
        'month_amanta': monthAmanta,
        'paksha': paksha,
      };

  Map<String, dynamic> classifyParanaBasis(
    Map<String, List<int>> activeRestrictions,
    List<Map<String, dynamic>> restrictedWindows,
  ) {
    final hasRestrictions =
        activeRestrictions.isNotEmpty && restrictedWindows.isNotEmpty;
    return {
      'basis_key':
          hasRestrictions ? 'harivasara_nakshatra_restricted' : 'tithyavasara',
      'basis_label': hasRestrictions ? 'Harivasara' : 'Tithyavasara',
      'has_nakshatra_restrictions': hasRestrictions,
    };
  }

  Map<String, dynamic> shortDvadashiRule(
    double dvadashiDurationGhatikas,
    double sunriseJd,
    double dvadashiEndJd,
  ) {
    final String category;
    if (dvadashiDurationGhatikas <= 1.0) {
      category = 'ati_alpa_dvadashi';
    } else if (dvadashiDurationGhatikas < 6.0) {
      category = 'short_dvadashi';
    } else {
      category = 'normal_dvadashi';
    }

    return {
      'category': category,
      'must_break_before_dvadashi_end': dvadashiEndJd > sunriseJd,
      'symbolic_water_parana_allowed': category == 'ati_alpa_dvadashi',
    };
  }

  Map<String, dynamic> buildDaytimePreferenceRule(
    double sunriseJd,
    double dvadashiEndJd,
    double rawParanaStartJd,
    double? firstAllowedEndJd,
    double dayDurationJd,
  ) {
    final madhyahnaJd = sunriseJd + (dayDurationJd / 2.0);
    final dynamicGhatiMinutes = (dayDurationJd * 1440.0) / 30.0;
    final preferredEndJd = sunriseJd + (dayDurationJd / 5.0);
    var applies =
        dvadashiEndJd > madhyahnaJd && preferredEndJd > rawParanaStartJd;
    if (firstAllowedEndJd != null) {
      applies = applies && firstAllowedEndJd > rawParanaStartJd;
    }

    return {
      'rule_key':
          applies ? 'pratah_kala_first_six_ghatis' : 'standard_dvadashi_parana',
      'applies': applies,
      'preferred_end_jd': applies ? preferredEndJd : null,
      'preferred_duration_ghatikas': applies ? 6.0 : null,
      'dynamic_ghati_minutes': applies ? dynamicGhatiMinutes : null,
      'madhyahna_basis': 'dynamic_dinamana_midpoint',
      'preferred_duration_basis': 'dynamic_dinamana_30_ghati_day',
    };
  }

  List<Map<String, dynamic>> subtractRestrictedWindows(
    double startJd,
    double endJd,
    List<Map<String, dynamic>> restrictedWindows,
  ) {
    if (endJd <= startJd) {
      return const [];
    }

    final allowed = <Map<String, dynamic>>[];
    var cursor = startJd;
    for (final window in restrictedWindows) {
      final blockedStart = math.max(
        startJd,
        (window['start_jd'] as num).toDouble(),
      );
      final blockedEnd = math.min(
        endJd,
        (window['end_jd'] as num).toDouble(),
      );
      if (blockedStart > cursor) {
        allowed.add(_buildParanaWindow(cursor, blockedStart));
      }
      cursor = math.max(cursor, blockedEnd);
    }

    if (cursor < endJd) {
      allowed.add(_buildParanaWindow(cursor, endJd));
    }

    return allowed;
  }

  List<Map<String, dynamic>> filterRestrictedWindowsAtParanaStart(
    double paranaStartJd,
    List<Map<String, dynamic>> restrictedWindows,
  ) {
    for (final window in restrictedWindows) {
      final startJd = (window['start_jd'] as num).toDouble();
      final endJd = (window['end_jd'] as num).toDouble();
      if (startJd <= paranaStartJd && endJd > paranaStartJd) {
        return [window];
      }
    }

    return const [];
  }

  Map<String, List<Map<String, dynamic>>> resolveParanaWindows(
    double rawParanaStartJd,
    double rawParanaEndJd,
    List<Map<String, dynamic>> restrictedWindows,
    double? preferredEndJd,
  ) {
    var activeRestrictedWindows = filterRestrictedWindowsAtParanaStart(
      rawParanaStartJd,
      restrictedWindows,
    );
    var windowStartJd = rawParanaStartJd;
    if (activeRestrictedWindows.isNotEmpty) {
      windowStartJd = math.max(
        windowStartJd,
        (activeRestrictedWindows.first['end_jd'] as num).toDouble(),
      );
    }

    var windowEndJd = preferredEndJd != null
        ? math.min(rawParanaEndJd, preferredEndJd)
        : rawParanaEndJd;

    if (windowStartJd >= windowEndJd) {
      if (windowStartJd < rawParanaEndJd) {
        windowEndJd = rawParanaEndJd;
      } else {
        windowStartJd = rawParanaStartJd;
        windowEndJd = rawParanaEndJd;
        activeRestrictedWindows = [];
      }
    }

    final allowedWindows = windowEndJd > windowStartJd
        ? [_buildParanaWindow(windowStartJd, windowEndJd)]
        : <Map<String, dynamic>>[];

    return {
      'restricted_windows': activeRestrictedWindows,
      'allowed_windows': allowedWindows,
    };
  }

  List<Map<String, dynamic>> applyPreferredWindowCap(
    List<Map<String, dynamic>> allowedWindows,
    double? preferredEndJd,
  ) {
    if (preferredEndJd == null) {
      return const [];
    }

    final preferred = <Map<String, dynamic>>[];
    for (final window in allowedWindows) {
      final startJd = (window['start_jd'] as num).toDouble();
      final endJd =
          math.min((window['end_jd'] as num).toDouble(), preferredEndJd);
      if (endJd <= startJd) {
        continue;
      }
      preferred.add(_buildParanaWindow(startJd, endJd));
    }
    return preferred;
  }

  Map<String, dynamic> _buildParanaWindow(double startJd, double endJd) => {
        'start_jd': startJd,
        'end_jd': endJd,
      };

  String _normalizeMonthName(String month) {
    var normalized = month.replaceAll(RegExp(r'\s*\(.*?\)\s*'), '').trim();
    normalized = normalized
        .replaceAll('Ā', 'A')
        .replaceAll('ā', 'a')
        .replaceAll('Ś', 'Sh')
        .replaceAll('ś', 'sh')
        .replaceAll('Ṣ', 'Sh')
        .replaceAll('ṣ', 'sh');
    normalized = normalized.replaceAll(RegExp('[^A-Za-z]'), '').toLowerCase();
    if (normalized == 'ashwin' || normalized == 'ashwina') {
      return 'ashvina';
    }
    return normalized;
  }

  Map<String, dynamic> determineEkadashi(
    double ekadashiStartJd,
    double ekadashiEndJd,
    double dashamiEndJd,
    double dvadashiStartJd,
    double sunriseJd,
    double nextSunriseJd, {
    String tradition = 'Vaishnava',
    double? previousSunriseJd,
    double? sunsetJd,
    double? dvadashiEndJd,
    double? thirdSunriseJd,
    double? dashamiStartJd,
    bool? followingPakshaEndVriddhi,
    double arunodayaGhatikasParam = arunodayaGhatikas,
    String? monthAmanta,
    String? paksha,
  }) {
    final double actualArunodayaGhatikas = math.max(arunodayaMinGhatikas,
        math.min(arunodayaMaxGhatikas, arunodayaGhatikasParam));
    final nightDurationJd = sunsetJd != null && nextSunriseJd > sunsetJd
        ? nextSunriseJd - sunsetJd
        : math.max(0, nextSunriseJd - sunriseJd);
    final nightGhatiJd = nightDurationJd / 30.0;
    final arunodayaJd = sunriseJd - (actualArunodayaGhatikas * nightGhatiJd);
    final actualArunodayaMinutes = (sunriseJd - arunodayaJd) * 1440.0;

    final dashamiVedhaThresholdJd = sunriseJd -
        ((ghatikaPerDay - dashamiVedhaThresholdGhatikasFromPreviousSunrise) *
            nightGhatiJd);

    final result = <String, dynamic>{
      'tradition': tradition,
      'ekadashi_start_jd': ekadashiStartJd,
      'ekadashi_end_jd': ekadashiEndJd,
      'dashami_end_jd': dashamiEndJd,
      'sunrise_jd': sunriseJd,
      'arunodaya_jd': arunodayaJd,
      'arunodaya_ghatikas': actualArunodayaGhatikas,
      'arunodaya_minutes': actualArunodayaMinutes,
      'arunodaya_basis': 'dynamic_ratrimana_ghati_before_local_sunrise',
      'dashami_vedha_threshold_jd': dashamiVedhaThresholdJd,
      'dashami_vedha_threshold_ghatikas_from_previous_sunrise':
          dashamiVedhaThresholdGhatikasFromPreviousSunrise,
      'status': '',
      'fasting_day': '',
    };

    final ekadashiAtSunrise =
        (ekadashiStartJd <= sunriseJd) && (ekadashiEndJd > sunriseJd);
    final ekadashiAtNextSunrise =
        (ekadashiStartJd <= nextSunriseJd) && (ekadashiEndJd > nextSunriseJd);
    final ekadashiAtPreviousSunrise = previousSunriseJd != null &&
        (ekadashiStartJd <= previousSunriseJd) &&
        (ekadashiEndJd > previousSunriseJd);
    final dashamiAtSunrise = dashamiEndJd > sunriseJd;
    final dashamiAtArunodaya = dashamiEndJd > arunodayaJd;
    final dashamiAtPreviousSunrise = dashamiStartJd != null &&
        previousSunriseJd != null &&
        dashamiStartJd <= previousSunriseJd &&
        dashamiEndJd > previousSunriseJd;
    final dashamiKshaya = dashamiStartJd != null &&
        previousSunriseJd != null &&
        !dashamiAtPreviousSunrise &&
        !dashamiAtSunrise;
    final ekadashiVriddhi = ekadashiAtSunrise && ekadashiAtNextSunrise;
    final ekadashiKshaya = !ekadashiAtSunrise && !ekadashiAtNextSunrise;
    thirdSunriseJd ??= nextSunriseJd + math.max(0.0, nextSunriseJd - sunriseJd);
    // A missing Dvadashi end is stored as 0. That is not a real end, so it
    // must not be treated as kshaya (panchang-core requires end > 0).
    final dvadashiEnd =
        (dvadashiEndJd != null && dvadashiEndJd > 0) ? dvadashiEndJd : null;
    final dvadashiAtNextSunrise = dvadashiEnd != null &&
        dvadashiStartJd <= nextSunriseJd &&
        dvadashiEnd > nextSunriseJd;
    final dvadashiAtThirdSunrise = dvadashiEnd != null &&
        dvadashiStartJd <= thirdSunriseJd &&
        dvadashiEnd > thirdSunriseJd;
    final dvadashiVriddhi = dvadashiAtNextSunrise && dvadashiAtThirdSunrise;
    final dvadashiKshaya = dvadashiEnd != null &&
        !dvadashiAtNextSunrise &&
        !dvadashiAtThirdSunrise;

    result['ekadashi_at_sunrise'] = ekadashiAtSunrise;
    result['ekadashi_at_next_sunrise'] = ekadashiAtNextSunrise;
    result['ekadashi_at_previous_sunrise'] = ekadashiAtPreviousSunrise;
    result['dashami_at_sunrise'] = dashamiAtSunrise;
    result['dashami_at_arunodaya'] = dashamiAtArunodaya;
    result['dashami_start_jd'] = dashamiStartJd;
    result['dashami_at_previous_sunrise'] = dashamiAtPreviousSunrise;
    result['is_dashami_kshaya'] = dashamiKshaya;
    result['is_ekadashi_vriddhi'] = ekadashiVriddhi;
    result['is_ekadashi_kshaya'] = ekadashiKshaya;
    result['dvadashi_end_jd'] = dvadashiEnd;
    result['third_sunrise_jd'] = thirdSunriseJd;
    result['dvadashi_at_next_sunrise'] = dvadashiAtNextSunrise;
    result['dvadashi_at_third_sunrise'] = dvadashiAtThirdSunrise;
    result['is_dvadashi_vriddhi'] = dvadashiVriddhi;
    result['is_dvadashi_kshaya'] = dvadashiKshaya;
    result['is_following_paksha_end_vriddhi'] =
        followingPakshaEndVriddhi ?? false;

    if (tradition == 'Vaishnava') {
      final dashamiPiercesNirnayVedha = dashamiEndJd > dashamiVedhaThresholdJd;
      result['dashami_pierces_nirnay_vedha'] = dashamiPiercesNirnayVedha;
      if (ekadashiAtPreviousSunrise && ekadashiAtSunrise) {
        result['status'] = 'Vriddhi_Ekadashi';
        result['case_key'] =
            'vaishnava_satsangijivan_ekadashi_vriddhi_second_day';
        result['fasting_day'] = 'Today';
      } else if (ekadashiVriddhi && dvadashiKshaya) {
        result['status'] = 'Vriddhi_Ekadashi_Dvadashi_Kshaya';
        result['case_key'] =
            'vaishnava_satsangijivan_ekadashi_vriddhi_dwadashi_kshaya';
        result['fasting_day'] = 'Tomorrow';
      } else if (ekadashiVriddhi) {
        result['status'] = 'Vriddhi_Ekadashi';
        result['case_key'] =
            'vaishnava_satsangijivan_ekadashi_vriddhi_second_day';
        result['fasting_day'] = 'Tomorrow';
      } else if (followingPakshaEndVriddhi ?? false) {
        result['status'] = 'Pakshavarddhini_Mahadvadashi';
        result['case_key'] = 'vaishnava_pakshavarddhini_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
      } else if (dashamiPiercesNirnayVedha) {
        result['status'] = 'Viddha_Ekadashi';
        result['case_key'] = 'vaishnava_dashami_55_ghati_vedha';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
      } else if (dvadashiKshaya) {
        result['status'] = 'Trisparsha_Mahadvadashi';
        result['case_key'] = 'vaishnava_trisparsha_dwadashi_kshaya';
        result['fasting_day'] = 'Today';
      } else if (dashamiKshaya) {
        result['status'] = 'Dashami_Kshaya';
        result['case_key'] =
            'vaishnava_satsangijivan_dashami_kshaya_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
      } else if (ekadashiKshaya) {
        result['status'] = 'Kshaya_Ekadashi';
        result['case_key'] = 'vaishnava_kshaya_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
      } else if (dvadashiVriddhi) {
        result['status'] = 'Dvadashi_Vriddhi_Mahadvadashi';
        result['case_key'] =
            'vaishnava_satsangijivan_dwadashi_vriddhi_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
        result['capable_devotee_fast_option'] = 'Today_And_Tomorrow';
        result['primary_fast_day'] = 'Tomorrow_Mahadvadashi';
      } else if (ekadashiAtSunrise && !dashamiPiercesNirnayVedha) {
        result['status'] = 'Shuddha_Ekadashi';
        result['case_key'] = 'vaishnava_shuddha_clean';
        result['fasting_day'] = 'Today';
      } else if (ekadashiAtNextSunrise) {
        result['status'] = 'Ekadashi_Next_Day';
        result['case_key'] = 'vaishnava_ekadashi_next_sunrise';
        result['fasting_day'] = 'Tomorrow';
      } else {
        result['status'] = 'Unmillani_Mahadvadashi';
        result['case_key'] = 'vaishnava_unmillani_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
      }
    } else if (tradition == 'Smarta') {
      if (ekadashiVriddhi && !dashamiAtSunrise) {
        result['status'] = 'Vriddhi_Ekadashi';
        result['case_key'] = 'smarta_vriddhi_first_day';
        result['fasting_day'] = 'Today';
      } else if (ekadashiAtSunrise && !dashamiAtSunrise) {
        result['status'] = 'Shuddha_Ekadashi';
        result['case_key'] = dashamiAtArunodaya
            ? 'smarta_shuddha_arunodaya_dashami_tolerated'
            : 'smarta_shuddha_clean';
        result['fasting_day'] = 'Today';
      } else if (ekadashiAtSunrise) {
        result['status'] = 'Viddha_Ekadashi';
        result['case_key'] = 'smarta_dashami_at_sunrise_rejected';
        result['fasting_day'] = 'Tomorrow';
      } else {
        result['status'] = 'Ekadashi_Next_Day';
        result['case_key'] = ekadashiKshaya
            ? 'smarta_kshaya_next_day'
            : 'smarta_ekadashi_next_sunrise';
        result['fasting_day'] = 'Tomorrow';
      }
    }

    result['fasting_guidance'] = _buildFastingGuidance(monthAmanta, paksha);

    return result;
  }

  Map<String, dynamic> _buildFastingGuidance(
      String? monthAmanta, String? paksha) {
    final guidanceKeys = [
      'satsangi_ekadashi_standard_fast_guidance',
      'satsangi_ekadashi_unable_allowance_guidance',
    ];

    if (paksha == 'Shukla' &&
        _normalizeMonthName(monthAmanta ?? '') == 'kartika') {
      guidanceKeys.add('satsangi_prabodhini_strict_fast_guidance');
    }

    return {
      'profile': 'satsangi_jeevan_ekadashi',
      'guidance_keys': guidanceKeys,
      'guidance': guidanceKeys.toList(), // Localization handled upstream
      'source_refs': [
        'Satsangi Jeevan 3.32.84-87',
        'Satsangi Jeevan 3.32.160-175'
      ],
    };
  }

  Map<String, dynamic> resolveFestivalDate(
    String festivalName,
    double tithiStartJd,
    double tithiEndJd,
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd,
    Map<String, dynamic> rules,
  ) {
    final dayDuration = sunsetJd - sunriseJd;
    final nightDuration = nextSunriseJd - sunsetJd;
    final dayMuhurta = dayDuration / 15.0;
    final nightGhati = nightDuration / 30.0;
    final nightMuhurta = nightDuration / 15.0;
    final karmakalaType = (rules['karmakala_type'] as String?) ?? 'sunrise';
    double karmakalaJd;

    switch (karmakalaType) {
      case 'arunodaya':
        karmakalaJd = sunriseJd - (4.0 * nightGhati);
        break;
      case 'sunrise':
        karmakalaJd = sunriseJd;
        break;
      case 'pratah_kal':
        // First 1/10 of dynamic day duration (proportional to local dinamana)
        karmakalaJd = sunriseJd + (dayDuration / 10.0);
        break;
      case 'sangava':
        // 3/10 of dynamic day duration
        karmakalaJd = sunriseJd + (dayDuration * 3.0 / 10.0);
        break;
      case 'madhyahna':
        // Midpoint of dynamic day duration
        karmakalaJd = sunriseJd + (dayDuration / 2.0);
        break;
      case 'abhijit':
        // 8th muhurta midpoint (7.5 × one muhurta into the day)
        karmakalaJd = sunriseJd + (7.5 * dayMuhurta);
        break;
      case 'aparahna':
        // 7/10 of dynamic day duration (classical 4th/5th prahara boundary)
        karmakalaJd = sunriseJd + (dayDuration * 7.0 / 10.0);
        break;
      case 'vijaya_kaal':
        // 10.5th muhurta into the day
        karmakalaJd = sunriseJd + (10.5 * dayMuhurta);
        break;
      case 'sayankala':
        // 9/10 of dynamic day duration
        karmakalaJd = sunriseJd + (dayDuration * 9.0 / 10.0);
        break;
      case 'nishitha':
        // Midpoint of night duration
        karmakalaJd = sunsetJd + (nightDuration / 2.0);
        break;
      default:
        karmakalaJd = sunsetJd + (1.5 * nightMuhurta);
    }

    final tithiAtKarmakala =
        (tithiStartJd <= karmakalaJd) && (tithiEndJd > karmakalaJd);
    final tithiAtSunrise =
        (tithiStartJd <= sunriseJd) && (tithiEndJd > sunriseJd);

    final result = <String, dynamic>{
      'festival_name': festivalName,
      'required_tithi': rules['tithi'],
      'karmakala_type': karmakalaType,
      'karmakala_jd': karmakalaJd,
      'tithi_at_karmakala': tithiAtKarmakala,
      'tithi_at_sunrise': tithiAtSunrise,
      'observance_day': '',
    };

    if (tithiAtKarmakala) {
      result['observance_day'] = 'Today';
    } else if (tithiAtSunrise) {
      result['observance_day'] = 'Today_Partial';
    } else {
      result['observance_day'] = 'Tomorrow';
    }

    return result;
  }
}
