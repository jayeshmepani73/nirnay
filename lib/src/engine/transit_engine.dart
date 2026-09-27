import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';

class TransitEngine {
  static double getMoonLongitude(JmeEph jme, double jd) =>
      SunService(jme).getBodyLongitude(jd, JME_BODY_MOON);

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
    final step = 0.25 * direction;
    const maxSteps = 500;

    var jd1 = jd0;
    var f0 = _signedDiff(angleFn(jd1), targetAngle);
    var jd2 = jd1;
    var f1 = f0;

    for (var i = 0; i < maxSteps; i++) {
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

    var low = (jd1 < jd2) ? jd1 : jd2;
    var high = (jd1 > jd2) ? jd1 : jd2;
    var fLow = _signedDiff(angleFn(low), targetAngle);
    // Bisection method
    for (var i = 0; i < 40; i++) {
      final mid = (low + high) / 2.0;
      final fMid = _signedDiff(angleFn(mid), targetAngle);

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
