// The Activities tab and every activity's detail screen, rendered from real
// engine results: no internal ids on screen, no clipped or ellipsized text,
// no layout overflow at phone and tablet widths, accordions at most one
// level deep.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/spec_data.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activities_tab.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activity_detail_screen.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activity_labels.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activity_rules_worker.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/muhurta_activities_controller.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/unified_view.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/unified_worker.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/verdict_summary.dart'
    show jlist, jmap;

import '../astrology/parity_support.dart' show parityKernel;

final _raw = RegExp(
    r'[A-Za-z]_[A-Za-z0-9]|[A-Za-z0-9]_[A-Za-z]|\b[a-z]+[A-Z][a-z]+\w*\b|(^|\s)__\w');

// Engine ids that must never be shown (record, group and profile ids).
final _ids = RegExp(r'\b[A-Z][A-Z_]+-\d{3}\b|\bP\d[A-Z]?-C\d+\b|::');

SpecBundle _bundle() => SpecBundle(
      {
        for (final n in specFileNames)
          n: File('$specAssetDir/$n').readAsStringSync(),
      },
      File('$specAssetDir/MANIFEST.json').readAsStringSync(),
    );

// Bhuj, 13 Nov 2026 10:00 IST, with the Python e2e details entered.
const _inputs = <String, Map<String, Object?>>{
  'sagai_vagdana': {'scope.stage': 'varana_wooing'},
  'simantonnayana': {
    'scope.stage': 'simanta',
    'pregnancy.is_first': true,
    'pregnancy.month_ordinal': 6,
    'time.named_segments': <String>[],
  },
  'chhathi_shashthi_puja': {
    'scope.stage': 'neonatal_shashthi',
    'birth.civil_date': '2026-11-08',
    'custom.selected_relative_day': 6,
    'scope.performer': 'father',
    'time.named_segments': ['pradosha'],
  },
  'griha_pravesh_new': {
    'scope.stage': 'new_house_entry',
    'scope.actor': 'other'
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

// Stub texts that must not appear (supplement cleanup).
final _stub = RegExp(
    'not stated|not extracted|also check|other sources|not decided|'
    'counting origin',
    caseSensitive: false);

Map<String, Object?>? _day;
Map<String, Object?>? _catalog;
Map<String, Object?>? _unified;

MuhurtaActivitiesController _controller() => MuhurtaActivitiesController(
      kernelPath: null,
    )
      ..day = _day
      ..catalog = _catalog
      ..unified = _unified
      ..inputs = {..._inputs}
      ..masaSystem = 'amanta';

Future<void> _pump(WidgetTester t, Widget w, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(MaterialApp(home: w));
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> _expandAll(WidgetTester t) async {
  // "Show more" reveals inside cards.
  for (final e in find
      .byIcon(Icons.expand_more, skipOffstage: false)
      .evaluate()
      .toList()) {
    final b = e.findAncestorWidgetOfExactType<TextButton>();
    b?.onPressed?.call();
  }
  await t.pump(const Duration(milliseconds: 100));
  for (var round = 0; round < 3; round++) {
    final ctls = <ExpansibleController>{};
    for (final e in find.byType(ListTile).evaluate()) {
      final ctl = ExpansibleController.maybeOf(e);
      if (ctl != null && !ctl.isExpanded) {
        ctls.add(ctl);
      }
    }
    if (ctls.isEmpty) {
      return;
    }
    for (final c in ctls) {
      c.expand();
    }
    await t.pump(const Duration(milliseconds: 400));
  }
}

int _openLevels() {
  var most = 0;
  for (final e in find.byType(ExpansionTile).evaluate()) {
    var n = 1;
    e.visitAncestorElements((a) {
      if (a.widget is ExpansionTile) {
        n++;
      }
      return true;
    });
    most = n > most ? n : most;
  }
  return most;
}

/// Visible texts: raw keys, engine ids and clipped text.
void _check(String where, List<String> bad) {
  final seen = <String>{};
  for (final e in find.byType(RichText, skipOffstage: false).evaluate()) {
    final w = e.widget as RichText;
    final s = w.text.toPlainText();
    // The app bar's one-word title (the framework sets its overflow).
    final inAppBar = find
        .ancestor(
            of: find.byElementPredicate((x) => identical(x, e)),
            matching: find.byType(AppBar))
        .evaluate()
        .isNotEmpty;
    if (!inAppBar &&
            (w.overflow == TextOverflow.ellipsis ||
                w.overflow == TextOverflow.fade ||
                w.overflow == TextOverflow.clip && !w.softWrap) ||
        w.maxLines != null) {
      if (s.trim().isNotEmpty && w.maxLines != 1) {
        bad.add('$where clipped: "$s"');
      }
    }
    if (!seen.add(s)) {
      continue;
    }
    // Verbatim citations keep their abbreviations ("ManGS_2,11.16").
    final plain = s.replaceAll(RegExp(r'\S*[A-Za-zÀ-žñ]+_\d\S*'), '');
    if (_raw.hasMatch(plain) || _ids.hasMatch(s)) {
      bad.add('$where: "${s.length > 140 ? s.substring(0, 140) : s}"');
    }
  }
}

void main() {
  final kernel = parityKernel();

  setUpAll(() async {
    if (kernel == null) {
      return;
    }
    _catalog = await EngineWorker.run(ruleCatalog, _bundle());
    _day = {
      ...await EngineWorker.run(
        evaluateDay,
        DayJob(
          kernel: kernel,
          spec: null,
          utcIso: '2026-11-13T04:30:00Z',
          latitude: 23.25,
          longitude: 69.666667,
          timezone: 'Asia/Kolkata',
          masaSystem: 'amanta',
          inputs: _inputs,
          options: const RuleOptions(),
        ),
      ),
      'utc': '2026-11-13T04:30:00Z',
    };
    final cls =
        File(MuhurtaActivitiesController.unifiedAssetPath).readAsStringSync();
    UnifiedClauses.preload(cls);
    _unified = {
      ...await EngineWorker.run(
        scanUnifiedRules,
        UnifiedJob(
          kernel: kernel,
          classifier: cls,
          startDate: '2026-11-13',
          days: 7,
          // 2026-11-13 04:30 UTC
          nowJd: 2461357.6875,
          latitude: 23.25,
          longitude: 69.666667,
          timezone: 'Asia/Kolkata',
          masaSystem: 'amanta',
          inputs: _inputs,
        ),
      ),
      'utc': '2026-11-13T04:30:00Z',
    };
  });

  final skip = kernel == null;

  for (final size in const [Size(412, 2400), Size(1000, 2400)]) {
    testWidgets('Activities tab at ${size.width.toInt()} px', (t) async {
      final c = _controller();
      await _pump(t, Scaffold(body: ActivitiesTab(controller: c)), size);
      expect(t.takeException(), isNull);
      expect(find.text('Priority'), findsOneWidget);
      expect(find.text('Chhathi'), findsOneWidget);
      expect(find.text('When to do it'), findsOneWidget);
      expect(
        find.textContaining(RegExp(
            'Doable today|If your details fit|Depends on the text|Allowed today|No window')),
        findsWidgets,
      );
      expect(find.textContaining('Best in 7 days'), findsWidgets);
      final bad = <String>[];
      _check('tab', bad);
      await t.tap(find.text('Next days'));
      await t.pump(const Duration(milliseconds: 300));
      await _expandAll(t);
      expect(t.takeException(), isNull);
      _check('days', bad);
      await t.tap(find.text('This moment'));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byTooltip('Rule options'));
      await t.pumpAndSettle();
      expect(find.text('Rule options'), findsOneWidget);
      _check('options', bad);
      expect(bad, isEmpty, reason: bad.take(40).join('\n'));
      t.view.reset();
    }, skip: skip);
  }

  testWidgets('every activity detail screen', (t) async {
    final c = _controller();
    final bad = <String>[];
    for (final a in activityLabels.keys) {
      await _pump(t, ActivityDetailScreen(controller: c, activity: a),
          const Size(412, 16000));
      await _expandAll(t);
      expect(t.takeException(), isNull, reason: a);
      // Advanced (closed by default) plus one text tile inside it.
      expect(_openLevels(), lessThanOrEqualTo(2), reason: a);
      _check(a, bad);
      expect(find.text('Your details'), findsNothing, reason: a);
      expect(find.text('Advanced'), findsOneWidget, reason: a);
      for (final e in find.byType(Text).evaluate()) {
        final s = (e.widget as Text).data ?? '';
        if (_stub.hasMatch(s)) {
          bad.add('$a: stub "$s"');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.take(60).join('\n'));
    t.view.reset();
  }, skip: skip, timeout: const Timeout(Duration(minutes: 5)));

  test('the old window status label is no longer the main answer copy', () {
    final acts = jmap(_unified!['activities']);
    final cond = [
      for (final e in acts.entries)
        for (final w in jlist(jmap(e.value)['windows']))
          if (ustatusOfWindow(jmap(w)) == UStatus.conditional) e.key,
    ];
    expect(cond, isNotEmpty);
    expect(UStatus.conditional.label, 'Doable if your details fit');
  }, skip: skip);

  testWidgets('verdict card, next windows and Why lead the detail screen',
      (t) async {
    final c = _controller()
      ..panditActivity = 'vivah'
      ..pandit = {
        'activity': 'vivah',
        'add_birth_details': true,
        'verdict': {
          'status': 'not_doable',
          'ist': '2026-12-04T10:00:00+05:30',
          'why': [
            {
              'ok': false,
              'dimension': 'weekday',
              'detail': 'texts disagree on time of day and weekday',
              'text': 'Muhurta Chintamani',
            },
            {
              'ok': true,
              'dimension': 'nakshatra',
              'detail': 'Nakshatra Hasta',
              'text': 'Muhurta Chintamani',
            },
          ],
        },
        'windows': [
          {
            'start_ist': '2026-12-04T12:41:21+05:30',
            'end_ist': '2026-12-04T13:02:56+05:30',
            'preferred': ['Abhijit'],
          },
          {
            'start_ist': '2026-12-10T11:45:10+05:30',
            'end_ist': '2026-12-10T13:17:48+05:30',
            'preferred': ['Abhijit', 'Labh'],
          },
        ],
        'rites': {
          'marriage': {
            'label': 'Marriage',
            'verdict': {'status': 'not_doable'},
            'windows': [
              {
                'start_ist': '2026-12-04T12:41:21+05:30',
                'end_ist': '2026-12-04T13:02:56+05:30',
              },
            ],
          },
          'groom_goes_to_bride': {
            'label': 'The groom sets out to the bride',
            'verdict': {'status': 'not_doable'},
            'windows': <Map<String, Object?>>[],
          },
        },
      };
    await _pump(t, ActivityDetailScreen(controller: c, activity: 'vivah'),
        const Size(412, 6000));
    expect(find.text('Your details'), findsNothing);
    expect(find.text('Not doable'), findsWidgets);
    expect(find.text('Next good windows'), findsOneWidget);
    expect(find.text('Why'), findsOneWidget);
    expect(find.textContaining('Add birth details for a personal answer.'),
        findsOneWidget);
    expect(find.textContaining('4 Dec 2026, 12:41'), findsWidgets);
    expect(find.text('Marriage'), findsOneWidget);
    expect(find.text('The groom sets out to the bride'), findsOneWidget);
    expect(find.text('Advanced'), findsOneWidget);
    final bad = <String>[];
    _check('vivah pandit answer', bad);
    expect(bad, isEmpty, reason: bad.join('\n'));
    t.view.reset();
  }, skip: skip);

  testWidgets('Advanced still lists contributing texts, not Your details',
      (t) async {
    final c = _controller();
    await _pump(
        t,
        ActivityDetailScreen(controller: c, activity: 'annaprashana'),
        const Size(412, 6000));
    expect(find.text('Your details'), findsNothing);
    await t.scrollUntilVisible(find.text('Advanced'), 400,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Advanced'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Also read the extended list of texts'), findsOneWidget);
    expect(find.textContaining('Texts behind this activity'), findsOneWidget);
    // Every listed text gives at least one rule here.
    final cl = UnifiedClauses.loaded!;
    final listed = cl.contributingTexts('annaprashana');
    expect(listed, isNotEmpty);
    for (final w in listed) {
      expect(cl.clausesOf('annaprashana', w), isNotEmpty, reason: w);
    }
    expect(find.textContaining('Other sources'), findsNothing);
    expect(find.textContaining('not stated'), findsNothing);
    final bad = <String>[];
    _check('advanced texts', bad);
    expect(bad, isEmpty, reason: bad.join('\n'));
    t.view.reset();
  }, skip: skip);
}
