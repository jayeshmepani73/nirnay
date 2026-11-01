// Cold-start breakdown as the app runs it: one fresh engine isolate,
// init, today's core (first content), full today, then the background
// prefetch. Run: PERF=1 flutter test test/perf/cold_start_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final kernel = File('assets/kernels/de440s.bsp').absolute.path;
  final skip = Platform.environment['PERF'] == null ? 'set PERF=1' : null;

  test('cold start breakdown', () async {
    final now = DateTime.now();
    final params = {
      'latitude': 23.25,
      'longitude': 69.666667,
      'time': now.toIso8601String(),
    };
    final total = Stopwatch()..start();
    final lines = <String>[];
    Future<void> step(String name, Future<Object?> Function() f) async {
      final sw = Stopwatch()..start();
      await f();
      lines.add('COLD $name ${sw.elapsedMilliseconds} ms '
          '(t=${total.elapsedMilliseconds} ms)');
    }

    await step('init',
        () => PanchangService.computeTask<bool>('init', const {}, kernel));
    await step(
        'todayCore (first content)',
        () => PanchangService.computeTask<Map<String, dynamic>>(
            'todayCore', params, kernel));
    await step(
        'today full',
        () => PanchangService.computeTask<Map<String, dynamic>>(
            'today', params, kernel));
    final yp = {'year': now.year, 'latitude': 23.25, 'longitude': 69.666667};
    await step(
        'festivals (bg, warm)',
        () => PanchangService.computeTask<Map<String, dynamic>>(
            'festivals', yp, kernel,
            background: true));
    await step(
        'vrats (bg, warm)',
        () => PanchangService.computeTask<Map<String, dynamic>>(
            'vrats', yp, kernel,
            background: true));
    await step(
        'month (bg)',
        () => PanchangService.computeTask<Map<String, dynamic>>(
            'month',
            {
              'year': now.year,
              'month': now.month,
              'latitude': 23.25,
              'longitude': 69.666667,
              'monthType': 'amanta',
              'yearType': 'vikram',
            },
            kernel,
            background: true));
    // ignore: avoid_print
    lines.forEach(print);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));
}
