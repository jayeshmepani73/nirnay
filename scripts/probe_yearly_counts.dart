import 'jme_jpl_bootstrap.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = createJplEngine();
  final svc = PanchangService(jme);
  const lat = 23.2472446;
  const lon = 69.668339;
  for (final year in [2024, 2025, 2026, 2027]) {
    try {
      final f = svc.getYearlyFestivals(year, lat, lon);
      final v = svc.getYearlyVrats(year, lat, lon);
      final fi = (f['items'] as List?)?.length ?? -1;
      final vi = (v['items'] as List?)?.length ?? -1;
      print('year=$year festivals=$fi vrats=$vi');
      if (fi > 0) {
        final first = (f['items'] as List).first as Map;
        final last = (f['items'] as List).last as Map;
        print('  fest first=${first['date']} last=${last['date']}');
      }
    } on Object catch (e, st) {
      print('year=$year ERROR $e');
      print(st);
    }
  }
}
