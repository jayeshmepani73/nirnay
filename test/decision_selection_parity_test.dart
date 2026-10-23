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
// set and every discrete leaf: strings, booleans and integers.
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
      for (final id in expectedRows.keys) {
        final diffs = <String>[];
        _discreteDiff(expectedRows[id], actualRows[id], id, diffs);
        expect(diffs, isEmpty, reason: '$label $id');
        compared++;
      }
    }
    expect(compared, greaterThan(0));
  });
}

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('test/fixtures/reference/$name').readAsStringSync())
        as Map<String, dynamic>;

Map<String, Object?> _selections(Object? payload) {
  final byDate = (payload! as Map)['by_date'] as Map;
  final rows = <String, Object?>{};
  for (final MapEntry(key: date, value: items) in byDate.entries) {
    for (final item in items as List) {
      final row = item as Map;
      final decision = (row['resolution'] as Map?)?['decision'] as Map?;
      if (decision == null) continue;
      for (final key in _selectionKeys) {
        final selection = decision[key];
        if (selection != null) rows['$date ${row['name']} $key'] = selection;
      }
    }
  }
  return rows;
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
