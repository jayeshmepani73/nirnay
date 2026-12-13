import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/json_view.dart';
import 'package:nirnay_flutter/ui/astro/widgets/kundli_chart.dart';
import 'package:nirnay_flutter/ui/astro/widgets/plots.dart';
import 'package:nirnay_flutter/ui/astro/widgets/timeline.dart';

Widget _wrap(Widget w) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: w)),
    );

Map<String, Object?> _d1() => jsonDecode(
      File('test/fixtures/astro_report/D1.json').readAsStringSync(),
    ) as Map<String, Object?>;

void main() {
  test('chart data from exported D1 puts Asc in the first house sign', () {
    final d = KundliChartData.fromExport(_d1());
    final first = ((_d1()['houses']! as List).first as Map)['rashi'];
    expect(signNames[d.ascSign], first);
    expect(d.bodies[d.ascSign]!.map((b) => b.abbr), contains('As'));
    final all = d.bodies.values.expand((e) => e).map((b) => b.abbr).toList();
    for (final p in ['Su', 'Mo', 'Ma', 'Me', 'Ju', 'Ve', 'Sa', 'Ra', 'Ke']) {
      expect(all.any((l) => l.startsWith(p)), isTrue, reason: p);
    }
  });

  test('filtered chart keeps only requested bodies', () {
    final d = KundliChartData.fromExport(_d1(), include: {'Asc', 'Sun'});
    expect(d.bodies.values.expand((e) => e).length, 2);
  });

  testWidgets('cards, stats, chips, bullets and tables render', (t) async {
    await t.pumpWidget(_wrap(const Column(children: [
      InfoCard(
          title: 'Card',
          subtitle: 'sub',
          icon: Icons.star,
          child: Text('body')),
      StatGrid(tiles: [StatTile(label: 'L', value: '42')]),
      ChipWrap(labels: ['a', 'b']),
      BulletList(items: ['one', 'two']),
      KeyValueTable(rows: [('k', 'v')]),
      DataTableCard(columns: [
        'A',
        'B'
      ], rows: [
        ['1', '2']
      ]),
      SectionAccordion(title: 'Acc', children: [Text('inside')]),
    ])));
    expect(find.text('Card'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('two'), findsOneWidget);
    expect(find.text('inside'), findsNothing);
    await t.tap(find.text('Acc'));
    await t.pumpAndSettle();
    expect(find.text('inside'), findsOneWidget);
  });

  testWidgets('plots and timeline paint without errors', (t) async {
    await t.pumpWidget(_wrap(const Column(children: [
      BarChartView(
          data: [Datum('Su', 5), Datum('Mo', 7)],
          reference: 6,
          referenceLabel: 'min'),
      HBarChartView(data: [Datum('x', 1), Datum('y', -2)]),
      LineChartView(xLabels: [
        'a',
        'b',
        'c'
      ], series: {
        's': [1, 3, 2],
        't': [2, 2, 2]
      }),
      RadarChartView(axes: [
        'a',
        'b',
        'c',
        'd'
      ], series: {
        's': [1, 2, 3, 4]
      }),
      TimelineView(now: 2.5, periods: [
        Period(label: 'Sun', start: 0, end: 2, startText: '0', endText: '2'),
        Period(
            label: 'Moon',
            start: 2,
            end: 5,
            startText: '2',
            endText: '5',
            children: [
              Period(label: 'Mars', start: 2, end: 3),
            ]),
      ]),
    ])));
    expect(t.takeException(), isNull);
    expect(find.text('now'), findsOneWidget);
    expect(find.text('Mars'), findsOneWidget); // active period expanded
  });

  testWidgets('json tree shows flat values, record tables and nested sections',
      (t) async {
    await t.pumpWidget(_wrap(const JsonTreeView(data: {
      'Total_Score': 12.5,
      'longitude': [10, 5, 30.0],
      'rows': [
        {'planet': 'Sun', 'sign': 'Leo'},
        {'planet': 'Moon', 'sign': 'Cancer'},
      ],
      'Nested_Map': {'inner': true},
    })));
    expect(find.text('Total Score'), findsOneWidget);
    expect(find.text('12.5000'), findsOneWidget);
    expect(find.text("10° 5' 30.0\""), findsOneWidget);
    await t.tap(find.text('Rows (2)'));
    await t.pumpAndSettle();
    expect(find.text('Cancer'), findsOneWidget);
    expect(find.text('Nested Map'), findsOneWidget);
  });

  for (final style in ChartStyle.values) {
    testWidgets('kundli chart golden (${style.name})', (t) async {
      await t.binding.setSurfaceSize(const Size(400, 400));
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: KundliChart(
                data: KundliChartData.fromExport(_d1(),
                    include: bodyShort.keys.toSet()),
                style: style,
                title: 'D1',
              ),
            ),
          ),
        ),
      ));
      await expectLater(find.byType(KundliChart),
          matchesGoldenFile('goldens/kundli_${style.name}.png'));
    });
  }
}
