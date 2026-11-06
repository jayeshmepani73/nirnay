// Renders the key Kundli screens from a full generated tree with real fonts
// and writes PNG screenshots. Runs only when KUNDLI_TREE and SCREENSHOT_DIR
// are set.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/area_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/birth_form_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/chart_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/dasha_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/dosha_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/explorer_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/kundli_hub_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/match_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/strength_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/yogas_screen.dart';
import 'package:nirnay_flutter/ui/astro/widgets/designed_reports.dart';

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
    'Roboto-Bold.ttf'
  ]) {
    roboto.addFont(bytes(f));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')
        ..addFont(bytes('MaterialIcons-Regular.otf')))
      .load();
  // Symbol glyphs (retrograde, combust, arrows) used as a fallback family.
  final dv = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
  if (dv.existsSync()) {
    final d = dv.readAsBytesSync();
    await (FontLoader('DejaVu Sans')
          ..addFont(Future.value(ByteData.sublistView(d))))
        .load();
  }
}

void main() {
  final tree = Platform.environment['KUNDLI_TREE'];
  final outDir = Platform.environment['SCREENSHOT_DIR'];
  final skip = tree == null || outDir == null;

  testWidgets('key screens', (tester) async {
    await tester.runAsync(_loadFonts);
    final treePath = tree!;
    final c = KundliController.fromDirectory(treePath,
        profile: KundliProfile.defaults);
    final rels = [
      for (final f in c.folders())
        for (final n in c.files(f)) '$f/$n',
    ];
    await tester.runAsync(() async {
      for (final r in rels) {
        await c.load(r);
      }
    });
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    Directory(outDir!).createSync(recursive: true);

    Widget area(String title, List<String> folders) =>
        AreaScreen(controller: c, title: title, folders: folders);
    Widget section(String title, String rel) =>
        AreaScreen(controller: c, title: title, sections: [rel]);
    final shots = <String, Widget>{
      'hub': Scaffold(body: KundliHubScreen(controller: c)),
      'chart': ChartScreen(controller: c),
      'strength': StrengthScreen(controller: c),
      'dasha': DashaScreen(controller: c),
      'yogas': YogasScreen(controller: c),
      'doshas': DoshaScreen(controller: c),
      'match': MatchScreen(
        controller: c,
        initialResult: () {
          final f = File('test/fixtures/match_result.json');
          if (!f.existsSync()) return null;
          return (jsonDecode(f.readAsStringSync()) as Map)
              .cast<String, Object?>();
        }(),
      ),
      'birth_form':
          BirthFormScreen(controller: c, profile: KundliProfile.defaults),
      'explorer': ExplorerScreen(controller: c),
      'planets_houses': area('Planets & Houses', const ['Core_Horoscope']),
      'jaimini': area('Jaimini', const ['Jaimini']),
      'kp': area('KP System', const ['KP']),
      'nadi': area('Nadi & Bhrigu', const ['Nadi', 'Satyacharya_Bhrigu']),
      'tajika': area('Tajika / Varshaphal', const ['Tajika_Varshphal']),
      'lal_kitab': area('Lal Kitab', const ['Lal_Kitab']),
      'health': area('Health & Longevity', const ['Medical_Gemology']),
      'chakras': area('Chakras', const ['Esoteric_Mystic']),
      'transits_area':
          AreaScreen(controller: c, title: 'Transits', sections: const [
        'Dynamic_Anchors/Individual_Transit_Report',
        'Dynamic_Anchors/Dual_Reference_Transits',
        'Dynamic_Anchors/Transit_Vedha_Full_Report',
      ]),
      'remedies':
          section('Remedies', 'Classical_Texts/Hemadri_Remedial_Report'),
      for (final (n, rel) in const [
        ('natal_analysis', 'Core_Horoscope/Natal_Horoscope_Analysis'),
        ('panchanga_predictions', 'Panchanga_Muhurta/Panchanga_Predictions'),
        ('kunda_lagna', 'Panchanga_Muhurta/Kunda_Lagna_Rectification'),
        ('muhurta', 'Panchanga_Muhurta/Muhurta_Report'),
        ('sankranti', 'Panchanga_Muhurta/Sankranti_Phala_Report'),
        ('svara', 'Dynamic_Anchors/Svara_Shastra_Report'),
        ('bio_rhythm', 'Dynamic_Anchors/Biological_Rhythm_Report'),
        ('individual_transit', 'Dynamic_Anchors/Individual_Transit_Report'),
        ('prashna', 'Dynamic_Anchors/Prashna_Horary_Report'),
        ('marriage', 'Relationship/Master_Marriage_Analysis'),
        ('shadbala', 'Shadbala_Avasthas/Shadbala_Report'),
        ('ashtakavarga', 'Ashtakavarga/Ashtakavarga'),
        ('divisional_d9', 'Divisional_Charts/D9'),
      ])
        n: section(rel.split('/').last.replaceAll('_', ' '), rel),
    };
    Object? fixtureJson(String rel) {
      for (final root in [treePath, 'test/fixtures/astro_report/tree']) {
        final f = File('$root/$rel.json');
        if (f.existsSync()) return jsonDecode(f.readAsStringSync());
      }
      return null;
    }

    Widget almanacShot(String title, String rel) {
      final data = fixtureJson(rel);
      final b = designedReports[rel];
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Builder(builder: (context) {
          if (b == null || data == null) {
            return Center(child: Text('Missing $rel'));
          }
          return ListView(
            padding: const EdgeInsets.all(8),
            children: b(context, data),
          );
        }),
      );
    }

    shots.addAll({
      'festivals': almanacShot('Festivals', 'panchanga/festivals_only_2026'),
      'vrats': almanacShot('Vrats', 'panchanga/vrats_2026'),
      'panchanga_today': almanacShot('Today panchanga', 'panchanga/today'),
    });

    for (final MapEntry(key: name, value: w) in shots.entries) {
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
              useMaterial3: true,
              fontFamily: 'Roboto',
              colorSchemeSeed: const Color(0xFFC96A1B)),
          home: w,
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2.5);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$outDir/kundli_$name.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      });
    }
  }, skip: skip, timeout: const Timeout(Duration(minutes: 20)));
}
