import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/engine/festival_rule_engine.dart';
import 'package:nirnay_flutter/src/engine/festival_data.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final service = PanchangService(jme);
  
  var date = DateTime(2026, 3, 2).toUtc();
  var tomorrow = date.add(const Duration(days: 1));
  final todayDetails = service.getDailyPanchang(date: date, latitude: 23.2472446, longitude: 69.668339);
  final tomorrowDetails = service.getDailyPanchang(date: tomorrow, latitude: 23.2472446, longitude: 69.668339);
  
  print('March 2 Bhadra: ' + todayDetails['Bhadra'].toString());
  print('March 3 Bhadra: ' + tomorrowDetails['Bhadra'].toString());
}
