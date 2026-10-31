@Tags(['perf'])
library;

// Stage-by-stage profile of kundli generation and today's panchang, with
// native call counts. Runs only with PERF=1. CPU sampling of the panchang:
// tool/prof_panchang.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jme;
import 'package:nirnay_flutter/astrology/core/config.dart' as config;
import 'package:nirnay_flutter/astrology/core/runtime_clock.dart';
import 'package:nirnay_flutter/astrology/report/natal_report.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

import '../astrology/parity_support.dart';

// ignore: avoid_print
void _p(String s) => print('PROF $s');

void _dumpStats(String label) {
  final s = jme.jmeStats!;
  final names = s.calls.keys.toList()
    ..sort((a, b) => s.micros[b]!.compareTo(s.micros[a]!));
  for (final n in names) {
    _p('[$label] ffi $n calls=${s.calls[n]} '
        'repeats=${s.repeats[n] ?? 0} ms=${s.micros[n]! ~/ 1000}');
  }
}

void main() {
  final skip = Platform.environment['PERF'] != '1' ? 'PERF=1 not set' : null;

  test('kundli stages', () {
    ensureJme();
    final out = Directory.systemTemp.createTempSync('prof_kundli_');
    addTearDown(() => out.deleteSync(recursive: true));
    jme.jmeStats = jme.JmeStats();
    final total = Stopwatch()..start();
    final r = NatalReport(
      birth: config.birth,
      current: config.current,
      nowUtc: configureRun(const [], const {}),
      outDir: out.path,
      yogaDbPath: 'assets/astrology/yogas_merged_comprehensive.json',
    );
    _p('stage construct ${total.elapsedMilliseconds} ms');
    final stages = <String, void Function()>{
      'core': r.core,
      'yogasAndCharts': r.yogasAndCharts,
      'dashas': r.dashas,
      'kpSystem': r.kpSystem,
      'bhavaChalit': r.bhavaChalit,
      'ashtakavarga': r.ashtakavarga,
      'tajikaElements': r.tajikaElements,
      'shadbalaAndLalKitab': r.shadbalaAndLalKitab,
      'conditionalDashas': r.conditionalDashas,
      'longevity': r.longevity,
      'pointsAndKarakas': r.pointsAndKarakas,
      'transitsAndProgressions': r.transitsAndProgressions,
      'chartTables': r.chartTables,
      'jaiminiSatyaNadi': r.jaiminiSatyaNadi,
      'occultSystems': r.occultSystems,
      'panchangaSections': r.panchangaSections,
      'masterMarriage': r.masterMarriage,
    };
    jme.withEngineSession(() {
      for (final e in stages.entries) {
        final before = Map.of(jme.jmeStats!.calls);
        final sw = Stopwatch()..start();
        e.value();
        final after = jme.jmeStats!.calls;
        final d = <String>[
          for (final k in after.keys)
            if (after[k]! - (before[k] ?? 0) > 0)
              '$k=${after[k]! - (before[k] ?? 0)}'
        ];
        _p('stage ${e.key} ${sw.elapsedMilliseconds} ms ${d.join(' ')}');
      }
      final sw = Stopwatch()..start();
      r.runWithAppExtrasTail();
      _p('stage doshaExtras ${sw.elapsedMilliseconds} ms');
    });
    _p('kundli total ${total.elapsedMilliseconds} ms');
    _dumpStats('kundli');
    jme.jmeStats = null;
  }, skip: skip, timeout: const Timeout(Duration(minutes: 20)));

  test('stepper snapshot (primary sections)', () {
    ensureJme();
    for (final iso in ['2026-10-31T03:30:00Z', '2026-10-31T04:30:00Z']) {
      final out = Directory.systemTemp.createTempSync('prof_snap_');
      final sw = Stopwatch()..start();
      jme.withEngineSession(() {
        NatalReport(
          birth: config.birth,
          current: config.current,
          nowUtc: configureRun(['--now', iso], const {}),
          outDir: out.path,
          yogaDbPath: 'assets/astrology/yogas_merged_comprehensive.json',
        ).runPrimary();
      });
      _p('snapshot primary $iso ${sw.elapsedMilliseconds} ms');
      out.deleteSync(recursive: true);
    }
  }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));

  test('today panchang', () {
    final k = parityKernel()!;
    final sw = Stopwatch()..start();
    final e = JmeEph()..configureEngine('JPL', jplFile: k);
    final s = PanchangService(e);
    _p('panchang init ${sw.elapsedMilliseconds} ms');
    sw.reset();
    s.getTodayPanchang(
        latitude: 23.25, longitude: 69.67, time: DateTime(2026, 10, 31, 9));
    _p('panchang today ${sw.elapsedMilliseconds} ms');
    sw.reset();
    s.getTodayPanchang(
        latitude: 23.25, longitude: 69.67, time: DateTime(2026, 10, 31, 10));
    _p('panchang today (same service, 2nd) ${sw.elapsedMilliseconds} ms');
  }, skip: skip, timeout: const Timeout(Duration(minutes: 20)));
}
