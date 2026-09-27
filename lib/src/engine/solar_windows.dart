import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';

class SolarWindowBuilder {
  SolarWindowBuilder(this.sunService);
  final SunService sunService;

  List<Map<String, dynamic>> buildSolarWindows(double startJd, double endJd,
      List<double> boundaries, String Function(double) nameResolver) {
    boundaries.sort();
    double cursor = TransitEngine.findAngleCrossing(
        startJd,
        _previousBoundary(
            sunService.getBodyLongitude(startJd + 0.0001, JME_BODY_SUN),
            boundaries),
        -1,
        (jd) => sunService.getBodyLongitude(jd, JME_BODY_SUN));

    final windows = <Map<String, dynamic>>[];

    while (cursor < endJd) {
      final double sunLon =
          sunService.getBodyLongitude(cursor + 0.0001, JME_BODY_SUN);
      final target = _nextBoundary(sunLon, boundaries);
      final double nextJd = TransitEngine.findAngleCrossing(cursor + 0.0001,
          target, 1, (jd) => sunService.getBodyLongitude(jd, JME_BODY_SUN));

      if (nextJd > startJd) {
        windows.add({
          'name': nameResolver(sunLon),
          'start_jd': cursor,
          'end_jd': nextJd,
        });
      }
      cursor = nextJd;
    }

    return windows;
  }

  double _nextBoundary(double lon, List<double> boundaries) {
    for (final b in boundaries) {
      if (b > lon + 0.0001) return b;
    }
    return boundaries.first;
  }

  double _previousBoundary(double lon, List<double> boundaries) {
    for (final b in boundaries.reversed) {
      if (b < lon - 0.0001) return b;
    }
    return boundaries.last;
  }

  // --- Implementations for specific windows ---

  List<Map<String, dynamic>> buildAyanaWindows(double startJd, double endJd) =>
      buildSolarWindows(
          startJd,
          endJd,
          [90.0, 270.0],
          (lon) => lon >= 270.0 || lon < 90.0
              ? 'Northward Course'
              : 'Southward Course');

  List<Map<String, dynamic>> buildRituWindows(double startJd, double endJd) =>
      buildSolarWindows(
          startJd, endJd, [30.0, 90.0, 150.0, 210.0, 270.0, 330.0], (lon) {
        if (lon >= 330.0 || lon < 30.0) return 'Spring';
        if (lon >= 30.0 && lon < 90.0) return 'Summer';
        if (lon >= 90.0 && lon < 150.0) return 'Monsoon';
        if (lon >= 150.0 && lon < 210.0) return 'Autumn';
        if (lon >= 210.0 && lon < 270.0) return 'Pre-Winter';
        return 'Winter';
      });
}
