import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/almanac/electional_engine.dart';
import 'package:nirnay_flutter/src/engine/muhurta_engine.dart';

void main() {
  group('Panchaka Rahita Calculations', () {
    test('calculatePanchakaRahita remainder mapping matches classical rulebook',
        () {
      // remainder 1 => Mrityu Panchaka (inauspicious)
      // tithi=1, vara=1, nak=1, lagna=7 => sum=10 => remainder 1
      var res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 1, 7);
      expect(res['remainder'], 1);
      expect(res['panchaka_name'], 'Mrityu Panchaka');
      expect(res['is_auspicious'], isFalse);

      // remainder 2 => Agni Panchaka (inauspicious)
      // tithi=1, vara=1, nak=1, lagna=8 => sum=11 => remainder 2
      res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 1, 8);
      expect(res['remainder'], 2);
      expect(res['panchaka_name'], 'Agni Panchaka');
      expect(res['is_auspicious'], isFalse);

      // remainder 3 => Shubha Panchaka (auspicious)
      // tithi=1, vara=1, nak=1, lagna=9 => sum=12 => remainder 3
      res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 1, 9);
      expect(res['remainder'], 3);
      expect(res['panchaka_name'], 'Shubha Panchaka');
      expect(res['is_auspicious'], isTrue);

      // remainder 4 => Raja Panchaka (inauspicious)
      // tithi=1, vara=1, nak=1, lagna=10 => sum=13 => remainder 4
      res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 1, 10);
      expect(res['remainder'], 4);
      expect(res['panchaka_name'], 'Raja Panchaka');
      expect(res['is_auspicious'], isFalse);

      // remainder 5 => Shubha Panchaka (auspicious)
      // tithi=1, vara=1, nak=1, lagna=11 => sum=14 => remainder 5
      res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 1, 11);
      expect(res['remainder'], 5);
      expect(res['panchaka_name'], 'Shubha Panchaka');
      expect(res['is_auspicious'], isTrue);

      // remainder 6 => Chora Panchaka (inauspicious)
      // tithi=1, vara=1, nak=1, lagna=12 => sum=15 => remainder 6
      res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 1, 12);
      expect(res['remainder'], 6);
      expect(res['panchaka_name'], 'Chora Panchaka');
      expect(res['is_auspicious'], isFalse);

      // remainder 7 => Shubha Panchaka (auspicious)
      // tithi=1, vara=1, nak=2, lagna=12 => sum=16 => remainder 7
      res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 2, 12);
      expect(res['remainder'], 7);
      expect(res['panchaka_name'], 'Shubha Panchaka');
      expect(res['is_auspicious'], isTrue);

      // remainder 8 => Roga Panchaka (inauspicious)
      // tithi=1, vara=1, nak=3, lagna=12 => sum=17 => remainder 8
      res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 3, 12);
      expect(res['remainder'], 8);
      expect(res['panchaka_name'], 'Roga Panchaka');
      expect(res['is_auspicious'], isFalse);

      // remainder 0 => Nish-Panchaka (auspicious)
      // tithi=1, vara=1, nak=4, lagna=12 => sum=18 => remainder 0
      res = ElectionalEvaluator.calculatePanchakaRahita(1, 1, 4, 12);
      expect(res['remainder'], 0);
      expect(res['panchaka_name'], 'Nish-Panchaka');
      expect(res['is_auspicious'], isTrue);
    });

    test('calculatePanchakaDosha remainder mapping is consistent', () {
      // 8 is Roga Panchaka (has_dosha: true)
      final res8 = ElectionalEvaluator.calculatePanchakaDosha(1, 0, 3,
          12); // tithi=1, vara=1 (varaNumber=0 => 0+1=1), nak=3, lagna=12 => sum=17, rem=8
      expect(res8['remainder'], 8);
      expect(res8['has_dosha'], isTrue);
      expect(res8['panchaka_name'], 'Roga');

      // 7 is Rahita (has_dosha: false)
      final res7 = ElectionalEvaluator.calculatePanchakaDosha(
          1, 0, 2, 12); // sum=16, rem=7
      expect(res7['remainder'], 7);
      expect(res7['has_dosha'], isFalse);
      expect(res7['panchaka_name'], 'Rahita');
    });

    test('calculatePanchakaRahitaTable generates valid day intervals', () {
      final jme = JmeEph();
      final muhurta = MuhurtaEngine(jme);

      final sunrise = DateTime(2026, 9, 30, 6, 41, 51);
      final sunset = DateTime(2026, 9, 30, 18, 30, 0);
      final nextSunrise = DateTime(2026, 10, 1, 6, 42, 11);

      final lagnaTable = [
        {
          'lagna_number': 6,
          'sign_name': 'Virgo',
          'sign_index': 5,
          'start_jd': 2461313.5290625,
          'end_jd': 2461313.58466435,
          'visible_start_jd': 2461313.5290625,
          'visible_end_jd': 2461313.58466435,
        },
        {
          'lagna_number': 7,
          'sign_name': 'Libra',
          'sign_index': 6,
          'start_jd': 2461313.58466435,
          'end_jd': 2461313.67821759,
          'visible_start_jd': 2461313.58466435,
          'visible_end_jd': 2461313.67821759,
        },
      ];

      final tithiWindows = [
        {
          'index': 19,
          'name': 'Fourth Lunar Day of Dark Half',
          'start_jd': 2461313.0,
          'end_jd': 2461313.87203704,
        },
        {
          'index': 20,
          'name': 'Fifth Lunar Day of Dark Half',
          'start_jd': 2461313.87203704,
          'end_jd': 2461314.9,
        },
      ];

      final nakshatraWindows = [
        {
          'index': 1, // Bharani (0-based => index 1)
          'name': 'Bharani',
          'start_jd': 2461312.8,
          'end_jd': 2461313.56709491,
        },
        {
          'index': 2, // Krittika (0-based => index 2)
          'name': 'Krittika',
          'start_jd': 2461313.56709491,
          'end_jd': 2461314.6,
        },
      ];

      final table = muhurta.calculatePanchakaRahitaTable(
        sunrise: sunrise,
        sunset: sunset,
        nextSunrise: nextSunrise,
        weekday: 3, // Wednesday
        lagnaTable: lagnaTable,
        tithiWindows: tithiWindows,
        nakshatraWindows: nakshatraWindows,
      );

      expect(table, isNotEmpty);
      expect(table.first['start'], isA<DateTime>());
      expect(table.first['end'], isA<DateTime>());
      expect(table.first['panchaka_name'], isNotEmpty);
      expect(table.first.containsKey('is_auspicious'), isTrue);
      expect(table.first.containsKey('has_dosha'), isTrue);
    });
  });
}
