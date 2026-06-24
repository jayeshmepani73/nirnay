import 'dart:math' as math;
import 'transit_engine.dart';


class BhadraEngine {
  static const double mukhaGhatis = 5.0;
  static const double puchhaGhatis = 3.0;

  static List<Map<String, dynamic>> findBhadraPeriods(
    double jdStart,
    double jdEnd,
    int sunriseTithi,
    String paksha,
    double Function(double) getMoonSunAngle,
    double Function(double) getMoonLongitude,
  ) {
    const vishtiKaranas = [8, 15, 22, 29, 36, 43, 50, 57];
    List<Map<String, dynamic>> bhadraPeriods = [];

    double currentJd = jdStart;
    while (currentJd < jdEnd) {
      double angle = getMoonSunAngle(currentJd);
      int karanaNum = (angle / 6.0).floor() + 1;

      if (vishtiKaranas.contains(karanaNum)) {
        double vStartAngle = (karanaNum - 1) * 6.0;
        double vEndAngle = karanaNum * 6.0;

        double vStartJd = TransitEngine.findAngleCrossing(
            currentJd, vStartAngle, -1, getMoonSunAngle);
        double vEndJd = TransitEngine.findAngleCrossing(
            currentJd, vEndAngle, 1, getMoonSunAngle);

        double actualStart = math.max(jdStart, vStartJd);
        double actualEnd = math.min(jdEnd, vEndJd);

        if (actualStart < actualEnd) {
          int moonRasi = (getMoonLongitude(actualStart) / 30.0).floor();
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
        double nextKaranaAngle = ((angle + 0.0001) / 6.0).ceil() * 6.0;
        double nextKaranaJd = TransitEngine.findAngleCrossing(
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
    double durationJd = vishtiEndJd - vishtiStartJd;
    double durationGhatis = durationJd * 60.0;
    double ghatiToJd = 1.0 / 60.0;

    double mukhaEndJd = vishtiStartJd + (mukhaGhatis * ghatiToJd);
    double puchhaStartJd = vishtiEndJd - (puchhaGhatis * ghatiToJd);

    mukhaEndJd = math.min(mukhaEndJd, vishtiEndJd);
    puchhaStartJd = math.max(puchhaStartJd, vishtiStartJd);

    bool hasPuchha = puchhaStartJd > mukhaEndJd;

    String jdToTime(double jd) {
      double seconds = (jd - sunriseJd) * 86400.0;
      int hours = (seconds.abs() / 3600).floor();
      int minutes = ((seconds.abs() % 3600) / 60).floor();
      int secs = (seconds.abs() % 60).floor();
      String sign = seconds < 0 ? '-' : '';
      return '$sign${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }

    Map<String, dynamic> lok = getBhadraLok(moonRasiIndex);

    Map<String, dynamic> parts = {
      'mukha': {
        'start_jd': vishtiStartJd,
        'end_jd': mukhaEndJd,
        'start_time': jdToTime(vishtiStartJd),
        'end_time': jdToTime(mukhaEndJd),
        'ghatis': double.parse(math.min(mukhaGhatis, durationGhatis).toStringAsFixed(2)),
        'status': 'Extremely Inauspicious',
      },
    };

    if (hasPuchha) {
      parts['madhya'] = {
        'start_jd': mukhaEndJd,
        'end_jd': puchhaStartJd,
        'start_time': jdToTime(mukhaEndJd),
        'end_time': jdToTime(puchhaStartJd),
        'ghatis': double.parse(((puchhaStartJd - mukhaEndJd) * 60.0).toStringAsFixed(2)),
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
