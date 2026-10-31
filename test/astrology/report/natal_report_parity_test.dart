@Tags(['report'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/config.dart' as config;
import 'package:nirnay_flutter/astrology/core/runtime_clock.dart';
import 'package:nirnay_flutter/astrology/report/natal_report.dart';

import '../parity_support.dart';

/// Compares the Dart report tree with a Python main.py output tree produced
/// with ASTRO_NOW_UTC=2026-10-31T06:00:00Z. Point NATAL_REPORT_GOLDEN at it.
void main() {
  final golden = Platform.environment['NATAL_REPORT_GOLDEN'] ?? '';
  final skip = golden.isEmpty || !Directory(golden).existsSync()
      ? 'NATAL_REPORT_GOLDEN not set'
      : null;

  test('report files match the Python output byte for byte', () {
    ensureJme();
    const iso = '2026-10-31T06:00:00Z';
    configureRun(const [], const {'ASTRO_NOW_UTC': iso});
    // NATAL_REPORT_OUT keeps the generated tree for inspection.
    final keep = Platform.environment['NATAL_REPORT_OUT'];
    final out = keep != null
        ? (Directory(keep)..createSync(recursive: true))
        : Directory.systemTemp.createTempSync('natal_report_');
    if (keep == null) {
      addTearDown(() => out.deleteSync(recursive: true));
    }
    NatalReport(
      birth: config.birth,
      current: config.current,
      nowUtc: parseUtcInstant(iso),
      outDir: out.path,
      yogaDbPath: 'assets/astrology/yogas_merged_comprehensive.json',
    ).run();
    final files = out.listSync(recursive: true).whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(files, isNotEmpty);
    final bad = <String>[];
    for (final f in files) {
      final rel = f.path.substring(out.path.length + 1);
      final g = File('$golden/$rel');
      if (!g.existsSync()) {
        bad.add('missing in golden: $rel');
      } else if (g.readAsStringSync() != f.readAsStringSync()) {
        bad.add('differs: $rel');
      }
    }
    // ignore: avoid_print
    print('checked ${files.length} report files');
    expect(bad, isEmpty, reason: '${files.length} files checked');
  }, skip: skip, timeout: const Timeout(Duration(minutes: 20)));

  test('dosha analysis matches the Natal_Horoscope_Analysis block', () {
    ensureJme();
    const iso = '2026-10-31T06:00:00Z';
    configureRun(const [], const {'ASTRO_NOW_UTC': iso});
    final r = NatalReport(
      birth: config.birth,
      current: config.current,
      nowUtc: parseUtcInstant(iso),
      outDir: Directory.systemTemp.createTempSync('dosha_').path,
      yogaDbPath: 'assets/astrology/yogas_merged_comprehensive.json',
    )..core();
    final g = jsonDecode(
        File('$golden/Core_Horoscope/Natal_Horoscope_Analysis.json')
            .readAsStringSync()) as Map;
    expect(jsonEncode(r.doshaAnalysis()), jsonEncode(g['Dosha_Analysis']));
  }, skip: skip);
}
