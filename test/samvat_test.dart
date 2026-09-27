import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/src/engine/civil_calendar.dart';

void main() {
  group('CivilCalendarService Samvat Tests', () {
    test('getSamvat returns correct Chaitradi Vikram Samvat', () {
      // Jan 2026 -> 2082
      expect(CivilCalendarService.getSamvat(2026, 1)['Vikram_Samvat'], 2082);
      // June 2026 -> 2083
      expect(CivilCalendarService.getSamvat(2026, 6)['Vikram_Samvat'], 2083);
    });

    test('getGujaratiSamvat returns correct Kartikadi year', () {
      // Vikram Samvat 2083 (Chaitradi)
      const vikram = 2083;

      // Month index: 0=Chaitra, 6=Ashvina, 7=Kartika, 11=Phalguna

      // Jyeshtha (index 2) -> Gujarati Samvat should be 2082
      expect(CivilCalendarService.getGujaratiSamvat(vikram, 2), 2082);

      // Ashvina (index 6) -> Gujarati Samvat should be 2082
      expect(CivilCalendarService.getGujaratiSamvat(vikram, 6), 2082);

      // Kartika (index 7) -> Gujarati Samvat should be 2083
      expect(CivilCalendarService.getGujaratiSamvat(vikram, 7), 2083);

      // Phalguna (index 11) -> Gujarati Samvat should be 2083
      expect(CivilCalendarService.getGujaratiSamvat(vikram, 11), 2083);
    });

    test(
        'projected Brihaspati models move the window off classical mean motion',
        () {
      // 2026-08-03 12:00 Asia/Kolkata. Names stay on the classical 60-name
      // phase; the window start is the nearest prograde Jupiter ingress.
      final instant = DateTime.utc(2026, 8, 3, 6, 30);
      final jd = 2440587.5 + instant.millisecondsSinceEpoch / 86400000.0;
      final classical = CivilCalendarService.brihaspatiWindowStartJd(jd);
      final grahalaghava = CivilCalendarService.brihaspatiWindowStartJd(
        jd,
        model: CivilCalendarService.modelGrahalaghava,
      );
      final makaranda = CivilCalendarService.brihaspatiWindowStartJd(
        jd,
        model: CivilCalendarService.modelMakaranda,
      );
      expect(classical, closeTo(2461152.2345806, 1e-4));
      expect(grahalaghava, closeTo(2461142.1966815, 1e-4));
      expect(makaranda, closeTo(2461152.0246082, 1e-4));
      expect(
        CivilCalendarService.getSamvatsaraBrihaspati(
          instant,
          model: CivilCalendarService.modelGrahalaghava,
        ),
        CivilCalendarService.getSamvatsaraBrihaspati(instant),
      );
    });

    test('classical Brihaspati name does not flip on 21 April UTC', () {
      // Sewell–Dīkṣit 2026 boundary is 22 April, not the old fixed 21 April rule.
      expect(
        CivilCalendarService.getSamvatsaraBrihaspati(
          DateTime.utc(2026, 4, 21, 12),
        ),
        'Siddharthi',
      );
      expect(
        CivilCalendarService.getSamvatsaraBrihaspati(
          DateTime.utc(2026, 4, 23, 12),
        ),
        'Raudri',
      );
    });

    test('getGujaratiSamvat logic for early Gregorian months', () {
      // Jan 2026 -> Vikram 2082 (Chaitradi)
      const vikram = 2082;

      // Jan 2026 is usually Pausha/Magha (index 9/10)
      expect(CivilCalendarService.getGujaratiSamvat(vikram, 9), 2082);
    });
  });
}
