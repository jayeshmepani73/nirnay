import 'package:nirnay_flutter/src/core/zodiac_division.dart';

import 'package:nirnay_flutter/src/core/math.dart';

class PanchangaEngine {
  /// Calculate Tithi (1-30).
  int calculateTithi(double sunLon, double moonLon) {
    final angle = AstroMath.normalize(moonLon - sunLon);
    return (angle / 12.0).floor() + 1;
  }

  /// Calculate Nakshatra (0-26).
  int calculateNakshatra(double moonLon) => nakshatraIndex(moonLon);

  /// Calculate Nakshatra Pada (1-4).
  int calculateNakshatraPada(double moonLon) => nakshatraPada(moonLon);

  /// Calculate Yoga (0-26).
  int calculateYoga(double sunLon, double moonLon) =>
      zodiacSegment(AstroMath.normalize(sunLon + moonLon), 27);

  /// Calculate Karana (1-60).
  int calculateKarana(double sunLon, double moonLon) {
    final angle = AstroMath.normalize(moonLon - sunLon);
    return (angle / 6.0).floor() + 1;
  }

  /// Get Vara (0-6, where 0=Sunday).
  int calculateVara(DateTime time, double sunriseJd, double currentJd) {
    // In Vedic Panchang, Vara changes at sunrise.
    // Ensure we avoid floating point precision issues near sunrise.
    if (currentJd < sunriseJd) {
      return time.subtract(const Duration(days: 1)).weekday % 7;
    }
    return time.weekday % 7;
  }
}
