import 'dart:convert';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/engine/festival_rule_engine.dart';
import 'package:nirnay_flutter/src/engine/festival_data.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final service = PanchangService(jme);
  final engine = FestivalRuleEngine();

  final date = DateTime.utc(2026, 3, 2);
  final tomorrow = date.add(const Duration(days: 1));

  const lat = 23.2472446;
  const lon = 69.668339;

  final todayDetails =
      service.getDailyPanchang(date: date, latitude: lat, longitude: lon);
  final tomorrowDetails =
      service.getDailyPanchang(date: tomorrow, latitude: lat, longitude: lon);

  final rule = FestivalData.festivals['Holika Dahan']!;
  final result = engine.resolveMajorFestival(
      'Holika Dahan', rule, date, todayDetails, tomorrowDetails);

  print('Result for March 2: ${jsonEncode(result)}');

  final yesterday = date.subtract(const Duration(days: 1));
  final yesterdayDetails =
      service.getDailyPanchang(date: yesterday, latitude: lat, longitude: lon);
  final resultYesterday = engine.resolveMajorFestival(
      'Holika Dahan', rule, yesterday, yesterdayDetails, todayDetails);
  print('Result for March 1: ${jsonEncode(resultYesterday)}');
}
