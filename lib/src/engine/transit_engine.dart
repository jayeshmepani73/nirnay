import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';

class TransitEngine {
  static double getMoonLongitude(JmeEph jme, double jd) {
    return SunService(jme).getBodyLongitude(jd, JME_BODY_MOON);
  }

  static double getMoonSunAngle(JmeEph jme, double jd) {
    final sunLongitude = SunService(jme).getBodyLongitude(jd, JME_BODY_SUN);
    final moonLongitude = getMoonLongitude(jme, jd);
    return AstroMath.normalize(moonLongitude - sunLongitude);
  }

  /// Find the exact Julian Day when an angle crosses a target value.
  /// Equivalent to `findAngleCrossing` in PHP.
  static double findAngleCrossing(
    double jd0,
    double targetAngle,
    int direction,
    double Function(double) angleFn,
  ) {
    double step = 0.25 * direction;
    int maxSteps = 500;

    double jd1 = jd0;
    double f0 = _signedDiff(angleFn(jd1), targetAngle);
    double jd2 = jd1;
    double f1 = f0;

    for (int i = 0; i < maxSteps; i++) {
      jd2 = jd1 + step;
      f1 = _signedDiff(angleFn(jd2), targetAngle);

      if (f0 == 0.0) {
        return jd1;
      }

      if (f0 == 0.0 ||
          ((f1 - f0).abs() < 180.0 &&
              ((f0 < 0 && f1 > 0) || (f0 > 0 && f1 < 0)))) {
        break;
      }

      jd1 = jd2;
      f0 = f1;
    }

    double low = (jd1 < jd2) ? jd1 : jd2;
    double high = (jd1 > jd2) ? jd1 : jd2;
    double fLow = _signedDiff(angleFn(low), targetAngle);
    // Bisection method
    for (int i = 0; i < 40; i++) {
      double mid = (low + high) / 2.0;
      double fMid = _signedDiff(angleFn(mid), targetAngle);

      if (fMid == 0.0) {
        return mid;
      }

      if (fLow * fMid < 0) {
        high = mid;
      } else {
        low = mid;
        fLow = fMid;
      }
    }

    return (low + high) / 2.0;
  }

  static double _signedDiff(double angle, double target) {
    double diff = AstroMath.normalize(angle - target);
    if (diff > 180.0) {
      diff -= 360.0;
    }
    return diff;
  }
}
