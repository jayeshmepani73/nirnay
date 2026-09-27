import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final panchangService = PanchangService(jme);
  final snap30 = panchangService.getDailyPanchang(
      date: DateTime(2026, 1, 30), latitude: 23.2472446, longitude: 69.668339);
  final snap31 = panchangService.getDailyPanchang(
      date: DateTime(2026, 1, 31), latitude: 23.2472446, longitude: 69.668339);

  print(
      "Jan 30 tithi_index_abs: ${snap30['Resolution_Context']['tithi_index_abs']}");
  print(
      "Jan 31 tithi_index_abs: ${snap31['Resolution_Context']['tithi_index_abs']}");
}
