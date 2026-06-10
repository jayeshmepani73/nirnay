import 'dart:math' as math;

class KalaNirnayaEngine {
  static const double ghatiInMinutes = 24.0;
  static const double palaInSeconds = 24.0;
  static const double ghatikaPerDay = 60.0;
  static const double arunodayaGhatikas = 4.0;
  static const double arunodayaMinutes = 96.0;
  static const double arunodayaMinGhatikas = 4.0;
  static const double arunodayaMaxGhatikas = 5.0;
  static const double dashamiVedhaThresholdGhatikasFromPreviousSunrise = 55.0;
  static const double dashamiVedhaThresholdMinutesFromPreviousSunrise = 1320.0;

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

  KalaNirnayaEngine(this.latitude, this.longitude);

  Map<String, dynamic> determineViddhaTithi(
    int tithiNumber,
    double tithiStartJd,
    double tithiEndJd,
    double sunriseDay1Jd,
    double sunriseDay2Jd,
    double prevTithiEndJd,
  ) {
    Map<String, dynamic> result = {
      'tithi_number': tithiNumber,
      'tithi_name': tithiNames[(tithiNumber - 1) % 15],
      'tithi_start_jd': tithiStartJd,
      'tithi_end_jd': tithiEndJd,
      'status': '',
      'observance_day_jd': 0.0,
    };

    bool tithiAtSunriseDay1 =
        (tithiStartJd <= sunriseDay1Jd) && (tithiEndJd > sunriseDay1Jd);
    bool tithiAtSunriseDay2 =
        (tithiStartJd <= sunriseDay2Jd) && (tithiEndJd > sunriseDay2Jd);
    bool prevTithiPiercesDay1 = prevTithiEndJd > sunriseDay1Jd;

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

  Map<String, dynamic> determineEkadashi(
    double ekadashiStartJd,
    double ekadashiEndJd,
    double dashamiEndJd,
    double dvadashiStartJd,
    double sunriseJd,
    double nextSunriseJd, {
    String tradition = 'Vaishnava',
    double? previousSunriseJd,
    double arunodayaGhatikasParam = arunodayaGhatikas,
  }) {
    double actualArunodayaGhatikas = math.max(arunodayaMinGhatikas,
        math.min(arunodayaMaxGhatikas, arunodayaGhatikasParam));
    double actualArunodayaMinutes = actualArunodayaGhatikas * ghatiInMinutes;
    double arunodayaJd = sunriseJd - (actualArunodayaMinutes / 1440.0);

    double dashamiVedhaThresholdJd = previousSunriseJd != null
        ? previousSunriseJd +
            (dashamiVedhaThresholdMinutesFromPreviousSunrise / 1440.0)
        : sunriseJd -
            ((ghatikaPerDay -
                    dashamiVedhaThresholdGhatikasFromPreviousSunrise) *
                ghatiInMinutes /
                1440.0);

    Map<String, dynamic> result = {
      'tradition': tradition,
      'ekadashi_start_jd': ekadashiStartJd,
      'ekadashi_end_jd': ekadashiEndJd,
      'dashami_end_jd': dashamiEndJd,
      'sunrise_jd': sunriseJd,
      'arunodaya_jd': arunodayaJd,
      'arunodaya_ghatikas': actualArunodayaGhatikas,
      'arunodaya_minutes': actualArunodayaMinutes,
      'dashami_vedha_threshold_jd': dashamiVedhaThresholdJd,
      'dashami_vedha_threshold_ghatikas_from_previous_sunrise':
          dashamiVedhaThresholdGhatikasFromPreviousSunrise,
      'status': '',
      'fasting_day': '',
    };

    bool ekadashiAtSunrise =
        (ekadashiStartJd <= sunriseJd) && (ekadashiEndJd > sunriseJd);
    bool ekadashiAtNextSunrise =
        (ekadashiStartJd <= nextSunriseJd) && (ekadashiEndJd > nextSunriseJd);
    bool dashamiAtSunrise = dashamiEndJd > sunriseJd;
    bool dashamiAtArunodaya = dashamiEndJd > arunodayaJd;
    bool ekadashiVriddhi = ekadashiAtSunrise && ekadashiAtNextSunrise;
    bool ekadashiKshaya = !ekadashiAtSunrise && !ekadashiAtNextSunrise;

    result['ekadashi_at_sunrise'] = ekadashiAtSunrise;
    result['ekadashi_at_next_sunrise'] = ekadashiAtNextSunrise;
    result['dashami_at_sunrise'] = dashamiAtSunrise;
    result['dashami_at_arunodaya'] = dashamiAtArunodaya;
    result['is_ekadashi_vriddhi'] = ekadashiVriddhi;
    result['is_ekadashi_kshaya'] = ekadashiKshaya;

    if (tradition == 'Vaishnava') {
      bool dashamiPiercesNirnayVedha = dashamiEndJd > dashamiVedhaThresholdJd;
      result['dashami_pierces_nirnay_vedha'] = dashamiPiercesNirnayVedha;
      if (ekadashiVriddhi && !dashamiPiercesNirnayVedha) {
        result['status'] = 'Vriddhi_Ekadashi';
        result['case_key'] = 'vaishnava_vriddhi_clean_first_day';
        result['fasting_day'] = 'Today';
      } else if (ekadashiAtSunrise && !dashamiPiercesNirnayVedha) {
        result['status'] = 'Shuddha_Ekadashi';
        result['case_key'] = 'vaishnava_shuddha_clean';
        result['fasting_day'] = 'Today';
      } else if (dashamiPiercesNirnayVedha) {
        result['status'] = 'Viddha_Ekadashi';
        result['case_key'] = 'vaishnava_dashami_55_ghati_vedha';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
      } else if (ekadashiAtNextSunrise) {
        result['status'] = 'Ekadashi_Next_Day';
        result['case_key'] = 'vaishnava_ekadashi_next_sunrise';
        result['fasting_day'] = 'Tomorrow';
      } else if (ekadashiKshaya) {
        result['status'] = 'Kshaya_Ekadashi';
        result['case_key'] = 'vaishnava_kshaya_mahadvadashi';
        result['fasting_day'] = 'Tomorrow_Mahadvadashi';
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

    return result;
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
    double dayDuration = sunsetJd - sunriseJd;
    String karmakalaType = rules['karmakala_type'] ?? 'sunrise';
    double karmakalaJd;

    switch (karmakalaType) {
      case 'sunrise':
        karmakalaJd = sunriseJd;
        break;
      case 'madhyahna':
        karmakalaJd = sunriseJd + (dayDuration / 2.0);
        break;
      case 'aparahna':
        karmakalaJd = sunriseJd + (dayDuration * 3.0 / 4.0);
        break;
      case 'nishitha':
        karmakalaJd = sunsetJd + ((nextSunriseJd - sunsetJd) / 2.0);
        break;
      default:
        karmakalaJd = sunsetJd + (3.0 / 24.0); // pradosha fallback
    }

    bool tithiAtKarmakala =
        (tithiStartJd <= karmakalaJd) && (tithiEndJd > karmakalaJd);
    bool tithiAtSunrise =
        (tithiStartJd <= sunriseJd) && (tithiEndJd > sunriseJd);

    Map<String, dynamic> result = {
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
