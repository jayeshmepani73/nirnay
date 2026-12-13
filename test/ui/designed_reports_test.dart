// Every purpose-built report layout, at phone widths and text scales: no
// overflow, no raw keys, no collapsible sections inside cards.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/designed_reports.dart';

import 'app_screens_test.dart' show fixtureTree, host;

final _rawKey = RegExp(r'\b[a-z]+_[a-z0-9_]+\b|\b[A-Z][a-z]+_[A-Z][a-z]+\b');

String _text(Widget w) => switch (w) {
      Text(:final data, :final textSpan) =>
        data ?? textSpan?.toPlainText() ?? '',
      _ => '',
    };

void main() {
  for (final rel in designedReports.keys) {
    final f = File('$fixtureTree/$rel.json');
    for (final width in [360.0, 412.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('$rel at $width dp, text ×$scale', (tester) async {
          tester.view.physicalSize = Size(width * 3, 2400 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final data = jsonDecode(f.readAsStringSync());
          await tester.pumpWidget(host(
              Builder(
                  builder: (context) =>
                      ListView(children: designedReports[rel]!(context, data))),
              scale: scale));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: rel);
          expect(find.byType(ExpansionTile), findsNothing, reason: rel);
          final raw = [
            for (final e in find.byType(Text).evaluate())
              if (_rawKey.hasMatch(_text(e.widget))) _text(e.widget),
          ];
          expect(raw, isEmpty, reason: rel);
        }, skip: !f.existsSync());
      }
    }
  }
}
