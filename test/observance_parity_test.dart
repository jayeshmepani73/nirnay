import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

const _referenceDir = 'test/fixtures/reference';
const _year = 2026;
const _bhujLatitude = 23.2472446;
const _bhujLongitude = 69.668339;

void main() {
  test('2026 observances match panchang-core references', () {
    final coreRoot = Platform.environment['PANCHANG_CORE_ROOT'];
    final refDir = coreRoot == null
        ? _referenceDir
        : '$coreRoot/scripts/output/amanta/en';
    final festivalsRefPath = Platform.environment['FESTIVALS_REF'] ??
        '$refDir/festivals_only_$_year.json';
    final vratsRefPath =
        Platform.environment['VRATS_REF'] ?? '$refDir/vrats_$_year.json';

    final jme = JmeEph()..configureEngine('MOSHIER');
    _assertSunMoonEngine(jme, JME_ENGINE_ID_MOSHIER);
    final service = PanchangService(jme);

    final generatedFestivals =
        service.getYearlyFestivals(_year, _bhujLatitude, _bhujLongitude);
    final generatedVrats =
        service.getYearlyVrats(_year, _bhujLatitude, _bhujLongitude);

    final festivalRef = _readJson(festivalsRefPath)['festivals'];
    final vratRef = _readJson(vratsRefPath)['vrats'];

    _expectPayloadParity(
      label: 'festivals',
      expected: _ExpectedPayload.fromReference(
        festivalRef,
      ),
      actual: _ActualPayload.fromService(generatedFestivals),
    );

    _expectPayloadParity(
      label: 'vrats',
      expected: _ExpectedPayload.fromReference(
        vratRef,
        extraIdentityRowsKey: 'recurring_weekday_vrats',
      ),
      actual: _ActualPayload.fromService(generatedVrats),
    );
  });
}

void _assertSunMoonEngine(JmeEph jme, int expectedId) {
  final arena = Arena();
  try {
    final engineId = arena<Int>();
    final substituted = arena<Int>();
    final error = arena<Char>(256);
    for (final body in [JME_BODY_SUN, JME_BODY_MOON]) {
      final rc = jme.bindings.jme_calc_resolve_engine(
        2451545,
        body,
        engineId,
        substituted,
        error,
      );
      expect(rc, 0, reason: error.cast<Utf8>().toDartString());
      expect(engineId.value, expectedId);
      expect(substituted.value, 0);
    }
  } finally {
    arena.releaseAll();
  }
}

Map<String, dynamic> _readJson(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    fail('Reference file not found: $path');
  }
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

void _expectPayloadParity({
  required String label,
  required _ExpectedPayload expected,
  required _ActualPayload actual,
}) {
  final countSummary = [
    '$label day count reference=${expected.dayCount} flutter=${actual.dayCount}',
    '$label entry count reference=${expected.entryCount} flutter=${actual.entryCount}',
    '$label unique count reference=${expected.totalCount} flutter=${actual.totalCount}',
  ].join('\n');

  expect(actual.dayCount, expected.dayCount, reason: countSummary);
  expect(actual.entryCount, expected.entryCount, reason: countSummary);
  expect(actual.totalCount, expected.totalCount, reason: countSummary);

  final expectedSet = expected.entries.map((entry) => entry.key).toSet();
  final actualSet = actual.entries.map((entry) => entry.key).toSet();
  final missing = expectedSet.difference(actualSet).toList()..sort();
  final extra = actualSet.difference(expectedSet).toList()..sort();
  final dateMismatches =
      _sameNameDifferentDates(expected.entries, actual.entries);

  expect(
    missing,
    isEmpty,
    reason: _sampleReason('$label missing from Flutter', missing),
  );
  expect(
    extra,
    isEmpty,
    reason: _sampleReason('$label extra in Flutter', extra),
  );
  expect(
    dateMismatches,
    isEmpty,
    reason: _sampleReason('$label same name, different date', dateMismatches),
  );
}

String _sampleReason(String heading, List<String> values) {
  if (values.isEmpty) return heading;
  final sample = values.take(60).map((value) => '  $value').join('\n');
  final remaining =
      values.length > 60 ? '\n  ... ${values.length - 60} more' : '';
  return '$heading (${values.length}):\n$sample$remaining';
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
    String? extraIdentityRowsKey,
  }) {
    final map = json as Map<String, dynamic>;
    final entries = _flattenByDate(map['by_date'] as Map<String, dynamic>);
    final extraRows = extraIdentityRowsKey == null
        ? const <_ObservanceEntry>[]
        : ((map[extraIdentityRowsKey] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(_entryFromMapWithoutDate)
            .toList();

    return _ExpectedPayload(
      dayCount: entries.map((entry) => entry.date).toSet().length,
      entryCount: entries.length,
      totalCount: {
        ...entries.map((entry) => entry.name),
        ...extraRows.map((entry) => entry.name),
      }.length,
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

  factory _ActualPayload.fromService(Map<String, dynamic> payload) {
    final metadata = payload['metadata'] as Map<String, dynamic>? ?? const {};
    final entries = ((payload['items'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (item) => _ObservanceEntry(
            date: item['date'].toString(),
            name: (item['name_key'] ?? item['name']).toString(),
          ),
        )
        .toList();
    final extraRows = ((payload['recurring_weekday_vrats'] as List?) ??
            (metadata['recurring_weekday_vrats'] as List?) ??
            const [])
        .cast<Map<String, dynamic>>()
        .map(_entryFromMapWithoutDate)
        .toList();

    return _ActualPayload(
      dayCount: entries.map((entry) => entry.date).toSet().length,
      entryCount: entries.length,
      totalCount: {
        ...entries.map((entry) => entry.name),
        ...extraRows.map((entry) => entry.name),
      }.length,
      entries: entries,
    );
  }

  final int dayCount;
  final int entryCount;
  final int totalCount;
  final List<_ObservanceEntry> entries;
}

_ObservanceEntry _entryFromMapWithoutDate(Map<String, dynamic> row) =>
    _ObservanceEntry(
      date: '',
      name: (row['name_key'] ?? row['name']).toString().trim(),
    );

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

class _ObservanceEntry {
  const _ObservanceEntry({required this.date, required this.name});

  final String date;
  final String name;

  String get key => '$date::$name';
}
