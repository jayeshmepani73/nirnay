import 'dart:convert';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final panchangService = PanchangService(jme);
  final vrats = panchangService.getYearlyVrats(2026, 28.6139, 77.2090);
  final target = <dynamic>[
    ...((vrats['2026-01-30'] as List?) ?? []),
    ...((vrats['2026-01-31'] as List?) ?? []),
  ];
  for (final item in target) {
    if (item['name'].toString().contains('Pradosh')) {
      print(jsonEncode(item));
    }
  }
}
