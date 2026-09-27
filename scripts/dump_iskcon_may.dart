import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final svc = PanchangService(jme);
  final yr =
      svc.getYearlyVrats(2026, 23.2472446, 69.668339, calendarType: 'amanta');
  final items = (yr['items'] as List).cast<Map<String, dynamic>>();
  for (final it in items) {
    final d = it['date']?.toString() ?? '';
    final n = it['name']?.toString() ?? '';
    if (d.compareTo('2026-05-24') >= 0 && d.compareTo('2026-05-29') <= 0) {
      final dec = it['decision'] as Map? ?? {};
      print(
          '$d name=$n key=${it['name_key']} reason=${dec['winning_reason']} orig=${it['original_name']}');
    }
  }
}
