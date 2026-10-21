import 'package:nirnay_flutter/src/core/zodiac_division.dart';

import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';

class MuhurtaEngine {
  MuhurtaEngine(this.jme);
  final JmeEph jme;

  // Choghadiya
  List<Map<String, dynamic>> calculateChoghadiyaTable(
      DateTime sunrise, DateTime sunset, DateTime nextSunrise, int weekday) {
    final choghadiya = <Map<String, dynamic>>[];

    // Day sequences
    final daySequences = <List<String>>[
      [
        'Udveg',
        'Chal',
        'Labh',
        'Amrit',
        'Kaal',
        'Shubh',
        'Rog',
        'Udveg'
      ], // Sun
      [
        'Amrit',
        'Kaal',
        'Shubh',
        'Rog',
        'Udveg',
        'Chal',
        'Labh',
        'Amrit'
      ], // Mon
      ['Rog', 'Udveg', 'Chal', 'Labh', 'Amrit', 'Kaal', 'Shubh', 'Rog'], // Tue
      ['Labh', 'Amrit', 'Kaal', 'Shubh', 'Rog', 'Udveg', 'Chal', 'Labh'], // Wed
      [
        'Shubh',
        'Rog',
        'Udveg',
        'Chal',
        'Labh',
        'Amrit',
        'Kaal',
        'Shubh'
      ], // Thu
      ['Chal', 'Labh', 'Amrit', 'Kaal', 'Shubh', 'Rog', 'Udveg', 'Chal'], // Fri
      ['Kaal', 'Shubh', 'Rog', 'Udveg', 'Chal', 'Labh', 'Amrit', 'Kaal'], // Sat
    ];

    final nightSequences = <List<String>>[
      [
        'Shubh',
        'Amrit',
        'Chal',
        'Rog',
        'Kaal',
        'Labh',
        'Udveg',
        'Shubh'
      ], // Sun
      ['Chal', 'Rog', 'Kaal', 'Labh', 'Udveg', 'Shubh', 'Amrit', 'Chal'], // Mon
      ['Kaal', 'Labh', 'Udveg', 'Shubh', 'Amrit', 'Chal', 'Rog', 'Kaal'], // Tue
      [
        'Udveg',
        'Shubh',
        'Amrit',
        'Chal',
        'Rog',
        'Kaal',
        'Labh',
        'Udveg'
      ], // Wed
      [
        'Amrit',
        'Chal',
        'Rog',
        'Kaal',
        'Labh',
        'Udveg',
        'Shubh',
        'Amrit'
      ], // Thu
      ['Rog', 'Kaal', 'Labh', 'Udveg', 'Shubh', 'Amrit', 'Chal', 'Rog'], // Fri
      ['Labh', 'Udveg', 'Shubh', 'Amrit', 'Chal', 'Rog', 'Kaal', 'Labh'], // Sat
    ];

    String getNature(String name) {
      switch (name) {
        case 'Labh':
        case 'Shubh':
          return 'Auspicious';
        case 'Amrit':
          return 'Very Auspicious';
        case 'Chal':
          return 'Neutral';
        default:
          return 'Inauspicious';
      }
    }

    // Day
    final dayDurationMs = sunset.difference(sunrise).inMilliseconds.toDouble();
    final dayDiv = dayDurationMs / 8.0;
    for (var i = 0; i < 8; i++) {
      final start = sunrise.add(Duration(milliseconds: (i * dayDiv).round()));
      final end =
          sunrise.add(Duration(milliseconds: ((i + 1) * dayDiv).round()));
      final name = daySequences[weekday][i];
      choghadiya.add({
        'name': name,
        'nature': getNature(name),
        'period': 'Day',
        'start': start,
        'end': end,
      });
    }

    // Night
    final nightDurationMs =
        nextSunrise.difference(sunset).inMilliseconds.toDouble();
    final nightDiv = nightDurationMs / 8.0;
    for (var i = 0; i < 8; i++) {
      final start = sunset.add(Duration(milliseconds: (i * nightDiv).round()));
      final end =
          sunset.add(Duration(milliseconds: ((i + 1) * nightDiv).round()));
      final name = nightSequences[weekday][i];
      choghadiya.add({
        'name': name,
        'nature': getNature(name),
        'period': 'Night',
        'start': start,
        'end': end,
      });
    }

    return choghadiya;
  }

  // Hora
  List<Map<String, dynamic>> calculateHoraTable(
      DateTime sunrise, DateTime sunset, DateTime nextSunrise, int weekday) {
    final horaList = <Map<String, dynamic>>[];

    final baseOrder = <String>[
      'Saturn',
      'Jupiter',
      'Mars',
      'Sun',
      'Venus',
      'Mercury',
      'Moon'
    ];
    final startLords = <String>[
      'Sun',
      'Moon',
      'Mars',
      'Mercury',
      'Jupiter',
      'Venus',
      'Saturn'
    ];

    final firstHora = startLords[weekday];
    final startIndex = baseOrder.indexOf(firstHora);

    final dayDurationMs = sunset.difference(sunrise).inMilliseconds.toDouble();
    final dayDiv = dayDurationMs / 12.0;
    for (var i = 0; i < 12; i++) {
      final start = sunrise.add(Duration(milliseconds: (i * dayDiv).round()));
      final end =
          sunrise.add(Duration(milliseconds: ((i + 1) * dayDiv).round()));
      final name = baseOrder[(startIndex + i) % 7];
      horaList.add({
        'name': name,
        'period': 'Day',
        'start': start,
        'end': end,
      });
    }

    final nightDurationMs =
        nextSunrise.difference(sunset).inMilliseconds.toDouble();
    final nightDiv = nightDurationMs / 12.0;
    for (var i = 0; i < 12; i++) {
      final start = sunset.add(Duration(milliseconds: (i * nightDiv).round()));
      final end =
          sunset.add(Duration(milliseconds: ((i + 1) * nightDiv).round()));
      final name = baseOrder[(startIndex + 12 + i) % 7];
      horaList.add({
        'name': name,
        'period': 'Night',
        'start': start,
        'end': end,
      });
    }

    return horaList;
  }

  // Muhurta (30 parts)
  List<Map<String, dynamic>> calculateMuhurtaTable(
      DateTime sunrise, DateTime sunset, DateTime nextSunrise, int weekday) {
    final muhurtaList = <Map<String, dynamic>>[];

    final dayNames = <String>[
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
      'Bhaga'
    ];
    final nightNames = <String>[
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
      'Vayu'
    ];

    final dayQualities = <String>[
      'Inauspicious',
      'Inauspicious',
      'Auspicious',
      'Inauspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Inauspicious',
      'Inauspicious',
      'Auspicious',
      'Auspicious',
      'Inauspicious'
    ];
    final nightQualities = <String>[
      'Inauspicious',
      'Inauspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Inauspicious',
      'Inauspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious',
      'Auspicious'
    ];

    final durMuhurtaIndexes = <List<int>>[
      [13], // Sunday
      [11, 8], // Monday
      [3, 21], // Tuesday
      [7], // Wednesday
      [11, 5], // Thursday
      [8, 3], // Friday
      [1, 15], // Saturday
    ];
    final currentDurMuhurtas = durMuhurtaIndexes[weekday];

    final dayDiv = sunset.difference(sunrise).inMilliseconds.toDouble() / 15.0;
    for (var i = 0; i < 15; i++) {
      final start = sunrise.add(Duration(milliseconds: (i * dayDiv).round()));
      final end =
          sunrise.add(Duration(milliseconds: ((i + 1) * dayDiv).round()));
      muhurtaList.add({
        'name': dayNames[i],
        'number': i + 1,
        'nature': dayQualities[i],
        'is_durmuhurta': currentDurMuhurtas.contains(i),
        'period': 'Day',
        'start': start,
        'end': end,
      });
    }

    final nightDiv =
        nextSunrise.difference(sunset).inMilliseconds.toDouble() / 15.0;
    for (var i = 0; i < 15; i++) {
      final start = sunset.add(Duration(milliseconds: (i * nightDiv).round()));
      final end =
          sunset.add(Duration(milliseconds: ((i + 1) * nightDiv).round()));
      muhurtaList.add({
        'name': nightNames[i],
        'number': i + 1,
        'nature': nightQualities[i],
        'is_durmuhurta': currentDurMuhurtas.contains(15 + i),
        'period': 'Night',
        'start': start,
        'end': end,
      });
    }

    return muhurtaList;
  }

  // Lagna
  double getAscendantSiderealAtJd(
          double jd, double lat, double lon, double ayanamsa) =>
      using((arena) {
        final cusp = arena<Double>(13);
        final ascmc = arena<Double>(10);
        jme.bindings
            .jme_houses(jd, lat, lon, 80, cusp, ascmc); // 'P' is 80 in ASCII
        return AstroMath.normalize(ascmc[0] - ayanamsa);
      });

  int getSignIndexAtJd(double jd, double lat, double lon, double ayanamsa) =>
      rashiIndex(getAscendantSiderealAtJd(jd, lat, lon, ayanamsa));

  double refineLagnaBoundary(double low, double high, int targetSign,
      double lat, double lon, double ayanamsa) {
    final targetAngle = targetSign * 30.0;
    for (var iter = 0; iter < 70; iter++) {
      final mid = (low + high) / 2.0;
      final midAsc = getAscendantSiderealAtJd(mid, lat, lon, ayanamsa);
      final diff = AstroMath.normalize(midAsc - targetAngle);
      if (diff < 180.0) {
        high = mid;
      } else {
        low = mid;
      }
    }
    return high;
  }

  double _utcDateTimeToJd(DateTime dt) {
    final ut = dt.hour +
        dt.minute / 60.0 +
        dt.second / 3600.0 +
        dt.millisecond / 3600000.0;
    return using((arena) => jme.bindings
        .jme_julian_day(dt.year, dt.month, dt.day, ut, 1)); // 1 = Gregorian
  }

  DateTime _jdToUtcDateTime(double jd) => jme.jdToUtcDateTime(jd);

  List<Map<String, dynamic>> calculateLagnaTable(
      DateTime sunrise,
      DateTime sunset,
      DateTime nextSunrise,
      double ayanamsa,
      double lat,
      double lon) {
    final jdStart = _utcDateTimeToJd(sunrise.toUtc());
    final jdSunset = _utcDateTimeToJd(sunset.toUtc());
    final jdEnd = _utcDateTimeToJd(nextSunrise.toUtc());

    if (jdEnd <= jdStart) return [];

    const epsilon = 1.0 / 86400.0;
    var activeSign = getSignIndexAtJd(jdStart, lat, lon, ayanamsa);

    var intervalStartJd = jdStart;
    const step = 120.0 / 86400.0;
    var high = jdStart;
    var low = jdStart - step;
    for (var guard = 0; guard < 720; guard++) {
      if (getSignIndexAtJd(low, lat, lon, ayanamsa) != activeSign) {
        intervalStartJd =
            refineLagnaBoundary(low, high, activeSign, lat, lon, ayanamsa);
        break;
      }
      high = low;
      low -= step;
    }

    final lagnas = <Map<String, dynamic>>[];

    for (var guard = 0; guard < 16 && intervalStartJd < jdEnd; guard++) {
      var intervalEndJd = intervalStartJd;
      var nextSign = activeSign;
      low = intervalStartJd + epsilon;
      high = intervalStartJd + epsilon + step;
      for (var g2 = 0; g2 < 720; g2++) {
        nextSign = getSignIndexAtJd(high, lat, lon, ayanamsa);
        if (nextSign != activeSign) {
          intervalEndJd =
              refineLagnaBoundary(low, high, nextSign, lat, lon, ayanamsa);
          break;
        }
        low = high;
        high += step;
      }

      if (intervalEndJd <= intervalStartJd) {
        break;
      }

      if (intervalEndJd > jdStart && intervalStartJd < jdEnd) {
        final visibleStartJd =
            intervalStartJd > jdStart ? intervalStartJd : jdStart;
        final visibleEndJd = intervalEndJd < jdEnd ? intervalEndJd : jdEnd;
        final startTime = _jdToUtcDateTime(intervalStartJd).toLocal();
        final endTime = _jdToUtcDateTime(intervalEndJd).toLocal();
        final visibleStartTime = _jdToUtcDateTime(visibleStartJd).toLocal();
        final visibleEndTime = _jdToUtcDateTime(visibleEndJd).toLocal();

        lagnas.add({
          'lagna_number': activeSign + 1,
          'sign_index': activeSign,
          'sign_name': OutputFormatter.signName(activeSign),
          'start': startTime,
          'end': endTime,
          'start_jd': intervalStartJd,
          'end_jd': intervalEndJd,
          'visible_start': visibleStartTime,
          'visible_end': visibleEndTime,
          'visible_start_jd': visibleStartJd,
          'visible_end_jd': visibleEndJd,
          'is_partial_start': intervalStartJd < jdStart,
          'is_partial_end': intervalEndJd > jdEnd,
          'duration_minutes': (intervalEndJd - intervalStartJd) * 1440.0,
          'visible_duration_minutes': (visibleEndJd - visibleStartJd) * 1440.0,
          'is_day_lagna': visibleStartJd < jdSunset,
          'period': visibleStartJd < jdSunset ? 'Day' : 'Night',
        });
      }

      intervalStartJd = intervalEndJd;
      activeSign = nextSign;
    }

    return lagnas;
  }

  static const List<String> _weekdayNames = <String>[
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const Map<int, Map<String, dynamic>> _panchakaDefs = {
    1: {
      'name': 'Mrityu Panchaka',
      'short_name': 'Mrityu',
      'english': 'Death',
      'severity': 'critical',
      'has_dosha': true
    },
    2: {
      'name': 'Agni Panchaka',
      'short_name': 'Agni',
      'english': 'Fire',
      'severity': 'high',
      'has_dosha': true
    },
    3: {
      'name': 'Shubha Panchaka',
      'short_name': 'Shubha',
      'english': 'Auspicious',
      'severity': 'none',
      'has_dosha': false
    },
    4: {
      'name': 'Raja Panchaka',
      'short_name': 'Raja',
      'english': 'King',
      'severity': 'medium',
      'has_dosha': true
    },
    5: {
      'name': 'Shubha Panchaka',
      'short_name': 'Shubha',
      'english': 'Auspicious',
      'severity': 'none',
      'has_dosha': false
    },
    6: {
      'name': 'Chora Panchaka',
      'short_name': 'Chora',
      'english': 'Thief',
      'severity': 'high',
      'has_dosha': true
    },
    7: {
      'name': 'Shubha Panchaka',
      'short_name': 'Shubha',
      'english': 'Auspicious',
      'severity': 'none',
      'has_dosha': false
    },
    8: {
      'name': 'Roga Panchaka',
      'short_name': 'Roga',
      'english': 'Disease',
      'severity': 'high',
      'has_dosha': true
    },
    0: {
      'name': 'Nish-Panchaka',
      'short_name': 'Shubha',
      'english': 'Flawless Auspicious',
      'severity': 'none',
      'has_dosha': false
    },
  };

  List<Map<String, dynamic>> calculatePanchakaRahitaTable({
    required DateTime sunrise,
    required DateTime sunset,
    required DateTime nextSunrise,
    required int weekday,
    required List<Map<String, dynamic>> lagnaTable,
    required List<Map<String, dynamic>> tithiWindows,
    required List<Map<String, dynamic>> nakshatraWindows,
  }) {
    final jdSunrise = _dateTimeToJd(sunrise);
    final jdSunset = _dateTimeToJd(sunset);
    final jdNextSunrise = _dateTimeToJd(nextSunrise);

    if (jdNextSunrise <= jdSunrise) {
      return [];
    }

    final varaNum = (weekday % 7) + 1; // 1=Sun... 7=Sat

    final boundaryMap = <int, double>{};
    void addPoint(double jd) {
      if (jd >= jdSunrise && jd <= jdNextSunrise) {
        final key = (jd * 86400.0).round();
        boundaryMap[key] = jd;
      }
    }

    addPoint(jdSunrise);
    addPoint(jdNextSunrise);

    for (final lagna in lagnaTable) {
      final s = (lagna['visible_start_jd'] ?? lagna['start_jd']) as num?;
      final e = (lagna['visible_end_jd'] ?? lagna['end_jd']) as num?;
      if (s != null) addPoint(s.toDouble());
      if (e != null) addPoint(e.toDouble());
    }

    for (final tithi in tithiWindows) {
      final s = (tithi['start_jd'] ?? 0.0) as num?;
      final e = (tithi['end_jd'] ?? 0.0) as num?;
      if (s != null) addPoint(s.toDouble());
      if (e != null) addPoint(e.toDouble());
    }

    for (final nak in nakshatraWindows) {
      final s = (nak['start_jd'] ?? 0.0) as num?;
      final e = (nak['end_jd'] ?? 0.0) as num?;
      if (s != null) addPoint(s.toDouble());
      if (e != null) addPoint(e.toDouble());
    }

    final sortedJds = boundaryMap.values.toList()..sort();
    if (sortedJds.isEmpty) return [];

    final mergedJds = <double>[sortedJds[0]];
    for (var i = 1; i < sortedJds.length; i++) {
      final curr = sortedJds[i];
      final prev = mergedJds.last;
      if ((curr - prev) * 86400.0 > 5.0) {
        mergedJds.add(curr);
      }
    }

    if ((jdNextSunrise - mergedJds.last) * 86400.0 <= 5.0) {
      mergedJds[mergedJds.length - 1] = jdNextSunrise;
    } else {
      mergedJds.add(jdNextSunrise);
    }

    final table = <Map<String, dynamic>>[];
    for (var i = 0; i < mergedJds.length - 1; i++) {
      final sJd = mergedJds[i];
      final eJd = mergedJds[i + 1];
      final midJd = (sJd + eJd) / 2.0;

      // Active Lagna
      Map<String, dynamic>? activeLagna;
      for (final lagna in lagnaTable) {
        final lS = ((lagna['visible_start_jd'] ?? lagna['start_jd']) as num)
            .toDouble();
        final lE =
            ((lagna['visible_end_jd'] ?? lagna['end_jd']) as num).toDouble();
        if (midJd >= lS && midJd <= lE) {
          activeLagna = lagna;
          break;
        }
      }
      activeLagna ??= lagnaTable.isNotEmpty ? lagnaTable[0] : null;

      // Active Tithi
      Map<String, dynamic>? activeTithi;
      for (final tithi in tithiWindows) {
        final tS = ((tithi['start_jd'] ?? 0.0) as num).toDouble();
        final tE = ((tithi['end_jd'] ?? 0.0) as num).toDouble();
        if (midJd >= tS && midJd <= tE) {
          activeTithi = tithi;
          break;
        }
      }

      // Active Nakshatra
      Map<String, dynamic>? activeNak;
      for (final nak in nakshatraWindows) {
        final nS = ((nak['start_jd'] ?? 0.0) as num).toDouble();
        final nE = ((nak['end_jd'] ?? 0.0) as num).toDouble();
        if (midJd >= nS && midJd <= nE) {
          activeNak = nak;
          break;
        }
      }

      final tithiNum = (activeTithi?['index'] as num?)?.toInt() ?? 1;
      final rawNakIdx = (activeNak?['index'] as num?)?.toInt() ?? 0;
      final nakNum = (activeNak != null &&
              (activeNak.containsKey('alias') ||
                  activeNak.containsKey('start_time')))
          ? rawNakIdx
          : (rawNakIdx + 1);
      final lagnaNum = (activeLagna?['lagna_number'] as num?)?.toInt() ??
          (((activeLagna?['sign_index'] as num?)?.toInt() ?? 0) + 1);

      final totalSum = tithiNum + varaNum + nakNum + lagnaNum;
      final remainder = totalSum % 9;
      final defn = _panchakaDefs[remainder] ?? _panchakaDefs[0]!;
      final hasDosha = defn['has_dosha'] as bool;
      final isAuspicious = !hasDosha;

      final startDt = _jdToUtcDateTime(sJd).toLocal();
      final endDt = _jdToUtcDateTime(eJd).toLocal();
      final quality = isAuspicious ? 'Auspicious' : 'Inauspicious';
      final nature = quality.toLowerCase();

      table.add({
        'name': defn['name'],
        'panchaka_name': defn['name'],
        'short_name': defn['short_name'],
        'english_name': defn['english'],
        'type': nature,
        'nature': nature,
        'quality': quality,
        'severity': defn['severity'],
        'has_dosha': hasDosha,
        'is_auspicious': isAuspicious,
        'start': startDt,
        'end': endDt,
        'start_time': OutputFormatter.formatJdTime(jme, sJd),
        'end_time': OutputFormatter.formatJdTime(jme, eJd),
        'start_iso': OutputFormatter.formatJdIso(jme, sJd),
        'end_iso': OutputFormatter.formatJdIso(jme, eJd),
        'start_jd': sJd,
        'end_jd': eJd,
        'duration_minutes': (eJd - sJd) * 1440.0,
        'is_day_period': midJd < jdSunset,
        'period': midJd < jdSunset ? 'Day' : 'Night',
        'tithi': tithiNum,
        'tithi_name': activeTithi?['name']?.toString() ?? '',
        'nakshatra': nakNum,
        'nakshatra_name': activeNak?['name']?.toString() ?? '',
        'lagna': lagnaNum,
        'lagna_name': activeLagna?['sign_name']?.toString() ?? '',
        'vara': varaNum,
        'vara_name': _weekdayNames[weekday % 7],
        'sum': totalSum,
        'remainder': remainder,
      });
    }

    return table;
  }

  double _dateTimeToJd(DateTime dt) =>
      dt.toUtc().millisecondsSinceEpoch / 86400000.0 + 2440587.5;
}
