// Renders the Muhurta Activities screens from real engine results with real
// fonts and writes PNG screenshots. Runs only when SCREENSHOT_DIR is set and
// the ephemeris kernel is present.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
import 'package:nirnay_flutter/ui/astro/muhurta_activities/unified_view.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/unified_worker.dart';

import '../astrology/parity_support.dart' show ensureJme, parityKernel;

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> bytes(String f) async =>
      ByteData.sublistView(File('$dir/$f').readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final f in [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]) {
    roboto.addFont(bytes(f));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')
        ..addFont(bytes('MaterialIcons-Regular.otf')))
      .load();
  // Devanagari for the verbatim quotations (a fallback family).
  final dev = File('/usr/share/fonts/truetype/sand-box/google/'
      'Noto Sans Devanagari/NotoSansDevanagari-VariableFont_wdth,wght.ttf');
  if (dev.existsSync()) {
    final d = dev.readAsBytesSync();
    await (FontLoader('Noto Sans Devanagari')
          ..addFont(Future.value(ByteData.sublistView(d))))
        .load();
  }
}

SpecBundle _bundle() => SpecBundle(
      {
        for (final n in specFileNames)
          n: File('$specAssetDir/$n').readAsStringSync(),
      },
      File('$specAssetDir/MANIFEST.json').readAsStringSync(),
    );

// Bhuj, 14 Nov 2026 10:00 IST, with the Python e2e details entered.
const _inputs = <String, Map<String, Object?>>{
  'sagai_vagdana': {'scope.stage': 'varana_wooing'},
  'chhathi_shashthi_puja': {
    'scope.stage': 'neonatal_shashthi',
    'birth.civil_date': '2026-11-08',
    'custom.selected_relative_day': 6,
    'scope.performer': 'father',
    'time.named_segments': ['pradosha'],
  },
  'griha_pravesh_new': {
    'scope.stage': 'new_house_entry',
    'scope.actor': 'other',
  },
  'griha_pravesh_after_travel': {'scope.stage': 'sapurva_return_entry'},
  'griha_pravesh_old': {
    'scope.stage': 'old_or_emergency_entry',
    'entry.is_urgent': false,
  },
  'vivah': {'scope.stage': 'marriage'},
  'travel': {
    'scope.stage': 'departure',
    'travel.direction': 'east',
    'scope.actor': 'other',
  },
};

const _bride = <String, Object?>{
  'name': 'Asha',
  'year': 1998,
  'month': 5,
  'day': 12,
  'hour': 10,
  'minute': 15,
  'second': 0,
  'timezone': 'Asia/Kolkata',
  'latitude': 23.2472446,
  'longitude': 69.668339,
  'place': 'Bhuj',
  'gender': 'female',
};

const _groom = <String, Object?>{
  'name': 'Rohan',
  'year': 1995,
  'month': 11,
  'day': 3,
  'hour': 8,
  'minute': 30,
  'second': 0,
  'timezone': 'Asia/Kolkata',
  'latitude': 23.2472446,
  'longitude': 69.668339,
  'place': 'Bhuj',
  'gender': 'male',
};

void main() {
  final kernel = parityKernel();
  final outDir = Platform.environment['SCREENSHOT_DIR'];
  final skip = kernel == null || outDir == null;

  testWidgets('activities screens', (t) async {
    await t.runAsync(_loadFonts);
    late Map<String, Object?> catalog;
    late Map<String, Object?> day;
    late Map<String, Object?> unified;
    await t.runAsync(() async {
      catalog = await EngineWorker.run(ruleCatalog, _bundle());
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
            inputs: _inputs,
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
            days: MuhurtaActivitiesController.fullDays,
            // 2026-12-04 04:30 UTC (10:00 IST)
            nowJd: 2461378.6875,
            latitude: 23.2472446,
            longitude: 69.668339,
            timezone: 'Asia/Kolkata',
            masaSystem: 'amanta',
            inputs: _inputs,
          ),
        ),
        'utc': '2026-12-04T04:30:00Z',
      };
    });
    late Map<String, Object?> vivahNone;
    late Map<String, Object?> vivahTwo;
    late Map<String, Object?> griha;
    late Map<String, Object?> travel;
    const twoPeople = <String, Map<String, Object?>>{
      'bride': _bride,
      'groom': _groom,
    };
    await t.runAsync(() async {
      if (!ensureJme()) {
        throw StateError('de440.bsp kernel not available');
      }
      final data = UnifiedRules(
          File(MuhurtaActivitiesController.unifiedAssetPath)
              .readAsStringSync());
      final buckets = PanditjiBuckets(jsonDecode(
          File(MuhurtaActivitiesController.bucketsAssetPath)
              .readAsStringSync()) as Map<String, Object?>);
      ActivityDetailScreen.debugBuckets = buckets;
      addTearDown(() => ActivityDetailScreen.debugBuckets = null);
      const bhuj = {
        'latitude': 23.2472446,
        'longitude': 69.668339,
        'timezone': 'Asia/Kolkata',
      };
      const now = 2461378.6875;
      Map<String, Object?> scan(String act,
              {Map<String, Map<String, Object?>> people = const {}}) =>
          panditScan(
            data,
            buckets,
            bhuj,
            act,
            nowJd: now,
            almanacOn: true,
            months: 12,
            limit: 3,
            people: people.isEmpty ? null : people,
          );

      vivahNone = scan('vivah');
      vivahTwo = scan('vivah', people: twoPeople);
      griha = scan('griha_pravesh_new');
      travel = scan('travel');
    });
    MuhurtaActivitiesController ctl({
      Map<String, Map<String, Map<String, Object?>>> people = const {},
      Map<String, Object?>? pandit,
      String? panditActivity,
      bool allowScan = true,
    }) =>
        MuhurtaActivitiesController(kernelPath: allowScan ? kernel : null)
          ..latitude = 23.2472446
          ..longitude = 69.668339
          ..timezone = 'Asia/Kolkata'
          ..day = day
          ..unified = unified
          ..catalog = catalog
          ..inputs = {..._inputs}
          ..masaSystem = 'amanta'
          ..people = people
          ..pandit = pandit
          ..panditActivity = panditActivity;
    Directory(outDir!).createSync(recursive: true);
    final key = GlobalKey();

    Future<void> show(Widget w, Size logical) async {
      t.view.physicalSize = logical * 2.5;
      t.view.devicePixelRatio = 2.5;
      await t.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'Roboto',
            fontFamilyFallback: const ['Noto Sans Devanagari'],
            colorSchemeSeed: const Color(0xFFC96A1B),
          ),
          home: w,
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> shot(String name) async {
      await t.pump(const Duration(milliseconds: 400));
      final b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.5);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$outDir/muhurta_$name.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    final tab = Scaffold(body: ActivitiesTab(controller: ctl()));
    await show(tab, const Size(412, 2000));
    await shot('tab_phone');
    await t.tap(find.byTooltip('Rule options'));
    await t.pumpAndSettle();
    await shot('rule_options');

    await show(Scaffold(body: ActivitiesTab(controller: ctl())),
        const Size(1000, 1400));
    await shot('tab_tablet');

    await show(Scaffold(body: ActivitiesTab(controller: ctl())),
        const Size(412, 2000));
    await t.tap(find.text('Next days'));
    await t.pump(const Duration(milliseconds: 300));
    final showDays = find.text('Show days', skipOffstage: false);
    await t.ensureVisible(showDays);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(showDays);
    for (var i = 0; i < 60 && find.text('Refresh').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
      await t.pump();
    }
    await t.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await shot('days');

    Future<void> detail(
      String activity, {
      required String shotName,
      Map<String, Map<String, Map<String, Object?>>> people = const {},
      Map<String, Object?>? pandit,
      Size size = const Size(412, 5200),
    }) async {
      await show(
          ActivityDetailScreen(
              controller: ctl(
                people: people,
                pandit: pandit,
                panditActivity: activity,
                allowScan: false,
              ),
              activity: activity),
          size);
      await shot(shotName);
    }

    // test16 required shots: vivah with no people, vivah with two people,
    // griha pravesh, and travel, all with the panditji verdict card.
    await detail('vivah', shotName: 'detail_vivah', pandit: vivahNone);
    await detail('vivah',
        shotName: 'detail_vivah_two_people',
        people: {
          'vivah': {'bride': _bride, 'groom': _groom},
        },
        pandit: vivahTwo);
    await detail('griha_pravesh_new',
        shotName: 'detail_griha_pravesh_new', pandit: griha);
    await detail('travel', shotName: 'detail_travel', pandit: travel);

    // A few more activities still get a detail frame (no precomputed scan).
    for (final a in [
      'chhathi_shashthi_puja',
      'sagai_vagdana',
      'simantonnayana',
    ]) {
      await detail(a, shotName: 'detail_$a', size: const Size(412, 3200));
    }

    // Advanced: contributing texts and a verse on tap.
    await show(
        ActivityDetailScreen(
            controller: ctl(
                allowScan: false, pandit: vivahNone, panditActivity: 'vivah'),
            activity: 'vivah'),
        const Size(412, 6000));
    await t.scrollUntilVisible(find.text('Advanced'), 300,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Advanced'));
    await t.pump(const Duration(milliseconds: 500));
    await shot('texts_behind');
    final cl = UnifiedClauses.loaded!;
    final listed = cl.contributingTexts('vivah', extended: true);
    final rules = cl.clausesOf('vivah', listed.first, extended: true);
    var q = rules.indexWhere((r) => '${r['quote'] ?? ''}'.trim().isNotEmpty);
    if (q < 0) {
      q = 0;
    }
    final lines = find.descendant(
        of: find.byType(ExpansionTile).first, matching: find.byType(InkWell));
    if (lines.evaluate().length > q + 1) {
      await t.ensureVisible(lines.at(q + 1));
      await t.tap(lines.at(q + 1));
      await t.pump(const Duration(milliseconds: 500));
      t.view.physicalSize = const Size(412, 1100) * 2.5;
      await t.pump(const Duration(milliseconds: 300));
      await shot('evidence');
    }
    t.view.reset();
  }, skip: skip, timeout: const Timeout(Duration(minutes: 25)));
}
