import 'dart:convert';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final service = PanchangService(jme);

  final date = DateTime.utc(2026, 3, 2);
  const lat = 23.2472446;
  const lon = 69.668339;

  final todayDetails =
      service.getDailyPanchang(date: date, latitude: lat, longitude: lon);
  final ctx = todayDetails['Resolution_Context'] as Map<String, dynamic>? ?? {};

  print('Ctx: ${jsonEncode(ctx)}');
}
