import 'dart:math' as math;
// Chart label layout: with real chart data, crowded houses and small sizes,
// no two text boxes overlap and every body sits inside its own house.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/kundli_chart.dart';
import 'package:nirnay_flutter/ui/astro/widgets/plots.dart';
import 'package:nirnay_flutter/ui/astro/widgets/timeline.dart';

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

/// Every chart file available: the fixtures, plus a full generated tree
/// when KUNDLI_TREE is set.
Map<String, Map<String, Object?>> _charts() {
  final out = <String, Map<String, Object?>>{
    'fixture D1': _json('test/fixtures/astro_report/D1.json'),
  };
  for (final dir in [
    'test/fixtures/astro_report/tree/Divisional_Charts',
    if (Platform.environment['KUNDLI_TREE'] != null)
      '${Platform.environment['KUNDLI_TREE']}/Divisional_Charts',
  ]) {
    final d = Directory(dir);
    if (!d.existsSync()) continue;
    for (final f in d.listSync().whereType<File>()) {
      if (f.path.endsWith('.json')) {
        out['$dir/${f.uri.pathSegments.last}'] = _json(f.path);
      }
    }
  }
  return out;
}

/// Synthetic worst cases: [n] bodies, all with markers, in one sign.
KundliChartData _crowded(int n, {int sign = 1, int asc = 0}) {
  final names = bodyShort.keys.where((k) => k != 'Ascendant').toList();
  return KundliChartData(ascSign: asc, bodies: {
    sign: [
      for (var i = 0; i < n; i++)
        ChartBody(names[i % names.length],
            retrograde: i.isEven, combust: i % 3 == 0, dignity: (i % 3) - 1),
    ],
    (sign + 6) % 12: const [ChartBody('Moon'), ChartBody('Sun')],
  });
}

void _check(String what, KundliChartData d, ChartStyle style, double s) {
  final l = layoutKundliChart(d, style, s, title: 'D1');
  final labels = l.labels;
  for (var i = 0; i < labels.length; i++) {
    final a = labels[i];
    expect(Offset.zero & Size(s, s), _contains(a.rect),
        reason: '$what ${style.name} @$s: "${a.text}" leaves the chart');
    for (var j = i + 1; j < labels.length; j++) {
      final b = labels[j];
      expect(
          a.rect.intersect(b.rect).isEmpty || !a.rect.overlaps(b.rect), isTrue,
          reason: '$what ${style.name} @$s: "${a.text}" (H${a.house}) '
              'overlaps "${b.text}" (H${b.house})');
    }
    if (a.kind == ChartLabelKind.body || a.kind == ChartLabelKind.overflow) {
      expect(rectInPolygon(a.rect, l.regions[a.house]!, 0), isTrue,
          reason: '$what ${style.name} @$s: "${a.text}" outside H${a.house}');
    }
  }
  // Every body is either drawn or counted in a "+n" marker.
  final total = d.bodies.values.fold<int>(0, (n, b) => n + b.length);
  final drawn = labels.where((x) => x.kind == ChartLabelKind.body).length +
      labels
          .where((x) => x.kind == ChartLabelKind.overflow)
          .fold<int>(0, (n, x) => n + int.parse(x.text.substring(1)));
  expect(drawn, total, reason: '$what ${style.name} @$s: bodies lost');
}

Matcher _contains(Rect r) => predicate<Rect>(
    (f) =>
        f.inflate(0.5).contains(r.topLeft) &&
        f.inflate(0.5).contains(r.bottomRight),
    'contains $r');

void main() {
  const sizes = [140.0, 200.0, 280.0, 360.0, 480.0];
  testWidgets('real charts: no overlapping labels at any size', (t) async {
    final charts = _charts();
    expect(charts.length, greaterThan(1));
    for (final e in charts.entries) {
      final d = KundliChartData.fromExport(e.value);
      for (final style in ChartStyle.values) {
        for (final s in sizes) {
          _check(e.key, d, style, s);
        }
      }
    }
  });

  testWidgets('crowded houses (5 to 14 bodies) wrap or shrink cleanly',
      (t) async {
    for (final n in [5, 6, 8, 10, 14]) {
      for (var sign = 0; sign < 12; sign++) {
        for (final style in ChartStyle.values) {
          for (final s in sizes) {
            _check(
                '$n bodies in sign $sign', _crowded(n, sign: sign), style, s);
          }
        }
      }
    }
  });

  testWidgets('five bodies in one house are all drawn from 280px up',
      (t) async {
    for (var sign = 0; sign < 12; sign++) {
      for (final style in ChartStyle.values) {
        final l = layoutKundliChart(_crowded(5, sign: sign), style, 280);
        expect(
            l.labels.where((x) => x.kind == ChartLabelKind.overflow), isEmpty,
            reason: '${style.name} sign $sign');
      }
    }
  });

  testWidgets('markers follow the web UI rules', (t) async {
    final d =
        KundliChartData.fromExport(_json('test/fixtures/astro_report/D1.json'));
    final all = d.bodies.values.expand((e) => e).toList();
    for (final b in all) {
      if (b.name == 'Sun' || b.isAscendant) {
        expect(b.combust, isFalse);
      }
      expect(b.token.contains('_'), isFalse);
    }
    expect(all.where((b) => b.isAscendant).single.abbr, 'As');
  });

  for (final style in ChartStyle.values) {
    testWidgets('crowded chart golden (${style.name})', (t) async {
      await t.binding.setSurfaceSize(const Size(320, 320));
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: KundliChart(data: _crowded(7, sign: 2), style: style),
            ),
          ),
        ),
      ));
      await expectLater(find.byType(KundliChart),
          matchesGoldenFile('goldens/kundli_crowded_${style.name}.png'));
    });
  }

  void noOverlap(List<Rect> rects, Size size, String what) {
    for (var i = 0; i < rects.length; i++) {
      expect(
          (Offset.zero & size).inflate(0.5).contains(rects[i].topLeft) &&
              (Offset.zero & size).inflate(0.5).contains(rects[i].bottomRight),
          isTrue,
          reason: '$what: label $i leaves the canvas');
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse,
            reason: '$what: labels $i and $j overlap');
      }
    }
  }

  testWidgets('strength bars: values, axis and reference legend never overlap',
      (t) async {
    const style = TextStyle(fontSize: 10);
    final cases = {
      'shadbala ratio': [1.03, 1.38, 1.27, 1.10, 1.20, 1.48, 0.96],
      'rupas': [6.71, 8.29, 6.35, 7.69, 7.82, 8.13, 4.80],
      'with zero and negative': [0.0, -1.5, 2.25, 10.0, 0.5, 3.0, 7.75],
    };
    const names = ['Su', 'Mo', 'Ma', 'Me', 'Ju', 'Ve', 'Sa'];
    for (final e in cases.entries) {
      for (final w in [220.0, 320.0, 420.0]) {
        final size = Size(w, 160);
        final l = layoutBarChart([
          for (var i = 0; i < 7; i++) Datum(names[i], e.value[i])
        ], size, style, reference: 1, referenceLabel: 'Required minimum')!;
        noOverlap([for (final x in l.labels) x.rect], size, '${e.key} @$w');
        // Value labels sit above their own bar.
        for (var i = 0; i < 7; i++) {
          final v = l.labels.where((x) => x.kind == 'value').elementAt(i);
          expect(v.rect.bottom <= l.bars[i].top + 0.01, isTrue);
        }
      }
    }
  });

  testWidgets('radar axis labels stay outside the web and apart', (t) async {
    for (final n in [5, 6, 7, 8]) {
      for (final side in [200.0, 280.0, 360.0]) {
        final size = Size(side, side);
        final rects = <Rect>[];
        for (var i = 0; i < n; i++) {
          final tp = TextPainter(
              text:
                  const TextSpan(text: 'Kaala', style: TextStyle(fontSize: 10)),
              textDirection: TextDirection.ltr)
            ..layout(maxWidth: 70);
          final r = radarLabelRect(i, n, size, tp.size, tp.width);
          rects.add(r);
          final c = size.center(Offset.zero);
          final ang = -math.pi / 2 + 2 * math.pi * i / n;
          for (var k = 0; k < n; k++) {
            final ak = -math.pi / 2 + 2 * math.pi * k / n;
            final tip = c +
                Offset(math.cos(ak), math.sin(ak)) *
                    radarRadius(size, tp.width);
            expect(r.deflate(0.5).contains(tip), isFalse,
                reason: 'n=$n side=$side label $i covers vertex $k');
          }
          expect(ang.isFinite, isTrue);
        }
        noOverlap(rects, size, 'radar n=$n side=$side');
      }
    }
  });

  testWidgets('timeline segments show a whole word, an abbreviation or nothing',
      (t) async {
    const st = TextStyle(fontSize: 10);
    for (final w in [4.0, 12.0, 25.0, 40.0, 80.0]) {
      for (final label in [
        'Sun',
        'Mercury',
        'Sagittarius',
        'Rahu',
        'House 1'
      ]) {
        final out = stripLabel(label, w, st);
        final tp = TextPainter(
            text: TextSpan(text: out, style: st),
            textDirection: TextDirection.ltr)
          ..layout();
        expect(tp.width <= w || out.isEmpty, isTrue, reason: '$label @$w');
      }
    }
    expect(stripLabel('Mercury', 1000, st), 'Mercury');
  });
}
