/// Port of `astronomy/transit.py`.
library;

import '../core/core.dart' show normalize, signedDiff;
import '../core/py_compat.dart';
import 'jme_compat.dart' as jme;

/// Start index of Python `seq[start:]` for a sequence of length [n].
int _pySliceStart(int start, int n) {
  if (start < 0) {
    final s = n + start;
    return s < 0 ? 0 : s;
  }
  return start > n ? n : start;
}

/// Transit Engine - Handles astronomical crossing and low-level math.
/// Ported 1:1 from PHP panchang-core.
///
/// Python takes the `jme` module as an argument; Dart always uses
/// `jme_compat`.
const double crossingSettleHalfWidthDays = 1.0e-5;

/// Settle a crossing estimate onto the first double at which the angle
/// reached the target.
///
/// Searches started from different days stop their secant iterations at
/// slightly different points; bisecting a fixed-width bracket down to
/// adjacent doubles makes every caller land on the same instant for the same
/// physical crossing.
double settleAngleCrossing(
  double estimate,
  double targetAngle,
  double Function(double) angleFn,
) {
  var low = estimate - crossingSettleHalfWidthDays;
  var high = estimate + crossingSettleHalfWidthDays;
  final lowBefore = signedDiff(angleFn(low), targetAngle) < 0.0;
  final highBefore = signedDiff(angleFn(high), targetAngle) < 0.0;
  if (lowBefore == highBefore) {
    return estimate;
  }
  while (true) {
    final mid = (low + high) / 2.0;
    if (mid <= low || mid >= high) {
      break;
    }
    final offset = signedDiff(angleFn(mid), targetAngle);
    if ((offset < 0.0) == lowBefore && offset != 0.0) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return high;
}

class TransitEngine {
  TransitEngine({
    int bodyLongitudeCacheMax = 5000,
    int bodyLongitudeCacheTrimTo = 2500,
  })  : cacheMax = bodyLongitudeCacheMax,
        cacheTrimTo = bodyLongitudeCacheTrimTo;

  Map<String, double> bodyLongitudeCache = {};
  final int cacheMax;
  final int cacheTrimTo;

  void clearCache() {
    bodyLongitudeCache = {};
  }

  /// Find a crossing with a bounded jump and bracketed secant/bisection.
  double findAngleCrossing(
    double jd0,
    double targetAngle,
    int direction,
    double Function(double) angleFn,
  ) {
    final curAngle = angleFn(jd0);
    var f0 = signedDiff(curAngle, targetAngle);
    if (f0 == 0.0) {
      return jd0;
    }

    // Fast-forward starting point when crossing is far away in search
    // direction.
    var dist = direction > 0
        ? normalize(targetAngle - curAngle)
        : normalize(curAngle - targetAngle);
    if (dist == 0.0) {
      dist = 360.0;
    }

    // Bound lunar motion at 15.5 deg/day. Estimate slower solar motion so
    // sign transitions do not require a quarter-day scan over many weeks.
    var speedBound = 15.5;
    final probeAngle = angleFn(jd0 + direction * 0.25);
    final estimatedRate = signedDiff(probeAngle, curAngle) / (direction * 0.25);
    if (0.0 < estimatedRate && estimatedRate < 10.0) {
      speedBound = pyMax(0.25, estimatedRate * 1.35 + 0.05);
    }
    final safeJumpDays = pyMax(0, (dist / speedBound) * 0.75);
    var jd1 = jd0 + (direction * safeJumpDays);
    f0 = signedDiff(angleFn(jd1), targetAngle);

    final step = 0.25 * direction;
    var jd2 = jd1;
    for (var i = 0; i < 500; i++) {
      jd2 = jd1 + step;
      final f1 = signedDiff(angleFn(jd2), targetAngle);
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

    var low = pyMin(jd1, jd2);
    var high = pyMax(jd1, jd2);
    var fLow = signedDiff(angleFn(low), targetAngle);
    var fHigh = signedDiff(angleFn(high), targetAngle);

    // Secant interpolation converges quickly for smooth longitude motion;
    // midpoint fallback keeps the bracket safe when progress stalls.
    for (var i = 0; i < 20; i++) {
      final width = high - low;
      if (width < 1e-6) {
        break;
      }
      final denominator = fHigh - fLow;
      var mid = denominator == 0.0
          ? (low + high) / 2.0
          : low - fLow * width / denominator;
      final margin = width * 0.05;
      if (mid <= low + margin || mid >= high - margin) {
        mid = (low + high) / 2.0;
      }
      final fMid = signedDiff(angleFn(mid), targetAngle);
      if (fMid.abs() < 1e-6) {
        return settleAngleCrossing(mid, targetAngle, angleFn);
      }
      if ((fLow < 0 && fMid > 0) || (fLow > 0 && fMid < 0)) {
        high = mid;
        fHigh = fMid;
      } else {
        low = mid;
        fLow = fMid;
      }
    }
    return settleAngleCrossing((low + high) / 2.0, targetAngle, angleFn);
  }

  double calcBodyAtJd(double jd, int planet, int flags) {
    final cacheKey = '${pyFormatG(jd, 17)}|$planet|$flags';
    final cached = bodyLongitudeCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    final List<double> res;
    if (jme.getSidMode().$1 == jme.sidmTrueCitra) {
      (res, _) = jme.calcUt(jd, planet, flags);
    } else {
      (res, _) = jme.withSiderealMode(
        jme.sidmTrueCitra,
        () => jme.calcUt(jd, planet, flags),
      );
    }
    final value = normalize(res[0]);
    if (bodyLongitudeCache.length >= cacheMax) {
      // Keep the most recently inserted keys (insertion-ordered map).
      final items = bodyLongitudeCache.entries.toList();
      bodyLongitudeCache = Map.fromEntries(
        items.sublist(_pySliceStart(-cacheTrimTo, items.length)),
      );
    }
    bodyLongitudeCache[cacheKey] = value;
    return value;
  }

  static const int _sidFlags = jme.flgJme | jme.flgSidereal;

  double getMoonSunAngle(double jd) => normalize(
        calcBodyAtJd(jd, jme.moon, _sidFlags) -
            calcBodyAtJd(jd, jme.sun, _sidFlags),
      );

  double getSunLongitude(double jd) => calcBodyAtJd(jd, jme.sun, _sidFlags);

  /// Tropical (non-sidereal) sun longitude — PHP getTropicalSunLongitude.
  double getTropicalSunLongitude(double jd) =>
      calcBodyAtJd(jd, jme.sun, jme.flgJme);

  double getMoonLongitude(double jd) => calcBodyAtJd(jd, jme.moon, _sidFlags);

  double getSunMoonSum(double jd) => normalize(
        calcBodyAtJd(jd, jme.sun, _sidFlags) +
            calcBodyAtJd(jd, jme.moon, _sidFlags),
      );
}
