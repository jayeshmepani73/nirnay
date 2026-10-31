/// Ekadashi observance rules of the report's Kala Nirnaya section
/// (astrology/panchanga/dharma_sindhu.py, KalaNirnayaEngine.determine_ekadashi
/// at the parity commit). Used by the natal report only; the calendar's own
/// vrat resolution lives in lib/src/engine.
library;

import '../../src/engine/kala_nirnaya.dart' show KalaNirnayaEngine;

const double _arunodayaMinutes = 96;

String _py(bool b) => b ? 'True' : 'False';

/// Smarta or Vaishnava Ekadashi decision with its logic trace.
Map<String, Object?> dharmaSindhuEkadashi(
  double ekadashiStartJd,
  double ekadashiEndJd,
  double dashamiEndJd,
  double dvadashiStartJd,
  double sunriseJd,
  double nextSunriseJd, {
  String tradition = 'Vaishnava',
  double? previousSunriseJd,
  double? dvadashiEndJd,
  double? thirdSunriseJd,
  double? dashamiStartJd,
  bool? followingPakshaEndVriddhi,
}) {
  final arunodayaJd = sunriseJd - (_arunodayaMinutes / 1440.0);
  final trace = <String>[];
  final r = <String, Object?>{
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
  bool spans(double s, double e, double t) => s <= t && e > t;
  final ekaSr = spans(ekadashiStartJd, ekadashiEndJd, sunriseJd);
  final ekaNext = spans(ekadashiStartJd, ekadashiEndJd, nextSunriseJd);
  final ekaPrev = previousSunriseJd != null &&
      spans(ekadashiStartJd, ekadashiEndJd, previousSunriseJd);
  final dashSr = dashamiEndJd > sunriseJd;
  final dashPrev = dashamiStartJd != null &&
      previousSunriseJd != null &&
      spans(dashamiStartJd, dashamiEndJd, previousSunriseJd);
  final dashKshaya = dashamiStartJd != null &&
      previousSunriseJd != null &&
      !dashPrev &&
      !dashSr;
  final third = thirdSunriseJd ??
      nextSunriseJd +
          (nextSunriseJd - sunriseJd > 0.0 ? nextSunriseJd - sunriseJd : 0.0);
  final dvaNext = dvadashiEndJd != null &&
      spans(dvadashiStartJd, dvadashiEndJd, nextSunriseJd);
  final dvaThird =
      dvadashiEndJd != null && spans(dvadashiStartJd, dvadashiEndJd, third);
  final dvaVriddhi = dvaNext && dvaThird;
  final dvaKshaya = dvadashiEndJd != null && !dvaNext && !dvaThird;
  r.addAll({
    'ekadashi_at_sunrise': ekaSr,
    'ekadashi_at_next_sunrise': ekaNext,
    'ekadashi_at_previous_sunrise': ekaPrev,
    'dashami_start_jd': dashamiStartJd,
    'dashami_at_sunrise': dashSr,
    'dashami_at_previous_sunrise': dashPrev,
    'is_dashami_kshaya': dashKshaya,
    'dvadashi_end_jd': dvadashiEndJd,
    'third_sunrise_jd': third,
    'dvadashi_at_next_sunrise': dvaNext,
    'dvadashi_at_third_sunrise': dvaThird,
    'is_dvadashi_vriddhi': dvaVriddhi,
    'is_dvadashi_kshaya': dvaKshaya,
    'is_following_paksha_end_vriddhi': followingPakshaEndVriddhi ?? false,
  });
  void decide(String status, String? caseKey, String day, String why) {
    r['status'] = status;
    if (caseKey != null) r['case_key'] = caseKey;
    r['fasting_day'] = day;
    trace.add(why);
  }

  if (tradition == 'Vaishnava') {
    final dashAru = dashamiEndJd > arunodayaJd;
    final ekaVriddhi = ekaSr && ekaNext;
    final ekaKshaya = !ekaSr && !ekaNext;
    r['dashami_at_arunodaya'] = dashAru;
    r['is_ekadashi_vriddhi'] = ekaVriddhi;
    r['is_ekadashi_kshaya'] = ekaKshaya;
    trace
      ..add(
          'dashami_at_arunodaya = (dashami_end > arunodaya) = ${_py(dashAru)}')
      ..add('ekadashi_at_sunrise = ${_py(ekaSr)}');
    if (ekaPrev && ekaSr) {
      decide(
          'Vriddhi_Ekadashi',
          'vaishnava_satsangijivan_ekadashi_vriddhi_second_day',
          'Today',
          'DECISION: Ekadashi spans two sunrises -> Vaishnava fast on second Ekadashi day');
    } else if (ekaVriddhi && dvaKshaya) {
      decide(
          'Vriddhi_Ekadashi_Dvadashi_Kshaya',
          'vaishnava_satsangijivan_ekadashi_vriddhi_dwadashi_kshaya',
          'Tomorrow',
          'DECISION: Ekadashi-vriddhi with Dwadashi-kshaya -> fast on second Ekadashi day');
    } else if (ekaVriddhi) {
      decide(
          'Vriddhi_Ekadashi',
          'vaishnava_satsangijivan_ekadashi_vriddhi_second_day',
          'Tomorrow',
          'DECISION: Ekadashi spans two sunrises -> Vaishnava fast tomorrow');
    } else if (followingPakshaEndVriddhi ?? false) {
      decide(
          'Pakshavarddhini_Mahadvadashi',
          'vaishnava_pakshavarddhini_mahadvadashi',
          'Tomorrow_Mahadvadashi',
          'DECISION: Following Purnima/Amavasya spans two sunrises -> Pakshavarddhini Mahadwadashi');
    } else if (dashAru) {
      decide(
          'Viddha_Ekadashi',
          'vaishnava_dashami_55_ghati_vedha',
          'Tomorrow_Mahadvadashi',
          'DECISION: Dashami pierces Arunodaya -> Viddha -> Fast on Dvadashi (Mahadvadashi)');
    } else if (dvaKshaya) {
      decide(
          'Trisparsha_Mahadvadashi',
          'vaishnava_trisparsha_dwadashi_kshaya',
          'Today',
          'DECISION: Dwadashi lost between two sunrises -> Trisparsha Mahadwadashi');
    } else if (dashKshaya) {
      decide(
          'Dashami_Kshaya',
          'vaishnava_satsangijivan_dashami_kshaya_mahadvadashi',
          'Tomorrow_Mahadvadashi',
          'DECISION: Dashami-kshaya -> fast on Dwadashi');
    } else if (ekaKshaya) {
      decide(
          'Kshaya_Ekadashi',
          'vaishnava_kshaya_mahadvadashi',
          'Tomorrow_Mahadvadashi',
          'DECISION: Ekadashi lost (Kshaya) -> Unmillani Mahadvadashi');
    } else if (dvaVriddhi) {
      r['status'] = 'Dvadashi_Vriddhi_Mahadvadashi';
      r['case_key'] = 'vaishnava_satsangijivan_dwadashi_vriddhi_mahadvadashi';
      r['fasting_day'] = 'Tomorrow_Mahadvadashi';
      r['capable_devotee_fast_option'] = 'Today_And_Tomorrow';
      r['primary_fast_day'] = 'Tomorrow_Mahadvadashi';
      trace.add('DECISION: Dwadashi-vriddhi -> primary fast on Dwadashi');
    } else if (ekaSr && !dashAru) {
      decide('Shuddha_Ekadashi', 'vaishnava_shuddha_clean', 'Today',
          'DECISION: Pure Ekadashi (no Dashami vedha at Arunodaya)');
    } else if (ekaNext) {
      decide('Ekadashi_Next_Day', 'vaishnava_ekadashi_next_sunrise', 'Tomorrow',
          "DECISION: Ekadashi not at today's sunrise but at tomorrow's -> Fast tomorrow");
    } else {
      decide('Shuddha_Ekadashi', 'vaishnava_shuddha_clean', 'Today',
          'DECISION: Default Shuddha Ekadashi');
    }
  } else if (tradition == 'Smarta') {
    trace
      ..add('dashami_at_sunrise = (dashami_end > sunrise) = ${_py(dashSr)}')
      ..add('ekadashi_at_sunrise = ${_py(ekaSr)}');
    if (ekaSr && !dashSr) {
      decide('Shuddha_Ekadashi', null, 'Today',
          'DECISION: Shuddha Ekadashi (Smarta)');
    } else if (ekaSr && dashSr) {
      decide('Viddha_Ekadashi', null, 'Today_With_Vedha',
          'DECISION: Viddha Ekadashi (Dashami at sunrise, Smarta still observes)');
    } else if (!ekaSr) {
      decide('Ekadashi_Next_Day', null, 'Tomorrow',
          'DECISION: Ekadashi not at sunrise today -> Observe tomorrow');
    } else {
      decide('Shuddha_Ekadashi', null, 'Today',
          'DECISION: Default Shuddha (Smarta)');
    }
  }
  return r;
}

/// Sankranti Punya Kaal window (KalaNirnayaEngine.calculate_punya_kaal).
Map<String, Object?> dharmaSindhuPunyaKaal(
  String sankrantiName,
  double sankrantiJd,
  double sunriseJd,
  double sunsetJd,
) {
  final config = KalaNirnayaEngine.sankrantiPunyaKaal[sankrantiName];
  if (config == null) return {'error': 'Unknown Sankranti: $sankrantiName'};
  const ghati = 24.0;
  final jdBefore = ((config['before']! as num) * ghati) / 1440.0;
  final jdAfter = ((config['after']! as num) * ghati) / 1440.0;
  var start = sankrantiJd - jdBefore;
  var end = sankrantiJd + jdAfter;
  final isDay = sankrantiJd >= sunriseJd && sankrantiJd <= sunsetJd;
  if (!isDay) {
    start = sankrantiJd - jdBefore;
    end = sankrantiJd < sunriseJd
        ? sunriseJd + jdAfter
        : (sunriseJd + 1.0) + jdAfter;
  }
  final minutes = (end - start) * 1440.0;
  final g = minutes ~/ ghati;
  return {
    'sankranti_name': sankrantiName,
    'sankranti_jd': sankrantiJd,
    'punya_kaal_type': config['type'],
    'punya_kaal_start_jd': start,
    'punya_kaal_end_jd': end,
    'duration_ghatikas': minutes / ghati,
    'duration_minutes': minutes,
    'is_daytime_sankranti': isDay,
    'ghati_pala_duration': {
      'ghati': g,
      'pala': (minutes - (g * ghati)) * (60.0 / 24.0),
      'total_minutes': minutes,
    },
  };
}
