import 'package:nirnay_flutter/src/core/zodiac_division.dart';

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';
import 'package:nirnay_flutter/src/core/math.dart';

class WindowBuilder {
  WindowBuilder(this.sunService);
  final SunService sunService;

  /// Find Tithi boundaries (Moon-Sun diff crosses multiples of 12)
  List<Map<String, dynamic>> buildTithiWindows(double startJd, double endJd) =>
      _buildWindows(
          startJd,
          endJd,
          12,
          (jd) => AstroMath.normalize(
              sunService.getBodyLongitude(jd, JME_BODY_MOON) -
                  sunService.getBodyLongitude(jd, JME_BODY_SUN)),
          (angle) => (angle / 12.0).floor() + 1);

  /// Find Nakshatra boundaries (Moon crosses multiples of 13.333...)
  List<Map<String, dynamic>> buildNakshatraWindows(
          double startJd, double endJd) =>
      _buildWindows(
          startJd,
          endJd,
          360.0 / 27.0,
          (jd) => sunService.getBodyLongitude(jd, JME_BODY_MOON),
          nakshatraIndex);

  /// Find Yoga boundaries (Moon+Sun crosses multiples of 13.333...)
  List<Map<String, dynamic>> buildYogaWindows(double startJd, double endJd) =>
      _buildWindows(
          startJd,
          endJd,
          360.0 / 27.0,
          (jd) => AstroMath.normalize(
              sunService.getBodyLongitude(jd, JME_BODY_MOON) +
                  sunService.getBodyLongitude(jd, JME_BODY_SUN)),
          (angle) => zodiacSegment(angle, 27));

  /// Find Karana boundaries (Moon-Sun diff crosses multiples of 6)
  List<Map<String, dynamic>> buildKaranaWindows(double startJd, double endJd) =>
      _buildWindows(
          startJd,
          endJd,
          6,
          (jd) => AstroMath.normalize(
              sunService.getBodyLongitude(jd, JME_BODY_MOON) -
                  sunService.getBodyLongitude(jd, JME_BODY_SUN)),
          (angle) => (angle / 6.0).floor() + 1);

  /// Find Nakshatra Pada boundaries (Moon crosses multiples of 3.333...).
  List<Map<String, dynamic>> buildNakshatraPadaWindows(
      double startJd, double endJd) {
    const padaStep = 360.0 / 108.0;
    return _buildWindows(
        startJd,
        endJd,
        padaStep,
        (jd) => sunService.getBodyLongitude(jd, JME_BODY_MOON),
        (angle) => zodiacSegment(angle, 108));
  }

  /// Find Moon rashi (sign) boundaries (Moon crosses multiples of 30°).
  List<Map<String, dynamic>> buildMoonSignWindows(
          double startJd, double endJd) =>
      _buildWindows(
        startJd,
        endJd,
        30,
        (jd) => sunService.getBodyLongitude(jd, JME_BODY_MOON),
        rashiIndex,
      );

  /// General boundary finder for cyclic angles.
  List<Map<String, dynamic>> _buildWindows(
      double startJd,
      double endJd,
      double stepAngle,
      double Function(double) angleFn,
      int Function(double) indexFn) {
    final windows = <Map<String, dynamic>>[];
    final cursor = startJd;

    final isOneBased = stepAngle == 12.0 || stepAngle == 6.0;

    // Find the very first boundary before startJd
    final initialAngle = angleFn(cursor + 0.0001);
    var currentIndex = indexFn(initialAngle);

    var targetAngle =
        isOneBased ? (currentIndex - 1) * stepAngle : currentIndex * stepAngle;
    if (targetAngle >= 360.0) targetAngle -= 360.0;

    var windowStart =
        TransitEngine.findAngleCrossing(startJd, targetAngle, -1, angleFn);

    while (windowStart < endJd) {
      var windowEndAngle = isOneBased
          ? currentIndex * stepAngle
          : (currentIndex + 1) * stepAngle;
      if (windowEndAngle >= 360.0) windowEndAngle -= 360.0;

      final windowEnd = TransitEngine.findAngleCrossing(
          windowStart + 0.01, windowEndAngle, 1, angleFn);

      if (windowEnd > startJd) {
        windows.add({
          'index': currentIndex,
          'start_jd': windowStart,
          'end_jd': windowEnd,
        });
      }

      windowStart = windowEnd;
      final numDivisions = (360.0 / stepAngle).round();
      if (isOneBased) {
        currentIndex = currentIndex + 1;
        if (currentIndex > numDivisions) {
          currentIndex = 1;
        }
      } else {
        currentIndex = (currentIndex + 1) % numDivisions;
      }
    }

    return windows;
  }
}
