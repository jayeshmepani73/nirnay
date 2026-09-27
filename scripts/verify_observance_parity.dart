import 'dart:convert';
import 'dart:io';

import 'package:nirnay_flutter/src/services/panchang_service.dart';

import 'jme_jpl_bootstrap.dart';

const _defaultCoreRoot =
    '/home/shreesoftech/projects/test1/astro_packages/user-ffi-wrappers/panchang-core';
const _bhujLatitude = 23.2472446;
const _bhujLongitude = 69.668339;

void main(List<String> args) {
  final year = int.tryParse(_envOrArg('YEAR', args, 0) ?? '') ?? 2026;
  final calendarType =
      (_envOrArg('CALENDAR_TYPE', args, 1) ?? 'amanta').toLowerCase();
  if (calendarType != 'amanta' && calendarType != 'purnimanta') {
    stderr.writeln('CALENDAR_TYPE must be amanta or purnimanta.');
    exitCode = 1;
    return;
  }
  final countsOnly = args.contains('--counts-only') ||
      Platform.environment['COUNTS_ONLY'] == '1';
  final coreRoot =
      Platform.environment['PANCHANG_CORE_ROOT'] ?? _defaultCoreRoot;
  final festivalsRefPath = Platform.environment['FESTIVALS_REF'] ??
      '$coreRoot/scripts/output/$calendarType/en/festivals_only_$year.json';
  final vratsRefPath = Platform.environment['VRATS_REF'] ??
      '$coreRoot/scripts/output/$calendarType/en/vrats_$year.json';

  // Match panchang-core production: ENGINE=JPL + de440s.bsp via CALCEPH.
  final jme = createJplEngine();
  final service = PanchangService(jme);

  final generatedFestivals = service.getYearlyFestivals(
      year, _bhujLatitude, _bhujLongitude,
      calendarType: calendarType);
  final generatedVrats = service.getYearlyVrats(
      year, _bhujLatitude, _bhujLongitude,
      calendarType: calendarType);

  final festivalRef = _readJson(festivalsRefPath)['festivals'];
  final vratRef = _readJson(vratsRefPath)['vrats'];

  final festivalResult = _verifyPayload(
    label: 'festivals',
    countsOnly: countsOnly,
    expected: _ExpectedPayload.fromReference(
      festivalRef,
      dayCountKey: 'festival_day_count',
      entryCountKey: 'festival_entry_count',
      totalCountKey: 'total_festivals',
    ),
    actual: _ActualPayload.fromService(
      generatedFestivals,
      dayCountKey: 'festival_day_count',
      entryCountKey: 'festival_entry_count',
      totalCountKey: 'total_festivals',
    ),
  );

  final vratResult = _verifyPayload(
    label: 'vrats',
    countsOnly: countsOnly,
    expected: _ExpectedPayload.fromReference(
      vratRef,
      dayCountKey: 'vrat_day_count',
      entryCountKey: 'vrat_entry_count',
      totalCountKey: 'total_vrats',
    ),
    actual: _ActualPayload.fromService(
      generatedVrats,
      dayCountKey: 'vrat_day_count',
      entryCountKey: 'vrat_entry_count',
      totalCountKey: 'total_vrats',
    ),
  );

  if (!festivalResult || !vratResult) {
    stderr.writeln('\nObservance parity check failed for $year.');
    exitCode = 1;
    return;
  }

  print('\nObservance parity check passed for $calendarType $year.');
}

String? _envOrArg(String envName, List<String> args, int index) {
  if (Platform.environment[envName]?.isNotEmpty ?? false) {
    return Platform.environment[envName];
  }
  return args.length > index ? args[index] : null;
}

Map<String, dynamic> _readJson(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    throw StateError('Reference file not found: $path');
  }
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

bool _verifyPayload({
  required String label,
  required bool countsOnly,
  required _ExpectedPayload expected,
  required _ActualPayload actual,
}) {
  print('\n[$label]');
  print('  days:    reference=${expected.dayCount} flutter=${actual.dayCount}');
  print(
      '  entries: reference=${expected.entryCount} flutter=${actual.entryCount}');
  print(
      '  total:   reference=${expected.totalCount} flutter=${actual.totalCount}');

  var ok = true;
  ok = _expectEqual('$label day count', expected.dayCount, actual.dayCount) &&
      ok;
  ok = _expectEqual(
          '$label entry count', expected.entryCount, actual.entryCount) &&
      ok;
  ok = _expectEqual('$label total catalog count', expected.totalCount,
          actual.totalCount) &&
      ok;

  if (countsOnly) {
    return ok;
  }

  final expectedSet = expected.entries.map((entry) => entry.key).toSet();
  final actualSet = actual.entries.map((entry) => entry.key).toSet();
  final missing = expectedSet.difference(actualSet).toList()..sort();
  final extra = actualSet.difference(expectedSet).toList()..sort();
  final dateMismatches =
      _sameNameDifferentDates(expected.entries, actual.entries);

  if (missing.isNotEmpty) {
    ok = false;
    _printSample('missing from Flutter', missing);
  }
  if (extra.isNotEmpty) {
    ok = false;
    _printSample('extra in Flutter', extra);
  }
  if (dateMismatches.isNotEmpty) {
    ok = false;
    _printSample('same name, different date', dateMismatches);
  }

  if (ok) {
    print('  every dated entry matches the reference');
  }
  return ok;
}

bool _expectEqual(String label, int expected, int actual) {
  if (expected == actual) return true;
  stderr.writeln('  mismatch: $label expected $expected but got $actual');
  return false;
}

void _printSample(String heading, List<String> values) {
  stderr.writeln('  $heading (${values.length}):');
  for (final value in values.take(80)) {
    stderr.writeln('    $value');
  }
  if (values.length > 80) {
    stderr.writeln('    ... ${values.length - 80} more');
  }
}

List<String> _sameNameDifferentDates(
  List<_ObservanceEntry> expected,
  List<_ObservanceEntry> actual,
) {
  final expectedByName = <String, Set<String>>{};
  final actualByName = <String, Set<String>>{};
  for (final entry in expected) {
    expectedByName.putIfAbsent(entry.name, () => {}).add(entry.date);
  }
  for (final entry in actual) {
    actualByName.putIfAbsent(entry.name, () => {}).add(entry.date);
  }

  final mismatches = <String>[];
  for (final name in expectedByName.keys) {
    final actualDates = actualByName[name];
    if (actualDates == null) continue;
    final expectedDates = expectedByName[name]!;
    if (!_setEquals(expectedDates, actualDates)) {
      mismatches.add(
        '$name reference=${_sorted(expectedDates)} flutter=${_sorted(actualDates)}',
      );
    }
  }
  mismatches.sort();
  return mismatches;
}

bool _setEquals(Set<String> left, Set<String> right) =>
    left.length == right.length && left.difference(right).isEmpty;

String _sorted(Set<String> values) {
  final sorted = values.toList()..sort();
  return sorted.join(',');
}

class _ExpectedPayload {
  _ExpectedPayload({
    required this.dayCount,
    required this.entryCount,
    required this.totalCount,
    required this.entries,
  });

  factory _ExpectedPayload.fromReference(
    dynamic json, {
    required String dayCountKey,
    required String entryCountKey,
    required String totalCountKey,
  }) {
    final map = json as Map<String, dynamic>;
    final entries = _flattenByDate(map['by_date'] as Map<String, dynamic>);

    return _ExpectedPayload(
      dayCount: _intField(map, dayCountKey),
      entryCount: _intField(map, entryCountKey),
      totalCount: _intField(map, totalCountKey),
      entries: entries,
    );
  }

  final int dayCount;
  final int entryCount;
  final int totalCount;
  final List<_ObservanceEntry> entries;
}

class _ActualPayload {
  _ActualPayload({
    required this.dayCount,
    required this.entryCount,
    required this.totalCount,
    required this.entries,
  });

  factory _ActualPayload.fromService(
    Map<String, dynamic> payload, {
    required String dayCountKey,
    required String entryCountKey,
    required String totalCountKey,
  }) {
    final metadata = payload['metadata'] as Map<String, dynamic>? ?? const {};
    // Compare by identity (name_key) to match reference by_date name_key,
    // which is the panchang-core canonical identity (display name may differ).
    final entries = ((payload['items'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (item) => _ObservanceEntry(
            date: item['date'].toString(),
            name: (item['name_key'] ?? item['name']).toString(),
          ),
        )
        .toList();

    return _ActualPayload(
      dayCount: _intField(metadata, dayCountKey),
      entryCount: _intField(metadata, entryCountKey),
      totalCount: _intField(metadata, totalCountKey),
      entries: entries,
    );
  }

  final int dayCount;
  final int entryCount;
  final int totalCount;
  final List<_ObservanceEntry> entries;
}

List<_ObservanceEntry> _flattenByDate(Map<String, dynamic> byDate) {
  final entries = <_ObservanceEntry>[];
  for (final date in byDate.keys) {
    final rows = (byDate[date] as List).cast<Map<String, dynamic>>();
    for (final row in rows) {
      entries.add(
        _ObservanceEntry(
          date: date,
          name: (row['name_key'] ?? row['name']).toString(),
        ),
      );
    }
  }
  return entries;
}

int _intField(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw StateError('Missing integer field "$key" in payload metadata.');
}

class _ObservanceEntry {
  const _ObservanceEntry({required this.date, required this.name});

  final String date;
  final String name;

  String get key => '$date::$name';
}
