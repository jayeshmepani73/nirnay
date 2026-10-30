import 'package:nirnay_flutter/src/core/zodiac_division.dart';

import 'dart:math' as math;
import 'transit_engine.dart';

class BhadraEngine {
  static const double mukhaGhatis = 5;
  static const double puchhaGhatis = 3;

  /// Karana numbers (1-60 from Shukla Pratipada) that are Vishti (Bhadra).
  static const List<int> vishtiKaranas = [8, 15, 22, 29, 36, 43, 50, 57];

  /// Karana number (1-60) for a Moon-Sun elongation in degrees.
  static int karanaNumber(double angle) =>
      math.min(60, (angle / 6.0).floor() + 1);

  /// True when the Sun and Moon longitudes fall in a Vishti karana.
  static bool isVishtiKarana(double sunLon, double moonLon) =>
      vishtiKaranas.contains(karanaNumber((moonLon - sunLon) % 360.0));

  static List<Map<String, dynamic>> findBhadraPeriods(
    double jdStart,
    double jdEnd,
    int sunriseTithi,
    String paksha,
    double Function(double) getMoonSunAngle,
    double Function(double) getMoonLongitude,
  ) {
    final bhadraPeriods = <Map<String, dynamic>>[];

    var currentJd = jdStart;
    while (currentJd < jdEnd) {
      final angle = getMoonSunAngle(currentJd);
      final karanaNum = (angle / 6.0).floor() + 1;

      if (vishtiKaranas.contains(karanaNum)) {
        final vStartAngle = (karanaNum - 1) * 6.0;
        final vEndAngle = karanaNum * 6.0;

        final vStartJd = TransitEngine.findAngleCrossing(
            currentJd, vStartAngle, -1, getMoonSunAngle);
        final vEndJd = TransitEngine.findAngleCrossing(
            currentJd, vEndAngle, 1, getMoonSunAngle);

        final double actualStart = math.max(jdStart, vStartJd);
        final double actualEnd = math.min(jdEnd, vEndJd);

        if (actualStart < actualEnd) {
          final moonRasi = rashiIndex(getMoonLongitude(actualStart));
          bhadraPeriods.add(calculateBhadra(
            jdStart,
            vStartJd,
            vEndJd,
            moonRasi,
            sunriseTithi,
            paksha,
          ));
        }

        currentJd = vEndJd + 0.01;
      } else {
        final nextKaranaAngle = ((angle + 0.0001) / 6.0).ceil() * 6.0;
        final nextKaranaJd = TransitEngine.findAngleCrossing(
            currentJd, nextKaranaAngle, 1, getMoonSunAngle);
        currentJd = nextKaranaJd + 0.001;
      }
    }

    return bhadraPeriods;
  }

  static Map<String, dynamic> calculateBhadra(
    double sunriseJd,
    double vishtiStartJd,
    double vishtiEndJd,
    int moonRasiIndex,
    int tithiIndex,
    String paksha,
  ) {
    final durationJd = vishtiEndJd - vishtiStartJd;
    final durationGhatis = durationJd * 60.0;
    const ghatiToJd = 1.0 / 60.0;

    var mukhaEndJd = vishtiStartJd + (mukhaGhatis * ghatiToJd);
    var puchhaStartJd = vishtiEndJd - (puchhaGhatis * ghatiToJd);

    mukhaEndJd = math.min(mukhaEndJd, vishtiEndJd);
    puchhaStartJd = math.max(puchhaStartJd, vishtiStartJd);

    final hasPuchha = puchhaStartJd > mukhaEndJd;

    String jdToTime(double jd) {
      final seconds = (jd - sunriseJd) * 86400.0;
      final hours = (seconds.abs() / 3600).floor();
      final minutes = ((seconds.abs() % 3600) / 60).floor();
      final secs = (seconds.abs() % 60).floor();
      final sign = seconds < 0 ? '-' : '';
      return '$sign${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }

    final lok = getBhadraLok(moonRasiIndex);

    final parts = <String, dynamic>{
      'mukha': {
        'start_jd': vishtiStartJd,
        'end_jd': mukhaEndJd,
        'start_time': jdToTime(vishtiStartJd),
        'end_time': jdToTime(mukhaEndJd),
        'ghatis': double.parse(
            math.min(mukhaGhatis, durationGhatis).toStringAsFixed(2)),
        'status': 'Extremely Inauspicious',
      },
    };

    if (hasPuchha) {
      parts['madhya'] = {
        'start_jd': mukhaEndJd,
        'end_jd': puchhaStartJd,
        'start_time': jdToTime(mukhaEndJd),
        'end_time': jdToTime(puchhaStartJd),
        'ghatis': double.parse(
            ((puchhaStartJd - mukhaEndJd) * 60.0).toStringAsFixed(2)),
        'status': 'Inauspicious',
      };
      parts['puchha'] = {
        'start_jd': puchhaStartJd,
        'end_jd': vishtiEndJd,
        'start_time': jdToTime(puchhaStartJd),
        'end_time': jdToTime(vishtiEndJd),
        'ghatis': double.parse(puchhaGhatis.toStringAsFixed(2)),
        'status': 'Auspicious/Safe',
      };
    }

    return {
      'has_bhadra': true,
      'lok': lok['name'],
      'lok_description': lok['description'],
      'impact_on_earth': lok['impact'],
      'start_jd': vishtiStartJd,
      'end_jd': vishtiEndJd,
      'start_time': jdToTime(vishtiStartJd),
      'end_time': jdToTime(vishtiEndJd),
      'duration_ghatis': double.parse(durationGhatis.toStringAsFixed(2)),
      'tithi': tithiIndex,
      'paksha': paksha,
      'parts': parts,
    };
  }

  static Map<String, dynamic> getBhadraLok(int rasi) {
    if (const [0, 1, 2, 7].contains(rasi)) {
      return {
        'name': 'Svargaloka',
        'description': 'Bhadra resides in Heaven',
        'impact': 'Neutral — no direct harm on Earth',
      };
    }
    if (const [5, 6, 8, 9].contains(rasi)) {
      return {
        'name': 'Patalaloka',
        'description': 'Bhadra resides in the Underworld',
        'impact': 'Positive for Earth',
      };
    }
    return {
      'name': 'Mrityuloka',
      'description': 'Bhadra resides on Earth',
      'impact': 'Strictly Inauspicious — avoid all auspicious work',
    };
  }
}
