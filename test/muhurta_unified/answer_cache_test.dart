// A cached answer is the answer the engine gives: same bytes, no engine job,
// in the same session and after a relaunch (disk), and the key changes with
// every input that changes the answer.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/muhurta_activities_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../astrology/parity_support.dart' show parityKernel;

MuhurtaActivitiesController _controller(String? kernel, Directory dir) =>
    MuhurtaActivitiesController(
      kernelPath: kernel,
      store: ViewCacheStore(directoryResolver: () async => dir),
      prefs: SharedPreferences.getInstance,
      clock: () => DateTime.utc(2026, 12, 5, 4, 30).toLocal(),
      unifiedAsset: () async =>
          File('assets/muhurta_unified/muhurta_activity_rules.json')
              .readAsStringSync(),
    )
      ..latitude = 23.2472446
      ..longitude = 69.668339
      ..timezone = 'Asia/Kolkata'
      ..masaSystem = 'amanta'
      ..moment = DateTime.utc(2026, 12, 5, 4, 30).toLocal();

/// The answer without its run-time measurements.
String _bytes(Map<String, Object?>? r) =>
    jsonEncode({...?r}..remove('timings'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final kernel = parityKernel();

  test('the key follows every input of the answer', () {
    final dir = Directory.systemTemp.createTempSync('answer_key');
    addTearDown(() => dir.deleteSync(recursive: true));
    final c = _controller('k/de440.bsp', dir);
    final at = DateTime.utc(2026, 12, 5, 4, 30);
    String key() => c.panditKey('vivah', at, 12, 'rules');
    final base = key();
    expect(key(), base);
    expect(c.panditKey('travel', at, 12, 'rules'), isNot(base));
    expect(
        c.panditKey('vivah', at.add(const Duration(minutes: 1)), 12, 'rules'),
        isNot(base));
    expect(c.panditKey('vivah', at, 1, 'rules'), isNot(base));
    expect(c.panditKey('vivah', at, 12, 'other rules'), isNot(base));
    c.latitude = 28.6;
    expect(key(), isNot(base));
    c.latitude = 23.2472446;
    c.almanacChecks = false;
    expect(key(), isNot(base));
    c.almanacChecks = true;
    c.includeExtended = false;
    expect(key(), isNot(base));
    c.includeExtended = true;
    c.people = {
      'vivah': {
        'bride': {'year': 1995}
      }
    };
    expect(key(), isNot(base));
    c.people = {};
    c.lifeFacts = {
      'vivah': {'death': 'No'}
    };
    expect(key(), isNot(base));
    c.lifeFacts = {};
    expect(key(), base);
  });

  test('cached answers are byte-identical to fresh ones and skip the engine',
      () async {
    SharedPreferences.setMockInitialValues({});
    final dir = Directory.systemTemp.createTempSync('answer_cache');
    final other = Directory.systemTemp.createTempSync('answer_fresh');
    addTearDown(() {
      dir.deleteSync(recursive: true);
      other.deleteSync(recursive: true);
    });
    const act = 'annaprashana';

    final first = _controller(kernel, dir);
    final fresh = await first.runPanditScan(act, months: 1);
    expect(fresh, isNotNull);
    final jobs = EngineWorker.submitted;

    // Same session: from memory, no engine job.
    final again = await first.runPanditScan(act, months: 1);
    expect(EngineWorker.submitted, jobs);
    expect(_bytes(again), _bytes(fresh));

    // After a relaunch: from disk, no engine job.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    EngineWorker.restart();
    final relaunched = _controller(kernel, dir);
    final disk = await relaunched.runPanditScan(act, months: 1);
    expect(EngineWorker.submitted, jobs);
    expect(_bytes(disk), _bytes(fresh));

    // The engine, asked again from nothing, gives the same bytes.
    final recomputed =
        await _controller(kernel, other).runPanditScan(act, months: 1);
    expect(EngineWorker.submitted, greaterThan(jobs));
    expect(_bytes(recomputed), _bytes(fresh));
  },
      skip: kernel == null ? 'de440.bsp kernel not available' : null,
      timeout: const Timeout(Duration(minutes: 10)));
}
