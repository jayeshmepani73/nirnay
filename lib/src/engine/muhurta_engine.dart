import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';

class MuhurtaEngine {
  final JmeEph jme;

  MuhurtaEngine(this.jme);

  // Choghadiya
  List<Map<String, dynamic>> calculateChoghadiyaTable(
      DateTime sunrise, DateTime sunset, DateTime nextSunrise, int weekday) {
    List<Map<String, dynamic>> choghadiya = [];

    // Day sequences
    List<List<String>> daySequences = [
      [
        'Udveg',
        'Char',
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
        'Char',
        'Labh',
        'Amrit'
      ], // Mon
      ['Rog', 'Udveg', 'Char', 'Labh', 'Amrit', 'Kaal', 'Shubh', 'Rog'], // Tue
      ['Labh', 'Amrit', 'Kaal', 'Shubh', 'Rog', 'Udveg', 'Char', 'Labh'], // Wed
      [
        'Shubh',
        'Rog',
        'Udveg',
        'Char',
        'Labh',
        'Amrit',
        'Kaal',
        'Shubh'
      ], // Thu
      ['Char', 'Labh', 'Amrit', 'Kaal', 'Shubh', 'Rog', 'Udveg', 'Char'], // Fri
      ['Kaal', 'Shubh', 'Rog', 'Udveg', 'Char', 'Labh', 'Amrit', 'Kaal'], // Sat
    ];

    List<List<String>> nightSequences = [
      [
        'Shubh',
        'Amrit',
        'Char',
        'Rog',
        'Kaal',
        'Labh',
        'Udveg',
        'Shubh'
      ], // Sun
      ['Char', 'Rog', 'Kaal', 'Labh', 'Udveg', 'Shubh', 'Amrit', 'Char'], // Mon
      ['Kaal', 'Labh', 'Udveg', 'Shubh', 'Amrit', 'Char', 'Rog', 'Kaal'], // Tue
      [
        'Udveg',
        'Shubh',
        'Amrit',
        'Char',
        'Rog',
        'Kaal',
        'Labh',
        'Udveg'
      ], // Wed
      [
        'Amrit',
        'Char',
        'Rog',
        'Kaal',
        'Labh',
        'Udveg',
        'Shubh',
        'Amrit'
      ], // Thu
      ['Rog', 'Kaal', 'Labh', 'Udveg', 'Shubh', 'Amrit', 'Char', 'Rog'], // Fri
      ['Labh', 'Udveg', 'Shubh', 'Amrit', 'Char', 'Rog', 'Kaal', 'Labh'], // Sat
    ];

    String getNature(String name) {
      switch (name) {
        case 'Labh':
        case 'Shubh':
          return 'Auspicious';
        case 'Amrit':
          return 'Very Auspicious';
        case 'Char':
          return 'Neutral';
        default:
          return 'Inauspicious';
      }
    }

    // Day
    double dayDurationMs = sunset.difference(sunrise).inMilliseconds.toDouble();
    double dayDiv = dayDurationMs / 8.0;
    for (int i = 0; i < 8; i++) {
      DateTime start =
          sunrise.add(Duration(milliseconds: (i * dayDiv).round()));
      DateTime end =
          sunrise.add(Duration(milliseconds: ((i + 1) * dayDiv).round()));
      String name = daySequences[weekday][i];
      choghadiya.add({
        'name': name,
        'nature': getNature(name),
        'period': 'Day',
        'start': start,
        'end': end,
      });
    }

    // Night
    double nightDurationMs =
        nextSunrise.difference(sunset).inMilliseconds.toDouble();
    double nightDiv = nightDurationMs / 8.0;
    for (int i = 0; i < 8; i++) {
      DateTime start =
          sunset.add(Duration(milliseconds: (i * nightDiv).round()));
      DateTime end =
          sunset.add(Duration(milliseconds: ((i + 1) * nightDiv).round()));
      String name = nightSequences[weekday][i];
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
    List<Map<String, dynamic>> horaList = [];

    List<String> baseOrder = [
      'Saturn',
      'Jupiter',
      'Mars',
      'Sun',
      'Venus',
      'Mercury',
      'Moon'
    ];
    List<String> startLords = [
      'Sun',
      'Moon',
      'Mars',
      'Mercury',
      'Jupiter',
      'Venus',
      'Saturn'
    ];

    String firstHora = startLords[weekday];
    int startIndex = baseOrder.indexOf(firstHora);

    double dayDurationMs = sunset.difference(sunrise).inMilliseconds.toDouble();
    double dayDiv = dayDurationMs / 12.0;
    for (int i = 0; i < 12; i++) {
      DateTime start =
          sunrise.add(Duration(milliseconds: (i * dayDiv).round()));
      DateTime end =
          sunrise.add(Duration(milliseconds: ((i + 1) * dayDiv).round()));
      String name = baseOrder[(startIndex + i) % 7];
      horaList.add({
        'name': name,
        'period': 'Day',
        'start': start,
        'end': end,
      });
    }

    double nightDurationMs =
        nextSunrise.difference(sunset).inMilliseconds.toDouble();
    double nightDiv = nightDurationMs / 12.0;
    for (int i = 0; i < 12; i++) {
      DateTime start =
          sunset.add(Duration(milliseconds: (i * nightDiv).round()));
      DateTime end =
          sunset.add(Duration(milliseconds: ((i + 1) * nightDiv).round()));
      String name = baseOrder[(startIndex + 12 + i) % 7];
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
    List<Map<String, dynamic>> muhurtaList = [];

    List<String> dayNames = [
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
    List<String> nightNames = [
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

    final List<String> dayQualities = [
      'Inauspicious', 'Inauspicious', 'Auspicious', 'Inauspicious', 'Auspicious',
      'Auspicious', 'Auspicious', 'Auspicious', 'Auspicious', 'Auspicious',
      'Inauspicious', 'Inauspicious', 'Auspicious', 'Auspicious', 'Inauspicious'
    ];
    final List<String> nightQualities = [
      'Inauspicious', 'Inauspicious', 'Auspicious', 'Auspicious', 'Auspicious',
      'Inauspicious', 'Inauspicious', 'Auspicious', 'Auspicious', 'Auspicious',
      'Auspicious', 'Auspicious', 'Auspicious', 'Auspicious', 'Auspicious'
    ];

    List<List<int>> durMuhurtaIndexes = [
      [13],          // Sunday
      [11, 8],       // Monday
      [3, 21],       // Tuesday
      [7],           // Wednesday
      [11, 5],       // Thursday
      [8, 3],        // Friday
      [1, 15],       // Saturday
    ];
    List<int> currentDurMuhurtas = durMuhurtaIndexes[weekday];

    double dayDiv = sunset.difference(sunrise).inMilliseconds.toDouble() / 15.0;
    for (int i = 0; i < 15; i++) {
      DateTime start =
          sunrise.add(Duration(milliseconds: (i * dayDiv).round()));
      DateTime end =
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

    double nightDiv =
        nextSunrise.difference(sunset).inMilliseconds.toDouble() / 15.0;
    for (int i = 0; i < 15; i++) {
      DateTime start =
          sunset.add(Duration(milliseconds: (i * nightDiv).round()));
      DateTime end =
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
      double jd, double lat, double lon, double ayanamsa) {
    return using((Arena arena) {
      final cusp = arena<Double>(13);
      final ascmc = arena<Double>(10);
      jme.bindings
          .jme_houses(jd, lat, lon, 80, cusp, ascmc); // 'P' is 80 in ASCII
      return AstroMath.normalize(ascmc[0] - ayanamsa);
    });
  }

  int getSignIndexAtJd(double jd, double lat, double lon, double ayanamsa) {
    return (getAscendantSiderealAtJd(jd, lat, lon, ayanamsa) / 30.0).floor() %
        12;
  }

  double refineLagnaBoundary(double low, double high, int targetSign,
      double lat, double lon, double ayanamsa) {
    double targetAngle = targetSign * 30.0;
    for (int iter = 0; iter < 70; iter++) {
      double mid = (low + high) / 2.0;
      double midAsc = getAscendantSiderealAtJd(mid, lat, lon, ayanamsa);
      double diff = AstroMath.normalize(midAsc - targetAngle);
      if (diff < 180.0) {
        high = mid;
      } else {
        low = mid;
      }
    }
    return high;
  }

  double _utcDateTimeToJd(DateTime dt) {
    double ut = dt.hour +
        dt.minute / 60.0 +
        dt.second / 3600.0 +
        dt.millisecond / 3600000.0;
    return using((Arena arena) {
      return jme.bindings
          .jme_julian_day(dt.year, dt.month, dt.day, ut, 1); // 1 = Gregorian
    });
  }

  DateTime _jdToUtcDateTime(double jd) {
    return jme.jdToUtcDateTime(jd);
  }

  List<Map<String, dynamic>> calculateLagnaTable(
      DateTime sunrise,
      DateTime sunset,
      DateTime nextSunrise,
      double ayanamsa,
      double lat,
      double lon) {
    double jdStart = _utcDateTimeToJd(sunrise.toUtc());
    double jdSunset = _utcDateTimeToJd(sunset.toUtc());
    double jdEnd = _utcDateTimeToJd(nextSunrise.toUtc());

    if (jdEnd <= jdStart) return [];

    double epsilon = 1.0 / 86400.0;
    int activeSign = getSignIndexAtJd(jdStart, lat, lon, ayanamsa);

    double intervalStartJd = jdStart;
    double step = 120.0 / 86400.0;
    double high = jdStart;
    double low = jdStart - step;
    for (int guard = 0; guard < 720; guard++) {
      if (getSignIndexAtJd(low, lat, lon, ayanamsa) != activeSign) {
        intervalStartJd =
            refineLagnaBoundary(low, high, activeSign, lat, lon, ayanamsa);
        break;
      }
      high = low;
      low -= step;
    }

    List<Map<String, dynamic>> lagnas = [];

    for (int guard = 0; guard < 16 && intervalStartJd < jdEnd; guard++) {
      double intervalEndJd = intervalStartJd;
      int nextSign = activeSign;
      low = intervalStartJd + epsilon;
      high = intervalStartJd + epsilon + step;
      for (int g2 = 0; g2 < 720; g2++) {
        nextSign = getSignIndexAtJd(high, lat, lon, ayanamsa);
        if (nextSign != activeSign) {
          intervalEndJd =
              refineLagnaBoundary(low, high, nextSign, lat, lon, ayanamsa);
          break;
        }
        low = high;
        high += step;
      }

      if (intervalEndJd > jdStart && intervalStartJd < jdEnd) {
        double visibleStartJd =
            intervalStartJd > jdStart ? intervalStartJd : jdStart;
        double visibleEndJd = intervalEndJd < jdEnd ? intervalEndJd : jdEnd;

        DateTime visibleStartTime = _jdToUtcDateTime(visibleStartJd).toLocal();
        DateTime visibleEndTime = _jdToUtcDateTime(visibleEndJd).toLocal();

        lagnas.add({
          'lagna_number': activeSign + 1,
          'sign_index': activeSign,
          'sign_name': OutputFormatter.signName(activeSign),
          'start': visibleStartTime,
          'end': visibleEndTime,
          'period': visibleStartJd < jdSunset ? 'Day' : 'Night',
        });
      }

      intervalStartJd = intervalEndJd;
      activeSign = nextSign;
    }

    return lagnas;
  }
}
