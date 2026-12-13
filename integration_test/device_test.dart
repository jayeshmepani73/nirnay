// On-device checks and timings (Android/iOS): the engine isolate, the
// kundli generation path, matchmaking and today's panchang, measured on
// the device's own libjme build.
//
//   flutter test integration_test/device_test.dart -d <device>
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nirnay_flutter/src/services/kernel_asset.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/match_engine.dart';
import 'package:path_provider/path_provider.dart';

void _log(String step, Stopwatch sw) =>
    // ignore: avoid_print
    print('DEVICE ${step.padRight(36)} ${sw.elapsedMilliseconds} ms');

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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('engine paths on device', () async {
    var sw = Stopwatch()..start();
    final kernel = await extractJplKernel();
    _log('kernel extract', sw);

    sw = Stopwatch()..start();
    await PanchangService.computeTask<bool>('init', const {}, kernel);
    _log('engine init', sw);

    Future<Map<String, dynamic>> task(String type, DateTime t) =>
        PanchangService.computeTask<Map<String, dynamic>>(
          type,
          {
            'latitude': 23.25,
            'longitude': 69.666667,
            'time': t.toIso8601String(),
          },
          kernel,
        );
    final now = DateTime(2026, 11, 1, 9);
    sw = Stopwatch()..start();
    await task('todayCore', now);
    _log('today core (first content)', sw);
    sw = Stopwatch()..start();
    final today = await task('today', now);
    _log('today panchang (full, after core)', sw);
    sw = Stopwatch()..start();
    await task('today', now);
    _log('today panchang (warm)', sw);
    expect(today, isNotEmpty);

    sw = Stopwatch()..start();
    final match = await evaluateMatch(
      kernelPath: kernel,
      groom: {..._birth(2002, 9, 16, 23, 55, 40), 'gender': 'Male'},
      bride: {..._birth(2005, 9, 19, 23, 55, 11), 'gender': 'Female'},
    );
    _log('matchmaking', sw);
    expect(match.keys, contains('overall'));

    final root =
        Directory('${(await getTemporaryDirectory()).path}/device_kundli')
          ..createSync(recursive: true);
    final c = KundliController.atRoot(root.path, kernelPath: kernel);
    sw = Stopwatch()..start();
    await c.generate();
    _log('kundli primary', sw);
    expect(c.error, isNull);
    for (final rel in [
      'Relationship/Master_Marriage_Analysis',
      'Doshas/Dosha_Analysis',
    ]) {
      expect(await c.load(rel), isNotNull, reason: rel);
    }
    _log('kundli with deferred', sw);
    expect(c.error, isNull);
    // ignore: avoid_print
    print('DEVICE today keys ${jsonEncode(today.keys.toList())}');
    root.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
