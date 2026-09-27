import 'dart:convert';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/engine/festival_rule_engine.dart';
import 'package:nirnay_flutter/src/engine/festival_data.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final panchangService = PanchangService(jme);
  final engine = FestivalRuleEngine();

  final rule = FestivalData.festivals['Adhika Masik Shivaratri']!;

  final snap13 = panchangService.getDailyPanchang(
      date: DateTime(2026, 6, 13), latitude: 23.2472446, longitude: 69.668339);
  final snap14 = panchangService.getDailyPanchang(
      date: DateTime(2026, 6, 14), latitude: 23.2472446, longitude: 69.668339);
  final snap15 = panchangService.getDailyPanchang(
      date: DateTime(2026, 6, 15), latitude: 23.2472446, longitude: 69.668339);

  final res13 = engine.resolveMajorFestival(
      'Adhika Masik Shivaratri', rule, DateTime(2026, 6, 13), snap13, snap14);
  final res14 = engine.resolveMajorFestival(
      'Adhika Masik Shivaratri', rule, DateTime(2026, 6, 14), snap14, snap15);

  print('June 13: ${jsonEncode(res13)}');
  print('June 14: ${jsonEncode(res14)}');
}
