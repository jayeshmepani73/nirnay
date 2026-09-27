import 'dart:convert';
import 'dart:io';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph()..configureEngine('MOSHIER');
  final panchangService = PanchangService(jme);
  final vrats = panchangService.getYearlyVrats(
      2026, 23.2472446, 69.668339); // Bhuj lat/long

  final pradoshList = <dynamic>[];
  vrats.forEach((date, items) {
    if (items is List) {
      for (final item in items) {
        if (item['name'].toString().contains('Pradosh') ||
            item['name'].toString().contains('Janmashtami')) {
          pradoshList.add(item);
        }
      }
    }
  });
  File('dart_pradosh.json').writeAsStringSync(jsonEncode(pradoshList));
  print(r'Dumped ${pradoshList.length} items to dart_pradosh.json');
}
