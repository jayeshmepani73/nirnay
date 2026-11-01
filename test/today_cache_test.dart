import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/services/today_cache.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';

void main() {
  final kernel = File('assets/kernels/de440s.bsp').absolute.path;
  final settings = AppSettings.defaults(timezone: 'Asia/Kolkata');

  Future<String> anchor(DateTime t) => PanchangService.computeTask<String>(
        'anchor',
        {
          'latitude': settings.latitude,
          'longitude': settings.longitude,
          'time': t.toIso8601String(),
        },
        kernel,
      );

  test('the cached day boundary resolves the same day as the engine', () async {
    final dir = Directory.systemTemp.createTempSync('tc');
    final cache =
        TodayCache(ViewCacheStore(directoryResolver: () async => dir), kernel);
    final us = await PanchangService.computeTask<int?>(
        'anchorBoundary',
        {
          'date': '2026-11-01',
          'latitude': settings.latitude,
          'longitude': settings.longitude,
        },
        kernel);
    final b = DateTime.fromMicrosecondsSinceEpoch(us!);
    for (final t in [
      DateTime(2026, 11, 1, 0, 0, 1),
      b.subtract(const Duration(microseconds: 1)),
      b,
      DateTime(2026, 11, 1, 12),
      DateTime(2026, 11, 1, 23, 59, 59),
    ]) {
      final day = await cache.panchangDay(settings, t);
      expect(day.toIso8601String(), await anchor(t), reason: '$t');
    }
    dir.deleteSync(recursive: true);
  });

  test('a second launch with a warm cache makes no engine call', () async {
    final dir = Directory.systemTemp.createTempSync('tc');
    final store = ViewCacheStore(directoryResolver: () async => dir);
    final now = DateTime(2026, 11, 1, 10);
    // First launch: key, compute, store.
    final k1 = await TodayCache(store, kernel).key(settings, now);
    final payload = await PanchangService.computeTask<Map<String, dynamic>>(
        'todayCore',
        {
          'latitude': settings.latitude,
          'longitude': settings.longitude,
          'time': now.toIso8601String(),
        },
        kernel);
    await store.writeJson('today_v2', k1, payload);

    // Second launch (fresh store object, same disk), later the same day.
    final before = EngineWorker.submitted;
    final store2 = ViewCacheStore(directoryResolver: () async => dir);
    final k2 = await TodayCache(store2, kernel)
        .key(settings, now.add(const Duration(hours: 3)));
    final warm = await store2.readMap('today_v2', k2);
    expect(k2, k1);
    expect(warm, isNotNull);
    expect(EngineWorker.submitted, before);
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
