import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'jme_jpl_bootstrap.dart';

void main(List<String> args) {
  final year = int.parse(args.isNotEmpty ? args[0] : '2025');
  final jme = createJplEngine();
  final svc = PanchangService(jme);
  final f = svc.getYearlyFestivals(year, 23.2472446, 69.668339,
      calendarType: 'amanta');
  final items = (f['items'] as List?) ?? [];
  print('year=$year items=${items.length}');
}
