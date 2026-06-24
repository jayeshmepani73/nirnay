import 'dart:convert';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/engine/bhadra.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final service = PanchangService(jme);
  
  var date = DateTime.utc(2026, 3, 2);
  final lat = 23.2472446;
  final lon = 69.668339;
  
  final todayDetails = service.getDailyPanchang(date: date, latitude: lat, longitude: lon);
  final tomorrowDetails = service.getDailyPanchang(date: date.add(Duration(days: 1)), latitude: lat, longitude: lon);
  
  print('March 2 Bhadra: ' + jsonEncode(todayDetails['Bhadra']));
  print('March 3 Bhadra: ' + jsonEncode(tomorrowDetails['Bhadra']));
}
