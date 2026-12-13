import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

const _year = 2026;
const _bhujLatitude = 23.2472446;
const _bhujLongitude = 69.668339;
const _selectionKeys = [
  'raksha_bandhan_selection',
  'ekadashi_selection',
  'sankashti_selection',
];

// References come from the JPL kernel and the app runs Moshier, so continuous
// values (Julian days, minutes) differ by engine. The comparison covers the key
// set and every discrete leaf: strings, booleans and integers. panchang-core's
// presentation layer drops null and empty fields, so the app payload is
// filtered the same way before comparing.
void main() {
  test('Rule decisions carry the panchang-core selection payloads', () {
    final service = PanchangService(JmeEph()..configureEngine('MOSHIER'));
    final sources = {
      'festivals': (
        _read('festivals_only_$_year.json')['festivals'],
        service.getYearlyFestivals(_year, _bhujLatitude, _bhujLongitude),
      ),
      'vrats': (
        _read('vrats_$_year.json')['vrats'],
        service.getYearlyVrats(_year, _bhujLatitude, _bhujLongitude),
      ),
    };
    var compared = 0;
    for (final MapEntry(key: label, value: (ref, actual)) in sources.entries) {
      final expectedRows = _selections(ref);
      final actualRows = _selections(actual);
      expect(actualRows.keys.toSet(), expectedRows.keys.toSet(),
          reason: '$label selection rows');
      final diffs = <String>[];
      for (final id in expectedRows.keys) {
        _discreteDiff(expectedRows[id], _dropEmpty(actualRows[id]), id, diffs);
        compared++;
      }
      expect(diffs, isEmpty, reason: label);
    }
    expect(compared, greaterThan(0));
  });
}

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('test/fixtures/reference/$name').readAsStringSync())
        as Map<String, dynamic>;

Map<String, Object?> _selections(Object? payload) {
  final map = payload! as Map;
  final rows = <(String, Map<Object?, Object?>)>[];
  final items = map['items'] as List?;
  final byDate = map['by_date'] as Map?;
  if (items == null && byDate != null) {
    for (final MapEntry(key: date, value: items) in byDate.entries) {
      for (final item in items as List) {
        rows.add((date.toString(), item as Map<Object?, Object?>));
      }
    }
  } else {
    for (final item in items!) {
      final row = item as Map<Object?, Object?>;
      rows.add((row['date'].toString(), row));
    }
  }
  final selections = <String, Object?>{};
  for (final (date, row) in rows) {
    final resolution = row['resolution'] as Map? ?? row['decision'] as Map?;
    final decision = resolution?['decision'] as Map? ?? resolution;
    if (decision == null) continue;
    final name = row['name_key'] ?? row['name'];
    for (final key in _selectionKeys) {
      final selection = decision[key];
      if (selection != null) selections['$date $name $key'] = selection;
    }
  }
  return selections;
}

void _discreteDiff(Object? a, Object? b, String path, List<String> out) {
  if (a is Map && b is Map) {
    final keys = {...a.keys, ...b.keys};
    for (final k in keys) {
      if (!a.containsKey(k) || !b.containsKey(k)) {
        out.add('$path.$k presence');
      } else {
        _discreteDiff(a[k], b[k], '$path.$k', out);
      }
    }
  } else if (a is List && b is List) {
    if (a.length != b.length) {
      out.add('$path length ${a.length} != ${b.length}');
      return;
    }
    for (var i = 0; i < a.length; i++) {
      _discreteDiff(a[i], b[i], '$path[$i]', out);
    }
  } else if (a is double || b is double) {
    if (a is! num || b is! num) out.add('$path type $a != $b');
  } else if (a != b) {
    out.add('$path $a != $b');
  }
}

Object? _dropEmpty(Object? value) {
  if (value is Map) {
    final out = <Object?, Object?>{};
    for (final MapEntry(:key, value: v) in value.entries) {
      final filtered = _dropEmpty(v);
      if (filtered == null) continue;
      if (filtered is Map && filtered.isEmpty) continue;
      if (filtered is List && filtered.isEmpty) continue;
      out[key] = filtered;
    }
    return out;
  }
  if (value is List) return [for (final v in value) _dropEmpty(v)];
  return value;
}
