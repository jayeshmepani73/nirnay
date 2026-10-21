import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  test('Shravana Purnima 2026 falls on 28 Aug at Delhi only', () {
    final jme = JmeEph()..configureEngine('MOSHIER');
    final service = PanchangService(jme);

    bool hasShravanaPurnima(DateTime day) {
      final payload = service.getTodayPanchang(
        time: DateTime(day.year, day.month, day.day, 12),
        latitude: 28.6139,
        longitude: 77.2090,
      );
      final vrats = payload['vrats'] as List? ?? const [];
      return vrats.any(
        (vrat) => (vrat as Map)['name'] == 'Shravana Purnima',
      );
    }

    expect(hasShravanaPurnima(DateTime(2026, 8, 27)), isFalse);
    expect(hasShravanaPurnima(DateTime(2026, 8, 28)), isTrue);
    expect(hasShravanaPurnima(DateTime(2026, 8, 29)), isFalse);
  });
}
