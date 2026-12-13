// Runs generation, matchmaking and the panchang through the real engine
// isolate, so anything unsendable crossing the isolate boundary fails here.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/match_engine.dart';
import 'package:nirnay_flutter/ui/astro/transit_positions.dart';

import 'astrology/parity_support.dart';

Map<String, Object> _birth(int y, int mo, int d, int h, int mi, int s) => {
      'year': y,
      'month': mo,
      'day': d,
      'hour': h,
      'minute': mi,
      'second': s,
      'timezone': 'Asia/Kolkata',
      'latitude': 23.25,
      'longitude': 69.666667,
      'altitude': 0.0,
      'place': 'Bhuj',
    };

int _twice(int x) => x * 2;

/// Fails once with the engine-state message, then succeeds: the marker file
/// survives the isolate restart.
int _faultOnce(String marker) {
  final f = File(marker);
  if (!f.existsSync()) {
    f.writeAsStringSync('1');
    throw StateError('ERFA TDB-TT iteration returned a non-finite offset');
  }
  return 7;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final kernel = parityKernel();
  final skip = kernel == null ? 'no JPL kernel' : null;

  test('a top-level task runs on the engine isolate', () async {
    expect(await EngineWorker.run(_twice, 21), 42);
  });

  test('an engine-state fault is retried once on a fresh isolate', () async {
    final dir = Directory.systemTemp.createTempSync('fault');
    expect(await EngineWorker.run(_faultOnce, '${dir.path}/m'), 7);
    expect(EngineWorker.isEngineStateFault('date out of range'), isFalse);
    dir.deleteSync(recursive: true);
  });

  test('matchmaking for the two profiles runs through the worker', () async {
    Future<String> match() async => jsonEncode(await evaluateMatch(
          kernelPath: kernel!,
          groom: {..._birth(2002, 9, 16, 23, 55, 40), 'gender': 'Male'},
          bride: {..._birth(2005, 9, 19, 23, 55, 11), 'gender': 'Female'},
        ));
    final first = await match();
    EngineWorker.restart();
    expect(await match(), first);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 5)));

  test('today panchang is identical before and after a kundli run', () async {
    Future<String> today() async => jsonEncode(
          await PanchangService.computeTask<Map<String, dynamic>>(
            'today',
            {
              'latitude': 23.25,
              'longitude': 69.666667,
              'time': DateTime(2026, 10, 31, 9).toIso8601String(),
            },
            kernel,
          ),
          toEncodable: (o) => '$o',
        );
    final before = await today();

    final root = Directory.systemTemp.createTempSync('worker_kundli_');
    addTearDown(() => root.deleteSync(recursive: true));
    final c = KundliController.atRoot(root.path, kernelPath: kernel);
    await c.generate();
    expect(c.error, isNull);
    expect(c.hasReport, isTrue);
    for (final rel in [
      'Relationship/Master_Marriage_Analysis',
      'Doshas/Dosha_Analysis',
    ]) {
      expect(await c.load(rel), isNotNull, reason: rel);
      expect(File('${c.outDir}/$rel.json').existsSync(), isTrue, reason: rel);
    }
    expect(c.error, isNull);

    // Birth-time fine tuner: charts recomputed on the worker for +5 min.
    final base = jsonEncode(c.read('Divisional_Charts/D1'));
    c.setBirthOffset(const Duration(minutes: 5));
    final until = DateTime.now().add(const Duration(minutes: 3));
    while (!c.rectifiedReady && DateTime.now().isBefore(until)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    expect(c.rectifyError, isNull);
    expect(c.rectifiedReady, isTrue);
    expect(c.chart('D1'), isNotNull);
    expect(c.chart('D9'), isNotNull);
    c.setBirthOffset(Duration.zero);
    expect(jsonEncode(c.chart('D1')), base);

    final match = await evaluateMatch(
      kernelPath: kernel!,
      groom: {..._birth(2002, 9, 16, 23, 55, 40), 'gender': 'Male'},
      bride: {..._birth(2005, 9, 19, 23, 55, 11), 'gender': 'Female'},
    );
    expect(match.keys, containsAll(['systems', 'overall']));

    expect(await today(), before);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));

  test('transit positions: nine grahas, nodes opposite and retrograde',
      () async {
    final t = await transitPositions(kernel!, DateTime.utc(2026, 11, 3, 6));
    expect(t.map((b) => b.name), transitOrder);
    final rahu = t.firstWhere((b) => b.name == 'Rahu');
    final ketu = t.firstWhere((b) => b.name == 'Ketu');
    expect((ketu.longitude - rahu.longitude) % 360, closeTo(180, 1e-6));
    expect(rahu.retrograde, isTrue);
    final moon = t.firstWhere((b) => b.name == 'Moon');
    expect(moon.speed, greaterThan(11));
  }, skip: skip);
}
