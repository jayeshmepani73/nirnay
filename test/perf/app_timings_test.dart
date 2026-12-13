@Tags(['perf'])
library;

// Wall-clock timings for the work behind startup, kundli generation and
// opening each hub area. Runs only with PERF=1; prints one line per step.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/astrology/core/config.dart' as config;
import 'package:nirnay_flutter/astrology/core/runtime_clock.dart';
import 'package:nirnay_flutter/astrology/report/natal_report.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/match_engine.dart';
import 'package:nirnay_flutter/ui/astro/screens/kundli_hub_screen.dart';

import '../astrology/parity_support.dart';

void _log(String step, Stopwatch sw) =>
    // ignore: avoid_print
    print('PERF ${step.padRight(36)} ${sw.elapsedMilliseconds} ms');

void main() {
  final skip = Platform.environment['PERF'] != '1' ? 'PERF=1 not set' : null;
  final tree = Platform.environment['KUNDLI_TREE'] ?? '/tmp/kundli_full';

  test('today panchang (JPL)', () {
    final k = parityKernel()!;
    final sw = Stopwatch()..start();
    final jme = JmeEph()..configureEngine('JPL', jplFile: k);
    final s = PanchangService(jme);
    _log('engine init', sw);
    sw.reset();
    s.getTodayPanchang(
        latitude: 23.25, longitude: 69.67, time: DateTime(2026, 10, 31, 9));
    _log('today panchang', sw);
  }, skip: skip);

  test('kundli generation', () {
    ensureJme();
    final out = Directory.systemTemp.createTempSync('perf_kundli_');
    addTearDown(() => out.deleteSync(recursive: true));
    final sw = Stopwatch()..start();
    final r = NatalReport(
      birth: config.birth,
      current: config.current,
      nowUtc: configureRun(const [], const {}),
      outDir: out.path,
      yogaDbPath: 'assets/astrology/yogas_merged_comprehensive.json',
    )..runWithAppExtras();
    _log('kundli generate', sw);
    sw.reset();
    liveSections(r.exported);
    _log('kundli live sections', sw);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));

  test('electional sections and matchmaking', () async {
    ensureJme();
    final now = configureRun(const [], const {});
    var sw = Stopwatch()..start();
    electionalSections(place: config.current, nowUtc: now);
    _log('electional sections', sw);
    sw = Stopwatch()..start();
    referenceSections();
    _log('reference sections', sw);
    final b2 = Map<String, Object>.of(config.birth)..['year'] = 2004;
    sw = Stopwatch()..start();
    await evaluateMatch(
        kernelPath: parityKernel()!, groom: config.birth, bride: b2);
    _log('matchmaking (isolate)', sw);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 5)));

  for (final a in kundliAreas) {
    testWidgets('open ${a.title}', (t) async {
      t.view.physicalSize = const Size(400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c =
          KundliController.fromDirectory(tree, profile: KundliProfile.defaults);
      final sw = Stopwatch()..start();
      await t.pumpWidget(MaterialApp(home: a.open(c)));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
        await t.pump(const Duration(milliseconds: 16));
      }
      _log('open ${a.title}', sw);
      // Reopen: decoded files come from the per-profile memo.
      await t.pumpWidget(const SizedBox());
      sw
        ..reset()
        ..start();
      await t.pumpWidget(MaterialApp(home: a.open(c)));
      for (var i = 0; i < 2; i++) {
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
        await t.pump(const Duration(milliseconds: 16));
      }
      _log('reopen ${a.title}', sw);
    }, skip: skip != null || !Directory(tree).existsSync());
  }
}
