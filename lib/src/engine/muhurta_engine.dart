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
      (getAscendantSiderealAtJd(jd, lat, lon, ayanamsa) / 30.0).floor() % 12;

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
}
