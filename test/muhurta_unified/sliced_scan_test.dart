// A scan run in slices, likeliest activities first, gives the same windows as
// one run over every activity, and the first slice shows before the rest.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/muhurta_activities_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../astrology/parity_support.dart' show parityKernel;

MuhurtaActivitiesController _controller(String kernel, Directory dir) =>
    MuhurtaActivitiesController(
      kernelPath: kernel,
      store: ViewCacheStore(directoryResolver: () async => dir),
      prefs: SharedPreferences.getInstance,
      clock: () => DateTime.utc(2026, 12, 5, 4, 30).toLocal(),
      unifiedAsset: () async =>
          File('assets/muhurta_unified/muhurta_activity_rules.json')
              .readAsStringSync(),
    )..configure(
        latitude: 23.2472446,
        longitude: 69.668339,
        timezone: 'Asia/Kolkata',
        masaSystem: 'amanta',
      );

Future<void> _until(bool Function() done, {int seconds = 900}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (!done() && DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

String _bytes(Map<String, Object?>? u) => jsonEncode({
      for (final e in {...?u}.entries)
        if (!{'ms', 'sky_ms', 'now_utc'}.contains(e.key)) e.key: e.value,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final kernel = parityKernel();
  final skip = kernel == null ? 'de440.bsp kernel not available' : null;

  test('sliced scan equals the whole scan, first slice arrives first',
      () async {
    SharedPreferences.setMockInitialValues({});
    final seen = <int>[];
    final results = <String, String>{};
    for (final sliced in [true, false]) {
      EngineWorker.restart();
      final dir = Directory.systemTemp.createTempSync('sliced_scan');
      addTearDown(() => dir.deleteSync(recursive: true));
      final c = _controller(kernel!, dir)..sliceScans = sliced;
      if (sliced) {
        c.addListener(() {
          final n = ((c.unified?['activities'] as Map?) ?? const {}).length;
          if (n > 0 && (seen.isEmpty || seen.last != n)) seen.add(n);
        });
      }
      await c.refresh();
      await _until(() => c.unified != null && !c.unifiedBusy);
      expect(c.unified, isNotNull);
      results[sliced ? 'sliced' : 'whole'] = _bytes(c.unified);
    }
    expect(results['sliced'], results['whole']);
    // The list grew in steps: a first slice well short of everything.
    expect(seen.length, greaterThan(2));
    expect(seen.first, lessThan(seen.last));
  }, skip: skip, timeout: const Timeout(Duration(minutes: 30)));
}
