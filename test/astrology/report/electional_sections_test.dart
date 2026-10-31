@Tags(['report'])
library;

// The moment-only sections computed without birth data equal the ones in
// the full natal report for the same moment and place.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/config.dart' as config;
import 'package:nirnay_flutter/astrology/core/runtime_clock.dart';
import 'package:nirnay_flutter/astrology/report/natal_report.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart'
    show liveSections;

import '../parity_support.dart';

void main() {
  test('electional sections match the natal report', () {
    if (!ensureJme()) {
      markTestSkipped('no kernel');
      return;
    }
    const iso = '2026-10-31T06:00:00Z';
    configureRun(const [], const {'ASTRO_NOW_UTC': iso});
    final out = Directory.systemTemp.createTempSync('electional_');
    addTearDown(() => out.deleteSync(recursive: true));
    final full = NatalReport(
      birth: Map.of(config.birth),
      current: config.current,
      nowUtc: parseUtcInstant(iso),
      outDir: out.path,
      yogaDbPath: 'assets/astrology/yogas_merged_comprehensive.json',
    )..run();
    final want = liveSections(full.exported);
    final got = liveSections(electionalSections(
        place: config.current, nowUtc: parseUtcInstant(iso)));
    expect(got.keys, hasLength(7));
    for (final k in got.keys) {
      final w = Map<String, Object?>.of(want[k]! as Map<String, Object?>);
      if (k == 'Panchanga_Muhurta/Muhurta_Report') {
        w
          ..remove('Tarabala')
          ..remove('Chandrabala');
      }
      expect(got[k], w, reason: k);
    }
    final ref = liveSections(referenceSections());
    expect(ref.keys, hasLength(7));
    for (final k in ref.keys) {
      expect(ref[k], want[k], reason: k);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
