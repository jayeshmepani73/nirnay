import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';

void main() {
  test('TransitEngine exposes moon longitude and normalized moon-sun angle',
      () {
    final jme = JmeEph();
    jme.configureEngine('MOSHIER');

    final jd =
        jme.bindings.jme_julian_day(2026, 6, 24, 12.0, JME_CALENDAR_GREGORIAN);
    final moonLongitude = TransitEngine.getMoonLongitude(jme, jd);
    final moonSunAngle = TransitEngine.getMoonSunAngle(jme, jd);

    expect(moonLongitude, inInclusiveRange(0.0, 360.0));
    expect(moonSunAngle, inInclusiveRange(0.0, 360.0));
    expect(
      moonSunAngle,
      closeTo(AstroMath.normalize(moonSunAngle), 1e-9),
    );
  });
}
