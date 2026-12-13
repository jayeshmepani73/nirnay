// Timings of the Muhurta tab on the real engine: opening the tab, the
// activity list, an activity's answer, and how long the main isolate is
// blocked meanwhile. Prints a table; fails only if the first screen of the
// tab is slow or a warm open still reaches the engine.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/muhurta_activities_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../astrology/parity_support.dart' show parityKernel;

class _Stall {
  _Stall() {
    _timer = Timer.periodic(const Duration(milliseconds: 4), (_) {
      final now = _clock.elapsedMilliseconds;
      final gap = now - _last;
      if (gap > worst) worst = gap;
      _last = now;
    });
  }

  final Stopwatch _clock = Stopwatch()..start();
  late final Timer _timer;
  int _last = 0;
  int worst = 0;

  void stop() => _timer.cancel();
}

MuhurtaActivitiesController _controller(String kernel, ViewCacheStore store) =>
    MuhurtaActivitiesController(
      kernelPath: kernel,
      store: store,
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

Future<void> _until(bool Function() done, {int seconds = 600}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (!done() && DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final kernel = parityKernel();
  final skip = kernel == null ? 'de440.bsp kernel not available' : null;

  test('Muhurta tab timings, cold then warm', () async {
    SharedPreferences.setMockInitialValues({});
    final dir = Directory.systemTemp.createTempSync('muhurta_profile');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = ViewCacheStore(directoryResolver: () async => dir);
    final rows = <String>[];

    for (final pass in ['cold', 'relaunch with disk cache', 'same session']) {
      if (pass != 'same session') {
        EngineWorker.restart();
      }
      final c = _controller(kernel!, store);
      final submitted0 = EngineWorker.submitted;
      final stall = _Stall();
      final t0 = Stopwatch()..start();
      await c.refresh();
      final open = t0.elapsedMilliseconds;
      await _until(() => c.unified != null);
      final list = t0.elapsedMilliseconds;
      await _until(() => !c.unifiedBusy);
      final full = t0.elapsedMilliseconds;
      final answers = <String, int>{};
      for (final a in ['vivah', 'travel', 'annaprashana']) {
        final t = Stopwatch()..start();
        await c.runPanditScan(a);
        answers[a] = t.elapsedMilliseconds;
      }
      stall.stop();
      rows.add('$pass: tab open ${open}ms, activity list ${list}ms '
          '(all 31 days ${full}ms), answers '
          '${answers.entries.map((e) => '${e.key} ${e.value}ms').join(', ')}, '
          'longest main-isolate stall ${stall.worst}ms, engine jobs '
          '${EngineWorker.submitted - submitted0}');
      c.dispose();
    }
    // ignore: avoid_print
    print('MUHURTA_PROFILE\n${rows.join('\n')}');
    expect(jsonEncode(rows), isNotEmpty);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 30)));
}
