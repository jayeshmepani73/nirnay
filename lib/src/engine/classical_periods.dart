import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';

class ClassicalPeriodsEngine {
  final JmeEph jme;

  ClassicalPeriodsEngine(this.jme);

  // Constants
  static const double ghatiInMinutes = 24.0;

  DateTime _jdToLocal(double jd) {
    return jme.jdToUtcDateTime(jd).toLocal();
  }

  // --- Daily Periods Calculator ---

  Map<String, dynamic> calculateAbhijitMuhurta(double sunriseJd, double sunsetJd) {
    double dayDuration = sunsetJd - sunriseJd;
    double muhurtaDuration = dayDuration / 15.0;

    double startJd = sunriseJd + (7 * muhurtaDuration);
    double endJd = startJd + muhurtaDuration;
    double midpointJd = sunriseJd + (dayDuration / 2.0);

    return {
      'name': 'Abhijit Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
      'midpoint_jd': midpointJd,
    };
  }

  Map<String, dynamic> calculateBrahmaMuhurta(double previousSunsetJd, double sunriseJd) {
    double nightDuration = sunriseJd - previousSunsetJd;
    double muhurtaDuration = nightDuration / 15.0;

    double startJd = sunriseJd - (2.0 * muhurtaDuration);
    double endJd = sunriseJd - (1.0 * muhurtaDuration);

    return {
      'name': 'Brahma Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
    };
  }

  Map<String, dynamic> calculateNishitaMuhurta(double sunsetJd, double nextSunriseJd) {
    double nightDuration = nextSunriseJd - sunsetJd;
    double muhurtaDuration = nightDuration / 15.0;

    double startJd = sunsetJd + (7 * muhurtaDuration);
    double endJd = startJd + muhurtaDuration;

    return {
      'name': 'Nishita Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
    };
  }

  Map<String, dynamic> calculateVijayaMuhurta(double sunriseJd, double sunsetJd) {
    double dayDuration = sunsetJd - sunriseJd;
    double muhurtaDuration = dayDuration / 15.0;

    double startJd = sunriseJd + (10 * muhurtaDuration);
    double endJd = startJd + muhurtaDuration;

    return {
      'name': 'Vijaya Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
    };
  }

  Map<String, dynamic> calculateGodhuliMuhurta(double sunsetJd, double nextSunriseJd) {
    double nightDuration = nextSunriseJd - sunsetJd;
    double duration = nightDuration / 30.0;

    double startJd = sunsetJd;
    double endJd = startJd + duration;

    return {
      'name': 'Godhuli Muhurta',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
    };
  }

  Map<String, dynamic> calculatePradoshaKaal(double sunsetJd, int tithiIndex) {
    bool isTrayodashi = (tithiIndex == 13 || tithiIndex == 28);
    // Pradosha duration is 72 minutes (3 ghatikas)
    double durationJd = 72.0 / 1440.0;

    double startJd = sunsetJd;
    double endJd = startJd + durationJd;

    return {
      'name': 'Pradosha Kaal',
      'start_jd': startJd,
      'end_jd': endJd,
      'start': _jdToLocal(startJd),
      'end': _jdToLocal(endJd),
      'is_auspicious': isTrayodashi,
    };
  }

  // --- Inauspicious Periods Calculator ---

  List<Map<String, dynamic>> calculateBadTimes(double sunriseJd, double sunsetJd, int weekday) {
    double dayDuration = sunsetJd - sunriseJd;
    double partJd = dayDuration / 8.0;

    // 0 = Sunday, 1 = Monday, ..., 6 = Saturday
    List<int> rahuParts = [8, 2, 7, 5, 6, 4, 3];
    List<int> gulikaParts = [7, 6, 5, 4, 3, 2, 1];
    List<int> yamaParts = [5, 4, 3, 2, 1, 7, 6];

    Map<String, dynamic> getTime(String name, int pIdx) {
      double startJd = sunriseJd + ((pIdx - 1) * partJd);
      double endJd = startJd + partJd;
      return {
        'name': name,
        'start_jd': startJd,
        'end_jd': endJd,
        'start': _jdToLocal(startJd),
        'end': _jdToLocal(endJd),
      };
    }

    return [
      getTime('Rahu Kaal', rahuParts[weekday]),
      getTime('Gulika Kaal', gulikaParts[weekday]),
      getTime('Yamaganda', yamaParts[weekday]),
    ];
  }

  // Helper method to gather everything into a list for UI
  List<Map<String, dynamic>> calculateAllSpecialWindows(
    double previousSunsetJd,
    double sunriseJd,
    double sunsetJd,
    double nextSunriseJd,
    int weekday,
    int tithiIndex,
  ) {
    List<Map<String, dynamic>> windows = [];

    windows.addAll(calculateBadTimes(sunriseJd, sunsetJd, weekday));

    // Optional but requested windows:
    windows.add(calculateAbhijitMuhurta(sunriseJd, sunsetJd));
    if (previousSunsetJd > 0) {
      windows.add(calculateBrahmaMuhurta(previousSunsetJd, sunriseJd));
    }
    windows.add(calculateNishitaMuhurta(sunsetJd, nextSunriseJd));
    windows.add(calculateVijayaMuhurta(sunriseJd, sunsetJd));
    windows.add(calculateGodhuliMuhurta(sunsetJd, nextSunriseJd));
    windows.add(calculatePradoshaKaal(sunsetJd, tithiIndex));

    // Sort by start time
    windows.sort((a, b) => (a['start_jd'] as double).compareTo(b['start_jd'] as double));

    return windows;
  }
}
