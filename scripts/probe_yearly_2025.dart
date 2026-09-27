import 'jme_jpl_bootstrap.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = createJplEngine();
  final svc = PanchangService(jme);
  const lat = 23.2472446;
  const lon = 69.668339;
  for (final year in [2025, 2026]) {
    final sw = Stopwatch()..start();
    final f = svc.getYearlyFestivals(year, lat, lon);
    final v = svc.getYearlyVrats(year, lat, lon);
    sw.stop();
    final fi = (f['items'] as List?)?.length ?? -1;
    final vi = (v['items'] as List?)?.length ?? -1;
    print('year=$year festivals=$fi vrats=$vi ms=${sw.elapsedMilliseconds}');
    if (fi > 0) {
      final items = f['items'] as List;
      print(
          '  first=${(items.first as Map)['date']} name=${(items.first as Map)['name']}');
      print(
          '  last=${(items.last as Map)['date']} name=${(items.last as Map)['name']}');
    } else {
      print('  EMPTY festivals metadata=${f['metadata']}');
    }
  }
}
