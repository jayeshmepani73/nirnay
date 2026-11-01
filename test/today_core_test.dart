import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  test('today core equals the full payload minus the deferred keys', () async {
    final kernel = File('assets/kernels/de440s.bsp').absolute.path;
    const params = {
      'latitude': 23.0225,
      'longitude': 72.5714,
      'time': '2026-11-01T09:30:00.000',
    };
    final sw = Stopwatch()..start();
    final core = await PanchangService.computeTask<Map<String, dynamic>>(
        'todayCore', params, kernel);
    final coreMs = sw.elapsedMilliseconds;
    sw.reset();
    final full = await PanchangService.computeTask<Map<String, dynamic>>(
        'today', params, kernel);
    // ignore: avoid_print
    print('TIMING todayCore=${coreMs}ms today=${sw.elapsedMilliseconds}ms');
    expect(core['pending_sections'], PanchangService.todayDeferredKeys);
    final trimmed = Map<String, dynamic>.from(full)
      ..removeWhere((k, _) => PanchangService.todayDeferredKeys.contains(k));
    final coreCmp = Map<String, dynamic>.from(core)..remove('pending_sections');
    String enc(Object o) => jsonEncode(o,
        toEncodable: (v) => v is DateTime ? v.toIso8601String() : '$v');
    expect(enc(coreCmp), enc(trimmed));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
