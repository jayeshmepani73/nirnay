import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() async {
  final jme = JmeEph();
  jme.configureEngine('MOSHIER');
  final service = PanchangService(jme);

  final res = service.getYearlyFestivals(2026, 28.6139, 77.2090); // New Delhi
  final items = res['items'] as List;

  final purnima =
      items.where((i) => i['name'].toString().contains('Purnima')).toList();
  for (final i in purnima) {
    print('${i['date']} - ${i['name']}');
  }
}
