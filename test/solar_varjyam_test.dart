import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/almanac/electional_engine.dart';
import 'package:nirnay_flutter/src/engine/classical_periods.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';

// Published 2026 equinox and solstice instants (USNO, rounded to the minute).
final _cardinalPoints = <double, DateTime>{
  0: DateTime.utc(2026, 3, 20, 14, 46),
  90: DateTime.utc(2026, 6, 21, 8, 24),
  180: DateTime.utc(2026, 9, 23, 0, 5),
  270: DateTime.utc(2026, 12, 21, 20, 50),
};

double _jdOf(DateTime utc) =>
    utc.millisecondsSinceEpoch / 86400000.0 + 2440587.5;

void _expectCardinalPoints(JmeEph jme) {
  final sun = SunService(jme);
  for (final entry in _cardinalPoints.entries) {
    double offset(double jd) {
      final tropical =
          sun.getBodyLongitude(jd, JME_BODY_SUN) + ayanamsaUt(jme, jd);
      return (tropical - entry.key + 540.0) % 360.0 - 180.0;
    }

    final publishedJd = _jdOf(entry.value);
    var lo = publishedJd - 0.5;
    var hi = publishedJd + 0.5;
    expect(offset(lo), lessThan(0.0));
    expect(offset(hi), greaterThan(0.0));
    for (var i = 0; i < 60; i++) {
      final mid = (lo + hi) / 2.0;
      if (offset(mid) < 0.0) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final errorSeconds = (lo - publishedJd).abs() * 86400.0;
    expect(errorSeconds, lessThan(60.0), reason: '${entry.value}');
  }
}

void main() {
  final kernel = File('assets/kernels/de440s.bsp');
  test(
    'apparent Sun reaches the cardinal points at the published 2026 instants',
    () {
      _expectCardinalPoints(
          JmeEph()..configureEngine('JPL', jplFile: kernel.absolute.path));
    },
    skip: kernel.existsSync()
        ? false
        : 'assets/kernels/de440s.bsp is not present',
  );

  test('Mula Varjyam windows start after 20 and 56 ghatis', () {
    final engine = ClassicalPeriodsEngine(JmeEph()..configureEngine('MOSHIER'));
    const mulaStart = 2461329.5523;
    const mulaEnd = 2461330.6771;
    final windows = engine
        .calculateVarjyamAmritaWindows(
          nakshatraWindows: [
            {'index': 18, 'start_jd': mulaStart, 'end_jd': mulaEnd},
          ],
          scopeStartJd: mulaStart,
          scopeEndJd: mulaEnd,
        )
        .where((w) => w['type'] == 'varjyam')
        .toList();

    const duration = mulaEnd - mulaStart;
    expect(windows.map((w) => w['offset_ghati']), [20.0, 56.0]);
    expect(windows[0]['window_start_jd'], mulaStart + (duration * 20 / 60.0));
    expect(windows[0]['window_end_jd'], mulaStart + (duration * 24 / 60.0));
    expect(windows[1]['window_start_jd'], mulaStart + (duration * 56 / 60.0));
    expect(windows[1]['window_end_jd'], mulaEnd);
  });

  test('electional Visha Ghati reads the Varjyam table', () {
    for (var number = 1; number <= 27; number++) {
      expect(
        ElectionalEvaluator.calculateVarjyam(
            number)['visha_ghati_start_constants'],
        ClassicalPeriodsEngine.nakshatraAmritaVarjyam[number - 1]['varjyam'],
      );
    }
    expect(
      [2, 12, 19, 20, 26].map((n) => ElectionalEvaluator.calculateVarjyam(
          n)['visha_ghati_start_constants']),
      [
        [24],
        [18],
        [20, 56],
        [24],
        [24],
      ],
    );
  });
}
