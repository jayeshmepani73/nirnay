import 'dart:convert';
import 'dart:io';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

import 'jme_jpl_bootstrap.dart';

void main(List<String> args) {
  final cal = args.isNotEmpty ? args[0] : 'amanta';
  final jme = createJplEngine();
  final svc = PanchangService(jme);
  final lat = 23.2472446, lon = 69.668339;
  final fest = svc.getYearlyFestivals(2026, lat, lon, calendarType: cal);
  final vrat = svc.getYearlyVrats(2026, lat, lon, calendarType: cal);
  Map<String, Map<String, dynamic>> fold(List items) {
    final by = <String, Map<String, dynamic>>{};
    for (final raw in items) {
      final it = Map<String, dynamic>.from(raw as Map);
      final name = it['name']?.toString() ?? '';
      final key = it['name_key']?.toString() ?? name;
      final date = it['date']?.toString() ?? '';
      final aliases = ((it['aliases'] as List?) ?? const [])
          .map((e) => e.toString())
          .where((a) => a.isNotEmpty && a != name)
          .toSet();
      final rec = by.putIfAbsent(
          key,
          () => {
                'name': name,
                'aliases': <String>{},
                'dates': <String>{},
              });
      rec['name'] = name;
      (rec['aliases'] as Set<String>).addAll(aliases);
      (rec['dates'] as Set<String>).add(date);
    }
    return by;
  }

  List<Map<String, dynamic>> toList(Map<String, Map<String, dynamic>> by) {
    final out = by.values
        .map((rec) => {
              'name': rec['name'],
              'aliases': ((rec['aliases'] as Set<String>).toList()..sort()),
              'dates': ((rec['dates'] as Set<String>).toList()..sort()),
            })
        .toList()
      ..sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));
    return out;
  }

  final meta = {
    'calendar_type': cal,
    'from': '01-2026',
    'to': '12-2026',
    'location': {
      'city': 'Bhuj',
      'country': 'IN',
      'latitude': lat,
      'longitude': lon,
      'timezone': 'Asia/Kolkata',
      'elevation': 0,
    },
    'source': 'nirnay_flutter parity vs panchang-core v10.8.0',
  };
  final festItems = toList(fold((fest['items'] as List?) ?? const []));
  final vratItems = toList(fold((vrat['items'] as List?) ?? const []));
  final outDir = Directory('output/parity/$cal')..createSync(recursive: true);
  File('${outDir.path}/compact_festivals_2026.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
            'meta': {...meta, 'type': 'compact_festivals'},
            'festivals': festItems,
          }) +
          '\n');
  File('${outDir.path}/compact_vrats_2026.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
            'meta': {...meta, 'type': 'compact_vrats'},
            'vrats': vratItems,
          }) +
          '\n');
  final fm = fest['metadata'] as Map? ?? {};
  final vm = vrat['metadata'] as Map? ?? {};
  print(
      '$cal festivals days=${fm['festival_day_count']} entries=${fm['festival_entry_count']} total=${fm['total_festivals']} compact=${festItems.length}');
  print(
      '$cal vrats days=${vm['vrat_day_count']} entries=${vm['vrat_entry_count']} total=${vm['total_vrats']} compact=${vratItems.length}');
}
