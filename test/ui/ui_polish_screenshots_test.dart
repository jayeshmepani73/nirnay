// Record-card redesign: planet cards, flag pills, Bhava Chalit houses and
// the generic stacked-row cards. Always checks no overflow, no text overlap
// and no ellipsis at phone widths; with SCREENSHOT_DIR set it also writes
// PNGs of each screen.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/chart_screen.dart';
import 'package:nirnay_flutter/ui/astro/widgets/cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/designed_reports.dart';
import 'package:nirnay_flutter/ui/astro/widgets/house_cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/planet_cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/record_cards.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';

import 'app_screens_test.dart' show loadRealFonts;
import 'table_cell_overlap_test.dart' show expectNoTextOverlap;

const _tree = 'test/fixtures/astro_report/tree';

Object? _json(String rel) =>
    jsonDecode(File('$_tree/$rel.json').readAsStringSync());

List<Map<String, Object?>> _positions(Map<String, Object?> chart) => [
      for (final h in (chart['houses']! as List).cast<Map<String, Object?>>())
        for (final p
            in (h['planetary_positions']! as List).cast<Map<String, Object?>>())
          {...p, '_house': h['house'], '_sign': h['rashi']},
    ];

ThemeData get _theme => AppTheme.darkTheme.copyWith(
    textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'Roboto'));

Widget _page(String title, List<Widget> children) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

Map<String, Widget Function(BuildContext)> _screens() {
  final d1 = _json('Divisional_Charts/D1')! as Map<String, Object?>;
  Widget report(String title, String rel, BuildContext context) => _page(
      title,
      designedReports['Core_Horoscope/$rel']!(
          context, _json('Core_Horoscope/$rel')));
  return {
    'chart_d1_planets': (_) => _page('Chart · D1', [
          InfoCard(
            title: 'Planets',
            icon: Icons.public,
            child: PlanetPositionCards(positions: _positions(d1)),
          ),
        ]),
    'chart_d1_houses': (_) => _page('Chart · D1', [
          InfoCard(
            title: 'Houses',
            icon: Icons.home_work_outlined,
            child: HouseOccupancyGrid(
                houses: (d1['houses']! as List).cast<Map<String, Object?>>()),
          ),
        ]),
    'bphs_deep_features': (c) =>
        report('BPHS Deep Features', 'BPHS_Deep_Features', c),
    'combustion_details': (c) =>
        report('Combustion Details', 'Combustion_Details', c),
    'bhava_chalit': (c) =>
        report('Bhava Chalit Chart', 'Bhava_Chalit_Chart', c),
    'planetary_analysis': (c) =>
        report('Planetary Analysis', 'Planetary_Analysis', c),
    'nakshatra_attributes': (c) =>
        report('Nakshatra Attributes', 'Nakshatra_Attributes', c),
    'sphutas': (c) => report('Sphutas', 'Sphutas', c),
    'special_lagnas': (c) => report('Special Lagnas', 'Special_Lagnas', c),
    'house_lords': (c) => report('House Lords', 'House_Lords', c),
    'shadbala': (c) => _page(
        'Shadbala',
        designedReports['Shadbala_Avasthas/Shadbala_Report']!(
            c, _json('Shadbala_Avasthas/Shadbala_Report'))),
    'avasthas': (c) => _page(
        'Avasthas',
        designedReports['Shadbala_Avasthas/Avasthas_Classic']!(
            c, _json('Shadbala_Avasthas/Avasthas_Classic'))),
    'vimshopaka_bala': (c) => _page(
        'Vimshopaka Bala',
        designedReports['Shadbala_Avasthas/Vimshopaka_Bala']!(
            c, _json('Shadbala_Avasthas/Vimshopaka_Bala'))),
  };
}

Widget _host(Widget Function(BuildContext) build,
        {double width = 412, double scale = 1, Key? boundary}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _theme,
      home: MediaQuery(
        data: MediaQueryData(
            size: Size(width, 2400), textScaler: TextScaler.linear(scale)),
        child: SingleChildScrollView(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox(
              width: width,
              child: Builder(builder: (context) {
                final w = build(context);
                // Scaffold needs bounded height; give it its content height.
                return w is Scaffold
                    ? Material(
                        color: _theme.scaffoldBackgroundColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (w.appBar case final AppBar bar)
                              Container(
                                height: 56,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                alignment: Alignment.centerLeft,
                                color: _theme.colorScheme.surface,
                                child: DefaultTextStyle(
                                  style: const TextStyle(
                                      fontFamily: 'Roboto',
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFF2F3EF)),
                                  child: bar.title!,
                                ),
                              ),
                            w.body!,
                          ],
                        ),
                      )
                    : w;
              }),
            ),
          ),
        ),
      ),
    );

void main() {
  test('labels from nested keys read naturally', () {
    expect(cleanRecordLabel('Pushkara · Bhaga'), 'Pushkara Bhaga');
    expect(cleanRecordLabel('Graha Samaya · Name'), 'Graha Samaya');
    expect(cleanRecordLabel('Mrityu Bhaga'), 'Mrityu Bhaga');
    expect(recordValueKind('Yes'), RecordValueKind.yes);
    expect(recordValueKind('No'), RecordValueKind.no);
    expect(recordValueKind('—'), RecordValueKind.empty);
    expect(recordValueKind("1° 32' 45.8\""), RecordValueKind.number);
    expect(toneFor('Mrityu Bhaga'), StatusTone.caution);
    expect(toneFor('Pushkara Navamsa'), StatusTone.good);
    expect(toneFor('Retrograde'), StatusTone.neutral);
    expect(signDmsText([41, 52, 14.019682357961756]), "Taurus 11° 52' 14.02\"");
    expect(signDegreeText(307.9660907103871), "Aquarius 7° 57' 57.93\"");
  });

  for (final name in _screens().keys) {
    for (final width in [360.0, 412.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
            '$name at $width dp ×$scale: no overflow, overlap, ellipsis',
            (tester) async {
          tester.view.physicalSize = Size(width * 2, 2400 * 2);
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          await tester
              .pumpWidget(_host(_screens()[name]!, width: width, scale: scale));
          await tester.pump();
          expect(tester.takeException(), isNull);
          expectNoTextOverlap(tester);
          final cut = [
            for (final e in find.byType(Text).evaluate())
              if ((e.widget as Text).overflow == TextOverflow.ellipsis)
                (e.widget as Text).data,
          ];
          expect(cut, isEmpty);
        });
      }
    }
  }

  testWidgets('chart planets render as record cards, every body shown',
      (tester) async {
    final d1 = _json('Divisional_Charts/D1')! as Map<String, Object?>;
    final pos = _positions(d1);
    await tester.pumpWidget(_host((_) => PlanetPositionCards(positions: pos)));
    await tester.pump();
    expect(find.byType(PlanetPositionCard), findsNWidgets(pos.length));
    expect(find.text('Retrograde'), findsWidgets);
    expect(find.text('H1'), findsWidgets);
  });

  testWidgets('BPHS deep features show flag pills with natural labels',
      (tester) async {
    await tester.pumpWidget(_host((c) => Column(
        children: designedReports['Core_Horoscope/BPHS_Deep_Features']!(
            c, _json('Core_Horoscope/BPHS_Deep_Features')))));
    await tester.pump();
    expect(find.byType(FlagPill), findsWidgets);
    expect(find.textContaining('Pushkara · '), findsNothing);
    expect(find.textContaining('Pushkara Bhaga'), findsWidgets);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('Graha Samaya: Santosha'), findsWidgets);
  });

  testWidgets('Bhava Chalit lists all twelve houses with occupants',
      (tester) async {
    await tester.pumpWidget(_host((c) => Column(
        children: designedReports['Core_Horoscope/Bhava_Chalit_Chart']!(
            c, _json('Core_Horoscope/Bhava_Chalit_Chart')))));
    await tester.pump();
    expect(find.byType(BhavaHouseCard), findsNWidgets(12));
    expect(find.byType(OccupantRow), findsWidgets);
  });

  final outDir = Platform.environment['SCREENSHOT_DIR'];
  testWidgets('screenshots', (tester) async {
    await tester.runAsync(loadRealFonts);
    tester.view.physicalSize = const Size(412 * 2.5, 2400 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    Directory(outDir!).createSync(recursive: true);
    Future<void> shoot(String name, Widget Function(BuildContext) b) async {
      final key = GlobalKey();
      await tester.pumpWidget(_host(b, boundary: key));
      await tester.pump(const Duration(milliseconds: 300));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2.5);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    for (final MapEntry(key: name, value: b) in _screens().entries) {
      await shoot(name, b);
    }
    final c =
        KundliController.fromDirectory(_tree, profile: KundliProfile.defaults);
    await shoot('chart_d1_screen',
        (_) => SizedBox(height: 5200, child: ChartScreen(controller: c)));
  }, skip: outDir == null);
}
