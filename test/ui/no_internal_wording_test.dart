// Renders the Muhurta screens from real results, opens every section and
// evidence sheet it can reach, and fails if any visible text carries
// working-note wording (scan labels, review ids, tool names) or an internal
// key (snake_case, camelCase).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/spec_data.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/rule_classifier.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/pandit_scan.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/panditji.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activities_tab.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activity_detail_screen.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activity_rules_worker.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/muhurta_activities_controller.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/plain_source.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/unified_view.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/unified_worker.dart';

import '../astrology/parity_support.dart' show ensureJme, parityKernel;

const _activities = [
  'vivah',
  'travel',
  'griha_pravesh_new',
  'upanayana',
  'simantonnayana',
  'chhathi_shashthi_puja',
  'annaprashana',
  'mundan_chudakarana',
  'shaving',
  'new_clothes',
];

/// snake_case, camelCase or a leading double underscore: an internal key.
final _rawKey = RegExp(
    r'[A-Za-z]_[A-Za-z0-9]|[A-Za-z0-9]_[A-Za-z]|\b[a-z]+[A-Z][a-z]+\w*\b|(^|\s)__\w');

void _collect(String where, List<String> bad) {
  final seen = <String>{};
  for (final e in find.byType(RichText).evaluate()) {
    final s = (e.widget as RichText).text.toPlainText();
    if (seen.add(s) && (hasInternalWording(s) || _rawKey.hasMatch(s))) {
      bad.add('$where: "${s.length > 140 ? s.substring(0, 140) : s}"');
    }
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _openAll(WidgetTester t, String where, List<String> bad) async {
  for (var round = 0; round < 4; round++) {
    var opened = 0;
    for (final e in find.byType(ExpansionTile).evaluate()) {
      final tile = e.widget as ExpansionTile;
      final ctl = ExpansibleController.maybeOf(e);
      if (ctl != null && !ctl.isExpanded && tile.enabled) {
        ctl.expand();
        opened++;
      }
    }
    if (opened == 0) break;
    await t.pump(const Duration(milliseconds: 400));
  }
  _collect(where, bad);
}

void main() {
  final kernel = parityKernel();
  final skip = kernel == null ? 'ephemeris kernel not present' : null;

  testWidgets('no internal wording on the Muhurta screens', (t) async {
    late Map<String, Object?> catalog;
    late Map<String, Object?> day;
    late Map<String, Object?> unified;
    final scans = <String, Map<String, Object?>>{};
    await t.runAsync(() async {
      if (!ensureJme()) throw StateError('kernel not available');
      catalog = await EngineWorker.run(
        ruleCatalog,
        SpecBundle(
          {
            for (final n in specFileNames)
              n: File('$specAssetDir/$n').readAsStringSync(),
          },
          File('$specAssetDir/MANIFEST.json').readAsStringSync(),
        ),
      );
      day = {
        ...await EngineWorker.run(
          evaluateDay,
          DayJob(
            kernel: kernel!,
            spec: null,
            utcIso: '2026-12-04T04:30:00Z',
            latitude: 23.2472446,
            longitude: 69.668339,
            timezone: 'Asia/Kolkata',
            masaSystem: 'amanta',
            inputs: const {},
            options: const RuleOptions(),
          ),
        ),
        'utc': '2026-12-04T04:30:00Z',
      };
      final cls =
          File(MuhurtaActivitiesController.unifiedAssetPath).readAsStringSync();
      UnifiedClauses.preload(cls);
      unified = {
        ...await EngineWorker.run(
          scanUnifiedRules,
          UnifiedJob(
            kernel: kernel,
            classifier: cls,
            startDate: '2026-12-04',
            days: 7,
            nowJd: 2461378.6875,
            latitude: 23.2472446,
            longitude: 69.668339,
            timezone: 'Asia/Kolkata',
            masaSystem: 'amanta',
            inputs: const {},
          ),
        ),
        'utc': '2026-12-04T04:30:00Z',
      };
      final data = UnifiedRules(cls);
      final buckets = PanditjiBuckets(jsonDecode(
          File(MuhurtaActivitiesController.bucketsAssetPath)
              .readAsStringSync()) as Map<String, Object?>);
      ActivityDetailScreen.debugBuckets = buckets;
      for (final a in const ['vivah', 'griha_pravesh_new', 'travel']) {
        scans[a] = panditScan(
          data,
          buckets,
          const {
            'latitude': 23.2472446,
            'longitude': 69.668339,
            'timezone': 'Asia/Kolkata',
          },
          a,
          nowJd: 2461378.6875,
          almanacOn: true,
          months: a == 'travel' ? 1 : 3,
          limit: 3,
        );
      }
    });
    addTearDown(() => ActivityDetailScreen.debugBuckets = null);

    MuhurtaActivitiesController ctl(String? act) =>
        MuhurtaActivitiesController(kernelPath: null)
          ..latitude = 23.2472446
          ..longitude = 69.668339
          ..timezone = 'Asia/Kolkata'
          ..day = day
          ..unified = unified
          ..catalog = catalog
          ..masaSystem = 'amanta'
          ..pandit = act == null ? null : scans[act]
          ..panditActivity = act;

    final bad = <String>[];
    t.view.physicalSize = const Size(900, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: ActivitiesTab(controller: ctl(null)))));
    await _settle(t);
    _collect('activity list', bad);

    for (final a in _activities) {
      await t.pumpWidget(MaterialApp(
          key: UniqueKey(),
          home: ActivityDetailScreen(controller: ctl(a), activity: a)));
      await _settle(t);
      _collect('$a detail', bad);
      final advanced = find.text('Advanced');
      if (advanced.evaluate().isNotEmpty) {
        await t.ensureVisible(advanced);
        await t.tap(advanced);
        await _settle(t);
      }
      await _openAll(t, '$a advanced', bad);
      // Open the evidence sheet of the first few rule lines.
      for (var i = 0; i < 40; i += 3) {
        final lines = find.byType(InkWell).evaluate().toList();
        if (i >= lines.length) break;
        final box = lines[i].renderObject;
        if (box is! RenderBox || !box.attached) break;
        await t.tapAt(box.localToGlobal(box.size.center(Offset.zero)));
        await t.pump(const Duration(milliseconds: 350));
        _collect('$a line $i', bad);
        if (find.byType(BottomSheet).evaluate().isNotEmpty ||
            find.byType(AlertDialog).evaluate().isNotEmpty) {
          await t.tapAt(const Offset(5, 5));
          await t.pump(const Duration(milliseconds: 350));
        }
      }
    }
    expect(bad, isEmpty);
  }, skip: skip != null, timeout: const Timeout(Duration(minutes: 20)));
}
