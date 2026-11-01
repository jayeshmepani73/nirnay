// Runs generation, matchmaking and the panchang through the real engine
// isolate, so anything unsendable crossing the isolate boundary fails here.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/match_engine.dart';

import 'astrology/parity_support.dart';

Map<String, Object> _birth(int y, int mo, int d, int h, int mi, int s) => {
      'year': y,
      'month': mo,
      'day': d,
      'hour': h,
      'minute': mi,
      'second': s,
      'timezone': 'Asia/Kolkata',
      'latitude': 21.17,
      'longitude': 72.83,
      'altitude': 0.0,
      'place': 'Surat',
    };

int _twice(int x) => x * 2;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final kernel = parityKernel();
  final skip = kernel == null ? 'no JPL kernel' : null;

  test('a top-level task runs on the engine isolate', () async {
    expect(await EngineWorker.run(_twice, 21), 42);
  });

  test('today panchang is identical before and after a kundli run', () async {
    Future<String> today() async => jsonEncode(
          await PanchangService.computeTask<Map<String, dynamic>>(
            'today',
            {
              'latitude': 23.25,
              'longitude': 69.67,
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

    final match = await evaluateMatch(
      kernelPath: kernel!,
      groom: {..._birth(2002, 9, 16, 23, 55, 40), 'gender': 'Male'},
      bride: {..._birth(2005, 9, 19, 23, 55, 11), 'gender': 'Female'},
    );
    expect(match.keys, containsAll(['systems', 'overall']));

    expect(await today(), before);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));
}
