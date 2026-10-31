@Tags(['report'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart'
    show withEngineSession;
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
    _expectGolden(out, golden);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 20)));

  test(
      'the app path (memoized sessions, deferred marriage step) writes '
      'the same files', () {
    ensureJme();
    const iso = '2026-10-31T06:00:00Z';
    final out = Directory.systemTemp.createTempSync('natal_app_');
    addTearDown(() => out.deleteSync(recursive: true));
    final r = withEngineSession(() {
      configureRun(const [], const {'ASTRO_NOW_UTC': iso});
      return NatalReport(
        birth: config.birth,
        current: config.current,
        nowUtc: parseUtcInstant(iso),
        outDir: out.path,
        yogaDbPath: 'assets/astrology/yogas_merged_comprehensive.json',
      )..runPrimary();
    });
    // Another task between the two steps (another instant, other modes).
    final other = Directory.systemTemp.createTempSync('natal_other_');
    addTearDown(() => other.deleteSync(recursive: true));
    withEngineSession(() {
      final now = configureRun(const ['--now', '2027-01-01T00:00:00Z'], {});
      NatalReport(
        birth: config.birth,
        current: config.current,
        nowUtc: now,
        outDir: other.path,
        yogaDbPath: 'assets/astrology/yogas_merged_comprehensive.json',
      ).runPrimary();
    });
    withEngineSession(() {
      restoreRunNow(parseUtcInstant(iso));
      r.runDeferred();
    });
    _expectGolden(out, golden, extra: const {'Doshas/Dosha_Analysis.json'});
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

void _expectGolden(Directory out, String golden,
    {Set<String> extra = const {}}) {
  final files = out.listSync(recursive: true).whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  expect(files, isNotEmpty);
  final bad = <String>[];
  for (final f in files) {
    final rel = f.path.substring(out.path.length + 1);
    final g = File('$golden/$rel');
    if (!g.existsSync()) {
      if (extra.contains(rel)) {
        continue;
      }
      bad.add('missing in golden: $rel');
    } else if (g.readAsStringSync() != f.readAsStringSync()) {
      bad.add('differs: $rel');
    }
  }
  // ignore: avoid_print
  print('checked ${files.length} report files');
  expect(bad, isEmpty, reason: '${files.length} files checked');
}
