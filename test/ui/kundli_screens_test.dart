import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/auto_view.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/area_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/chart_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/dasha_screen.dart';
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
    expect(c.files('Divisional_Charts'), ['D1', 'D9']);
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
    await expectLater(find.byType(KundliHubScreen),
        matchesGoldenFile('goldens/kundli_hub.png'));
  });

  testWidgets('chart screen toggles style and varga', (tester) async {
    await _pump(tester, ChartScreen(controller: _controller()));
    expect(find.text('Chart · D1'), findsOneWidget);
    expect(find.text('Planets'), findsOneWidget);
    await expectLater(find.byType(ChartScreen),
        matchesGoldenFile('goldens/chart_screen_d1.png'));
    await tester.tap(find.text('South Indian'));
    await tester.pump();
    await tester.tap(find.text('D9'));
    await tester.pump();
    expect(find.text('Chart · D9'), findsOneWidget);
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
    expect(find.text('Maha dasha'), findsOneWidget);
  });

  testWidgets('area, yogas and explorer screens render real output',
      (tester) async {
    final c = _controller();
    await _preload(tester, c, [
      'Jaimini/Chara_Karakas',
      'Core_Horoscope/Dispositors',
      'Core_Horoscope/Planetary_States'
    ]);
    await _pump(
        tester,
        AreaScreen(
            controller: c,
            title: 'Planets & Houses',
            folders: const ['Core_Horoscope']));
    await tester.pump();
    expect(find.byType(Tab), findsNWidgets(2));
    await _pump(tester, YogasScreen(controller: c));
    expect(find.text('Yogas per chart'), findsOneWidget);
    await _pump(tester, ExplorerScreen(controller: c));
    expect(find.text('Divisional Charts'), findsOneWidget);
  });
}
