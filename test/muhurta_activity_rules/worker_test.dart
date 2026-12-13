// The app path (engine isolate, place-local wall time from a UTC instant,
// nirnay's panchang facts, candidate date = local date) reproduces the
// Python e2e verdicts byte for byte.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_json.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/spec_data.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activity_rules_worker.dart';

import '../astrology/parity_support.dart' show parityKernel;
import 'support.dart';

typedef J = Map<String, Object?>;

SpecBundle _bundle() => SpecBundle(
      {
        for (final n in specFileNames)
          n: File('$specAssetDir/$n').readAsStringSync(),
      },
      File('$specAssetDir/MANIFEST.json').readAsStringSync(),
    );

void main() {
  final kernel = parityKernel();
  final golden = loadGz('test/fixtures/muhurta_activity_rules/'
      'parity_goldens.json.gz')! as J;
  final e2e = [
    for (final c in (golden['cases']! as List<Object?>).cast<J>())
      if (c['kind'] == 'e2e') c,
  ];
  // Local 10:00, 11:30 and 07:45 IST of the Python e2e instants.
  const utc = {
    'bhuj_2026-11-13_1000': ('2026-11-13T04:30:00Z', 23.25, 69.666667),
    'new_delhi_2027-01-20_1130': ('2027-01-20T06:00:00Z', 28.6139, 77.2090),
    'varanasi_2027-04-22_0745': ('2027-04-22T02:15:00Z', 25.3176, 82.9739),
  };

  test('e2e verdicts through the engine isolate', () async {
    var sent = false;
    var matched = 0;
    for (final MapEntry(key: id, value: (iso, lat, lon)) in utc.entries) {
      final cases = [
        for (final c in e2e)
          if (c['instant'] == id) c
      ];
      final inputs = {
        for (final c in cases)
          c['activity']! as String: {...c['caller_facts']! as J}
            ..remove('candidate.civil_date'),
      };
      final watch = Stopwatch()..start();
      final day = await EngineWorker.run(
        evaluateDay,
        DayJob(
          kernel: kernel!,
          spec: sent ? null : _bundle(),
          utcIso: iso,
          latitude: lat,
          longitude: lon,
          timezone: 'Asia/Kolkata',
          masaSystem: 'amanta',
          inputs: inputs,
          options: const RuleOptions(),
        ),
      );
      sent = true;
      // ignore: avoid_print
      print('$id: ${watch.elapsedMilliseconds} ms round trip, facts '
          '${day['facts_ms']} ms, 59 activities ${day['rules_ms']} ms');
      final results = day['results']! as J;
      expect(results.length, 59);
      for (final c in cases) {
        final out = utf8.encode(pyJsonDumps(results[c['activity']]));
        expect(sha256.convert(out).toString(), c['sha256'],
            reason: '$id ${c['activity']}');
        matched++;
      }
    }
    expect(matched, 24);
  }, skip: kernel == null ? 'no de440 kernel' : false);

  test('a task without the spec on a fresh isolate asks for it', () async {
    EngineWorker.restart();
    await expectLater(
      EngineWorker.run(ruleCatalog, null),
      throwsA(predicate((e) => '$e'.contains(specNotLoaded))),
    );
    final cat = await EngineWorker.run(ruleCatalog, _bundle());
    expect((cat['activities']! as List).length, 59);
  });

  test('range verdicts', () async {
    final out = await EngineWorker.run(
      evaluateRange,
      RangeJob(
        kernel: kernel!,
        spec: null,
        dates: const ['2026-11-13', '2026-11-14', '2026-11-15'],
        hour: 10,
        minute: 0,
        latitude: 23.25,
        longitude: 69.666667,
        timezone: 'Asia/Kolkata',
        masaSystem: 'purnimanta',
        activities: const ['vivah', 'travel', 'starting_medicine'],
        inputs: const {
          'vivah': {'scope.stage': 'marriage'},
        },
        options: const RuleOptions(),
      ),
    );
    expect(out.length, 3);
    for (final d in out) {
      expect(
          (d['verdicts']! as J).keys, ['vivah', 'travel', 'starting_medicine']);
    }
  }, skip: kernel == null ? 'no de440 kernel' : false);
}
