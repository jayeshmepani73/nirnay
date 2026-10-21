import 'dart:math' as math;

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
    final curAngle = angleFn(jd0);
    var f0 = _signedDiff(curAngle, targetAngle);
    if (f0 == 0.0) {
      return jd0;
    }

    // Fast-forward starting point when crossing is far away in search direction.
    var dist = direction > 0
        ? AstroMath.normalize(targetAngle - curAngle)
        : AstroMath.normalize(curAngle - targetAngle);
    if (dist == 0.0) {
      dist = 360.0;
    }

    // Bound lunar motion at 15.5 deg/day. Estimate slower solar motion so
    // sign transitions do not require a quarter-day scan over many weeks.
    var speedBound = 15.5;
    final probeAngle = angleFn(jd0 + direction * 0.25);
    final estimatedRate =
        _signedDiff(probeAngle, curAngle) / (direction * 0.25);
    if (estimatedRate > 0.0 && estimatedRate < 10.0) {
      speedBound = math.max(0.25, estimatedRate * 1.35 + 0.05);
    }
    final safeJumpDays = (dist / speedBound) * 0.75;
    var jd1 = jd0 + (direction * (safeJumpDays > 0.0 ? safeJumpDays : 0.0));
    f0 = _signedDiff(angleFn(jd1), targetAngle);

    final step = 0.25 * direction;
    const maxSteps = 500;
    var jd2 = jd1;
    var f1 = f0;

    for (var i = 0; i < maxSteps; i++) {
      jd2 = jd1 + step;
      f1 = _signedDiff(angleFn(jd2), targetAngle);

      if (f0 == 0.0) {
        return settleAngleCrossing(jd1, targetAngle, angleFn);
      }

      if ((f1 - f0).abs() < 180.0 &&
          ((f0 < 0 && f1 > 0) || (f0 > 0 && f1 < 0))) {
        break;
      }

      jd1 = jd2;
      f0 = f1;
    }

    var low = (jd1 < jd2) ? jd1 : jd2;
    var high = (jd1 > jd2) ? jd1 : jd2;
    var fLow = _signedDiff(angleFn(low), targetAngle);
    // Bracketed secant with midpoint fallback.
    var fHigh = _signedDiff(angleFn(high), targetAngle);
    // Secant interpolation converges quickly for smooth longitude motion;
    // midpoint fallback keeps the bracket safe when progress stalls.
    for (var i = 0; i < 20; i++) {
      final range = high - low;
      if (range < 1e-6) {
        break;
      }
      final denominator = fHigh - fLow;
      var mid = denominator == 0.0
          ? (low + high) / 2.0
          : low - fLow * range / denominator;
      final margin = range * 0.05;
      if (mid <= low + margin || mid >= high - margin) {
        mid = (low + high) / 2.0;
      }
      final fMid = _signedDiff(angleFn(mid), targetAngle);

      if (fMid.abs() < 1e-6) {
        return settleAngleCrossing(mid, targetAngle, angleFn);
      }

      if (fLow * fMid < 0) {
        high = mid;
        fHigh = fMid;
      } else {
        low = mid;
        fLow = fMid;
      }
    }

    return settleAngleCrossing((low + high) / 2.0, targetAngle, angleFn);
  }

  static const double _crossingSettleHalfWidthDays = 1.0e-5;

  /// Settle a crossing estimate onto the first double at which the angle has
  /// reached the target. Searches started from different days stop their secant
  /// iterations at slightly different points; bisecting a fixed-width bracket down
  /// to adjacent doubles makes every caller land on the same instant.
  static double settleAngleCrossing(
    double estimate,
    double targetAngle,
    double Function(double jd) angleFn,
  ) {
    var low = estimate - _crossingSettleHalfWidthDays;
    var high = estimate + _crossingSettleHalfWidthDays;
    final lowBefore = _signedDiff(angleFn(low), targetAngle) < 0.0;
    final highBefore = _signedDiff(angleFn(high), targetAngle) < 0.0;
    if (lowBefore == highBefore) {
      return estimate;
    }
    while (true) {
      final mid = (low + high) / 2.0;
      if (mid <= low || mid >= high) {
        break;
      }
      final offset = _signedDiff(angleFn(mid), targetAngle);
      if ((offset < 0.0) == lowBefore && offset != 0.0) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return high;
  }

  static double _signedDiff(double angle, double target) {
    var diff = AstroMath.normalize(angle - target);
    if (diff > 180.0) {
      diff -= 360.0;
    }
    return diff;
  }
}
