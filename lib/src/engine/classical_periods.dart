import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';

class ClassicalPeriodsEngine {
  ClassicalPeriodsEngine(this.jme);
  final JmeEph jme;

  static const double ghatiInMinutes = 24;
  static const double pradoshaGhatikas = 6;

  static const List<String> _dayMuhurtaNames = [
    'Rudra',
    'Ahi',
    'Mitra',
    'Pitri',
    'Vasu',
    'Udaka',
    'Vishvedeva',
    'Vidhatr',
    'Brahma',
    'Indra',
    'Indragni',
    'Nirriti',
    'Toyapa',
    'Aryaman',
    'Bhaga',
  ];

  static const List<String> _nightMuhurtaNames = [
    'Isha',
    'Ajapada',
    'Ahirbudhnya',
    'Pusha',
    'Ashvini',
    'Yama',
    'Vahni',
    'Dhatr',
    'Chandra',
    'Aditi',
    'Ijya',
    'Vishnu',
    'Arka',
    'Tvashtr',
    'Vayu',
  ];

  static const Map<int, String> _muhurtaBaseQuality = {
    0: 'Inauspicious',
    1: 'Inauspicious',
    2: 'Auspicious',
    3: 'Inauspicious',
    4: 'Auspicious',
    5: 'Auspicious',
    6: 'Auspicious',
    7: 'Auspicious',
    8: 'Auspicious',
    9: 'Auspicious',
    10: 'Inauspicious',
    11: 'Inauspicious',
    12: 'Auspicious',
    13: 'Auspicious',
    14: 'Inauspicious',
    15: 'Inauspicious',
    16: 'Inauspicious',
    17: 'Auspicious',
    18: 'Auspicious',
    19: 'Auspicious',
    20: 'Inauspicious',
    21: 'Inauspicious',
    22: 'Auspicious',
    23: 'Auspicious',
    24: 'Auspicious',
    25: 'Auspicious',
    26: 'Auspicious',
    27: 'Auspicious',
    28: 'Auspicious',
    29: 'Auspicious',
  };

  static const List<List<int>> _weekdayDurMuhurtaIndexes = [
    [13],
    [11, 8],
    [3, 21],
    [7],
    [11, 5],
    [8, 3],
    [1, 15],
  ];

  DateTime _jdToLocal(double jd) => jme.jdToUtcDateTime(jd).toLocal();

  String _time(double jd) => OutputFormatter.formatJdTime(jme, jd);

  String _iso(double jd) => OutputFormatter.formatJdIso(jme, jd);

  double _seconds(double startJd, double endJd) => (endJd - startJd) * 86400.0;

  // --- Daily Periods Calculator ---

  Map<String, dynamic> calculateAbhijitMuhurta(
      double sunriseJd, double sunsetJd) {
    final dayDuration = sunsetJd - sunriseJd;
    final muhurtaDuration = dayDuration / 15.0;

    final startJd = sunriseJd + (7 * muhurtaDuration);
    final endJd = startJd + muhurtaDuration;
    final midpointJd = sunriseJd + (dayDuration / 2.0);

    return {
      'name': 'Abhijit Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
      'abhijit_start': _time(startJd),
      'abhijit_end': _time(endJd),
      'abhijit_start_iso': _iso(startJd),
      'abhijit_end_iso': _iso(endJd),
      'daylight_midpoint': _time(midpointJd),
      'daylight_midpoint_iso': _iso(midpointJd),
      'muhurta_number': '8th of 15 (Abhijit)',
      'muhurta_duration_minutes': muhurtaDuration * 1440.0,
      'midpoint_jd': midpointJd,
    };
  }

  Map<String, dynamic> calculateBrahmaMuhurta(
      double previousSunsetJd, double sunriseJd) {
    final nightDuration = sunriseJd - previousSunsetJd;
    final muhurtaDuration = nightDuration / 15.0;

    final startJd = sunriseJd - (2.0 * muhurtaDuration);
    final endJd = sunriseJd - (1.0 * muhurtaDuration);
    // Same integer-second fixed convention as panchang-core:
    // two 48-minute muhurtas, then one, counted back from sunrise.
    const fixedMuhurtaSeconds = 48.0 * 60.0;
    final fixedStartJd = sunriseJd - (fixedMuhurtaSeconds * 2.0) / 86400.0;
    final fixedEndJd = sunriseJd - fixedMuhurtaSeconds / 86400.0;

    return {
      'name': 'Brahma Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
      'brahma_muhurta_start': _time(startJd),
      'brahma_muhurta_end': _time(endJd),
      'brahma_muhurta_start_iso': _iso(startJd),
      'brahma_muhurta_end_iso': _iso(endJd),
      'duration_minutes': muhurtaDuration * 1440.0,
      'duration_seconds': muhurtaDuration * 86400.0,
      'night_duration_seconds': nightDuration * 86400.0,
      'calculation_convention': 'dynamic_night_muhurta',
      'calculation_convention_label':
          'Dynamic night Muhurta convention (location-based)',
      'fixed_48_minute_convention': {
        'calculation_convention': 'fixed_48_minute_muhurta',
        'calculation_convention_label': 'Fixed 48-minute Muhurta convention',
        'brahma_muhurta_start': _time(fixedStartJd),
        'brahma_muhurta_end': _time(fixedEndJd),
        'brahma_muhurta_start_iso': _iso(fixedStartJd),
        'brahma_muhurta_end_iso': _iso(fixedEndJd),
        'start_jd': fixedStartJd,
        'end_jd': fixedEndJd,
        'start': _jdToLocal(fixedStartJd),
        'end': _jdToLocal(fixedEndJd),
        'duration_minutes': 48,
        'duration_seconds': fixedMuhurtaSeconds,
      },
    };
  }

  Map<String, dynamic> calculateNishitaMuhurta(
      double sunsetJd, double nextSunriseJd) {
    final nightDuration = nextSunriseJd - sunsetJd;
    final muhurtaDuration = nightDuration / 15.0;

    final startJd = sunsetJd + (7 * muhurtaDuration);
    final endJd = startJd + muhurtaDuration;

    return {
      'name': 'Nishita Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
      'nishita_start': _time(startJd),
      'nishita_end': _time(endJd),
      'nishita_start_iso': _iso(startJd),
      'nishita_end_iso': _iso(endJd),
      'muhurta_number': '8th of 15 (Nishita)',
      'muhurta_duration_minutes': muhurtaDuration * 1440.0,
    };
  }

  Map<String, dynamic> calculateVijayaMuhurta(
      double sunriseJd, double sunsetJd) {
    final dayDuration = sunsetJd - sunriseJd;
    final muhurtaDuration = dayDuration / 15.0;

    final startJd = sunriseJd + (10 * muhurtaDuration);
    final endJd = startJd + muhurtaDuration;

    return {
      'name': 'Vijaya Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
      'vijaya_start': _time(startJd),
      'vijaya_end': _time(endJd),
      'vijaya_start_iso': _iso(startJd),
      'vijaya_end_iso': _iso(endJd),
      'muhurta_number': '11th of 15 (Vijaya)',
      'muhurta_duration_minutes': muhurtaDuration * 1440.0,
    };
  }

  Map<String, dynamic> calculateGodhuliMuhurta(
      double sunsetJd, double nextSunriseJd) {
    final nightDuration = nextSunriseJd - sunsetJd;
    final duration = nightDuration / 30.0;

    final startJd = sunsetJd;
    final endJd = startJd + duration;

    return {
      'name': 'Godhuli Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
      'godhuli_start': _time(startJd),
      'godhuli_end': _time(endJd),
      'godhuli_start_iso': _iso(startJd),
      'godhuli_end_iso': _iso(endJd),
      'duration_minutes': duration * 1440.0,
    };
  }

  Map<String, dynamic> calculatePradoshaKaal(
      double sunsetJd, double nextSunriseJd, int tithiIndex) {
    // panchang-core marks the window auspicious only for absolute tithi 13
    // (Shukla Trayodashi). Krishna Trayodashi is 28 and stays inauspicious.
    final isTrayodashi = tithiIndex == 13;
    final nightDurationJd = nextSunriseJd - sunsetJd;
    final nightMuhurtaJd = nightDurationJd > 0 ? nightDurationJd / 15.0 : 0.0;
    final durationJd = 3.0 * nightMuhurtaJd;

    final startJd = sunsetJd;
    final endJd = startJd + durationJd;

    return {
      'name': 'Pradosha Kaal',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
      'pradosha_start': _time(startJd),
      'pradosha_end': _time(endJd),
      'pradosha_start_iso': _iso(startJd),
      'pradosha_end_iso': _iso(endJd),
      'duration_seconds': durationJd * 86400.0,
      'duration_minutes': durationJd * 1440.0,
      'duration_muhurtas': 3.0,
      'night_muhurta_seconds': nightMuhurtaJd * 86400.0,
      'night_duration_seconds': nightDurationJd * 86400.0,
      'calculation_basis': 'dynamic_ratrimana_3_muhurta_from_local_sunset',
      'is_auspicious': isTrayodashi,
    };
  }

  // --- Inauspicious Periods Calculator ---

  List<Map<String, dynamic>> calculateBadTimes(
      double sunriseJd, double sunsetJd, int weekday) {
    final dayDuration = sunsetJd - sunriseJd;
    final partJd = dayDuration / 8.0;

    // 0 = Sunday, 1 = Monday, ..., 6 = Saturday
    final rahuParts = <int>[8, 2, 7, 5, 6, 4, 3];
    final gulikaParts = <int>[7, 6, 5, 4, 3, 2, 1];
    final yamaParts = <int>[5, 4, 3, 2, 1, 7, 6];

    Map<String, dynamic> getTime(String name, int pIdx) {
      final startJd = sunriseJd + ((pIdx - 1) * partJd);
      final endJd = startJd + partJd;
      return {
        'name': name,
        'start_jd': startJd,
        'end_jd': endJd,
        'start': _jdToLocal(startJd),
        'end': _jdToLocal(endJd),
        'start_iso': _iso(startJd),
        'end_iso': _iso(endJd),
        'duration_minutes': partJd * 1440.0,
        'duration_seconds': _seconds(startJd, endJd),
      };
    }

    return [
      getTime('Rahu Kaal', rahuParts[weekday]),
      getTime('Gulika Kaal', gulikaParts[weekday]),
      getTime('Yamaganda', yamaParts[weekday]),
    ];
  }

  // Nakshatra offsets for Amrita Kaal and Varjyam (4 ghatis each, offsets in ghatis 0-60 of nakshatra)
  // Source: classical tradition as implemented in panchang-core
  static const List<Map<String, dynamic>> _nakshatraAmritaVarjyam = [
    {
      'name': 'Ashwini',
      'amrita': [42],
      'varjyam': [50]
    },
    {
      'name': 'Bharani',
      'amrita': [48],
      'varjyam': [24]
    },
    {
      'name': 'Krittika',
      'amrita': [54],
      'varjyam': [30]
    },
    {
      'name': 'Rohini',
      'amrita': [52],
      'varjyam': [40]
    },
    {
      'name': 'Mrigashirsha',
      'amrita': [38],
      'varjyam': [14]
    },
    {
      'name': 'Ardra',
      'amrita': [35],
      'varjyam': [21]
    },
    {
      'name': 'Punarvasu',
      'amrita': [54],
      'varjyam': [30]
    },
    {
      'name': 'Pushya',
      'amrita': [44],
      'varjyam': [20]
    },
    {
      'name': 'Ashlesha',
      'amrita': [56],
      'varjyam': [32]
    },
    {
      'name': 'Magha',
      'amrita': [54],
      'varjyam': [30]
    },
    {
      'name': 'Purva Phalguni',
      'amrita': [44],
      'varjyam': [20]
    },
    {
      'name': 'Uttara Phalguni',
      'amrita': [42],
      'varjyam': [18]
    },
    {
      'name': 'Hasta',
      'amrita': [45],
      'varjyam': [21]
    },
    {
      'name': 'Chitra',
      'amrita': [44],
      'varjyam': [20]
    },
    {
      'name': 'Swati',
      'amrita': [38],
      'varjyam': [14]
    },
    {
      'name': 'Vishakha',
      'amrita': [38],
      'varjyam': [14]
    },
    {
      'name': 'Anuradha',
      'amrita': [34],
      'varjyam': [10]
    },
    {
      'name': 'Jyeshtha',
      'amrita': [38],
      'varjyam': [14]
    },
    {
      'name': 'Mula',
      'amrita': [44],
      'varjyam': [20, 56]
    },
    {
      'name': 'Purva Ashadha',
      'amrita': [48],
      'varjyam': [24]
    },
    {
      'name': 'Uttara Ashadha',
      'amrita': [44],
      'varjyam': [20]
    },
    {
      'name': 'Shravana',
      'amrita': [34],
      'varjyam': [10]
    },
    {
      'name': 'Dhanishta',
      'amrita': [34],
      'varjyam': [10]
    },
    {
      'name': 'Shatabhisha',
      'amrita': [42],
      'varjyam': [18]
    },
    {
      'name': 'Purva Bhadrapada',
      'amrita': [40],
      'varjyam': [16]
    },
    {
      'name': 'Uttara Bhadrapada',
      'amrita': [48],
      'varjyam': [24]
    },
    {
      'name': 'Revati',
      'amrita': [54],
      'varjyam': [30]
    },
  ];

  List<Map<String, dynamic>> calculateVarjyamAmritaWindows({
    required List<Map<String, dynamic>> nakshatraWindows,
    required double scopeStartJd,
    required double scopeEndJd,
  }) {
    final res = <Map<String, dynamic>>[];

    void addWindow(
      String type,
      int idx,
      double nakshatraStartJd,
      double nakshatraEndJd,
      List<num> offsets,
    ) {
      if (nakshatraEndJd <= nakshatraStartJd) return;
      final config = _nakshatraAmritaVarjyam[idx];
      final nakDuration = nakshatraEndJd - nakshatraStartJd;

      for (final off in offsets) {
        final offD = off.toDouble();
        final endGhati = offD + 4.0;
        if (offD < 0 || endGhati > 60) {
          throw ArgumentError.value(off, 'offset',
              'Nakshatra period must lie within the 60 ghatis of its Nakshatra');
        }
        final wStart = nakshatraStartJd + (nakDuration * offD / 60.0);
        final wEnd = endGhati == 60
            ? nakshatraEndJd
            : nakshatraStartJd + (nakDuration * endGhati / 60.0);
        if (wStart >= scopeEndJd || wEnd <= scopeStartJd) {
          continue;
        }

        final visibleStart = wStart > scopeStartJd ? wStart : scopeStartJd;
        final visibleEnd = wEnd < scopeEndJd ? wEnd : scopeEndJd;
        final prefix = type == 'varjyam' ? 'varjyam' : 'amrita_kaal';

        res.add({
          'name':
              type == 'varjyam' ? 'Varjyam (Nakshatra Tyajya)' : 'Amrita Kaal',
          'type': type,
          'nakshatra_index': idx,
          'nakshatra_name': config['name'],
          'start_jd': wStart,
          'end_jd': wEnd,
          'start': _jdToLocal(wStart),
          'end': _jdToLocal(wEnd),
          'start_iso': _iso(visibleStart),
          'end_iso': _iso(visibleEnd),
          '${prefix}_start': _time(wStart),
          '${prefix}_end': _time(wEnd),
          '${prefix}_start_iso': _iso(wStart),
          '${prefix}_end_iso': _iso(wEnd),
          'window_start_jd': wStart,
          'window_end_jd': wEnd,
          'window_start_iso': _iso(wStart),
          'window_end_iso': _iso(wEnd),
          'visible_start_jd': visibleStart,
          'visible_end_jd': visibleEnd,
          'visible_start_iso': _iso(visibleStart),
          'visible_end_iso': _iso(visibleEnd),
          'duration_minutes': (wEnd - wStart) * 1440.0,
          'duration_seconds_raw': _seconds(wStart, wEnd),
          'duration_ghati': 4.0,
          'offset_ghati': offD,
          'is_auspicious': (type == 'amrita_kaal'),
          'is_partial_start': visibleStart > wStart,
          'is_partial_end': visibleEnd < wEnd,
        });
      }
    }

    for (final window in nakshatraWindows) {
      final rawIndex = window['index'] as int? ?? -1;
      final idx = ((rawIndex % 27) + 27) % 27;
      if (idx < 0 || idx >= _nakshatraAmritaVarjyam.length) continue;
      final config = _nakshatraAmritaVarjyam[idx];
      final startJd = (window['start_jd'] as num?)?.toDouble();
      final endJd = (window['end_jd'] as num?)?.toDouble();
      if (startJd == null || endJd == null) continue;

      addWindow('amrita_kaal', idx, startJd, endJd,
          (config['amrita'] as List).cast<num>());
      addWindow('varjyam', idx, startJd, endJd,
          (config['varjyam'] as List).cast<num>());
    }

    res.sort(
        (a, b) => (a['start_jd'] as double).compareTo(b['start_jd'] as double));
    return res;
  }

  List<Map<String, dynamic>> calculateMuhurtaTable(
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd,
  ) {
    final rows = <Map<String, dynamic>>[];
    final dayDuration = (sunsetJd - sunriseJd) / 15.0;
    final nightDuration = (nextSunriseJd - sunsetJd) / 15.0;

    for (var i = 0; i < 15; i++) {
      final startJd = sunriseJd + (i * dayDuration);
      final endJd = startJd + dayDuration;
      final index = i;
      final quality = _muhurtaBaseQuality[index] ?? 'Auspicious';
      rows.add({
        'period': 'Day',
        'muhurta_number': i + 1,
        'index': index,
        'name': _dayMuhurtaNames[i],
        'quality': quality,
        'is_auspicious': quality == 'Auspicious',
        'start_jd': startJd,
        'end_jd': endJd,
        'start': _jdToLocal(startJd),
        'end': _jdToLocal(endJd),
        'start_iso': _iso(startJd),
        'end_iso': _iso(endJd),
        'duration_seconds': _seconds(startJd, endJd),
      });
    }

    for (var i = 0; i < 15; i++) {
      final startJd = sunsetJd + (i * nightDuration);
      final endJd = startJd + nightDuration;
      final index = i + 15;
      final quality = _muhurtaBaseQuality[index] ?? 'Auspicious';
      rows.add({
        'period': 'Night',
        'muhurta_number': i + 1,
        'index': index,
        'name': _nightMuhurtaNames[i],
        'quality': quality,
        'is_auspicious': quality == 'Auspicious',
        'start_jd': startJd,
        'end_jd': endJd,
        'start': _jdToLocal(startJd),
        'end': _jdToLocal(endJd),
        'start_iso': _iso(startJd),
        'end_iso': _iso(endJd),
        'duration_seconds': _seconds(startJd, endJd),
      });
    }

    return rows;
  }

  List<Map<String, dynamic>> calculateDurMuhurta(
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd,
    int weekday,
  ) {
    final badIndexes = _weekdayDurMuhurtaIndexes[weekday % 7].toSet();
    return calculateMuhurtaTable(sunriseJd, sunsetJd, nextSunriseJd)
        .where((row) => badIndexes.contains(row['index']))
        .map((row) => {
              ...row,
              'name': 'Dur Muhurta (${row['name']})',
              'is_auspicious': false,
            })
        .toList(growable: false);
  }

  Map<String, dynamic> calculateKarmakalaPayload({
    required double previousSunsetJd,
    required double sunriseJd,
    required double sunsetJd,
    required double nextSunriseJd,
    required int weekday,
    required int tithiIndex,
    required List<Map<String, dynamic>> nakshatraWindows,
  }) {
    final dayMuhurta = (sunsetJd - sunriseJd) / 15.0;
    final nightMuhurta = (nextSunriseJd - sunsetJd) / 15.0;
    Map<String, dynamic> fivefold(
      String key,
      String name,
      int divisionIndex,
      double baseJd,
      double muhurtaDurationJd,
      int elapsedMuhurtas,
      int span, {
      required String period,
    }) {
      final startJd = baseJd + (elapsedMuhurtas * muhurtaDurationJd);
      final endJd = startJd + (span * muhurtaDurationJd);
      return {
        'period': period == 'day' ? 'Day' : 'Night',
        'period_key': period,
        'name': name,
        'name_key': key,
        'division_number': divisionIndex + 1,
        'muhurta_start': elapsedMuhurtas + 1,
        'muhurta_end': elapsedMuhurtas + span,
        'muhurta_count': span,
        'start': _time(startJd),
        'end': _time(endJd),
        'start_iso': _iso(startJd),
        'end_iso': _iso(endJd),
        'start_jd': startJd,
        'end_jd': endJd,
        'duration_seconds': _seconds(startJd, endJd),
        'key': key,
        'period_type': period,
      };
    }

    List<Map<String, dynamic>> buildFivefold(
      double baseJd,
      double muhurtaDurationJd,
      String period,
      List<String> keys,
      List<String> names,
      List<int> spans,
    ) {
      var elapsed = 0;
      final rows = <Map<String, dynamic>>[];
      for (var i = 0; i < names.length; i++) {
        rows.add(fivefold(
          keys[i],
          names[i],
          i,
          baseJd,
          muhurtaDurationJd,
          elapsed,
          spans[i],
          period: period,
        ));
        elapsed += spans[i];
      }
      return rows;
    }

    final daylightFivefold = buildFivefold(
      sunriseJd,
      dayMuhurta,
      'day',
      const ['Pratah', 'Sangava', 'Madhyahna', 'Aparahna', 'Sayahna'],
      const ['Morning', 'Forenoon', 'Midday', 'Afternoon', 'Evening'],
      const [3, 3, 3, 3, 3],
    );
    final nighttimeFivefold = buildFivefold(
      sunsetJd,
      nightMuhurta,
      'night',
      const ['Pradosha', 'Ratri', 'Nishitha', 'Usha', 'Arunodaya'],
      const ['Pradosha', 'Night', 'Nishitha', 'Dawn', 'Arunodaya'],
      const [3, 4, 1, 5, 2],
    );

    final pradosha = calculatePradoshaKaal(sunsetJd, nextSunriseJd, tithiIndex);
    final nishita = calculateNishitaMuhurta(sunsetJd, nextSunriseJd);
    final brahma = previousSunsetJd > 0
        ? calculateBrahmaMuhurta(previousSunsetJd, sunriseJd)
        : null;
    final abhijit = calculateAbhijitMuhurta(sunriseJd, sunsetJd);
    final vijaya = calculateVijayaMuhurta(sunriseJd, sunsetJd);
    final godhuli = calculateGodhuliMuhurta(sunsetJd, nextSunriseJd);

    return {
      'sunrise': {
        'label': 'Sunrise',
        'type': 'instant',
        'time': _time(sunriseJd),
        'time_iso': _iso(sunriseJd),
        'time_jd': sunriseJd,
      },
      'pratah': daylightFivefold[0],
      'sangava': daylightFivefold[1],
      'madhyahna': daylightFivefold[2],
      'aparahna': daylightFivefold[3],
      'sayahna': daylightFivefold[4],
      'daylight_fivefold_division': daylightFivefold,
      'nighttime_fivefold_division': nighttimeFivefold,
      'day_night_tenfold_kala_division': [
        ...daylightFivefold,
        ...nighttimeFivefold,
      ],
      'pradosha': pradosha,
      'nishitha': nishita,
      if (brahma != null) 'brahma_muhurta': brahma,
      'abhijit': abhijit,
      'vijaya': vijaya,
      'godhuli': godhuli,
      'dur_muhurta':
          calculateDurMuhurta(sunriseJd, sunsetJd, nextSunriseJd, weekday),
      'nakshatra_periods': calculateVarjyamAmritaWindows(
        nakshatraWindows: nakshatraWindows,
        scopeStartJd: sunriseJd,
        scopeEndJd: nextSunriseJd,
      ),
    };
  }

  // Helper method to gather everything into a list for UI
  List<Map<String, dynamic>> calculateAllSpecialWindows(
    double previousSunsetJd,
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd,
    int weekday,
    int tithiIndex, {
    List<Map<String, dynamic>> nakshatraWindows = const [],
  }) {
    final windows = <Map<String, dynamic>>[];

    windows.addAll(calculateBadTimes(sunriseJd, sunsetJd, weekday));
    windows.addAll(
        calculateDurMuhurta(sunriseJd, sunsetJd, nextSunriseJd, weekday));

    windows.add(calculateAbhijitMuhurta(sunriseJd, sunsetJd));
    if (previousSunsetJd > 0) {
      windows.add(calculateBrahmaMuhurta(previousSunsetJd, sunriseJd));
    }
    windows.add(calculateNishitaMuhurta(sunsetJd, nextSunriseJd));
    windows.add(calculateVijayaMuhurta(sunriseJd, sunsetJd));
    windows.add(calculateGodhuliMuhurta(sunsetJd, nextSunriseJd));
    windows.add(calculatePradoshaKaal(sunsetJd, nextSunriseJd, tithiIndex));

    windows.addAll(calculateVarjyamAmritaWindows(
      nakshatraWindows: nakshatraWindows,
      scopeStartJd: sunriseJd,
      scopeEndJd: nextSunriseJd,
    ));

    windows.sort(
        (a, b) => (a['start_jd'] as double).compareTo(b['start_jd'] as double));

    return windows;
  }
}
