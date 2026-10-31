// Dedicated visuals for the panchanga, muhurta, rhythm, prashna and
// marriage reports: each renders its cards on a phone and a wide screen
// without overflow, overlapping stat text or internal keys.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/area_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/kundli_hub_screen.dart';
import 'package:nirnay_flutter/ui/astro/widgets/cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/report_visuals.dart';

const _tree = 'test/fixtures/astro_report/tree';

final _raw = RegExp(
    r'[A-Za-z]_[A-Za-z0-9]|[A-Za-z0-9]_[A-Za-z]|\b[a-z]+[A-Z][a-z]+\w*\b|(^|\s)__\w');

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  final c =
      KundliController.fromDirectory(_tree, profile: KundliProfile.defaults);

  test('every dedicated file exists in the fixture tree', () {
    for (final rel in reportVisuals.keys) {
      expect(c.read(rel), isNotNull, reason: rel);
    }
  });

  for (final size in const [Size(390, 5000), Size(1100, 5000)]) {
    for (final rel in reportVisuals.keys) {
      testWidgets('$rel visuals at ${size.width.toInt()} px', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
            home: AreaScreen(controller: c, title: 'Report', sections: [rel])));
        await _settle(t);
        expect(t.takeException(), isNull);
        expect(find.byType(StatTile), findsWidgets, reason: rel);

        // Stat tiles never overlap one another.
        final rects = [
          for (final e in find.byType(StatTile).evaluate())
            t.getRect(find.byWidget(e.widget)),
        ];
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            final o = rects[i].intersect(rects[j]);
            expect(o.width > 0.5 && o.height > 0.5, isFalse,
                reason: '$rel tiles $i and $j overlap');
          }
        }

        // No internal keys in the dedicated cards (above the generic view).
        final bad = <String>[];
        for (final e in find.byType(RichText).evaluate()) {
          final s = (e.widget as RichText).text.toPlainText();
          if (_raw.hasMatch(s)) bad.add(s);
        }
        expect(bad, isEmpty, reason: rel);
      });
    }
  }

  testWidgets('hub lists the new report areas', (t) async {
    t.view.physicalSize = const Size(1000, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: KundliHubScreen(controller: c)));
    await _settle(t);
    for (final s in const [
      'Birth summary',
      'Muhurta now',
      'Rhythms & Prashna'
    ]) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
  });

  test('live sections keep the engine values keyed by file', () {
    final live = liveSections({
      'Panchanga_Muhurta/X': {
        'a': 1,
        'b': [1.5, 'x']
      },
      'Dashas/Y': [1],
      'panchanga_data': {'z': 1},
    });
    expect(live.keys, ['Panchanga_Muhurta/X']);
    expect(live['Panchanga_Muhurta/X'], {
      'a': 1,
      'b': [1.5, 'x']
    });
  });
}
