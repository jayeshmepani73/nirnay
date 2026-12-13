// The panditji activity screen never asks technical or ritual-knowledge
// questions. Remaining extras are ordinary life facts only.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/unified/panditji.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activity_detail_screen.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/muhurta_activities_controller.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/panditji_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

MuhurtaActivitiesController _controller() {
  const now = {
    'status': 'not_now',
    'grade': null,
    'conditions': <Object?>[],
    'true': <Object?>[],
    'contested': <Object?>[],
    'rite': 'marriage',
  };
  const act = {
    'now': now,
    'windows': <Object?>[],
    'best': <Object?>[],
    'rites': 2,
    'blocked': <String, Object?>{},
  };
  return MuhurtaActivitiesController(kernelPath: null)
    ..masaSystem = 'amanta'
    ..timezone = 'Asia/Kolkata'
    ..latitude = 23.25
    ..longitude = 69.67
    ..day = {
      'civil_date': '2026-12-04',
      'utc': '2026-12-04T04:30:00Z',
      'results': {
        'vivah': {'ok': true},
        'travel': {'ok': true},
        'griha_pravesh_new': {'ok': true},
      },
      'panchang': {
        'facts': <String, Object?>{},
      },
    }
    ..unified = {
      'version': 'RULES-1.0.0',
      'days': 7,
      'start_date': '2026-12-04',
      'now_utc': '2026-12-04T04:30:00Z',
      'utc': '2026-12-04T04:30:00Z',
      'activities': {
        'vivah': act,
        'travel': act,
        'griha_pravesh_new': act,
      },
    }
    ..catalog = {
      'fields': <String, Object?>{},
    };
}

Future<void> _pump(
    WidgetTester t, MuhurtaActivitiesController c, String activity) async {
  t.view.physicalSize = const Size(400, 2400);
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(MaterialApp(
    home: ActivityDetailScreen(controller: c, activity: activity),
  ));
  // Buckets JSON and the classifier asset load asynchronously.
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
  await t.pump(const Duration(milliseconds: 500));
}

String _visibleText(WidgetTester t) {
  final buf = StringBuffer();
  for (final e in find.byType(RichText, skipOffstage: false).evaluate()) {
    buf.writeln((e.widget as RichText).text.toPlainText());
  }
  for (final e in find.byType(Text, skipOffstage: false).evaluate()) {
    final w = e.widget as Text;
    if (w.data != null) buf.writeln(w.data);
  }
  return buf.toString();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    final text = File('assets/muhurta_unified/panditji_field_buckets.json')
        .readAsStringSync();
    ActivityDetailScreen.debugBuckets =
        PanditjiBuckets(jsonDecode(text) as Map<String, Object?>);
  });

  tearDown(() {
    // keep the loaded table for every test
  });

  testWidgets('vivah asks Whose event? and only the death question', (t) async {
    final c = _controller();
    await _pump(t, c, 'vivah');
    expect(find.text('Whose event?'), findsWidgets);
    expect(find.text('The bride'), findsOneWidget);
    expect(find.text('The groom'), findsOneWidget);
    expect(
        find.text('Add birth details for a personal answer.'), findsOneWidget);
    expect(find.text('Your family follows'), findsNothing);
    expect(find.text('Rigveda'), findsNothing);
    expect(find.text('Yajurveda'), findsNothing);
    expect(find.text('Samaveda'), findsNothing);
    expect(find.text("Don't know"), findsNothing);
    expect(find.text('Any death in the close family in the last year?'),
        findsOneWidget);
    expect(find.text('Not sure'), findsOneWidget);
    expect(find.text('Popular almanac checks'), findsOneWidget);
    expect(find.text('Your details'), findsNothing);
  });

  testWidgets('the screen never asks technical questions', (t) async {
    final c = _controller();
    for (final act in ['vivah', 'travel', 'griha_pravesh_new']) {
      await _pump(t, c, act);
      final text = _visibleText(t);
      for (final ban in forbiddenQuestionLabels()) {
        expect(text.toLowerCase(), isNot(contains(ban.toLowerCase())),
            reason: '$act asked about "$ban"');
      }
      expect(find.text('Your details'), findsNothing, reason: act);
      expect(find.text('Form of marriage'), findsNothing, reason: act);
      expect(find.textContaining('Ganga'), findsNothing, reason: act);
      expect(find.textContaining('Godavari'), findsNothing, reason: act);
      expect(find.textContaining('puberty'), findsNothing, reason: act);
    }
  });

  testWidgets('travel asks whose event; griha pravesh asks nobody', (t) async {
    final c = _controller();
    await _pump(t, c, 'travel');
    expect(find.text('Whose event?'), findsWidgets);
    expect(find.text('Who is travelling'), findsOneWidget);
    expect(find.text('Which way are you going, or to which city?'),
        findsOneWidget);
    expect(find.text('Kind of journey'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(
        find.text('Add birth details for a personal answer.'), findsOneWidget);

    await _pump(t, c, 'griha_pravesh_new');
    // No rule on griha pravesh reads a chart: no Whose-event? card.
    expect(find.text('Who is entering the house'), findsNothing);
    expect(find.text('Whose event?'), findsNothing);
    expect(find.text('Which way are you going?'), findsNothing);
  });

  testWidgets('whose event offers the saved kundlis first, never re-entry',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final c = _controller();
    const asha = KundliProfile(
      id: 'p1',
      name: 'Asha',
      birth: {
        'year': 1992,
        'month': 3,
        'day': 14,
        'hour': 6,
        'minute': 30,
        'second': 0,
        'timezone': 'Asia/Kolkata',
        'latitude': 23.25,
        'longitude': 69.67,
        'altitude': 0,
        'place': 'Bhuj',
      },
      gender: 'Female',
    );
    const ravi = KundliProfile(id: 'p2', name: 'Ravi', birth: {
      'year': 1990,
      'month': 8,
      'day': 2,
      'hour': 9,
      'minute': 5,
      'second': 0,
      'timezone': 'Asia/Kolkata',
      'latitude': 23.25,
      'longitude': 69.67,
      'altitude': 0,
      'place': 'Bhuj',
    });
    await c.syncProfiles([asha, ravi]);
    var opened = 0;
    c.addProfile = (_) async {
      opened++;
      return null;
    };
    await _pump(t, c, 'vivah');
    // Every slot lists both saved kundlis and an Add new choice.
    expect(find.text('Asha'), findsNWidgets(2));
    expect(find.text('Ravi'), findsNWidgets(2));
    expect(find.text('Add new'), findsNWidgets(2));
    await t.tap(find.byKey(const ValueKey('person-p1')).first);
    await t.pump();
    final bride = c.peopleOf('vivah')['bride']!;
    expect(bride['id'], 'p1');
    expect(bride['year'], 1992);
    expect(bride['gender'], 'Female');
    expect(c.peopleOf('vivah').containsKey('groom'), false);
    // The next time, the last pick is listed first.
    expect(c.profilesFor('bride').first.id, 'p1');
    // Editing the saved kundli keeps the pick in step.
    await c.syncProfiles([
      KundliProfile(
          id: 'p1',
          name: 'Asha',
          birth: {...asha.birth, 'hour': 7},
          gender: 'Female'),
      ravi,
    ]);
    expect(c.peopleOf('vivah')['bride']!['hour'], 7);
    // Add new opens the saved-kundli form, not a date picker.
    await t.tap(find.byKey(const ValueKey('person-add-groom')));
    await t.pump();
    expect(opened, 1);
    expect(find.byType(DatePickerDialog), findsNothing);
    // Tapping the chosen kundli again clears it.
    await t.tap(find.byKey(const ValueKey('person-p1')).first);
    await t.pump();
    expect(c.peopleOf('vivah').containsKey('bride'), false);
  });
}
