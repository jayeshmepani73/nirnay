import 'dart:convert';
import 'dart:io';

import 'package:nirnay_flutter/src/services/panchang_service.dart';

import 'jme_jpl_bootstrap.dart';

/// Writes panchanga festival/vrat fixtures for the astro_report tree, matching
/// the meta + by_date shape used by panchang-core / reference payloads.
void main(List<String> args) {
  final outDir = Directory(args.isNotEmpty
      ? args.first
      : 'test/fixtures/astro_report/tree/panchanga');
  outDir.createSync(recursive: true);

  // Same Bhuj location as today/month/eclipses tree fixtures.
  const lat = 23.25;
  const lon = 69.666667;
  const elev = 110.0;
  const year = 2026;
  const cal = 'amanta';
  const locale = 'en';

  final jme = createJplEngine();
  final svc = PanchangService(jme);

  final fest = svc.getYearlyFestivals(year, lat, lon, calendarType: cal);
  final vrat = svc.getYearlyVrats(year, lat, lon, calendarType: cal);

  final location = {
    'city': 'Bhuj',
    'country': 'IN',
    'latitude': lat,
    'longitude': lon,
    'timezone': 'Asia/Kolkata',
    'elevation': elev,
  };
  const generatedAt = '2026-10-31T06:00:00+00:00';

  Map<String, dynamic> wrapFestivals({
    required String type,
    required String title,
    required Map<String, dynamic> payload,
    bool includeVratsTotal = false,
    Map<String, dynamic>? vratPayload,
  }) {
    final items =
        ((payload['items'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final metaIn = (payload['metadata'] as Map?)?.cast<String, dynamic>() ?? {};
    final byDate = <String, List<Map<String, dynamic>>>{};
    for (final it in items) {
      final date = '${it['date']}';
      byDate.putIfAbsent(date, () => []).add(_publicFestival(it));
    }
    final sorted = Map.fromEntries(
        byDate.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
    final entryCount = sorted.values.fold<int>(0, (n, list) => n + list.length);
    final block = <String, dynamic>{
      'title': title,
      'year': year,
      'calendar_type': cal,
      'locale': locale,
      'festival_day_count': sorted.length,
      'festival_entry_count': entryCount,
      'total_festivals': metaIn['total_festivals'] ?? sorted.length,
      if (includeVratsTotal)
        'total_vrats': (vratPayload?['metadata'] as Map?)?['total_vrats'] ?? 0,
      'by_date': sorted,
    };
    return {
      'meta': {
        'generated_at': generatedAt,
        'type': type,
        'year': year,
        'calendar_type': cal,
        'locale': locale,
        'location': location,
      },
      'festivals': block,
    };
  }

  Map<String, dynamic> wrapVrats(Map<String, dynamic> payload) {
    final items =
        ((payload['items'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final metaIn = (payload['metadata'] as Map?)?.cast<String, dynamic>() ?? {};
    final byDate = <String, List<Map<String, dynamic>>>{};
    for (final it in items) {
      final date = '${it['date']}';
      byDate.putIfAbsent(date, () => []).add(_publicFestival(it));
    }
    final sorted = Map.fromEntries(
        byDate.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
    final entryCount = sorted.values.fold<int>(0, (n, list) => n + list.length);
    return {
      'meta': {
        'generated_at': generatedAt,
        'type': 'vrats',
        'year': year,
        'calendar_type': cal,
        'locale': locale,
        'location': location,
      },
      'vrats': {
        'title': 'Vrats $year',
        'year': year,
        'calendar_type': cal,
        'vrat_day_count': sorted.length,
        'vrat_entry_count': entryCount,
        'total_vrats': metaIn['total_vrats'] ?? sorted.length,
        if (payload['recurring_weekday_vrats'] != null)
          'recurring_weekday_vrats': payload['recurring_weekday_vrats'],
        'by_date': sorted,
      },
    };
  }

  // festivals_only: non-fasting (getYearlyFestivals)
  final onlyDoc = wrapFestivals(
    type: 'festivals_only',
    title: 'Festivals $year - Named festivals excluding vrat observances',
    payload: fest,
  );
  // festivals (all): merge festival + vrat items by date
  final allItems = <Map<String, dynamic>>[
    ...((fest['items'] as List?) ?? const []).cast<Map<String, dynamic>>(),
    ...((vrat['items'] as List?) ?? const []).cast<Map<String, dynamic>>(),
  ]..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
  final allPayload = {
    'items': allItems,
    'metadata': {
      'total_festivals': (fest['metadata'] as Map?)?['total_festivals'],
      'festival_day_count': 0,
      'festival_entry_count': allItems.length,
    },
  };
  final allDoc = wrapFestivals(
    type: 'festivals',
    title: 'Festivals $year',
    payload: allPayload,
    includeVratsTotal: true,
    vratPayload: vrat,
  );
  // Recompute day count after merge
  (allDoc['festivals'] as Map)['festival_day_count'] =
      ((allDoc['festivals'] as Map)['by_date'] as Map).length;
  (allDoc['festivals'] as Map)['festival_entry_count'] = allItems.length;

  final vratDoc = wrapVrats(vrat);

  void write(String name, Map<String, dynamic> doc) {
    final f = File('${outDir.path}/$name');
    f.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(doc)}\n');
    stderr.writeln('wrote ${f.path} (${f.lengthSync()} bytes)');
  }

  write('festivals_only_2026.json', onlyDoc);
  write('festivals_2026.json', allDoc);
  write('vrats_2026.json', vratDoc);
}

Map<String, dynamic> _publicFestival(Map<String, dynamic> it) {
  // Keep public-facing fields; drop bulky internal decision blobs when huge.
  final out = <String, dynamic>{
    'name': it['name'],
    'name_key': it['name_key'] ?? it['name'],
    if (it['description'] != null) 'description': it['description'],
    if (it['deity'] != null) 'deity': it['deity'],
    if (it['fasting'] != null) 'fasting': it['fasting'],
    if (it['regions'] != null) 'regions': it['regions'],
    if (it['aliases'] != null) 'aliases': it['aliases'],
    if (it['calculation_basis'] != null)
      'calculation_basis': it['calculation_basis'],
    if (it['resolution'] != null) 'resolution': it['resolution'],
    if (it['rules_applied'] != null) 'rules_applied': it['rules_applied'],
    if (it['observance_note'] != null) 'observance_note': it['observance_note'],
  };
  return out;
}
