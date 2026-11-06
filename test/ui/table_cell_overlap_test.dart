// Detects text-on-text overlap inside DataTableCard rows — the phone bug
// where multi-line cells painted over the next row because dataRowMaxHeight
// was capped at 96 with TextOverflow.visible.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/designed_reports.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';

const _tree = 'test/fixtures/astro_report/tree';

Object? _json(String rel) =>
    jsonDecode(File('$_tree/$rel.json').readAsStringSync());

Widget _host(Widget child, {double width = 360, double scale = 1}) =>
    MaterialApp(
      theme: AppTheme.darkTheme.copyWith(
          textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'Roboto')),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 2400),
          textScaler: TextScaler.linear(scale),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Padding(padding: const EdgeInsets.all(8), child: child),
          ),
        ),
      ),
    );

/// Fails if two Text widgets share a substantial interior intersection.
void expectNoTextOverlap(WidgetTester tester) {
  final boxes = <(Rect, String)>[];
  for (final e in find.byType(Text).evaluate()) {
    final ro = e.renderObject;
    if (ro is! RenderBox || !ro.hasSize) continue;
    final t = e.widget as Text;
    final s = t.data ?? '';
    if (s.trim().isEmpty) continue;
    final rect = ro.localToGlobal(Offset.zero) & ro.size;
    if (rect.height < 1 || rect.width < 1) continue;
    boxes.add((rect, s.length > 60 ? '${s.substring(0, 60)}…' : s));
  }
  for (var i = 0; i < boxes.length; i++) {
    for (var j = i + 1; j < boxes.length; j++) {
      final a = boxes[i].$1;
      final b = boxes[j].$1;
      final inter = a.intersect(b);
      if (inter.width <= 2 || inter.height <= 2) continue;
      final area = inter.width * inter.height;
      final smaller = (a.width * a.height < b.width * b.height)
          ? a.width * a.height
          : b.width * b.height;
      if (smaller <= 0) continue;
      final coverage = area / smaller;
      if (coverage > 0.35) {
        fail(
          'Text overlap: "${boxes[i].$2}" ∩ "${boxes[j].$2}" '
          'coverage=${coverage.toStringAsFixed(2)} inter=$inter',
        );
      }
    }
  }
}

void main() {
  testWidgets('multi-line DataTableCard cells do not overlap next row',
      (tester) async {
    final long =
        List.generate(8, (i) => 'Link line ${i + 1} with detail').join('\n');
    await tester.pumpWidget(_host(DataTableCard(
      columns: const [
        'Planet',
        'Sign',
        'Links to natal planets',
      ],
      rows: [
        ['Sun', 'Leo', long],
        ['Moon', 'Cancer', long],
        const ['Mars', 'Aries', 'Short'],
      ],
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('Link line 1'), findsWidgets);
    expect(find.textContaining('Link line 8'), findsWidgets);
    expectNoTextOverlap(tester);
  });

  testWidgets('4-col table stacks on 360dp phone without overlap',
      (tester) async {
    await tester.pumpWidget(_host(
      const DataTableCard(
        columns: [
          'Planet',
          'Natal sign',
          'Progressed sign',
          'Effect',
        ],
        rows: [
          [
            'Sun',
            'Leo',
            'Virgo',
            'First effect line\nSecond effect line\nThird effect line',
          ],
          [
            'Moon',
            'Cancer',
            'Leo',
            'Another effect\nWith two lines',
          ],
        ],
      ),
      width: 360,
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('First effect line'), findsOneWidget);
    expect(find.textContaining('Second effect line'), findsOneWidget);
    expectNoTextOverlap(tester);
  });

  for (final spec in [
    ('Nadi/Bhrigu_Nandi_Nadi', bhriguNandiVisuals),
    ('Nadi/Bhrigu_Annual_Progression', bhriguProgressionVisuals),
    ('Shadbala_Avasthas/Vimshopaka_Bala', vimshopakaVisuals),
  ]) {
    for (final width in [360.0, 412.0]) {
      testWidgets('${spec.$1} @ ${width.toInt()} no overlap', (tester) async {
        final data = _json(spec.$1);
        await tester.pumpWidget(_host(
          Builder(
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: spec.$2(context, data),
            ),
          ),
          width: width,
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectNoTextOverlap(tester);
      });
    }
  }
}
