import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/json_view.dart';
import 'package:nirnay_flutter/ui/astro/widgets/section_visuals.dart';

int _openLevels(WidgetTester tester) {
  var most = 0;
  for (final e in find.byType(ExpansionTile).evaluate()) {
    var n = 0;
    e.visitAncestorElements((a) {
      if (a.widget is ExpansionTile) n++;
      return true;
    });
    most = n + 1 > most ? n + 1 : most;
  }
  return most;
}

Future<void> _expandAll(WidgetTester tester) async {
  final done = <Element>{};
  for (var round = 0; round < 8; round++) {
    final todo = find
        .byType(ExpansionTile)
        .evaluate()
        .where((e) => !done.contains(e))
        .toList();
    if (todo.isEmpty) break;
    for (final e in todo) {
      done.add(e);
      final t = find.descendant(
          of: find.byElementPredicate((x) => identical(x, e)),
          matching: find.byType(ListTile));
      await tester.tap(t.first, warnIfMissed: false);
    }
    await tester.pumpAndSettle();
  }
}

Map<String, Object?> _deep(int n) =>
    n == 0 ? {'value': 'leaf text'} : {'a': 1, 'nested_$n': _deep(n - 1)};

void main() {
  Future<void> pump(WidgetTester tester, Widget Function(BuildContext) b) =>
      tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(child: Builder(builder: b)))));

  testWidgets('nested section accordions stop at two levels', (tester) async {
    await pump(
        tester,
        (_) => const SectionAccordion(title: 'One', children: [
              SectionAccordion(title: 'Two', children: [
                SectionAccordion(title: 'Three', children: [
                  SectionAccordion(title: 'Four', children: [Text('leaf')]),
                ]),
              ]),
            ]));
    await _expandAll(tester);
    expect(_openLevels(tester), 2);
    expect(find.text('Three'), findsOneWidget);
    expect(find.text('Four'), findsOneWidget);
    expect(find.text('leaf'), findsOneWidget);
  });

  testWidgets('section visuals of deep data open at most two levels',
      (tester) async {
    await pump(tester,
        (context) => Column(children: sectionVisuals(context, _deep(6))));
    await _expandAll(tester);
    expect(_openLevels(tester), lessThanOrEqualTo(2));
    expect(find.text('leaf text'), findsOneWidget);
  });

  testWidgets('the data explorer opens at most two levels', (tester) async {
    await pump(tester, (_) => JsonTreeView(data: _deep(6)));
    await _expandAll(tester);
    expect(_openLevels(tester), lessThanOrEqualTo(2));
    expect(find.textContaining('leaf text'), findsOneWidget);
  });
}
