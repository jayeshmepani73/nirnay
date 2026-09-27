/// Generate compact festivals/vrats for a month range (parity with
/// panchang-core scripts/panchang_compact_events.php).
///
/// Usage:
///   dart run scripts/write_compact_range.dart --from=10-2025 --to=12-2027 --amanta
///   dart run scripts/write_compact_range.dart --from=10-2025 --to=12-2027 --purnimanta
library;

import 'dart:convert';
import 'dart:io';

import 'package:nirnay_flutter/src/services/panchang_service.dart';

import 'jme_jpl_bootstrap.dart';

void main(List<String> args) {
  final opts = _parseArgs(args);
  final from = _parseMonth(opts['from']!, '--from');
  final to = _parseMonth(opts['to']!, '--to');
  final rangeStart = DateTime(from.$1, from.$2, 1);
  final rangeEnd = DateTime(to.$1, to.$2 + 1, 0); // last day of end month
  final calendarType = opts['calendar_type']!;

  const lat = 23.2472446;
  const lon = 69.668339;

  stdout.writeln(
      'Generating compact $calendarType festivals/vrats ${opts['from']} → ${opts['to']} (Bhuj JPL)…');

  final jme = createJplEngine();
  final svc = PanchangService(jme);

  final festByKey = <String, _Obs>{};
  final vratByKey = <String, _Obs>{};

  for (var year = rangeStart.year; year <= rangeEnd.year; year++) {
    stdout.writeln('  year $year festivals…');
    final fest =
        svc.getYearlyFestivals(year, lat, lon, calendarType: calendarType);
    _foldItems(
        (fest['items'] as List?) ?? const [], festByKey, rangeStart, rangeEnd);

    stdout.writeln('  year $year vrats…');
    final vrat = svc.getYearlyVrats(year, lat, lon, calendarType: calendarType);
    _foldItems(
        (vrat['items'] as List?) ?? const [], vratByKey, rangeStart, rangeEnd);
  }

  final meta = {
    'calendar_type': calendarType,
    'from': opts['from'],
    'to': opts['to'],
    'location': {
      'city': 'Bhuj',
      'country': 'IN',
      'latitude': lat,
      'longitude': lon,
      'timezone': 'Asia/Kolkata',
      'elevation': 0.0,
    },
    'source': 'nirnay_flutter compact range vs panchang-core',
  };

  final rangeSlug =
      '${rangeStart.year}_${rangeStart.month.toString().padLeft(2, '0')}_to_${rangeEnd.year}_${rangeEnd.month.toString().padLeft(2, '0')}';
  final outDir = Directory('output/parity/$calendarType')
    ..createSync(recursive: true);
  final festPath = '${outDir.path}/compact_festivals_$rangeSlug.json';
  final vratPath = '${outDir.path}/compact_vrats_$rangeSlug.json';

  File(festPath)
      .writeAsStringSync('${const JsonEncoder.withIndent('  ').convert({
        'meta': {...meta, 'type': 'compact_festivals'},
        'festivals': _toList(festByKey),
      })}\n');
  File(vratPath)
      .writeAsStringSync('${const JsonEncoder.withIndent('  ').convert({
        'meta': {...meta, 'type': 'compact_vrats'},
        'vrats': _toList(vratByKey),
      })}\n');

  stdout.writeln('Written:');
  stdout.writeln('  $festPath (${festByKey.length} festivals)');
  stdout.writeln('  $vratPath (${vratByKey.length} vrats)');
}

class _Obs {
  _Obs(this.name);
  String name;
  final aliases = <String>{};
  final dates = <String>{};
}

void _foldItems(
  List<dynamic> items,
  Map<String, _Obs> byKey,
  DateTime rangeStart,
  DateTime rangeEnd,
) {
  for (final raw in items) {
    final it = Map<String, dynamic>.from(raw as Map);
    final name = (it['name'] ?? it['name_key'] ?? '').toString().trim();
    if (name.isEmpty) continue;
    final key = (it['name_key'] ?? name).toString().trim();
    final date = (it['date'] ?? '').toString().trim();
    if (!_dateInRange(date, rangeStart, rangeEnd)) continue;

    final rec = byKey.putIfAbsent(key, () => _Obs(name));
    rec.name = name;
    for (final a in (it['aliases'] as List?) ?? const []) {
      final alias = a.toString().trim();
      if (alias.isNotEmpty && alias != name) rec.aliases.add(alias);
    }
    rec.dates.add(date);
  }
}

List<Map<String, dynamic>> _toList(Map<String, _Obs> byKey) {
  final keys = byKey.keys.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return [
    for (final k in keys)
      {
        'name': byKey[k]!.name,
        'aliases': (byKey[k]!.aliases.toList()..sort()),
        'dates': (byKey[k]!.dates.toList()..sort()),
      }
  ];
}

bool _dateInRange(String date, DateTime start, DateTime end) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) return false;
  final d = DateTime.parse(date);
  final s = DateTime(start.year, start.month, start.day);
  final e = DateTime(end.year, end.month, end.day);
  return !d.isBefore(s) && !d.isAfter(e);
}

(int, int) _parseMonth(String value, String opt) {
  final m = RegExp(r'^(0[1-9]|1[0-2])-(\d{4})$').firstMatch(value);
  if (m == null) {
    throw FormatException('Invalid $opt=$value (expected MM-YYYY)');
  }
  return (int.parse(m.group(2)!), int.parse(m.group(1)!));
}

Map<String, String> _parseArgs(List<String> args) {
  final o = <String, String>{
    'from': '10-2025',
    'to': '12-2027',
    'calendar_type': 'amanta',
  };
  for (final a in args) {
    if (a.startsWith('--from=')) {
      o['from'] = a.substring(7);
    } else if (a.startsWith('--to=')) {
      o['to'] = a.substring(5);
    } else if (a == '--amanta') {
      o['calendar_type'] = 'amanta';
    } else if (a == '--purnimanta') {
      o['calendar_type'] = 'purnimanta';
    } else if (a == '-h' || a == '--help') {
      stdout.writeln(
          'Usage: dart run scripts/write_compact_range.dart --from=10-2025 --to=12-2027 --amanta|--purnimanta');
      exit(0);
    } else {
      throw ArgumentError('Unknown option: $a');
    }
  }
  return o;
}
