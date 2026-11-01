import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/screens/electional_screen.dart';
import 'package:nirnay_flutter/ui/astro/widgets/report_visuals.dart';

void main() {
  const report = {
    'Hora': {'ruler': 'Mars', 'hora_number': 3},
    'Chogadiya': {'name': 'Shubh', 'is_auspicious': true},
    'Rahu_Kaal_Gulika_Yamaganda': {
      'Rahu Kaal': {'start': '09:45:21 AM', 'end': '11:10:05 AM'},
    },
    'Panchaka_Rahita': {
      'panchaka_name': 'Shubha Panchaka',
      'description': 'Auspicious',
      'is_auspicious': true,
    },
    'Mahadoshas': <Object>[],
    'Abhijit_Muhurta': {'abhijit_start': '12:12:13 PM'},
  };

  testWidgets('the Muhurta tab leaves out what Today already shows',
      (tester) async {
    late List<Widget> out;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      out = electionalMuhurtaVisuals(context, report);
      return Scaffold(body: ListView(children: out));
    })));
    expect(find.text('Inauspicious periods today'), findsNothing);
    expect(find.text('Abhijit muhurta'), findsNothing);
    expect(find.text('Hora'), findsNothing);
    expect(find.text('Choghadiya'), findsNothing);
    expect(find.text('Shubha Panchaka'), findsOneWidget);
    expect(find.text('Mahadoshas now'), findsOneWidget);
  });

  test('removed sections are not tabs', () {
    final rels = [for (final (r, _) in ElectionalScreen.sections) r];
    for (final r in ElectionalScreen.removed) {
      expect(rels, isNot(contains(r)));
    }
  });
}
