import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/eclipse.dart';

/// Every eclipse event for 2026-2032 must equal the panchang-core reference
/// output exactly: same keys, key order, value types and values.
void main() {
  final kernel = File('assets/kernels/de440s.bsp');
  test(
    'eclipse events match the panchang-core reference exactly',
    () {
      final reference = jsonDecode(
        File('test/fixtures/reference/eclipses_2026_2032.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final meta = reference['meta'] as Map<String, dynamic>;
      final location = meta['location'] as Map<String, dynamic>;
      final expected = (reference['eclipses'] as Map<String, dynamic>)['flat']
          as List<dynamic>;

      final service = EclipseService(
          JmeEph()..configureEngine('JPL', jplFile: kernel.absolute.path));
      final lat = (location['latitude'] as num).toDouble();
      final lon = (location['longitude'] as num).toDouble();
      final tz = location['timezone'] as String;
      final fromYear = meta['from_year'] as int;
      final toYear = meta['to_year'] as int;
      final actual = [
        ...service.findSolarEclipses(fromYear, toYear,
            latitude: lat, longitude: lon, timezone: tz),
        ...service.findLunarEclipses(fromYear, toYear,
            latitude: lat, longitude: lon, timezone: tz),
      ]..sort((a, b) => (a['jd'] as double).compareTo(b['jd'] as double));

      expect(actual.length, expected.length);
      for (var i = 0; i < expected.length; i++) {
        _expectSame(actual[i], expected[i], '[$i]');
      }
    },
    skip: kernel.existsSync()
        ? false
        : 'assets/kernels/de440s.bsp is not present',
    timeout: Timeout.none,
  );
}

void _expectSame(Object? actual, Object? expected, String path) {
  if (expected is Map) {
    expect(actual, isA<Map<dynamic, dynamic>>(), reason: path);
    final a = actual! as Map;
    expect(a.keys.toList(), expected.keys.toList(), reason: '$path keys');
    for (final key in expected.keys) {
      _expectSame(a[key], expected[key], '$path.$key');
    }
  } else if (expected is List) {
    expect(actual, isA<List<dynamic>>(), reason: path);
    final a = actual! as List;
    expect(a.length, expected.length, reason: '$path length');
    for (var i = 0; i < expected.length; i++) {
      _expectSame(a[i], expected[i], '$path[$i]');
    }
  } else if (expected is double) {
    // JSON drops the fraction of whole doubles; compare the numeric value
    // and require a double on the engine side.
    expect(actual, isA<double>(), reason: path);
    expect(actual, expected, reason: path);
  } else if (expected is num) {
    // A whole double such as 0.0 is written as 0 in JSON.
    expect(actual, isA<num>(), reason: path);
    expect(actual, expected, reason: path);
  } else {
    expect(actual, expected, reason: path);
  }
}
