import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/auto_view.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/area_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/chart_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/dasha_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/dosha_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/explorer_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/kundli_hub_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/strength_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/yogas_screen.dart';
import 'package:nirnay_flutter/ui/astro/widgets/kundli_chart.dart';
import 'package:nirnay_flutter/ui/astro/widgets/plots.dart';
import 'package:nirnay_flutter/ui/astro/widgets/timeline.dart';

const _tree = 'test/fixtures/astro_report/tree';

KundliController _controller() =>
    KundliController.fromDirectory(_tree, profile: KundliProfile.defaults);

Future<void> _pump(WidgetTester tester, Widget w,
    {Size size = const Size(800, 1400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme:
        ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFFC96A1B)),
    home: w,
  ));
  await tester.pump();
}

Future<void> _preload(
        WidgetTester tester, KundliController c, List<String> rels) =>
    tester.runAsync(() async {
      for (final r in rels) {
        await c.load(r);
      }
    });

void main() {
  test('controller lists folders and files in natural order', () {
    final c = _controller();
    expect(c.hasReport, isTrue);
    final vargas = c.files('Divisional_Charts');
    expect(vargas, containsAll(['D1', 'D9']));
    expect(vargas.first, 'D1');
    // Natural order: D1, D2, … D9, D10, … (not lexicographic D1, D10, D9).
    expect(vargas.indexOf('D9'), lessThan(vargas.indexOf('D10')));
    expect(c.folders(), contains('Dashas'));
    expect((c.read('Divisional_Charts/D1')! as Map)['chart'], 'D1');
    expect(c.read('Nope/Missing'), isNull);
  });

  test('dasha lists parse into nested periods', () {
    final c = _controller();
    final sandhya = periodsFromJson(c.read('Dashas/BPHS_Sandhya_Dasha'))!;
    expect(sandhya.first.label, 'Venus');
    expect(sandhya.first.children.first.label, 'House 1');
    expect(sandhya.first.start, closeTo(2002.71, 0.01));
    final narayana = periodsFromJson(c.read('Dashas/Jaimini_Narayana_Dasha'))!;
    expect(narayana.first.label, 'Taurus');
    expect(narayana.first.endText, 'age 5');
    expect(nowFor(narayana), isNull);
    expect(periodsFromJson(c.read('Core_Horoscope/Dispositors')), isNull);
  });

  testWidgets('hub shows profile, stats, D1 chart and area tiles',
      (tester) async {
    await _pump(
        tester, Scaffold(body: KundliHubScreen(controller: _controller())));
    expect(find.text(KundliProfile.defaults.name), findsOneWidget);
    expect(find.text('Taurus'), findsWidgets);
    expect(find.byType(KundliChart), findsOneWidget);
    expect(find.text('Strength'), findsOneWidget);
    expect(find.text('All data'), findsOneWidget);
    expect(find.text('Career · H10'), findsOneWidget);
    expect(find.text('Marriage · H7'), findsOneWidget);
    await expectLater(find.byType(KundliHubScreen),
        matchesGoldenFile('goldens/kundli_hub.png'));
  });

  testWidgets('chart screen toggles style and varga', (tester) async {
    await _pump(tester, ChartScreen(controller: _controller()));
    expect(find.text('Chart · D1'), findsOneWidget);
    await expectLater(find.byType(ChartScreen),
        matchesGoldenFile('goldens/chart_screen_d1.png'));
    await tester.tap(find.text('South Indian'));
    await tester.pump();
    // The stepper moves to the next divisional chart.
    final next = find.byWidgetPredicate(
        (w) => w is Tooltip && (w.message ?? '').startsWith('Next: '));
    final to = tester.widget<Tooltip>(next).message!.substring(6);
    await tester.tap(next);
    await tester.pump();
    expect(find.text('Chart · $to'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Planets'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Planets'), findsOneWidget);
  });

  testWidgets('strength screen draws shadbala bars and radar', (tester) async {
    final c = _controller();
    await _preload(tester, c,
        ['Shadbala_Avasthas/Shadbala_Report', 'Ashtakavarga/Ashtakavarga']);
    await _pump(tester, StrengthScreen(controller: c));
    await tester.pump();
    expect(find.byType(BarChartView), findsWidgets);
    expect(find.byType(RadarChartView), findsOneWidget);
    expect(find.text('Strongest'), findsOneWidget);
    await expectLater(find.byType(StrengthScreen),
        matchesGoldenFile('goldens/strength_screen.png'));
  });

  testWidgets('dasha screen shows timeline for the selected system',
      (tester) async {
    final c = _controller();
    await _preload(tester, c, [
      'Dashas/BPHS_Sandhya_Dasha',
      'Dashas/Jaimini_Narayana_Dasha',
      'Dashas/Ashtakavarga_Dasha'
    ]);
    await _pump(
        tester, DashaScreen(controller: c, initial: 'BPHS_Sandhya_Dasha'));
    await tester.pump();
    expect(find.byType(TimelineStrip), findsWidgets);
    expect(find.text('Mahadasha'), findsWidgets);
    expect(find.byType(DashaNowHero), findsOneWidget);
  });

  testWidgets('area, yogas and explorer screens render real output',
      (tester) async {
    final c = _controller();
    await _preload(tester, c, [
      'Jaimini/Chara_Karakas',
      'Core_Horoscope/Dispositors',
      'Core_Horoscope/Natal_Horoscope_Analysis',
      'Core_Horoscope/Planetary_States'
    ]);
    await _pump(
        tester,
        AreaScreen(controller: c, title: 'Planets & Houses', sections: const [
          'Core_Horoscope/Dispositors',
          'Core_Horoscope/Natal_Horoscope_Analysis',
          'Core_Horoscope/Planetary_States',
        ]));
    await tester.pump();
    expect(find.byType(Tab), findsNWidgets(3));
    await _pump(tester, YogasScreen(controller: c));
    expect(find.text('Yogas per chart'), findsOneWidget);
    await _pump(tester, ExplorerScreen(controller: c));
    expect(find.text('Divisional Charts'), findsOneWidget);
  });

  testWidgets('dosha screen shows a status tile and card per dosha',
      (tester) async {
    final c = _controller();
    await _preload(tester, c, [doshaFile]);
    await _pump(tester, DoshaScreen(controller: c));
    await tester.pump();
    expect(find.text('Present'), findsOneWidget);
    expect(find.text('Absent'), findsNWidgets(2));
    expect(find.text('Mangal Dosha'), findsWidgets);
    await expectLater(find.byType(DoshaScreen),
        matchesGoldenFile('goldens/dosha_screen.png'));
  });

  testWidgets('section areas show one tab per listed file', (tester) async {
    final c = _controller();
    const vastu = [
      'Panchanga_Muhurta/Vastu_Ayadi_Report',
      'Classical_Texts/Vastu_Ayadi_Shadvarga_Report',
    ];
    await _preload(tester, c, vastu);
    await _pump(
        tester, AreaScreen(controller: c, title: 'Vastu', sections: vastu));
    await tester.pump();
    expect(find.byType(Tab), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('hub keeps natal areas only', (tester) async {
    final titles = [for (final a in kundliAreas) a.title];
    expect(titles,
        containsAll(['Doshas', 'Transits', 'Rhythms', 'Remedies', 'All data']));
    // Moment-only sections moved to the Muhurta tab.
    expect(
        titles,
        isNot(anyElement(isIn([
          'Muhurta now',
          'Vastu',
          'Numerology & Divination',
          'Panchanga & Muhurta'
        ]))));
    expect(kundliAreas.where((a) => a.timeBased).map((a) => a.title),
        ['Transits', 'Rhythms']);
  });

  testWidgets('arudha padas: named rows, sign position, house from lagna',
      (tester) async {
    final c = _controller();
    await _preload(tester, c, ['Jaimini/Arudha_Padas', 'Divisional_Charts/D1']);
    await _pump(
        tester,
        AreaScreen(
            controller: c,
            title: 'Jaimini',
            sections: const ['Jaimini/Arudha_Padas']),
        size: const Size(412, 4000));
    await tester.pumpAndSettle();
    expect(find.text('A1 · Arudha Lagna (AL)'), findsOneWidget);
    expect(find.text('A10 · Rajya Pada'), findsOneWidget);
    expect(find.text('Karma Pada · Swarga Pada'), findsOneWidget);
    expect(find.text('29° 00′ 12.8″'), findsWidgets);
    expect(find.text('11 from lagna'), findsWidgets);
    expect(find.text('359'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tapAt(tester.getCenter(find.byType(KundliChart)) -
        Offset(0, tester.getSize(find.byType(KundliChart)).height / 4));
    await tester.pumpAndSettle();
    expect(find.textContaining('house 1 from lagna'), findsOneWidget);
  });

  // KUNDLI_TREE points at a full generated tree; every file must render.
  final full = Platform.environment['KUNDLI_TREE'];
  testWidgets('every report file renders without errors', (tester) async {
    final c =
        KundliController.fromDirectory(full!, profile: KundliProfile.defaults);
    final rels = [
      for (final f in c.folders())
        for (final n in c.files(f)) '$f/$n',
    ];
    expect(rels.length, greaterThan(100));
    await _preload(tester, c, rels);
    for (final r in rels) {
      await _pump(
          tester,
          Scaffold(
              body: SingleChildScrollView(child: AutoView(data: c.read(r)))));
      expect(tester.takeException(), isNull, reason: r);
    }
  }, skip: full == null, timeout: const Timeout(Duration(minutes: 10)));
}
