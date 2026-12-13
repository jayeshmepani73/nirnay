// Renders every Kundli screen and every report file (expanding all
// accordions and visiting every tab) and checks that no visible text looks
// like an internal key: snake_case, camelCase or a leading dunder.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/electional_controller.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/electional_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/match_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/area_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/explorer_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/kundli_hub_screen.dart';
import 'package:nirnay_flutter/ui/astro/widgets/json_view.dart';

final _raw = RegExp(
    r'[A-Za-z]_[A-Za-z0-9]|[A-Za-z0-9]_[A-Za-z]|\b[a-z]+[A-Z][a-z]+\w*\b|(^|\s)__\w');

Future<void> _pump(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1000, 4000);
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(MaterialApp(home: w));
  await _settle(t);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _expandAll(WidgetTester t) async {
  for (var round = 0; round < 3; round++) {
    var opened = 0;
    final ctls = <ExpansibleController>{};
    for (final e in find.byType(ListTile).evaluate()) {
      final ctl = ExpansibleController.maybeOf(e);
      if (ctl != null && !ctl.isExpanded) {
        ctls.add(ctl);
      }
    }
    // Cap per round: deep dasha trees have thousands of nested tiles; the
    // data-level test below covers every value exhaustively.
    for (final ctl in ctls.take(40)) {
      ctl.expand();
      opened++;
    }
    if (opened == 0) return;
    await t.pump(const Duration(milliseconds: 400));
  }
}

void _collect(String where, List<String> bad) {
  final seen = <String>{};
  for (final e in find.byType(RichText).evaluate()) {
    final s = (e.widget as RichText).text.toPlainText();
    if (seen.add(s) && _raw.hasMatch(s)) {
      bad.add('$where: "${s.length > 120 ? s.substring(0, 120) : s}"');
    }
  }
  for (final e in find.byType(EditableText).evaluate()) {
    final s = (e.widget as EditableText).controller.text;
    if (seen.add(s) && _raw.hasMatch(s)) bad.add('$where: "$s"');
  }
}

Future<void> _visit(WidgetTester t, String where, List<String> bad) async {
  await _expandAll(t);
  _collect(where, bad);
  final tabs = find.byType(Tab).evaluate().length;
  for (var i = 1; i < tabs; i++) {
    await t.tap(find.byType(Tab).at(i), warnIfMissed: false);
    await _settle(t);
    await _expandAll(t);
    _collect('$where [tab ${i + 1}]', bad);
  }
}

void main() {
  test('humanizer', () {
    expect(humanize('sade_sati'), 'Sade Sati');
    expect(humanize('D1_chart'), 'D1 Chart');
    expect(humanize('is_present'), 'Present');
    expect(humanize('kp_cusps'), 'KP Cusps');
    expect(humanize('houseLords'), 'House Lords');
    expect(humanize('__dunder__'), 'Dunder');
    expect(humanize('d60'), 'D60');
    expect(humanize('time_of_birth'), 'Time of Birth');
    expect(displayText('in D9_chart today'), 'in D9 Chart today');
    expect(displayText('2026-10-31T14:05:00'), '31 Oct 2026, 14:05');
    expect(displayText('Already readable.'), 'Already readable.');
  });

  final tree =
      Platform.environment['KUNDLI_TREE'] ?? 'test/fixtures/astro_report/tree';
  final c =
      KundliController.fromDirectory(tree, profile: KundliProfile.defaults);
  final rels = [
    for (final f in c.folders())
      for (final n in c.files(f)) '$f/$n',
  ];

  Future<void> check(WidgetTester t, String where, Widget Function() screen,
      {bool preload = true}) async {
    if (preload) {
      await t.runAsync(() async {
        for (final r in rels) {
          await c.load(r);
        }
      });
    }
    final bad = <String>[];
    await _pump(t, screen());
    await _visit(t, where, bad);
    t.view.reset();
    expect(bad, isEmpty,
        reason: '${bad.length} raw keys:\n${bad.take(60).join('\n')}');
  }

  // Exhaustive data-level check: every key and every value of every report
  // file goes through the same formatters the widgets use.
  test('no internal keys: every key and value of every report file', () async {
    for (final r in rels) {
      await c.load(r);
    }
    final bad = <String>[];
    void walk(String path, Object? v) {
      if (v is Map) {
        for (final e in v.entries) {
          final k = prettyKey(e.key);
          if (_raw.hasMatch(k)) bad.add('$path key "${e.key}" -> "$k"');
          walk('$path/${e.key}', e.value);
        }
      } else if (v is List) {
        for (var i = 0; i < v.length; i++) {
          walk('$path[$i]', v[i]);
        }
      } else {
        final s = formatValue(v);
        if (_raw.hasMatch(s)) bad.add('$path value "$v" -> "$s"');
      }
    }

    for (final r in rels) {
      walk(r, c.read(r));
    }
    expect(bad, isEmpty,
        reason: '${bad.length} raw keys:\n${bad.take(80).join('\n')}');
  });

  const limit = Timeout(Duration(minutes: 5));
  testWidgets(
      'no internal keys: hub',
      (t) =>
          check(t, 'Hub', () => Scaffold(body: KundliHubScreen(controller: c))),
      timeout: limit);
  for (final a in kundliAreas) {
    testWidgets('no internal keys: ${a.title}',
        (t) => check(t, a.title, () => a.open(c)),
        timeout: limit);
  }
  testWidgets('no internal keys: Muhurta tab', (t) async {
    final e = ElectionalController(kernelPath: null)
      ..latitude = 23.0225
      ..longitude = 72.5714
      ..timezone = 'Asia/Kolkata';
    final all = <String, Object?>{
      for (final (rel, _) in ElectionalScreen.sections) rel: c.read(rel),
    };
    e
      ..sections = {
        for (final x in all.entries)
          if (!ElectionalController.referenceKeys.contains(x.key))
            x.key: x.value,
      }
      ..reference = {
        for (final x in all.entries)
          if (ElectionalController.referenceKeys.contains(x.key))
            x.key: x.value,
      };
    await check(
        t, 'Muhurta', () => Scaffold(body: ElectionalScreen(controller: e)),
        preload: false);
  }, timeout: limit);
  testWidgets('no internal keys: Match tab', (t) async {
    final r =
        (jsonDecode(File('test/fixtures/match_result.json').readAsStringSync())
                as Map)
            .cast<String, Object?>();
    await check(t, 'Match',
        () => Scaffold(body: MatchScreen(controller: c, initialResult: r)),
        preload: false);
  }, timeout: limit);
  testWidgets('no internal keys: All data',
      (t) => check(t, 'All data', () => ExplorerScreen(controller: c)),
      timeout: limit);
  for (final r in rels) {
    testWidgets(
        'no internal keys: All data > $r',
        (t) => check(
            t,
            r,
            () => AreaScreen(
                controller: c,
                title: humanize(r.split('/').last),
                sections: [r])),
        timeout: limit);
  }
}
