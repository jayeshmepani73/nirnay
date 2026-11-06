import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/auto_view.dart';
import 'package:nirnay_flutter/ui/astro/widgets/cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/designed_reports.dart';
import 'package:nirnay_flutter/ui/astro/widgets/report_visuals.dart';
import 'package:nirnay_flutter/ui/astro/widgets/section_visuals.dart';

import 'app_screens_test.dart' show host;

/// A value with no words: digits, signs, separators and degree marks only.
final _bare = RegExp(r'^[\s\d.,:+\-−–/%°′″\x27"()]+$');

/// Every report file: the full golden set when `NATAL_REPORT_GOLDEN` is set,
/// else the fixture tree.
List<File> reportFiles() {
  final golden = Platform.environment['NATAL_REPORT_GOLDEN'];
  final root = Directory(golden != null && Directory(golden).existsSync()
      ? golden
      : 'test/fixtures/astro_report/tree');
  final all = [
    for (final f in root.listSync(recursive: true))
      if (f is File && f.path.endsWith('.json')) f,
  ]..sort((a, b) => a.path.compareTo(b.path));
  // Heavy dumps (divisional + almanac) OOM a single process. Skip them unless
  // BARE_ALL=1 (pair with BARE_BATCH=1 / BARE_OFFSET via scripts/bare_all_batched.sh).
  // Fixture-tree runs still cover D1 and D9 without needing BARE_ALL.
  final bareAll = Platform.environment['BARE_ALL'] == '1';
  bool keep(File f) {
    final heavy = f.path.contains('/Divisional_Charts/') ||
        f.path.contains('/panchanga/');
    if (!heavy) return true;
    if (bareAll) return true;
    final name = f.uri.pathSegments.last;
    return name == 'D1.json' || name == 'D9.json';
  }

  final filtered = [
    for (final f in all)
      if (keep(f)) f
  ];
  final batch = int.tryParse(Platform.environment['BARE_BATCH'] ?? '') ?? 0;
  final offset = int.tryParse(Platform.environment['BARE_OFFSET'] ?? '') ?? 0;
  if (batch <= 0) {
    return filtered;
  }
  return filtered.skip(offset).take(batch).toList();
}

String _text(Widget w) => switch (w) {
      Text(:final data, :final textSpan) =>
        data ?? textSpan?.toPlainText() ?? '',
      SelectableText(:final data, :final textSpan) =>
        data ?? textSpan?.toPlainText() ?? '',
      _ => '',
    };

/// Numeric texts with no worded text near them: the closest few ancestors
/// hold nothing but numbers, so the reader cannot tell what they measure.
List<String> bareNumbers(WidgetTester tester) {
  final out = <String>[];
  // A header or row key that is itself a number labels nothing.
  for (final w
      in tester.widgetList<KeyValueTable>(find.byType(KeyValueTable))) {
    out.addAll([
      for (final (k, _) in w.rows)
        if (_bare.hasMatch(k)) 'key $k'
    ]);
  }
  for (final w
      in tester.widgetList<DataTableCard>(find.byType(DataTableCard))) {
    out.addAll([
      for (final c in w.columns)
        if (_bare.hasMatch(c)) 'column $c'
    ]);
  }
  final texts = find.byWidgetPredicate((w) => w is Text || w is SelectableText);
  for (final el in texts.evaluate()) {
    final s = _text(el.widget).trim();
    if (s.isEmpty || !_bare.hasMatch(s)) {
      continue;
    }
    var labelled = false;
    var hops = 0;
    el.visitAncestorElements((a) {
      if (a.widget is Table || a.widget is DataTable || a.widget is TableCell) {
        labelled = true; // header row names the column
        return false;
      }
      if (++hops > 24) {
        return false;
      }
      var words = false;
      void scan(Element e) {
        if (words) {
          return;
        }
        final t = _text(e.widget);
        if (t.isNotEmpty && !_bare.hasMatch(t.trim())) {
          words = true;
          return;
        }
        e.visitChildren(scan);
      }

      a.visitChildren(scan);
      labelled = words;
      return !words;
    });
    if (!labelled) {
      if (Platform.environment['BARE_DEBUG'] != null) {
        final chain = <String>[];
        el.visitAncestorElements((a) {
          chain.add(a.widget.runtimeType.toString());
          return chain.length < 40;
        });
        // ignore: avoid_print
        print('$s <- ${chain.join(' < ')}');
      }
      out.add(s);
    }
  }
  return out;
}

void main() {
  final root = Platform.environment['NATAL_REPORT_GOLDEN'] ??
      'test/fixtures/astro_report/tree';
  for (final f in reportFiles()) {
    final rel = f.path
        .substring(f.path.indexOf(root) + root.length + 1)
        .replaceAll('.json', '');
    testWidgets('no bare numbers: $rel', (tester) async {
      tester.view.physicalSize = const Size(412 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final data = jsonDecode(f.readAsStringSync());
      await tester.pumpWidget(host(Builder(
          builder: (context) => SingleChildScrollView(
                child: Column(children: [
                  ...(reportVisuals[rel] ??
                      designedReports[rel] ??
                      sectionVisuals)(context, data),
                  if (!completeVisuals.contains(rel) &&
                      !designedReports.containsKey(rel))
                    InfoCard(title: rel, child: AutoView(data: data)),
                ]),
              ))));
      // Open accordions (one pass) so nested values are checked too.
      for (final t in find.byType(ExpansionTile).evaluate().toList()) {
        if (!(t.widget as ExpansionTile).initiallyExpanded) {
          await tester.tap(find.byWidget(t.widget), warnIfMissed: false);
        }
      }
      await tester.pumpAndSettle();
      final bare = bareNumbers(tester);
      expect(bare, isEmpty, reason: 'unlabelled numbers in $rel');
    });
  }
}
