/// Port of `astrology/panchanga/doshas/bhadra_calculator.py`.
library;

import '../../astronomy/transit.dart';
import '../../core/py_compat.dart';
import 'bhadra_engine.dart';

/// Bhadra Calculator - Handles Vishti Karana period detection within a
/// range. Ported 1:1 from PHP panchang-core.
class BhadraCalculator {
  BhadraCalculator(this.transitEngine, this.bhadraEngine);

  final TransitEngine transitEngine;
  final BhadraEngine bhadraEngine;

  List<Map<String, Object?>> findBhadraPeriods(
    double jdStart,
    double jdEnd,
    int sunriseTithi,
    String paksha, {
    String? Function(double)? jdToIso,
  }) {
    const vishtiKaranas = [8, 15, 22, 29, 36, 43, 50, 57];
    final bhadraPeriods = <Map<String, Object?>>[];

    var currentJd = jdStart;
    while (currentJd < jdEnd) {
      final angle = transitEngine.getMoonSunAngle(currentJd);
      final karanaNum = pyInt(pyFloorDiv(angle, 6)) + 1;

      if (vishtiKaranas.contains(karanaNum)) {
        final vStartAngle = (karanaNum - 1) * 6.0;
        final vEndAngle = karanaNum * 6.0;

        final vStartJd = transitEngine.findAngleCrossing(
          currentJd,
          vStartAngle,
          -1,
          transitEngine.getMoonSunAngle,
        );
        final vEndJd = transitEngine.findAngleCrossing(
          currentJd,
          vEndAngle,
          1,
          transitEngine.getMoonSunAngle,
        );

        final actualStart = pyMax(jdStart, vStartJd);
        final actualEnd = pyMin(jdEnd, vEndJd);

        if (actualStart < actualEnd) {
          final moonRasi = pyInt(
            pyFloorDiv(transitEngine.getMoonLongitude(actualStart), 30),
          );
          bhadraPeriods.add(
            bhadraEngine.calculateBhadra(
              jdStart,
              vStartJd,
              vEndJd,
              moonRasi,
              sunriseTithi,
              paksha,
              jdToIso: jdToIso,
            ),
          );
        }

        currentJd = vEndJd + 0.01;
      } else {
        final nextKaranaAngle = pyCeil((angle + 0.0001) / 6.0) * 6.0;
        final nextKaranaJd = transitEngine.findAngleCrossing(
          currentJd,
          nextKaranaAngle,
          1,
          transitEngine.getMoonSunAngle,
        );
        currentJd = nextKaranaJd + 0.001;
      }
    }

    return bhadraPeriods;
  }
}
