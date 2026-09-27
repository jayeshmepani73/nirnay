import 'dart:io';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main() {
  final jme = JmeEph();
  jme.configureEngine('JPL', jplFile: 'assets/kernels/de440s.bsp');
  final service = PanchangService(jme);
  const lat = 23.2472446;
  const lon = 69.668339;
  const expected = {
    2025: '2025-10-22',
    2026: '2026-11-09',
    2027: '2027-10-30',
  };
  var failed = false;
  for (final year in expected.keys) {
    final festivals = service.getYearlyFestivals(year, lat, lon);
    final items = festivals['items'] as List? ?? const [];
    for (final name in ['Govardhan Puja', 'Bali Pratipada']) {
      final row = items.cast<Map<String, dynamic>>().firstWhere(
            (e) => e['name'] == name,
            orElse: () => <String, dynamic>{},
          );
      final dates = (row['dates'] as List? ?? const [])
          .map((e) => e.toString())
          .toList()
        ..sort();
      final ok = dates.length == 1 && dates.first == expected[year];
      print(
          '$year $name -> $dates ${ok ? "OK" : "FAIL want ${expected[year]}"}');
      if (!ok) failed = true;
    }
  }
  exit(failed ? 1 : 0);
}
