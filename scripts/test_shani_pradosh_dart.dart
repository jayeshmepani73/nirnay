import 'dart:convert';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final panchangService = PanchangService(jme);
  final vrats = panchangService.getYearlyVrats(2026, 28.6139, 77.2090);

  final targetDates = ['2026-01-30', '2026-01-31'];
  for (final d in targetDates) {
    print('--- $d ---');
    final items = (vrats[d] as List?) ?? <dynamic>[];
    for (final item in items) {
      if (item['name'].toString().contains('Pradosh')) {
        print(item['name']);
      }
    }
  }
}
