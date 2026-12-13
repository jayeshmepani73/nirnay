// Renders the app's main screens from fixtures at phone widths and text
// sizes, failing on any overflow. With SCREENSHOT_DIR set it also writes PNG
// screenshots with real fonts.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';
import 'package:nirnay_flutter/src/settings/app_settings_controller.dart';
import 'package:nirnay_flutter/ui/screens/more_menu_screen.dart';
import 'package:nirnay_flutter/ui/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/birth_form_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/explorer_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/match_screen.dart';
import 'package:nirnay_flutter/ui/astro/widgets/designed_reports.dart';
import 'package:nirnay_flutter/ui/astro/widgets/arudha_visuals.dart';
import 'package:nirnay_flutter/ui/astro/widgets/kundli_chart.dart';
import 'package:nirnay_flutter/ui/astro/widgets/muhurta_planner.dart';
import 'package:nirnay_flutter/ui/astro/transit_positions.dart';
import 'package:nirnay_flutter/ui/astro/widgets/transit_chart.dart';
import 'package:nirnay_flutter/ui/astro/widgets/vastu_visuals.dart';
import 'package:nirnay_flutter/ui/screens/home_screen.dart';
import 'package:nirnay_flutter/ui/screens/muhurta_tabs.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';

Future<void> loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> bytes(String f) async =>
      ByteData.sublistView(File('$dir/$f').readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final f in [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf'
  ]) {
    roboto.addFont(bytes(f));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')
        ..addFont(bytes('MaterialIcons-Regular.otf')))
      .load();
}

Map<String, Object?> electionalFixture() => jsonDecode(
        File('test/fixtures/electional_sections.json').readAsStringSync())
    as Map<String, Object?>;

Map<String, dynamic> todayFixture() =>
    jsonDecode(File('test/fixtures/today_payload.json').readAsStringSync())
        as Map<String, dynamic>;

late AppSettingsController settingsController;

const fixtureTree = 'test/fixtures/astro_report/tree';

Map<String, dynamic> panchangaTodayTree() =>
    jsonDecode(File('$fixtureTree/panchanga/today.json').readAsStringSync())
        as Map<String, dynamic>;

List<Map<String, dynamic>> muhurtaItems(String key, {String? nameKey}) {
  final details =
      (panchangaTodayTree()['today'] as Map)['details'] as Map<String, dynamic>;
  final raw = details[key] as List? ?? const [];
  return [
    for (final item in raw.whereType<Map<String, dynamic>>())
      {
        ...Map<String, dynamic>.from(item),
        if (nameKey != null) 'name': item[nameKey] ?? item['name'],
        'nature': item['nature'] ??
            item['type'] ??
            (item['is_auspicious'] == true
                ? 'auspicious'
                : item['is_auspicious'] == false
                    ? 'inauspicious'
                    : (item['quality'] ?? 'neutral')),
        'start': item['start'] ?? item['start_time'] ?? item['start_iso'],
        'end': item['end'] ?? item['end_time'] ?? item['end_iso'],
      }
  ];
}

Map<String, dynamic> monthDayEntry() {
  final month = jsonDecode(
          File('$fixtureTree/panchanga/month_2026_06.json').readAsStringSync())
      as Map<String, dynamic>;
  final cal = month['calendar'] as Map<String, dynamic>;
  final day =
      Map<String, dynamic>.from(cal['2026-06-15'] as Map<String, dynamic>);
  day['muhurta_table'] = muhurtaItems('Muhurta_Full_Day');
  day['choghadiya_table'] = muhurtaItems('Chogadiya_Full_Day');
  day['hora_table'] = muhurtaItems('Hora_Full_Day', nameKey: 'ruler');
  day['lagna_table'] = muhurtaItems('Lagna_Full_Day', nameKey: 'sign_name');
  day['panchak_table'] = muhurtaItems('Panchak_Table');
  return day;
}

Object? treeJson(String rel) =>
    jsonDecode(File('$fixtureTree/$rel.json').readAsStringSync());

/// A list of report visuals as a scrolling page.
Widget page(List<Widget> Function(BuildContext) b) =>
    Builder(builder: (context) => ListView(children: b(context)));

/// Screens rendered by this test, by name. Each later screen adds itself.
Map<String, Widget Function()> screens() => {
      'today': () => SingleChildScrollView(
            child: PanchangCard(
              todayData: todayFixture(),
              settings: AppSettings.defaults(timezone: 'Asia/Kolkata'),
            ),
          ),
      'muhurta': () => MuhurtaPlanner(data: electionalFixture()),
      'match': () => MatchScreen(
            controller: KundliController.fromDirectory(
                'test/fixtures/astro_report/tree',
                profile: KundliProfile.defaults),
            initialResult: (jsonDecode(File('test/fixtures/match_result.json')
                    .readAsStringSync()) as Map)
                .cast<String, Object?>(),
          ),
      'more': () => MoreMenuScreen(
            panchangService:
                PanchangService(JmeEph()..configureEngine('MOSHIER')),
            settingsController: settingsController,
          ),
      'settings': () => SettingsScreen(controller: settingsController),
      'vastu': () => page((context) => vastuVisuals(
          context,
          treeJson('Panchanga_Muhurta/Vastu_Ayadi_Report'),
          treeJson('Classical_Texts/Vastu_Ayadi_Shadvarga_Report'))),
      'arudha': () => page((context) => [
            ArudhaPadasView(
                padas: parseArudhas(treeJson('Jaimini/Arudha_Padas')),
                lagna: lagnaSign(treeJson('Divisional_Charts/D1'))),
          ]),
      'festivals': () => page((context) => panchangaAlmanacVisuals(
          context, treeJson('panchanga/festivals_only_2026'))),
      'vrats': () => page((context) =>
          panchangaAlmanacVisuals(context, treeJson('panchanga/vrats_2026'))),
      'birth_form': () => BirthFormScreen(
            controller: KundliController.fromDirectory(fixtureTree,
                profile: KundliProfile.defaults),
            profile: KundliProfile.defaults,
          ),
      'explorer': () => ExplorerScreen(
            controller: KundliController.fromDirectory(fixtureTree,
                profile: KundliProfile.defaults),
          ),
      'divisional_d1': () => page((context) =>
          divisionalChartVisuals(context, treeJson('Divisional_Charts/D1'))),
      'muhurta_tab_muhurt': () => MuhurtaTableTab(
          items: muhurtaItems('Muhurta_Full_Day'), title: 'Muhurt'),
      'muhurta_tab_choghadiya': () => MuhurtaTableTab(
          items: muhurtaItems('Chogadiya_Full_Day'), title: 'Choghadiya'),
      'muhurta_tab_hora': () => MuhurtaTableTab(
          items: muhurtaItems('Hora_Full_Day', nameKey: 'ruler'),
          title: 'Hora'),
      'muhurta_tab_lagna': () => MuhurtaTableTab(
          items: muhurtaItems('Lagna_Full_Day', nameKey: 'sign_name'),
          title: 'Lagna'),
      'muhurta_tab_panchak': () => MuhurtaTableTab(
          items: muhurtaItems('Panchak_Table'), title: 'Panchak'),
      'month_day_sheet': () => DayDetailsSheet(
            date: DateTime(2026, 6, 15),
            entry: monthDayEntry(),
            scrollController: ScrollController(),
            monthType: CalendarMonthType.amanta,
            yearType: CalendarYearType.gujaratiSamvat,
            latitude: 23.25,
            longitude: 69.67,
            loadHighPrecision: false,
          ),
      'transits': () => page((context) => [
            TransitOverlay(
              natal: (treeJson('Divisional_Charts/D1')! as Map)
                  .cast<String, Object?>(),
              natalD9: (treeJson('Divisional_Charts/D9')! as Map)
                  .cast<String, Object?>(),
              transits: sampleTransits,
              time: DateTime.utc(2026, 11, 3, 6),
            ),
          ]),
    };

/// Positions at 2026-11-03 06:00 UTC from the engine, rounded; the Moon
/// entered Leo within the day.
const sampleTransits = [
  TransitBody('Sun', 196.61, 1.001, 6),
  TransitBody('Moon', 124.39, 13.559, 3),
  TransitBody('Mars', 115.53, 0.496, 3),
  TransitBody('Mercury', 199.72, -1.286, 6),
  TransitBody('Jupiter', 120.37, 0.116, 4),
  TransitBody('Venus', 180.99, -0.425, 6),
  TransitBody('Saturn', 344.93, -0.060, 11),
  TransitBody('Rahu', 301.74, -0.053, 10),
  TransitBody('Ketu', 121.74, -0.053, 4),
];

Widget host(Widget child, {double scale = 1, bool dark = true}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme.copyWith(
          textTheme: AppTheme.lightTheme.textTheme.apply(fontFamily: 'Roboto')),
      darkTheme: AppTheme.darkTheme.copyWith(
          textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'Roboto')),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: Builder(builder: (context) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: child),
        );
      }),
    );

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    settingsController = await AppSettingsController.load();
  });

  for (final MapEntry(key: name, value: build) in screens().entries) {
    for (final width in [360.0, 412.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('$name at $width dp, text x$scale', (tester) async {
          await tester.runAsync(loadRealFonts);
          tester.view.physicalSize = Size(width * 3, 915 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(host(build(), scale: scale));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('month cell shows whole tithi names, text x$scale',
        (tester) async {
      await tester.runAsync(loadRealFonts);
      const names = ['Chaturdashi', 'Trayodashi', 'Amavasya', 'Pratipada'];
      await tester.pumpWidget(host(
        Center(
          child: SizedBox(
            width: 38,
            child: Column(children: [
              for (final n in names) TithiBadge(name: n, paksha: 'Krishna'),
            ]),
          ),
        ),
        scale: scale,
      ));
      expect(tester.takeException(), isNull);
      for (final n in names) {
        final t = tester.widget<Text>(find.text(n));
        expect(t.overflow, isNot(TextOverflow.ellipsis));
        expect(find.byType(FittedBox), findsNWidgets(names.length));
      }
    });
  }

  testWidgets('muhurta planner: activity chips and best window',
      (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(MuhurtaPlanner(data: electionalFixture())));
    expect(find.text('12:12:12 PM – 12:57:23 PM'), findsOneWidget);
    expect(find.textContaining('MARRIAGE'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Travel'));
    await tester.pump();
    expect(find.textContaining('TRAVEL'), findsOneWidget);
    expect(find.textContaining('Disha Shool'), findsOneWidget);
    expect(find.text('Kujasthama'), findsOneWidget);
  });

  testWidgets('match shows the Ashtakoota score hero', (tester) async {
    await tester.pumpWidget(host(screens()['match']!()));
    expect(find.text('ASHTAKOOTA'), findsOneWidget);
    expect(find.textContaining('With cancellations:'), findsOneWidget);
    expect(find.textContaining('Without cancellations:'), findsWidgets);
  });

  testWidgets('match shows Dashakoota like Ashtakoota, no nested accordion',
      (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 6000 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(screens()['match']!()));
    expect(find.text('DASHAKOOTA'), findsOneWidget);
    expect(find.text('The ten checks'), findsOneWidget);
    expect(find.text('Mahendra'), findsWidgets);
    expect(find.byType(ExpansionTile), findsNothing);
    await tester.tap(find.text('Without'));
    await tester.pump();
    expect(find.text('DASHAKOOTA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('vastu: mandala zones open a detail sheet', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 3000 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(screens()['vastu']!()));
    expect(find.byType(VastuMandala), findsOneWidget);
    expect(find.text('Zones at a glance'), findsOneWidget);
    expect(find.text('AYADI SHADVARGA'), findsOneWidget);
    final box = tester.getRect(find.byType(VastuMandala));
    // North-east zone: top-right third.
    await tester.tapAt(box.topLeft + Offset(box.width * 0.8, box.height * 0.2));
    await tester.pumpAndSettle();
    expect(find.textContaining('North-east'), findsOneWidget);
    expect(find.text('Puja Room / Temple'), findsOneWidget);
    expect(find.text('Isha / Parjanya'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('transits: overlay toggles D9 and opens house details',
      (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(screens()['transits']!()));
    expect(find.text('Where the planets are'), findsOneWidget);
    expect(find.text('Leo 4° 23′'), findsOneWidget);
    expect(find.textContaining('new sign'), findsOneWidget);
    await tester.tap(find.text('D9 Navamsha'));
    await tester.pump();
    expect(find.text('Leo 4° 23′'), findsNothing);
    await tester.tap(find.text('South'));
    await tester.pump();
    final box = tester.getRect(find.byType(KundliChart));
    await tester
        .tapAt(box.topLeft + Offset(box.width * 0.375, box.height * 0.125));
    await tester.pumpAndSettle();
    expect(find.textContaining('House '), findsWidgets);
    expect(find.text('Transiting now'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  final outDir = Platform.environment['SCREENSHOT_DIR'];
  testWidgets('screenshots', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async {
        if (call.method == 'getApplicationCacheDirectory' ||
            call.method == 'getTemporaryDirectory' ||
            call.method == 'getApplicationDocumentsDirectory') {
          final d = Directory.systemTemp.createTempSync('nirnay_shot_');
          addTearDown(() {
            if (d.existsSync()) d.deleteSync(recursive: true);
          });
          return d.path;
        }
        return null;
      },
    );
    await tester.runAsync(loadRealFonts);
    tester.view.physicalSize = const Size(412 * 2.5, 2400 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    Directory(outDir!).createSync(recursive: true);
    for (final MapEntry(key: name, value: build) in screens().entries) {
      final key = GlobalKey();
      // Plain Material theme (Roboto) so screenshots do not fetch Google Fonts.
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              colorSchemeSeed: const Color(0xFFC96A1B),
              brightness: Brightness.dark,
              fontFamily: 'Roboto',
            ),
            home: MediaQuery(
              data: const MediaQueryData(
                  size: Size(412, 2400), textScaler: TextScaler.noScaling),
              child: Scaffold(body: build()),
            ),
          )));
      await tester.pump(const Duration(milliseconds: 300));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2.5);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$outDir/app_$name.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      });
    }
  }, skip: outDir == null);
}
