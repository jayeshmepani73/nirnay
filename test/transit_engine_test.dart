import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';

void main() {
  test('TransitEngine exposes moon longitude and normalized moon-sun angle',
      () {
    final jme = JmeEph();
    jme.configureEngine('MOSHIER');

    final jd =
        jme.bindings.jme_julian_day(2026, 6, 24, 12, JME_CALENDAR_GREGORIAN);
    final moonLongitude = TransitEngine.getMoonLongitude(jme, jd);
    final moonSunAngle = TransitEngine.getMoonSunAngle(jme, jd);

    expect(moonLongitude, inInclusiveRange(0.0, 360.0));
    expect(moonSunAngle, inInclusiveRange(0.0, 360.0));
    expect(
      moonSunAngle,
      closeTo(AstroMath.normalize(moonSunAngle), 1e-9),
    );
  });

  test('True Citra longitude uses the requested instant without interpolation',
      () {
    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final jd =
        jme.bindings.jme_julian_day(2026, 6, 1, 12, JME_CALENDAR_GREGORIAN);
    final ayanamsa = ayanamsaUt(jme, jd);
    final sidereal = SunService(jme).getBodyLongitude(jd, JME_BODY_MOON);
    final tropicalValues = calloc<Double>(6);
    final error = calloc<Char>(256);

    try {
      final rc = jme.bindings.jme_calc_ut(
        jd,
        JME_BODY_MOON,
        JME_CALC_HIGH_PRECISION | JME_CALC_NO_ABERRATION,
        tropicalValues,
        error,
      );
      expect(rc, JME_OK);
      expect(
        AstroMath.normalize(tropicalValues[0] - ayanamsa),
        closeTo(sidereal, 1e-10),
      );
    } finally {
      calloc.free(tropicalValues);
      calloc.free(error);
    }
  });

  test('optimized tithi crossing matches a tightly bisected JME root', () {
    final jme = JmeEph();
    jme.configureEngine('MOSHIER');
    final start =
        jme.bindings.jme_julian_day(2026, 6, 1, 0, JME_CALENDAR_GREGORIAN);
    double angleAt(double jd) => TransitEngine.getMoonSunAngle(jme, jd);
    final startAngle = angleAt(start);
    final target = ((startAngle / 12).floor() + 1) * 12.0 % 360.0;
    final optimized = TransitEngine.findAngleCrossing(
      start,
      target,
      1,
      angleAt,
    );

    double signedDifference(double angle) {
      var diff = AstroMath.normalize(angle - target);
      if (diff > 180) diff -= 360;
      return diff;
    }

    var low = start;
    var fLow = signedDifference(angleAt(low));
    late double high;
    var bracketed = false;
    for (var index = 1; index <= 1000; index++) {
      high = start + index * 0.05;
      final fHigh = signedDifference(angleAt(high));
      if (fLow <= 0 && fHigh >= 0 && fHigh - fLow < 180) {
        bracketed = true;
        break;
      }
      low = high;
      fLow = fHigh;
    }
    expect(bracketed, isTrue);

    for (var index = 0; index < 70; index++) {
      final mid = (low + high) / 2;
      final fMid = signedDifference(angleAt(mid));
      if ((fLow < 0 && fMid > 0) || (fLow > 0 && fMid < 0)) {
        high = mid;
      } else {
        low = mid;
        fLow = fMid;
      }
    }
    final reference = (low + high) / 2;
    expect((optimized - reference).abs() * 86400, lessThan(0.001));
  });
}
