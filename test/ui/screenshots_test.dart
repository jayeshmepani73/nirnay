// Renders the key Kundli screens from a full generated tree with real fonts
// and writes PNG screenshots. Runs only when KUNDLI_TREE and SCREENSHOT_DIR
// are set.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/area_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/chart_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/dasha_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/dosha_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/kundli_hub_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/strength_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/yogas_screen.dart';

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
    final c =
        KundliController.fromDirectory(tree!, profile: KundliProfile.defaults);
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

    final shots = <String, Widget>{
      'hub': Scaffold(body: KundliHubScreen(controller: c)),
      'chart': ChartScreen(controller: c),
      'strength': StrengthScreen(controller: c),
      'dasha': DashaScreen(controller: c),
      'yogas': YogasScreen(controller: c),
      'doshas': DoshaScreen(controller: c),
      'jaimini': AreaScreen(
          controller: c, title: 'Jaimini', folders: const ['Jaimini']),
      'nadi': AreaScreen(
          controller: c, title: 'Nadi & Bhrigu', folders: const ['Nadi']),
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
      ])
        n: AreaScreen(
            controller: c,
            title: rel.split('/').last.replaceAll('_', ' '),
            sections: [rel]),
    };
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
  }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));
}
