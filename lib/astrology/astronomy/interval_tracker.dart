/// Port of `astronomy/interval_tracker.py`.
library;

import '../core/core.dart' show formatDateTime, getSign, normalize;
import '../core/enums.dart' show Karana, Nakshatra, Rasi, Tithi, Yoga;
import '../core/py_compat.dart';
import 'sun_service.dart';
import 'transit.dart';

const double _nakSpan = 360.0 / 27.0;
const double _padaSpan = 360.0 / 108.0;

/// Interval Tracker - Collects astronomical windows for Tithi, Nakshatra,
/// etc. Ported 1:1 from PHP panchang-core.
class IntervalTracker {
  IntervalTracker(this.transitEngine, this.sunService);

  final TransitEngine transitEngine;
  final SunService sunService;

  List<Map<String, Object>> collectTithiIntervals(
      double jdStart, double jdEnd) {
    final intervals = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 4; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final interval = getTithiIntervalAtJd(cursor + 1e-6);
      final idx = interval['index']! as int;
      intervals.add({
        'index': idx,
        'phase_index': pyIntMod(idx - 1, 15) + 1,
        'name': Tithi.of(idx).getName(),
        'start_jd': interval['start_jd']!,
        'end_jd': interval['end_jd']!,
      });
      cursor = (interval['end_jd']! as double) + 1e-6;
    }
    return intervals;
  }

  Map<String, Object> getTithiIntervalAtJd(double jd) {
    final angle = transitEngine.getMoonSunAngle(jd);
    final tithiIdx = pyInt(pyFloorDiv(angle, 12)) + 1;
    final startJd = transitEngine.findAngleCrossing(
      jd,
      pyIntMod(tithiIdx - 1, 30) * 12.0,
      -1,
      transitEngine.getMoonSunAngle,
    );
    final endJd = transitEngine.findAngleCrossing(
      jd,
      pyIntMod(tithiIdx, 30) * 12.0,
      1,
      transitEngine.getMoonSunAngle,
    );
    return {'index': tithiIdx, 'start_jd': startJd, 'end_jd': endJd};
  }

  List<Map<String, Object>> collectNakshatraIntervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 4; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final moonLon = transitEngine.getMoonLongitude(cursor + 1e-6);
      final nakIdx = pyIntMod(pyInt(pyFloorDiv(moonLon, _nakSpan)), 27);
      final startJd = transitEngine.findAngleCrossing(
        cursor,
        nakIdx * _nakSpan,
        -1,
        transitEngine.getMoonLongitude,
      );
      final endJd = transitEngine.findAngleCrossing(
        cursor,
        (nakIdx + 1) * _nakSpan,
        1,
        transitEngine.getMoonLongitude,
      );
      intervals.add({
        'index': nakIdx,
        'name': Nakshatra.of(nakIdx).getName(),
        'start_jd': startJd,
        'end_jd': endJd,
      });
      cursor = pyMax(cursor + 0.1, endJd + 1e-6);
    }
    return intervals;
  }

  List<Map<String, Object>> collectNakshatra28Intervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 5; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final moonLon = transitEngine.getMoonLongitude(cursor + 1e-6);
      final orderIdx = nakshatra28IndexFromLongitude(moonLon);
      final targetAngle = nextNakshatra28BoundaryAfter(moonLon);
      final endJd = transitEngine.findAngleCrossing(
        cursor,
        targetAngle,
        1,
        transitEngine.getMoonLongitude,
      );
      final segEnd = pyMin(endJd, jdEnd);
      if (segEnd <= cursor) {
        break;
      }
      intervals.add({
        'order_index': orderIdx,
        'name': nakshatra28Name(orderIdx),
        'start_jd': cursor,
        'end_jd': segEnd,
      });
      cursor = segEnd + 1e-6;
    }
    return intervals;
  }

  List<Map<String, Object>> collectNakshatraPadaIntervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 12; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final moonLon = normalize(transitEngine.getMoonLongitude(cursor + 1e-6));
      final nakIdx = pyInt(pyFloorDiv(moonLon, _nakSpan));
      final pada =
          pyInt(pyFloorDiv(moonLon - nakIdx * _nakSpan, _padaSpan)) + 1;
      final startAngle = nakIdx * _nakSpan + (pada - 1) * _padaSpan;
      final targetAngle = pyMin(360, startAngle + _padaSpan);
      final startJd = transitEngine.findAngleCrossing(
        cursor,
        startAngle,
        -1,
        transitEngine.getMoonLongitude,
      );
      final endJd = transitEngine.findAngleCrossing(
        cursor,
        targetAngle,
        1,
        transitEngine.getMoonLongitude,
      );
      intervals.add({
        'nakshatra_index': nakIdx,
        'nakshatra': Nakshatra.of(nakIdx).getName(),
        'pada': pada,
        'start_jd': startJd,
        'end_jd': endJd,
      });
      if (endJd <= cursor) {
        cursor += 0.1;
      } else {
        cursor = endJd + 1e-6;
      }
    }
    return intervals;
  }

  List<Map<String, Object>> collectSunNakshatraIntervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 2; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final sunLon = transitEngine.getSunLongitude(cursor + 1e-6);
      final nakIdx = pyIntMod(pyInt(pyFloorDiv(sunLon, _nakSpan)), 27);
      final targetAngle = (nakIdx + 1) * _nakSpan;
      final endJd = transitEngine.findAngleCrossing(
        cursor,
        targetAngle,
        1,
        transitEngine.getSunLongitude,
      );
      intervals.add({
        'index': nakIdx,
        'name': Nakshatra.of(nakIdx).getName(),
        'start_jd': cursor,
        'end_jd': pyMin(endJd, jdEnd),
      });
      cursor = pyMin(endJd, jdEnd) + 1e-6;
    }
    return intervals;
  }

  List<Map<String, Object>> collectYogaIntervals(double jdStart, double jdEnd) {
    final intervals = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 4; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final sumLon = normalize(transitEngine.getSunMoonSum(cursor + 1e-6));
      final yogaIdx = pyInt(pyFloorDiv(sumLon, _nakSpan));
      final startJd = transitEngine.findAngleCrossing(
        cursor,
        yogaIdx * _nakSpan,
        -1,
        transitEngine.getSunMoonSum,
      );
      final endJd = transitEngine.findAngleCrossing(
        cursor,
        (yogaIdx + 1) * _nakSpan,
        1,
        transitEngine.getSunMoonSum,
      );
      intervals.add({
        'index': yogaIdx + 1,
        'name': Yoga.of(yogaIdx).getName(),
        'start_jd': startJd,
        'end_jd': endJd,
      });
      cursor = pyMax(cursor + 0.1, endJd + 1e-6);
    }
    return intervals;
  }

  List<Map<String, Object>> collectKaranaIntervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 6; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final diff = normalize(transitEngine.getMoonSunAngle(cursor + 1e-6));
      final karIdx = pyInt(pyFloorDiv(diff, 6));
      final startJd = transitEngine.findAngleCrossing(
        cursor,
        karIdx * 6.0,
        -1,
        transitEngine.getMoonSunAngle,
      );
      final endJd = transitEngine.findAngleCrossing(
        cursor,
        (karIdx + 1) * 6.0,
        1,
        transitEngine.getMoonSunAngle,
      );
      final num = karIdx + 1;
      final tithiIdx = pyInt(pyFloorDiv(diff, 12)) + 1;
      final fraction = pyFmod(diff, 12) / 12.0;
      final name = Karana.fromTithi(tithiIdx, fraction).getName();
      intervals.add(
        {'index': num, 'name': name, 'start_jd': startJd, 'end_jd': endJd},
      );
      if (endJd <= cursor) {
        cursor += 0.1;
      } else {
        cursor = endJd + 1e-6;
      }
    }
    return intervals;
  }

  List<Map<String, Object>> collectMoonSignTransitions(
    double jdStart,
    double jdEnd,
    String tz,
  ) {
    final currSign = getSign(transitEngine.getMoonLongitude(jdStart + 1e-6));
    final targetAngle = (currSign + 1) * 30.0;
    final transitionJd = transitEngine.findAngleCrossing(
      jdStart,
      targetAngle,
      1,
      transitEngine.getMoonLongitude,
    );

    if (transitionJd >= jdEnd) {
      return [];
    }

    return [
      {
        'from': Rasi.of(currSign).getName(),
        'to': Rasi.of(pyIntMod(currSign + 1, 12)).getName(),
        'at_jd': transitionJd,
        'at_iso':
            formatDateTime(sunService.jdToDatetimePublic(transitionJd, tz)),
      },
    ];
  }

  List<Map<String, Object>> collectMoonSignWindows(
    double jdStart,
    double jdEnd,
    int targetSignIndex,
    String tz,
  ) {
    final windows = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 3; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final moonLon = transitEngine.getMoonLongitude(cursor + 1e-6);
      final signIdx = pyInt(pyFloorDiv(moonLon, 30));
      final endJd = transitEngine.findAngleCrossing(
        cursor,
        pyIntMod(signIdx + 1, 12) * 30.0,
        1,
        transitEngine.getMoonLongitude,
      );
      final segEnd = pyMin(endJd, jdEnd);
      if (signIdx == targetSignIndex && segEnd > cursor) {
        windows.add({
          'start_jd': cursor,
          'end_jd': segEnd,
          'start': formatDateTime(sunService.jdToDatetimePublic(cursor, tz)),
          'end': formatDateTime(sunService.jdToDatetimePublic(segEnd, tz)),
          'moon_sign': Rasi.of(signIdx).getName(),
        });
      }
      cursor = segEnd + 1e-6;
    }
    return windows;
  }

  List<Map<String, Object>> collectMoonLongitudeRangeWindows(
    double jdStart,
    double jdEnd,
    double rangeStart,
    double rangeEnd,
    String tz,
  ) {
    String iso(double jd) => sunService.jdToDatetimePublic(jd, tz).isoformat();
    final windows = <Map<String, Object>>[];
    var cursor = jdStart;
    for (var i = 0; i < 4; i++) {
      if (cursor >= jdEnd) {
        break;
      }
      final moonLon = normalize(transitEngine.getMoonLongitude(cursor + 1e-6));
      if (rangeStart <= moonLon && moonLon < rangeEnd) {
        final trueStartJd = transitEngine.findAngleCrossing(
          cursor,
          rangeStart,
          -1,
          transitEngine.getMoonLongitude,
        );
        final endJd = transitEngine.findAngleCrossing(
          cursor,
          rangeEnd,
          1,
          transitEngine.getMoonLongitude,
        );
        final segEnd = pyMin(endJd, jdEnd);
        windows.add({
          'start_jd': trueStartJd,
          'end_jd': endJd,
          'start': iso(trueStartJd),
          'end': iso(endJd),
          'visible_start_jd': cursor,
          'visible_end_jd': segEnd,
          'visible_start': iso(cursor),
          'visible_end': iso(segEnd),
        });
        cursor = segEnd + 1e-6;
        continue;
      }
      final target = moonLon < rangeStart ? rangeStart : 360.0;
      final nextJd = transitEngine.findAngleCrossing(
        cursor,
        target,
        1,
        transitEngine.getMoonLongitude,
      );
      if (nextJd <= cursor || nextJd >= jdEnd) {
        break;
      }
      final endJd = transitEngine.findAngleCrossing(
        nextJd,
        rangeEnd,
        1,
        transitEngine.getMoonLongitude,
      );
      final segEnd = pyMin(endJd, jdEnd);
      windows.add({
        'start_jd': nextJd,
        'end_jd': endJd,
        'start': iso(nextJd),
        'end': iso(endJd),
        'visible_start_jd': pyMax(nextJd, jdStart),
        'visible_end_jd': segEnd,
        'visible_start': iso(pyMax(nextJd, jdStart)),
        'visible_end': iso(segEnd),
      });
      cursor = segEnd + 1e-6;
    }
    return windows;
  }

  int nakshatra28IndexFromLongitude(double lon) {
    final norm = normalize(lon);
    final bounds = nakshatra28Boundaries();
    for (var i = 0; i < 28; i++) {
      if (norm >= bounds[i] && norm < bounds[i + 1]) {
        return i;
      }
    }
    return 27;
  }

  double nextNakshatra28BoundaryAfter(double lon) {
    final norm = normalize(lon);
    for (final b in nakshatra28Boundaries()) {
      if (b > norm + 1e-9) {
        return b;
      }
    }
    return 360;
  }

  List<double> nakshatra28Boundaries() => const [
        0.0,
        13.333333333333334,
        26.666666666666668,
        40.0,
        53.333333333333336,
        66.66666666666667,
        80.0,
        93.33333333333334,
        106.66666666666667,
        120.0,
        133.33333333333334,
        146.66666666666669,
        160.0,
        173.33333333333334,
        186.66666666666669,
        200.0,
        213.33333333333334,
        226.66666666666669,
        240.0,
        253.33333333333334,
        266.6666666666667,
        276.6666666666667,
        280.8888888888889,
        293.33333333333337,
        306.6666666666667,
        320.0,
        333.33333333333337,
        346.6666666666667,
        360.0,
      ];

  String nakshatra28Name(int idx) {
    if (idx == 21) {
      return 'Abhijit';
    }
    const m = {
      22: Nakshatra.shravana,
      23: Nakshatra.dhanishta,
      24: Nakshatra.shatabhisha,
      25: Nakshatra.purvaBhadrapada,
      26: Nakshatra.uttaraBhadrapada,
      27: Nakshatra.revati,
    };
    return (m[idx] ?? Nakshatra.of(idx)).getName();
  }
}
