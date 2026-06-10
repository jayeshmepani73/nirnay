import 'package:nirnay_flutter/src/core/math.dart';

class PanchangaEngine {
  /// Calculate Tithi (1-30).
  int calculateTithi(double sunLon, double moonLon) {
    double angle = AstroMath.normalize(moonLon - sunLon);
    return (angle / 12.0).floor() + 1;
  }

  /// Calculate Nakshatra (0-26).
  int calculateNakshatra(double moonLon) {
    return (moonLon / 13.3333333333).floor();
  }

  /// Calculate Nakshatra Pada (1-4).
  int calculateNakshatraPada(double moonLon) {
    double normalized = AstroMath.normalize(moonLon);
    int nakshatraIndex = (normalized / 13.3333333333).floor();
    double nakshatraStart = nakshatraIndex * 13.3333333333;
    double progress = normalized - nakshatraStart;
    return (progress / 3.3333333333).floor() + 1;
  }

  /// Calculate Yoga (0-26).
  int calculateYoga(double sunLon, double moonLon) {
    double angle = AstroMath.normalize(sunLon + moonLon);
    return (angle / 13.3333333333).floor();
  }

  /// Calculate Karana (1-60).
  int calculateKarana(double sunLon, double moonLon) {
    double angle = AstroMath.normalize(moonLon - sunLon);
    return (angle / 6.0).floor() + 1;
  }

  /// Get Vara (0-6, where 0=Sunday).
  int calculateVara(DateTime time, double sunriseJd, double currentJd) {
    // In Vedic Panchang, Vara changes at sunrise.
    // Ensure we avoid floating point precision issues near sunrise.
    if (currentJd < sunriseJd) {
      return (time.subtract(const Duration(days: 1)).weekday % 7);
    }
    return (time.weekday % 7);
  }
}
