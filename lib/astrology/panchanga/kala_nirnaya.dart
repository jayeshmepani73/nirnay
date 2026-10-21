/// Port of `astrology/panchanga/kala_nirnaya.py`.
library;

import '../core/py_compat.dart';
import 'kala_nirnaya_data.dart' as data;

/// Kala Nirnaya Engine - Time Determination for Hindu Festivals.
/// Ported 1:1 from PHP panchang-core.
class KalaNirnayaEngine {
  KalaNirnayaEngine(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  static const double ghatiInMinutes = data.ghatiInMinutes;
  static const double palaInSeconds = data.palaInSeconds;
  static const double ghatikaPerDay = data.ghatikaPerDay;
  static const double arunodayaGhatikas = data.arunodayaGhatikas;
  static const double arunodayaMinutes = data.arunodayaMinutes;
  static const double arunodayaMinGhatikas = data.arunodayaMinGhatikas;
  static const double arunodayaMaxGhatikas = data.arunodayaMaxGhatikas;
  static const double dashamiVedhaThresholdGhatikasFromPreviousSunrise =
      data.dashamiVedhaThresholdGhatikasFromPreviousSunrise;
  static const double dashamiVedhaThresholdMinutesFromPreviousSunrise =
      data.dashamiVedhaThresholdMinutesFromPreviousSunrise;
  static const Map<String, Map<String, Object>> sankrantiPunyaKaal =
      data.sankrantiPunyaKaal;
  static const List<String> tithiNames = data.tithiNames;

  Map<String, Object?> generateKalaNirnayaReport(
    int tithiNumber,
    double tithiStartJd,
    double tithiEndJd,
    double prevTithiEndJd,
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd, {
    double? previousSunriseJd,
    double? dvadashiEndJd,
    double? thirdSunriseJd,
    double? dashamiStartJd,
    bool? followingPakshaEndVriddhi,
  }) {
    final viddha = determineViddhaTithi(
      tithiNumber,
      tithiStartJd,
      tithiEndJd,
      sunriseJd,
      nextSunriseJd,
      prevTithiEndJd,
    );

    Map<String, Object?>? ekSm;
    Map<String, Object?>? ekVa;
    if (pyIntMod(tithiNumber - 1, 15) + 1 == 11) {
      final dashamiEndJd = prevTithiEndJd;
      final dvadashiStartJd = tithiEndJd;
      Map<String, Object?> run(String tradition) => determineEkadashi(
            tithiStartJd,
            tithiEndJd,
            dashamiEndJd,
            dvadashiStartJd,
            sunriseJd,
            nextSunriseJd,
            tradition: tradition,
            previousSunriseJd: previousSunriseJd,
            arunodayaGhatikas: arunodayaGhatikas,
            sunsetJd: sunsetJd,
            dvadashiEndJd: dvadashiEndJd,
            thirdSunriseJd: thirdSunriseJd,
            dashamiStartJd: dashamiStartJd,
            followingPakshaEndVriddhi: followingPakshaEndVriddhi,
          );
      ekSm = run('Smarta');
      ekVa = run('Vaishnava');
    }

    return {
      'viddha_tithi_analysis': viddha,
      'ekadashi_smarta': ekSm,
      'ekadashi_vaishnava': ekVa,
      'observer_location': {'latitude': latitude, 'longitude': longitude},
    };
  }

  Map<String, Object?> determineViddhaTithi(
    int tithiNumber,
    double tithiStartJd,
    double tithiEndJd,
    double sunriseDay1Jd,
    double sunriseDay2Jd,
    double prevTithiEndJd,
  ) {
    final result = <String, Object?>{
      'tithi_number': tithiNumber,
      'tithi_name': tithiNames[pyIntMod(tithiNumber - 1, 15)],
      'tithi_start_jd': tithiStartJd,
      'tithi_end_jd': tithiEndJd,
      'status': '',
      'observance_day_jd': 0.0,
      'observance_jd': 0.0,
    };

    final tithiAtSunriseDay1 =
        tithiStartJd <= sunriseDay1Jd && tithiEndJd > sunriseDay1Jd;
    final tithiAtSunriseDay2 =
        tithiStartJd <= sunriseDay2Jd && tithiEndJd > sunriseDay2Jd;
    final prevTithiPiercesDay1 = prevTithiEndJd > sunriseDay1Jd;

    if (tithiAtSunriseDay1 && !prevTithiPiercesDay1) {
      result['status'] = 'Shuddha';
      result['observance_day_jd'] = sunriseDay1Jd;
      result['observance_jd'] = sunriseDay1Jd;
    } else if (tithiAtSunriseDay1) {
      result['status'] = 'Viddha';
      result['observance_day_jd'] =
          tithiAtSunriseDay2 ? sunriseDay2Jd : sunriseDay1Jd;
      result['observance_jd'] = result['observance_day_jd'];
    } else if (tithiAtSunriseDay2) {
      result['status'] = 'Shuddha';
      result['observance_day_jd'] = sunriseDay2Jd;
      result['observance_jd'] = sunriseDay2Jd;
    } else {
      result['status'] = 'Kshaya';
      result['observance_day_jd'] = sunriseDay2Jd;
      result['observance_jd'] = sunriseDay2Jd;
    }

    return result;
  }

  Map<String, Object?> determineEkadashi(
    double ekadashiStartJd,
    double ekadashiEndJd,
    double dashamiEndJd,
    double dvadashiStartJd,
    double sunriseJd,
    double nextSunriseJd, {
    String tradition = 'Vaishnava',
    double? previousSunriseJd,
    double arunodayaGhatikas = data.arunodayaGhatikas,
    double? sunsetJd,
    double? dvadashiEndJd,
    double? thirdSunriseJd,
    double? dashamiStartJd,
    bool? followingPakshaEndVriddhi,
  }) {
    final ghatikas = pyMax(
      arunodayaMinGhatikas,
      pyMin(arunodayaMaxGhatikas, arunodayaGhatikas),
    );
    final nightGhatiJd = _nightGhatiJd(sunriseJd, nextSunriseJd, sunsetJd);
    final arunodayaJd = sunriseJd - (ghatikas * nightGhatiJd);
    final arunodayaMinutes = (sunriseJd - arunodayaJd) * 1440.0;
    final dashamiVedhaThresholdJd = sunriseJd -
        ((ghatikaPerDay - dashamiVedhaThresholdGhatikasFromPreviousSunrise) *
            nightGhatiJd);

    final result = <String, Object?>{
      'tradition': tradition,
      'ekadashi_start_jd': ekadashiStartJd,
      'ekadashi_end_jd': ekadashiEndJd,
      'dashami_end_jd': dashamiEndJd,
      'sunrise_jd': sunriseJd,
      'arunodaya_jd': arunodayaJd,
      'arunodaya_ghatikas': ghatikas,
      'arunodaya_minutes': arunodayaMinutes,
      'arunodaya_basis': 'dynamic_ratrimana_ghati_before_local_sunrise',
      'night_ghati_minutes': nightGhatiJd * 1440.0,
      'dashami_vedha_threshold_jd': dashamiVedhaThresholdJd,
      'dashami_vedha_threshold_ghatikas_from_previous_sunrise':
          dashamiVedhaThresholdGhatikasFromPreviousSunrise,
      'dashami_vedha_threshold_basis':
          'dynamic_ratrimana_5_ghati_before_local_sunrise',
      'status': '',
      'fasting_day': '',
    };

    final ekadashiAtSunrise =
        ekadashiStartJd <= sunriseJd && ekadashiEndJd > sunriseJd;
    final ekadashiAtNextSunrise =
        ekadashiStartJd <= nextSunriseJd && ekadashiEndJd > nextSunriseJd;
    final ekadashiAtPreviousSunrise = previousSunriseJd != null &&
        ekadashiStartJd <= previousSunriseJd &&
        ekadashiEndJd > previousSunriseJd;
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
    final third =
        thirdSunriseJd ?? nextSunriseJd + pyMax(0, nextSunriseJd - sunriseJd);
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
    result['dvadashi_end_jd'] = dvadashiEndJd;
    result['third_sunrise_jd'] = third;
    result['dvadashi_at_next_sunrise'] = dvadashiAtNextSunrise;
    result['dvadashi_at_third_sunrise'] = dvadashiAtThirdSunrise;
    result['is_dvadashi_vriddhi'] = dvadashiVriddhi;
    result['is_dvadashi_kshaya'] = dvadashiKshaya;
    result['is_following_paksha_end_vriddhi'] =
        followingPakshaEndVriddhi ?? false;

    void set(String status, String caseKey, String fastingDay) {
      result['status'] = status;
      result['case_key'] = caseKey;
      result['fasting_day'] = fastingDay;
    }

    if (tradition == 'Vaishnava') {
      final dashamiPiercesNirnayVedha = dashamiEndJd > dashamiVedhaThresholdJd;
      result['dashami_pierces_nirnay_vedha'] = dashamiPiercesNirnayVedha;
      if (ekadashiAtPreviousSunrise && ekadashiAtSunrise) {
        set(
          'Vriddhi_Ekadashi',
          'vaishnava_satsangijivan_ekadashi_vriddhi_second_day',
          'Today',
        );
      } else if (ekadashiVriddhi && dvadashiKshaya) {
        set(
          'Vriddhi_Ekadashi_Dvadashi_Kshaya',
          'vaishnava_satsangijivan_ekadashi_vriddhi_dwadashi_kshaya',
          'Tomorrow',
        );
      } else if (ekadashiVriddhi) {
        set(
          'Vriddhi_Ekadashi',
          'vaishnava_satsangijivan_ekadashi_vriddhi_second_day',
          'Tomorrow',
        );
      } else if (followingPakshaEndVriddhi ?? false) {
        set(
          'Pakshavarddhini_Mahadvadashi',
          'vaishnava_pakshavarddhini_mahadvadashi',
          'Tomorrow_Mahadvadashi',
        );
      } else if (dashamiPiercesNirnayVedha) {
        set(
          'Viddha_Ekadashi',
          'vaishnava_dashami_55_ghati_vedha',
          'Tomorrow_Mahadvadashi',
        );
      } else if (dvadashiKshaya) {
        set(
          'Trisparsha_Mahadvadashi',
          'vaishnava_trisparsha_dwadashi_kshaya',
          'Today',
        );
      } else if (dashamiKshaya) {
        set(
          'Dashami_Kshaya',
          'vaishnava_satsangijivan_dashami_kshaya_mahadvadashi',
          'Tomorrow_Mahadvadashi',
        );
      } else if (ekadashiKshaya) {
        set(
          'Kshaya_Ekadashi',
          'vaishnava_kshaya_mahadvadashi',
          'Tomorrow_Mahadvadashi',
        );
      } else if (dvadashiVriddhi) {
        set(
          'Dvadashi_Vriddhi_Mahadvadashi',
          'vaishnava_satsangijivan_dwadashi_vriddhi_mahadvadashi',
          'Tomorrow_Mahadvadashi',
        );
        result['capable_devotee_fast_option'] = 'Today_And_Tomorrow';
        result['primary_fast_day'] = 'Tomorrow_Mahadvadashi';
      } else if (ekadashiAtSunrise && !dashamiPiercesNirnayVedha) {
        set('Shuddha_Ekadashi', 'vaishnava_shuddha_clean', 'Today');
      } else if (ekadashiAtNextSunrise) {
        set('Ekadashi_Next_Day', 'vaishnava_ekadashi_next_sunrise', 'Tomorrow');
      } else {
        set(
          'Unmillani_Mahadvadashi',
          'vaishnava_unmillani_mahadvadashi',
          'Tomorrow_Mahadvadashi',
        );
      }
    } else if (tradition == 'Smarta') {
      if (ekadashiVriddhi && !dashamiAtSunrise) {
        set('Vriddhi_Ekadashi', 'smarta_vriddhi_first_day', 'Today');
      } else if (ekadashiAtSunrise && !dashamiAtSunrise) {
        set(
          'Shuddha_Ekadashi',
          dashamiAtArunodaya
              ? 'smarta_shuddha_arunodaya_dashami_tolerated'
              : 'smarta_shuddha_clean',
          'Today',
        );
      } else if (ekadashiAtSunrise) {
        set(
          'Viddha_Ekadashi',
          'smarta_dashami_at_sunrise_rejected',
          'Tomorrow',
        );
      } else {
        set(
          'Ekadashi_Next_Day',
          ekadashiKshaya
              ? 'smarta_kshaya_next_day'
              : 'smarta_ekadashi_next_sunrise',
          'Tomorrow',
        );
      }
    }

    return result;
  }

  Map<String, Object?> calculatePunyaKaal(
    String sankrantiName,
    double sankrantiJd,
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd, [
    double? previousSunsetJd,
  ]) {
    if (!sankrantiPunyaKaal.containsKey(sankrantiName)) {
      return {'error': 'Unknown Sankranti: $sankrantiName'};
    }

    final config = sankrantiPunyaKaal[sankrantiName]!;
    final ghatiBefore = (config['before']! as int).toDouble();
    final ghatiAfter = (config['after']! as int).toDouble();
    final isDaytime = sankrantiJd >= sunriseJd && sankrantiJd <= sunsetJd;
    final dayGhatiJd = pyMax(0, sunsetJd - sunriseJd) / 30.0;
    final previousNightGhatiJd =
        previousSunsetJd != null && sunriseJd > previousSunsetJd
            ? (sunriseJd - previousSunsetJd) / 30.0
            : pyMax(0, nextSunriseJd - sunsetJd) / 30.0;
    final currentNightGhatiJd = pyMax(0, nextSunriseJd - sunsetJd) / 30.0;
    final beforeGhatiJd = isDaytime
        ? dayGhatiJd
        : (sankrantiJd < sunriseJd
            ? previousNightGhatiJd
            : currentNightGhatiJd);
    final afterGhatiJd = isDaytime
        ? dayGhatiJd
        : (sankrantiJd < sunriseJd ? dayGhatiJd : currentNightGhatiJd);

    final punyaStart = sankrantiJd - (ghatiBefore * beforeGhatiJd);
    var punyaEnd = sankrantiJd + (ghatiAfter * afterGhatiJd);

    if (!isDaytime) {
      if (sankrantiJd < sunriseJd) {
        punyaEnd = sunriseJd + (ghatiAfter * afterGhatiJd);
      } else {
        punyaEnd = nextSunriseJd + (ghatiAfter * dayGhatiJd);
      }
    }

    final totalMinutes = (punyaEnd - punyaStart) * 1440.0;
    final durationGhatis = beforeGhatiJd > 0.0
        ? ghatiBefore + (ghatiAfter * (afterGhatiJd / beforeGhatiJd))
        : 0.0;

    return {
      'sankranti_name': sankrantiName,
      'sankranti_jd': sankrantiJd,
      'punya_kaal_type': config['type'],
      'punya_kaal_start_jd': punyaStart,
      'punya_kaal_end_jd': punyaEnd,
      'duration_ghatikas': durationGhatis,
      'duration_minutes': totalMinutes,
      'dynamic_before_ghati_minutes': beforeGhatiJd * 1440.0,
      'dynamic_after_ghati_minutes': afterGhatiJd * 1440.0,
      'ghati_basis': isDaytime
          ? 'dynamic_dinamana_30_ghati_day'
          : 'dynamic_segmental_ghati_by_day_night',
      'is_daytime_sankranti': isDaytime,
      'ghati_pala_duration':
          _minutesToGhatiPala(totalMinutes, beforeGhatiJd * 1440.0),
    };
  }

  Map<String, Object?> _minutesToGhatiPala(
    double minutes, [
    double ghatiMinutes = data.ghatiInMinutes,
  ]) {
    final normalizedGhatiMinutes =
        ghatiMinutes > 0.0 ? ghatiMinutes : ghatiInMinutes;
    final ghati = pyInt(pyFloorDiv(minutes, normalizedGhatiMinutes));
    final remaining = minutes - (ghati * normalizedGhatiMinutes);
    final pala = remaining * (60.0 / normalizedGhatiMinutes);
    return {
      'ghati': ghati,
      'pala': pala,
      'total_minutes': minutes,
      'ghati_minutes': normalizedGhatiMinutes,
      'basis':
          ghatiMinutes > 0.0 && (ghatiMinutes - ghatiInMinutes).abs() > 1e-9
              ? 'dynamic_segmental_ghati'
              : 'fixed_elapsed_time_unit',
    };
  }

  double _nightGhatiJd(
    double sunriseJd,
    double nextSunriseJd,
    double? sunsetJd,
  ) {
    final nightDurationJd = sunsetJd != null && nextSunriseJd > sunsetJd
        ? nextSunriseJd - sunsetJd
        : pyMax(0, nextSunriseJd - sunriseJd);
    return nightDurationJd / 30.0;
  }
}
