import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/widgets/house_details.dart';
import 'package:nirnay_flutter/ui/astro/widgets/kundli_chart.dart';

Map<String, Object?> _chart() => {
      'chart': 'D1',
      'houses': [
        for (var h = 1; h <= 12; h++)
          {
            'house': h,
            'rashi': [
              'Aries', 'Taurus', 'Gemini', 'Cancer', 'Leo', 'Virgo', //
              'Libra', 'Scorpio', 'Sagittarius', 'Capricorn', 'Aquarius',
              'Pisces'
            ][h - 1],
            'planetary_positions': [
              if (h == 1) {'planet': 'Asc', 'degree': 1.0},
              if (h == 1) {'planet': 'Jupiter', 'degree': 10.0},
              if (h == 4) {'planet': 'Saturn', 'degree': 5.0},
            ],
          },
      ],
    };

void main() {
  test('every point of a chart maps to the house drawn there', () {
    final data = KundliChartData.fromExport(_chart());
    for (final style in ChartStyle.values) {
      final layout = layoutKundliChart(data, style, 400,
          text: Colors.black, faint: Colors.grey);
      for (final e in layout.regions.entries) {
        final c = e.value.reduce((a, b) => a + b) / e.value.length.toDouble();
        expect(houseAt(layout, c), e.key, reason: '$style H${e.key}');
      }
    }
  });

  test('Parashari aspects on a house', () {
    final on7 = aspectsOn(_chart(), 7);
    expect(on7.map((a) => a.$1), contains('Jupiter'));
    // Saturn in 4 aspects 6, 10 and 1.
    expect(aspectsOn(_chart(), 1).map((a) => a.$1), contains('Saturn'));
    expect(aspectsOn(_chart(), 6).map((a) => a.$1), contains('Saturn'));
    expect(aspectsOn(_chart(), 5).map((a) => a.$1), contains('Jupiter'));
  });

  testWidgets('tapping a house opens its details', (tester) async {
    final chart = _chart();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => SizedBox(
            width: 360,
            child: KundliChart(
              data: KundliChartData.fromExport(chart),
              onHouseTap: (h) => showHouseDetails(context, chart, h),
            ),
          ),
        ),
      ),
    ));
    // North chart: house 1 is the top centre diamond.
    final box = tester.getRect(find.byType(KundliChart));
    await tester.tapAt(box.topLeft + Offset(box.width / 2, box.width * 0.24));
    await tester.pumpAndSettle();
    expect(find.text('House 1 · Aries'), findsOneWidget);
    expect(find.textContaining('sign lord Mars'), findsOneWidget);
  });
}
