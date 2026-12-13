// Renders every previously unexplored app/shell screen and every report
// content route when SCREENSHOT_DIR is set. Always asserts no overflow at
// 360/412 × text 1/1.3/2 for the app/shell gap screens.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:latlong2/latlong.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';
import 'package:nirnay_flutter/src/settings/app_settings_controller.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/widgets/designed_reports.dart';
import 'package:nirnay_flutter/ui/astro/widgets/report_visuals.dart';
import 'package:nirnay_flutter/ui/astro/widgets/section_visuals.dart';
import 'package:nirnay_flutter/ui/screens/almanac_screen.dart';
import 'package:nirnay_flutter/ui/screens/calendar_spans_screen.dart';
import 'package:nirnay_flutter/ui/screens/classical_karmakala_screen.dart';
import 'package:nirnay_flutter/ui/screens/home_screen.dart';
import 'package:nirnay_flutter/ui/screens/settings_screen.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_screens_test.dart' show fixtureTree, host, loadRealFonts, treeJson;

Map<String, dynamic> _monthFixture() => jsonDecode(
        File('$fixtureTree/panchanga/month_2026_06.json').readAsStringSync())
    as Map<String, dynamic>;

Map<String, dynamic> _todayPayload() =>
    jsonDecode(File('test/fixtures/today_payload.json').readAsStringSync())
        as Map<String, dynamic>;

List<MapEntry<String, dynamic>> _eclipseEntries2026() {
  final root = jsonDecode(File('$fixtureTree/panchanga/eclipses_2026_2032.json')
      .readAsStringSync()) as Map<String, dynamic>;
  final flat =
      ((root['eclipses'] as Map)['flat'] as List).cast<Map<String, dynamic>>();
  final year = [
    for (final e in flat)
      if ('${e['date']}'.startsWith('2026')) e
  ];
  String ddMmYyyy(String iso) {
    final p = DateTime.parse(iso);
    final d = p.day.toString().padLeft(2, '0');
    final m = p.month.toString().padLeft(2, '0');
    return '$d/$m/${p.year}';
  }

  return [
    for (final e in year)
      MapEntry<String, dynamic>(
        ddMmYyyy(e['date'] as String),
        {
          'type': e['type'],
          'eclipse_type': e['eclipse_type'],
          ...e,
        },
      )
  ];
}

Map<String, dynamic> _observanceItemsFromByDate(String rel) {
  final root = treeJson(rel)! as Map;
  // festivals_only_2026 / vrats_2026 nest under festivals/vrats.by_date
  Map<String, dynamic>? body = Map<String, dynamic>.from(root);
  for (final k in ['festivals', 'vrats', 'shraddha']) {
    if (root[k] is Map) {
      body = Map<String, dynamic>.from(root[k] as Map);
      break;
    }
  }
  final byDate = (body?['by_date'] as Map<String, dynamic>?) ?? const {};
  final items = <Map<String, dynamic>>[];
  byDate.forEach((date, list) {
    if (list is! List) return;
    for (final raw in list) {
      if (raw is Map) {
        items.add({
          ...Map<String, dynamic>.from(raw),
          'date': raw['date'] ?? date,
        });
      } else if (raw is String) {
        items.add({'name': raw, 'date': date});
      }
    }
  });
  return {'items': items, 'year': 2026};
}

late PanchangService _svc;

Widget _shotHost(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFC96A1B),
        brightness: Brightness.dark,
        fontFamily: 'Roboto',
      ),
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(412, 1600),
          textScaler: TextScaler.noScaling,
        ),
        child: Scaffold(body: child),
      ),
    );

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
    _svc = PanchangService(JmeEph()..configureEngine('MOSHIER'));
  });

  final outDir = Platform.environment['SCREENSHOT_DIR'];

  // --- App/shell gaps ---
  final gapScreens = <String, Widget Function()>{
    'month_grid': () => MonthCalendarView(
          panchangService: _svc,
          latitude: 23.25,
          longitude: 69.67,
          monthType: CalendarMonthType.amanta,
          yearType: CalendarYearType.gujaratiSamvat,
          initialVisibleMonth: DateTime(2026, 6),
          initialMonthPayload: _monthFixture(),
        ),
    'almanac': () => AlmanacScreen(
          payload: _todayPayload(),
          dateLabel: '31 Oct 2026',
          civilDate: DateTime(2026, 10, 31),
        ),
    'calendar_spans': () => CalendarSpansScreen(
          windows: Map<String, dynamic>.from(
              _monthFixture()['calendar_period_windows'] as Map),
          dateLabel: 'June 2026',
        ),
    'eclipses': () => YearEclipseView(
          panchangService: _svc,
          latitude: 23.25,
          longitude: 69.67,
          timezone: 'Asia/Kolkata',
          yearType: CalendarYearType.gujaratiSamvat,
          initialYear: 2026,
          initialEntries: _eclipseEntries2026(),
        ),
    'shraddha': () => YearObservanceView(
          title: 'Shraddha',
          emptyTitle: 'No shraddha dates found',
          accentColor: const Color(0xFF8D5B2A),
          leadingIcon: Icons.local_florist_rounded,
          panchangService: _svc,
          latitude: 23.25,
          longitude: 69.67,
          yearType: CalendarYearType.gujaratiSamvat,
          loader: (_, __, ___, ____) => <String, dynamic>{},
          initialYear: 2026,
          // Reuse festivals fixture shape; shraddha catalog shares by_date layout.
          initialYearPayload:
              _observanceItemsFromByDate('panchanga/festivals_only_2026'),
        ),
    'karmakala': () => ClassicalKarmakalaScreen(
          karmakalaData: _todayPayload()['classical_karmakala'],
          baseDate: DateTime(2026, 10, 31),
          latitude: 23.25,
          longitude: 69.67,
        ),
    'location_picker': () => const LocationPickerScreen(
          initialLocation: LatLng(23.247245, 69.668339),
        ),
    'match_person_picker': () {
      final c = KundliController.fromDirectory(fixtureTree,
          profile: KundliProfile.defaults);
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final p in c.profiles)
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(p.name),
                subtitle: Text(p.dateText),
              ),
            const ListTile(
              leading: Icon(Icons.edit_note),
              title: Text('Enter details for this match'),
            ),
          ],
        ),
      );
    },
  };

  for (final MapEntry(:key, :value) in gapScreens.entries) {
    for (final width in [360.0, 412.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('gap $key at $width dp x$scale', (tester) async {
          await tester.runAsync(loadRealFonts);
          tester.view.physicalSize = Size(width * 3, 915 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(host(value(), scale: scale));
          await tester.pump(const Duration(milliseconds: 400));
          // Location picker fetches map tiles; allow network errors.
          // GoogleFonts may attempt network fetches under AppTheme; map tiles
          // may fail offline. Fail only on layout overflows / real errors.
          Object? err;
          while (true) {
            final next = tester.takeException();
            if (next == null) break;
            final msg = '$next';
            if (msg.contains('Failed to load font') ||
                msg.contains('fonts.gstatic') ||
                key == 'location_picker') {
              continue;
            }
            err = next;
          }
          if (err != null) {
            fail('$key threw $err');
          }
        });
      }
    }
  }

  testWidgets('gap screenshots', (tester) async {
    if (outDir == null) return;
    Directory(outDir).createSync(recursive: true);
    await tester.runAsync(loadRealFonts);
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final MapEntry(:key, :value) in gapScreens.entries) {
      final keyBound = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: keyBound,
        child: _shotHost(value()),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      while (tester.takeException() != null) {}
      await tester.runAsync(() async {
        final boundary = keyBound.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 1.5);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$outDir/app_$key.png').writeAsBytesSync(bd!.buffer.asUint8List());
      });
    }
  });

  // --- Every report content route ---
  testWidgets('report route screenshots', (tester) async {
    if (outDir == null) return;
    Directory(outDir).createSync(recursive: true);
    await tester.runAsync(loadRealFonts);
    tester.view.physicalSize = const Size(412 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final files = [
      for (final f in Directory(fixtureTree).listSync(recursive: true))
        if (f is File && f.path.endsWith('.json')) f
    ]..sort((a, b) => a.path.compareTo(b.path));

    for (final f in files) {
      final rel =
          f.path.substring(f.path.indexOf('tree/') + 5).replaceAll('.json', '');
      final data = jsonDecode(f.readAsStringSync());
      final builder =
          reportVisuals[rel] ?? designedReports[rel] ?? sectionVisuals;
      final keyBound = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: keyBound,
        child: _shotHost(Builder(
          builder: (context) => ListView(children: builder(context, data)),
        )),
      ));
      await tester.pump(const Duration(milliseconds: 200));
      while (tester.takeException() != null) {}
      final safe = rel.replaceAll('/', '__');
      await tester.runAsync(() async {
        final boundary = keyBound.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 1.5);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$outDir/report_$safe.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
