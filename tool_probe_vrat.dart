import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final service = PanchangService(jme);
  var bad = 0;
  for (var month = 1; month <= 12; month++) {
    for (var day = 1; day <= 31; day++) {
      if (month == 2 && day > 28) continue;
      if (const [4, 6, 9, 11].contains(month) && day > 30) continue;
      final dt = DateTime(2026, month, day);
      final res = service.getTodayPanchang(
          time: dt, latitude: 28.6139, longitude: 77.2090);
      final errs = res['partial_payload_errors'];
      if (errs is List && errs.any((e) => e.toString().startsWith('vrats:'))) {
        bad++;
        if (bad <= 3) {
          print('VRAT-FAIL ${dt.toIso8601String().split('T').first}: '
              '${errs.firstWhere((e) => e.toString().startsWith('vrats:'))}');
        }
      }
    }
  }
  print('done bad=$bad');
}
