/// Port of `astrology/panchanga/vrata/ekadashi_parana_calculator.py`.
library;

import '../../astronomy/interval_tracker.dart';
import '../../astronomy/sun_service.dart';
import '../../astronomy/transit.dart';
import '../../core/core.dart' show formatDateTime;
import '../../core/py_compat.dart';
import '../kala_nirnaya.dart';

final RegExp _letter = RegExp(r'\p{L}', unicode: true);

/// Ekadashi Parana Calculator - Handles fasting observance logic.
/// Ported from current panchang-core.
class EkadashiParanaCalculator {
  EkadashiParanaCalculator(this.transitEngine, this.sunService)
      : intervalTracker = IntervalTracker(transitEngine, sunService);

  final TransitEngine transitEngine;
  final SunService sunService;
  final IntervalTracker intervalTracker;

  static const Map<String, List<int>> nirnayParanaRestrictedNakshatraPadas = {
    'Anuradha': [1],
    'Shravana': [2, 3],
    'Revati': [4],
  };

  Map<String, Object?>? buildEkadashiObservance(
    int tithiNumber,
    double tithiStartJd,
    double tithiEndJd,
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd,
    String tz,
    double lat,
    double lon, {
    double? previousSunriseJd,
    String? monthAmanta,
    String? paksha,
  }) {
    final phaseTithi = pyIntMod(tithiNumber - 1, 15) + 1;
    if (phaseTithi != 11 && phaseTithi != 12) {
      return null;
    }

    double? dvadashiEndJd;
    double? thirdSunriseJd;
    double? dashamiStartJd;
    bool? followingPakshaEndVriddhi;
    if (phaseTithi == 11) {
      final dashamiStartAngle = (tithiNumber - 2) * 12.0;
      dashamiStartJd = transitEngine.findAngleCrossing(
        tithiStartJd - 1.2,
        dashamiStartAngle,
        1,
        transitEngine.getMoonSunAngle,
      );
      final dvadashiEndAngle = (tithiNumber + 1) * 12.0;
      dvadashiEndJd = transitEngine.findAngleCrossing(
        tithiEndJd + 0.000001,
        dvadashiEndAngle,
        1,
        transitEngine.getMoonSunAngle,
      );
      thirdSunriseJd =
          _calculateSunriseForJdDate(nextSunriseJd + 1.0, tz, lat, lon);
      followingPakshaEndVriddhi = _followingPakshaEndTithiHasVriddhi(
        tithiNumber,
        tithiEndJd,
        sunriseJd,
        tz,
        lat,
        lon,
      );
    }

    final kalaEngine = KalaNirnayaEngine(lat, lon);
    final report = kalaEngine.generateKalaNirnayaReport(
      tithiNumber,
      tithiStartJd,
      tithiEndJd,
      tithiStartJd,
      sunriseJd,
      sunsetJd,
      nextSunriseJd,
      previousSunriseJd: previousSunriseJd,
      dvadashiEndJd: dvadashiEndJd,
      thirdSunriseJd: thirdSunriseJd,
      dashamiStartJd: dashamiStartJd,
      followingPakshaEndVriddhi: followingPakshaEndVriddhi,
    );

    final payload = <String, Object?>{
      'phase_tithi_number': phaseTithi,
      'phase_tithi_name': phaseTithi == 11 ? 'Ekadashi' : 'Dwadashi',
      'phase_tithi_name_key': phaseTithi == 11 ? 'Ekadashi' : 'Dwadashi',
      'viddha_tithi_analysis': report['viddha_tithi_analysis'],
      'ekadashi_smarta': report['ekadashi_smarta'],
      'ekadashi_vaishnava': report['ekadashi_vaishnava'],
    };

    if (phaseTithi == 11) {
      final paranaDaySunsetJd =
          _calculateSunsetForJdDate(nextSunriseJd, tz, lat, lon);
      payload['parana'] = buildParanaPayload(
        tithiEndJd,
        dvadashiEndJd!,
        nextSunriseJd,
        tz,
        true,
        monthAmanta: monthAmanta,
        paksha: paksha,
        paranaDaySunsetJd: paranaDaySunsetJd,
      );
    } else {
      payload['parana'] = buildParanaPayload(
        tithiStartJd,
        tithiEndJd,
        sunriseJd,
        tz,
        false,
        monthAmanta: monthAmanta,
        paksha: paksha,
        paranaDaySunsetJd: sunsetJd,
      );
    }

    return _localizeEkadashiObservancePayload(payload);
  }

  Map<String, Object?> buildParanaPayload(
    double dvadashiStartJd,
    double dvadashiEndJd,
    double sunriseJd,
    String tz,
    bool startsTomorrow, {
    String? monthAmanta,
    String? paksha,
    double? paranaDaySunsetJd,
  }) {
    final hariVasaraEndJd =
        dvadashiStartJd + ((dvadashiEndJd - dvadashiStartJd) / 4.0);
    final rawParanaStartJd = pyMax(sunriseJd, hariVasaraEndJd);
    final dayDurationJd =
        paranaDaySunsetJd != null && paranaDaySunsetJd > sunriseJd
            ? paranaDaySunsetJd - sunriseJd
            : 0.5;
    final dynamicGhatiMinutes = (dayDurationJd * 1440.0) / 30.0;
    final dvadashiDurationGhatikas = dynamicGhatiMinutes > 0.0
        ? ((dvadashiEndJd - dvadashiStartJd) * 1440.0) / dynamicGhatiMinutes
        : 0.0;
    final shortDvadashiRule =
        _shortDvadashiRule(dvadashiDurationGhatikas, sunriseJd, dvadashiEndJd);
    var restrictedWindows = _collectParanaRestrictedWindows(
      rawParanaStartJd,
      dvadashiEndJd,
      tz,
      monthAmanta,
      paksha,
    );
    final daytimePreferenceRule = _buildDaytimePreferenceRule(
      sunriseJd,
      dvadashiEndJd,
      rawParanaStartJd,
      dvadashiEndJd,
      dayDurationJd,
    );
    final List<Map<String, Object?>> allowedWindows;
    (restrictedWindows, allowedWindows) = _resolveParanaWindows(
      rawParanaStartJd,
      dvadashiEndJd,
      restrictedWindows,
      daytimePreferenceRule['preferred_end_jd'] as double?,
      tz,
    );
    final paranaBasis = _classifyParanaBasis(
      _activeRestrictedNakshatraPadas(monthAmanta, paksha),
      restrictedWindows,
    );
    final preferredWindows = _applyPreferredWindowCap(
      allowedWindows,
      daytimePreferenceRule['preferred_end_jd'] as double?,
      tz,
    );
    final firstAllowed = allowedWindows.isNotEmpty ? allowedWindows[0] : null;
    final lastAllowed = allowedWindows.isNotEmpty ? allowedWindows.last : null;
    final firstPreferred =
        preferredWindows.isNotEmpty ? preferredWindows[0] : null;
    final lastPreferred =
        preferredWindows.isNotEmpty ? preferredWindows.last : null;

    return {
      'hari_vasara_start': _formatDt(dvadashiStartJd, tz),
      'hari_vasara_end': _formatDt(hariVasaraEndJd, tz),
      'hari_vasara_start_jd': dvadashiStartJd,
      'hari_vasara_end_jd': hariVasaraEndJd,
      'hari_vasara_classification_key': paranaBasis['basis_key'],
      'hari_vasara_classification': paranaBasis['basis_label'],
      'has_nakshatra_restrictions': paranaBasis['has_nakshatra_restrictions'],
      'parana_day': startsTomorrow ? 'Next Day' : 'Today',
      'parana_day_key': startsTomorrow ? 'next_day' : 'today',
      'parana_available': allowedWindows.isNotEmpty,
      'parana_start': firstAllowed != null
          ? _formatDt(firstAllowed['start_jd']! as double, tz)
          : null,
      'parana_end': lastAllowed != null
          ? _formatDt(lastAllowed['end_jd']! as double, tz)
          : null,
      'parana_start_jd': firstAllowed?['start_jd'],
      'parana_end_jd': lastAllowed?['end_jd'],
      'raw_parana_start_jd': rawParanaStartJd,
      'raw_parana_end_jd': dvadashiEndJd,
      'dvadashi_duration_ghatikas': dvadashiDurationGhatikas,
      'dynamic_ghati_minutes': dynamicGhatiMinutes,
      'ghati_basis': 'dynamic_dinamana_30_ghati_day',
      'parana_day_dinamana_minutes': dayDurationJd * 1440.0,
      'short_dvadashi_rule': shortDvadashiRule,
      'symbolic_water_parana_allowed':
          shortDvadashiRule['symbolic_water_parana_allowed'],
      'daytime_preference_rule': daytimePreferenceRule,
      'preferred_parana_start': firstPreferred != null
          ? _formatDt(firstPreferred['start_jd']! as double, tz)
          : null,
      'preferred_parana_end': lastPreferred != null
          ? _formatDt(lastPreferred['end_jd']! as double, tz)
          : null,
      'preferred_parana_start_jd': firstPreferred?['start_jd'],
      'preferred_parana_end_jd': lastPreferred?['end_jd'],
      'nirnay_restricted_nakshatra_padas': nirnayParanaRestrictedNakshatraPadas,
      'nirnay_restricted_nakshatra_scope':
          _restrictedNakshatraScope(monthAmanta, paksha),
      'restricted_windows': restrictedWindows,
      'parana_windows': allowedWindows,
      'preferred_parana_windows': preferredWindows,
    };
  }

  List<Map<String, Object?>> _collectParanaRestrictedWindows(
    double startJd,
    double endJd,
    String tz,
    String? monthAmanta,
    String? paksha,
  ) {
    if (endJd <= startJd) {
      return [];
    }

    final active = _activeRestrictedNakshatraPadas(monthAmanta, paksha);
    if (active.isEmpty) {
      return [];
    }

    final blocked = <Map<String, Object?>>[];
    for (final interval
        in intervalTracker.collectNakshatraPadaIntervals(startJd, endJd)) {
      final nakshatra = pyTruthy(interval['nakshatra'])
          ? pyStrOf(interval['nakshatra']!)
          : '';
      final pada = pyTruthy(interval['pada']) ? interval['pada']! as int : 0;
      if (!(active[nakshatra] ?? const <int>[]).contains(pada)) {
        continue;
      }
      final restrictedStartJd =
          pyMax(startJd, pyMapGet(interval, 'start_jd') as double);
      final restrictedEndJd =
          pyMin(endJd, pyMapGet(interval, 'end_jd') as double);
      if (restrictedEndJd <= restrictedStartJd) {
        continue;
      }
      blocked.add({
        'nakshatra': nakshatra,
        'pada': pada,
        'start_jd': restrictedStartJd,
        'end_jd': restrictedEndJd,
        'start': _formatDt(restrictedStartJd, tz),
        'end': _formatDt(restrictedEndJd, tz),
      });
    }
    return blocked;
  }

  List<Map<String, Object?>> _filterRestrictedWindowsAtParanaStart(
    double paranaStartJd,
    List<Map<String, Object?>> restrictedWindows,
  ) {
    for (final window in restrictedWindows) {
      if (pyFloatOf(pyMapGet(window, 'start_jd')) <= paranaStartJd &&
          pyFloatOf(pyMapGet(window, 'end_jd')) > paranaStartJd) {
        return [window];
      }
    }
    return [];
  }

  (List<Map<String, Object?>>, List<Map<String, Object?>>)
      _resolveParanaWindows(
    double rawParanaStartJd,
    double rawParanaEndJd,
    List<Map<String, Object?>> restrictedWindows,
    double? preferredEndJd,
    String tz,
  ) {
    var activeWindows = _filterRestrictedWindowsAtParanaStart(
      rawParanaStartJd,
      restrictedWindows,
    );
    var windowStartJd = rawParanaStartJd;
    if (activeWindows.isNotEmpty) {
      windowStartJd = pyMax(
        windowStartJd,
        pyFloatOf(pyMapGet(activeWindows[0], 'end_jd')),
      );
    }

    var windowEndJd = preferredEndJd != null
        ? pyMin(rawParanaEndJd, preferredEndJd)
        : rawParanaEndJd;

    if (windowStartJd >= windowEndJd) {
      if (windowStartJd < rawParanaEndJd) {
        windowEndJd = rawParanaEndJd;
      } else {
        windowStartJd = rawParanaStartJd;
        windowEndJd = rawParanaEndJd;
        activeWindows = [];
      }
    }

    final allowedWindows = windowEndJd > windowStartJd
        ? [_buildParanaWindow(windowStartJd, windowEndJd, tz)]
        : <Map<String, Object?>>[];
    return (activeWindows, allowedWindows);
  }

  Map<String, List<int>> _activeRestrictedNakshatraPadas(
    String? monthAmanta,
    String? paksha,
  ) {
    if (monthAmanta == null || paksha == null) {
      return nirnayParanaRestrictedNakshatraPadas;
    }
    if (paksha != 'Shukla') {
      return {};
    }

    final normalized = _normalizeMonthName(monthAmanta);
    if (normalized == 'ashadha') {
      return {
        'Anuradha': [1],
      };
    }
    if (normalized == 'bhadrapada' || normalized == 'bhadarva') {
      return {
        'Shravana': [2, 3],
      };
    }
    if (normalized == 'kartika' || normalized == 'kartik') {
      return {
        'Revati': [4],
      };
    }
    return {};
  }

  Map<String, Object?> _restrictedNakshatraScope(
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

  Map<String, Object?> _classifyParanaBasis(
    Map<String, List<int>> activeRestrictions,
    List<Map<String, Object?>> restrictedWindows,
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

  Map<String, Object?> _shortDvadashiRule(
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

  Map<String, Object?> _buildDaytimePreferenceRule(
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

  (PyDateTime, PyDateTime) _sunriseSunsetForJdDate(
    double jd,
    String tz,
    double lat,
    double lon,
  ) {
    final date = sunService.jdToDatetimePublic(jd, tz);
    return sunService.getSunriseSunset({
      'year': date.year,
      'month': date.month,
      'day': date.day,
      'hour': 12,
      'minute': 0,
      'second': 0,
      'latitude': lat,
      'longitude': lon,
      'timezone': tz,
      'elevation': 0.0,
    });
  }

  double _calculateSunsetForJdDate(
    double jd,
    String tz,
    double lat,
    double lon,
  ) {
    final (_, sunset) = _sunriseSunsetForJdDate(jd, tz, lat, lon);
    return sunService.toJulianDay(sunset);
  }

  double _calculateSunriseForJdDate(
    double jd,
    String tz,
    double lat,
    double lon,
  ) {
    final (sunrise, _) = _sunriseSunsetForJdDate(jd, tz, lat, lon);
    return sunService.toJulianDay(sunrise);
  }

  bool _followingPakshaEndTithiHasVriddhi(
    int ekadashiTithiNumber,
    double searchFromJd,
    double sunriseJd,
    String tz,
    double lat,
    double lon,
  ) {
    final pakshaEndTithiNumber = ekadashiTithiNumber <= 15 ? 15 : 30;
    final pakshaEndStartAngle = (pakshaEndTithiNumber - 1) * 12.0;
    final pakshaEndEndAngle = pakshaEndTithiNumber * 12.0;

    final pakshaEndStartJd = transitEngine.findAngleCrossing(
      searchFromJd + 0.000001,
      pakshaEndStartAngle,
      1,
      transitEngine.getMoonSunAngle,
    );
    final pakshaEndEndJd = transitEngine.findAngleCrossing(
      pakshaEndStartJd + 0.000001,
      pakshaEndEndAngle,
      1,
      transitEngine.getMoonSunAngle,
    );

    var sunrisesInPakshaEnd = 0;
    for (var dayOffset = 1; dayOffset < 8; dayOffset++) {
      final futureSunriseJd =
          _calculateSunriseForJdDate(sunriseJd + dayOffset, tz, lat, lon);
      if (pakshaEndStartJd <= futureSunriseJd &&
          futureSunriseJd < pakshaEndEndJd) {
        sunrisesInPakshaEnd += 1;
      }
    }

    return sunrisesInPakshaEnd >= 2;
  }

  String _normalizeMonthName(String month) {
    final clean = StringBuffer();
    for (final char in pyStrip(month).runes) {
      if (char == 0x28 || char == 0x29) {
        continue;
      }
      clean.writeCharCode(char);
    }
    final normalized = clean
        .toString()
        .replaceAll('Ā', 'A')
        .replaceAll('ā', 'a')
        .replaceAll('Ś', 'Sh')
        .replaceAll('ś', 'sh')
        .replaceAll('Ṣ', 'Sh')
        .replaceAll('ṣ', 'sh');
    final letters = StringBuffer();
    for (final ch in normalized.runes) {
      final s = String.fromCharCode(ch);
      if (_letter.hasMatch(s)) {
        letters.write(s);
      }
    }
    final normalizedMonth = letters.toString().toLowerCase();
    return const {
          'ashwin': 'ashvina',
          'ashwina': 'ashvina',
        }[normalizedMonth] ??
        normalizedMonth;
  }

  /// Python `_subtract_restricted_windows` (not called inside the module).
  List<Map<String, Object?>> subtractRestrictedWindows(
    double startJd,
    double endJd,
    List<Map<String, Object?>> restrictedWindows,
    String tz,
  ) {
    if (endJd <= startJd) {
      return [];
    }
    final allowed = <Map<String, Object?>>[];
    var cursor = startJd;
    for (final window in restrictedWindows) {
      final blockedStart =
          pyMax(startJd, pyFloatOf(pyMapGet(window, 'start_jd')));
      final blockedEnd = pyMin(endJd, pyFloatOf(pyMapGet(window, 'end_jd')));
      if (blockedStart > cursor) {
        allowed.add(_buildParanaWindow(cursor, blockedStart, tz));
      }
      cursor = pyMax(cursor, blockedEnd);
    }
    if (cursor < endJd) {
      allowed.add(_buildParanaWindow(cursor, endJd, tz));
    }
    return allowed;
  }

  Map<String, Object?> _buildParanaWindow(
    double startJd,
    double endJd,
    String tz,
  ) =>
      {
        'start_jd': startJd,
        'end_jd': endJd,
        'start': _formatDt(startJd, tz),
        'end': _formatDt(endJd, tz),
      };

  List<Map<String, Object?>> _applyPreferredWindowCap(
    List<Map<String, Object?>> allowedWindows,
    double? preferredEndJd,
    String tz,
  ) {
    if (preferredEndJd == null) {
      return [];
    }
    final preferred = <Map<String, Object?>>[];
    for (final window in allowedWindows) {
      final startJd = pyFloatOf(pyMapGet(window, 'start_jd'));
      final endJd =
          pyMin(pyFloatOf(pyMapGet(window, 'end_jd')), preferredEndJd);
      if (endJd <= startJd) {
        continue;
      }
      preferred.add(_buildParanaWindow(startJd, endJd, tz));
    }
    return preferred;
  }

  Map<String, Object?> _localizeEkadashiObservancePayload(
    Map<String, Object?> payload,
  ) {
    final analysis = payload['viddha_tithi_analysis'];
    if (analysis is Map<String, Object?>) {
      analysis['status_label'] = analysis['status'];
      analysis['tithi_name_label'] = analysis['tithi_name'];
    }

    for (final key in const ['ekadashi_smarta', 'ekadashi_vaishnava']) {
      final record = payload[key];
      if (record is! Map<String, Object?>) {
        continue;
      }
      record['tradition_label'] = record['tradition'];
      record['status_label'] = record['status'];
      record['fasting_day_label'] = record['fasting_day'];
    }

    final parana = payload['parana'];
    if (parana is Map<String, Object?>) {
      parana['hari_vasara_classification_label'] =
          parana['hari_vasara_classification'];
      final daytimeRule = parana['daytime_preference_rule'];
      if (daytimeRule is Map<String, Object?>) {
        daytimeRule['rule_label'] = daytimeRule['rule_key'];
      }
    }
    return payload;
  }

  String _formatDt(double jd, String tz) =>
      formatDateTime(sunService.jdToDatetimePublic(jd, tz));
}
