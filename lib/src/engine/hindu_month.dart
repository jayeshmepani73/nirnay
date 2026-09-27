import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';

class HinduMonthService {
  HinduMonthService(this.sunService);
  final SunService sunService;

  static const List<String> amantaNames = [
    'Chaitra',
    'Vaishakha',
    'Jyeshtha',
    'Ashadha',
    'Shravana',
    'Bhadrapada',
    'Ashvina',
    'Kartika',
    'Margashirsha',
    'Pausha',
    'Magha',
    'Phalguna'
  ];

  double getMoonSunAngle(double jd) {
    final double sun = sunService.getBodyLongitude(jd, JME_BODY_SUN);
    final double moon = sunService.getBodyLongitude(jd, JME_BODY_MOON);
    return AstroMath.normalize(moon - sun);
  }

  Map<String, dynamic> _computeMonthCore(double jd) {
    final double startAmavasya =
        TransitEngine.findAngleCrossing(jd, 0.0, -1, getMoonSunAngle);
    final double endAmavasya = TransitEngine.findAngleCrossing(
        startAmavasya + 1.0, 0.0, 1, getMoonSunAngle);

    final double sunAtStart =
        sunService.getBodyLongitude(startAmavasya, JME_BODY_SUN);
    final double sunAtEnd =
        sunService.getBodyLongitude(endAmavasya, JME_BODY_SUN);

    final signAtStart = (sunAtStart / 30.0).floor() % 12;
    final signAtEnd = (sunAtEnd / 30.0).floor() % 12;

    final signCrossings = (signAtEnd - signAtStart + 12) % 12;

    final isAdhika = (signCrossings == 0);
    final isKshaya = signCrossings >= 2;

    var amantaIdx = signAtEnd;

    if (isAdhika) {
      amantaIdx = (signAtStart + 1) % 12;
    } else if (isKshaya) {
      amantaIdx = (signAtStart + 1) % 12;
    }

    const adhikaStr = ' (Intercalary)';

    var amantaName = amantaNames[amantaIdx];
    if (isAdhika) {
      amantaName += adhikaStr;
    }

    final moonSunAngle = getMoonSunAngle(jd);
    final paksha = (moonSunAngle < 180.0) ? 'Shukla' : 'Krishna';

    final purnimantaIdx =
        (paksha == 'Shukla') ? amantaIdx : (amantaIdx + 1) % 12;
    var purnimantaName = amantaNames[purnimantaIdx];

    if (isAdhika && paksha == 'Shukla') {
      purnimantaName += adhikaStr;
    }

    return {
      'Start_Amavasya_JD': startAmavasya,
      'End_Amavasya_JD': endAmavasya,
      'Amanta_Start_JD': startAmavasya,
      'Amanta_End_JD': endAmavasya,
      'Month_Amanta': amantaName,
      'Month_Purnimanta': purnimantaName,
      'Amanta_Index': amantaIdx,
      'Purnimanta_Index': purnimantaIdx,
      'Is_Adhika': isAdhika,
      'Is_Kshaya': isKshaya,
      'Paksha': paksha,
    };
  }

  Map<String, dynamic> getTrueHinduMonth(double jd) {
    final current = _computeMonthCore(jd);
    final previousSampleJd = (current['Start_Amavasya_JD'] as double) - 15.0;
    final previous = _computeMonthCore(previousSampleJd);

    final isNija = current['Is_Adhika'] != true &&
        current['Is_Kshaya'] != true &&
        previous['Is_Adhika'] == true &&
        previous['Amanta_Index'] == current['Amanta_Index'];

    return {
      ...current,
      'Is_Nija': isNija,
    };
  }

  List<Map<String, dynamic>> buildLunarMonthPeriodWindows(
      double startJd, double endJd, double boundaryAngle, String monthKey) {
    double periodStart = TransitEngine.findAngleCrossing(
        startJd, boundaryAngle, -1, getMoonSunAngle);
    final windows = <Map<String, dynamic>>[];

    while (periodStart < endJd) {
      final double periodEnd = TransitEngine.findAngleCrossing(
          periodStart + 1.0, boundaryAngle, 1, getMoonSunAngle);
      if (periodEnd <= startJd) {
        periodStart = periodEnd;
        continue;
      }

      final sampleJd = monthKey == 'Month_Purnimanta'
          ? periodEnd - 0.00001
          : (periodStart + periodEnd) / 2.0;

      final month = getTrueHinduMonth(sampleJd);

      windows.add({
        'name': month[monthKey],
        'index': monthKey == 'Month_Amanta'
            ? month['Amanta_Index']
            : month['Purnimanta_Index'],
        'start_jd': periodStart,
        'end_jd': periodEnd,
      });

      periodStart = periodEnd;
    }

    return windows;
  }
}
