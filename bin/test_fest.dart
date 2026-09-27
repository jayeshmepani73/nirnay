import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  print('Starting...');
  final jme = JmeEph();
  jme.configureEngine('MOSHIER');
  final service = PanchangService(jme);

  var count = 0;
  for (var month = 1; month <= 12; month++) {
    for (var day = 1; day <= 31; day++) {
      if (month == 2 && day > 28) continue;
      if (const [4, 6, 9, 11].contains(month) && day > 30) continue;

      final dt = DateTime(2026, month, day);
      final res = service.getTodayPanchang(
          latitude: 28.6139, longitude: 77.2090, time: dt);
      final festivals = res['festivals'] as List? ?? [];

      for (final f in festivals) {
        if (f['name'].toString().contains('Shravana Purnima') ||
            f['name'].toString().contains('Raksha')) {
          print('${dt.toIso8601String().split('T').first}: ${f['name']}');
        }
      }
      count += festivals.length;
    }
  }
  print(r'Total festivals in year: $count');
}
