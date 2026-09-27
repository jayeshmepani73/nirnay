import 'dart:convert';
import 'dart:io';

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

void main(List<String> args) {
  final calendar = args.isEmpty ? 'amanta' : args.first;
  final kernel = args.length > 1 ? args[1] : 'assets/kernels/de440s.bsp';
  final jme = JmeEph()..configureEngine('JPL', jplFile: kernel);
  final service = PanchangService(jme);
  const lat = 23.2472446;
  const lon = 69.668339;
  final festivals =
      service.getYearlyFestivals(2026, lat, lon, calendarType: calendar);
  final vrats = service.getYearlyVrats(2026, lat, lon, calendarType: calendar);
  final root = '../panchang-core/scripts/output/$calendar/en';
  _show('festivals', festivals, '$root/festivals_only_2026.json', 'festivals');
  _show('vrats', vrats, '$root/vrats_2026.json', 'vrats');
}

void _show(
  String label,
  Map<String, dynamic> payload,
  String refPath,
  String refKey,
) {
  final meta = payload['metadata'] as Map<String, dynamic>? ?? const {};
  final ref =
      jsonDecode(File(refPath).readAsStringSync()) as Map<String, dynamic>;
  final refBlock = ref[refKey] as Map<String, dynamic>;
  final dayKey = label == 'festivals' ? 'festival_day_count' : 'vrat_day_count';
  final entryKey =
      label == 'festivals' ? 'festival_entry_count' : 'vrat_entry_count';
  final totalKey = label == 'festivals' ? 'total_festivals' : 'total_vrats';
  print(
    '$label days ${meta[dayKey]}/${refBlock[dayKey]} '
    'entries ${meta[entryKey]}/${refBlock[entryKey]} '
    'total ${meta[totalKey]}/${refBlock[totalKey]}',
  );

  final actual = <String>{};
  for (final raw in (payload['items'] as List)) {
    final item = raw as Map<String, dynamic>;
    actual.add('${item['date']}|${item['name_key'] ?? item['name']}');
  }
  final expected = <String>{};
  final byDate = refBlock['by_date'] as Map<String, dynamic>;
  for (final date in byDate.keys) {
    for (final raw in (byDate[date] as List)) {
      final row = raw as Map<String, dynamic>;
      expected.add('$date|${row['name_key'] ?? row['name']}');
    }
  }
  final missing = expected.difference(actual).toList()..sort();
  final extra = actual.difference(expected).toList()..sort();
  print('  missing ${missing.length} extra ${extra.length}');
  for (final line in missing.take(40)) {
    print('  - $line');
  }
  for (final line in extra.take(20)) {
    print('  + $line');
  }
}
