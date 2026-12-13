import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/cards.dart';
import 'package:nirnay_flutter/ui/astro/widgets/report_visuals.dart';

const _report = {
  'Hora': {'ruler': 'Mars', 'hora_number': 3, 'hora_duration_minutes': '56m'},
  'Chogadiya': {'name': 'Shubh', 'mode': 'Day', 'division': 2},
  'Rahu_Kaal_Gulika_Yamaganda': {
    'Rahu Kaal': {
      'start': '09:45:21 AM',
      'end': '11:10:05 AM',
      'duration_min': '1h 24m 43.5s',
    },
  },
  'Panchaka_Rahita': {
    'panchaka_name': 'Shubha Panchaka',
    'description': 'Auspicious for every new undertaking of the day',
    'is_auspicious': true,
  },
  'Mahadoshas': <Object>[],
  'Abhijit_Muhurta': {
    'abhijit_start': '12:12:13 PM',
    'suitable_for': 'ALL auspicious activities (except funerals/antya-karma)',
  },
};

Future<void> _pump(WidgetTester tester, double width, double scale,
    Widget Function(BuildContext) body) async {
  tester.view.physicalSize = Size(width * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
          size: Size(width, 2400), textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: SingleChildScrollView(child: Builder(builder: body)),
      ),
    ),
  ));
}

void main() {
  for (final width in [360.0, 412.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('cards at $width dp, text x$scale', (tester) async {
        const long = 'Uttara Bhadrapada (Saturn) · pada 4';
        await _pump(
          tester,
          width,
          scale,
          (_) => const StatGrid(tiles: [
            StatTile(label: 'Nakshatra lord and pada', value: long),
            StatTile(label: 'Tithi', value: 'Krishna Chaturdashi'),
            StatTile(label: 'Yoga', value: 'Vyatipata'),
            StatTile(label: 'Karana', value: 'Vishti (Bhadra)'),
            StatTile(label: 'Vara', value: 'Saturday'),
          ]),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(long), findsOneWidget);
        // At most three cards share a row.
        final ys = <double>{};
        final perRow = <double, int>{};
        for (final e in find.byType(StatTile).evaluate()) {
          final y = tester.getTopLeft(find.byWidget(e.widget)).dy;
          ys.add(y);
          perRow[y] = (perRow[y] ?? 0) + 1;
        }
        expect(perRow.values.every((n) => n <= 3), isTrue);
        if (scale >= 2) {
          expect(perRow.values.every((n) => n <= 2), isTrue);
        }
        // No text is cut.
        for (final e in find.byType(Text).evaluate()) {
          expect((e.widget as Text).overflow, isNot(TextOverflow.ellipsis));
        }
      });

      testWidgets('muhurta report at $width dp, text x$scale', (tester) async {
        await _pump(tester, width, scale,
            (context) => Column(children: muhurtaVisuals(context, _report)));
        expect(tester.takeException(), isNull);
        expect(find.textContaining('funerals/antya-karma'), findsOneWidget);
      });
    }
  }
}
