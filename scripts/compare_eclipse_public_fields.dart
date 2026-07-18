import 'dart:convert';
import 'dart:io';

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

const _corePath =
    '/home/shreesoftech/projects/test1/astro_packages/user-ffi-wrappers/panchang-core/scripts/output/amanta/en/eclipses_2026_2035.json';
const _lat = 23.2472446;
const _lon = 69.668339;

void main() {
  final core =
      jsonDecode(File(_corePath).readAsStringSync()) as Map<String, dynamic>;
  final expected = ((core['eclipses'] as Map<String, dynamic>)['flat'] as List)
      .cast<Map<String, dynamic>>();

  final jme = JmeEph();
  final kernelPath =
      Platform.environment['JME_KERNEL_PATH'] ?? 'assets/kernels/de440s.bsp';
  jme.configureEngine('JPL', jplFile: kernelPath);
  final service = PanchangService(jme);
  final actualMap = service.getEclipses(
    startYear: 2026,
    endYear: 2035,
    latitude: _lat,
    longitude: _lon,
  );

  final actualByIso = <String, Map<String, dynamic>>{};
  for (final entry in actualMap.entries) {
    final date = entry.key.split('/').reversed.join('-');
    actualByIso[date] = Map<String, dynamic>.from(entry.value as Map);
  }

  var failures = 0;
  var maxDeltaMinutes = 0.0;
  var maxDeltaLabel = '';
  for (final ev in expected) {
    final visibility = ev['visibility'] as Map<String, dynamic>? ?? const {};
    if (visibility['visible'] != true) continue;
    final date = ev['date'] as String;
    final actual = actualByIso[date];
    if (actual == null) {
      print('missing visible eclipse $date ${ev['type']}');
      failures++;
      continue;
    }

    final ritual = ev['ritual'] as Map<String, dynamic>? ?? const {};
    final expectedTimes = <String, double?>{
      'sparsha': _jd((ritual['sparsha'] as Map?)?['jd']),
      'madhya': _jd((ritual['madhya'] as Map?)?['jd']),
      'moksha': _jd((ritual['moksha'] as Map?)?['jd']),
      'sutak': _jd((ritual['sutak'] as Map?)?['start_jd']),
      'relaxed_sutak': _jd((ritual['relaxed_sutak'] as Map?)?['start_jd']),
    };

    final actualRitual = actual['ritual'] as Map<String, dynamic>? ?? const {};
    final actualTimes = <String, double?>{
      'sparsha': _jd((actualRitual['sparsha'] as Map?)?['jd']),
      'madhya': _jd((actualRitual['madhya'] as Map?)?['jd']),
      'moksha': _jd((actualRitual['moksha'] as Map?)?['jd']),
      'sutak': _jd((actualRitual['sutak'] as Map?)?['start_jd']),
      'relaxed_sutak':
          _jd((actualRitual['relaxed_sutak'] as Map?)?['start_jd']),
    };

    for (final field in expectedTimes.keys) {
      final e = expectedTimes[field];
      final a = actualTimes[field];
      if (e == null) continue;
      if (a == null) {
        print('$date ${ev['type']} missing $field');
        failures++;
        continue;
      }
      final minutes = ((a - e).abs() * 1440.0);
      if (minutes > maxDeltaMinutes) {
        maxDeltaMinutes = minutes;
        maxDeltaLabel = '$date ${ev['type']} ritual.$field';
      }
      if (minutes > 5.0) {
        print(
            '$date ${ev['type']} $field delta=${minutes.toStringAsFixed(2)}m expected=$e actual=$a');
        failures++;
      }
    }

    final expectedLiteral =
        ev['literally_visible'] as Map<String, dynamic>? ?? const {};
    final actualLiteral =
        actual['literally_visible'] as Map<String, dynamic>? ?? const {};
    failures += _compareBool(
      date,
      'literally_visible.in_sky',
      expectedLiteral['in_sky'],
      actualLiteral['in_sky'],
    );
    final literalStartDelta = _jdDeltaMinutes(
      _jd((expectedLiteral['window'] as Map?)?['start_jd']),
      _jd((actualLiteral['window'] as Map?)?['start_jd']),
    );
    if (literalStartDelta != null && literalStartDelta > maxDeltaMinutes) {
      maxDeltaMinutes = literalStartDelta;
      maxDeltaLabel = '$date literally_visible.window.start_jd';
    }
    failures += _compareJd(
      date,
      'literally_visible.window.start_jd',
      _jd((expectedLiteral['window'] as Map?)?['start_jd']),
      _jd((actualLiteral['window'] as Map?)?['start_jd']),
    );
    final literalEndDelta = _jdDeltaMinutes(
      _jd((expectedLiteral['window'] as Map?)?['end_jd']),
      _jd((actualLiteral['window'] as Map?)?['end_jd']),
    );
    if (literalEndDelta != null && literalEndDelta > maxDeltaMinutes) {
      maxDeltaMinutes = literalEndDelta;
      maxDeltaLabel = '$date literally_visible.window.end_jd';
    }
    failures += _compareJd(
      date,
      'literally_visible.window.end_jd',
      _jd((expectedLiteral['window'] as Map?)?['end_jd']),
      _jd((actualLiteral['window'] as Map?)?['end_jd']),
    );

    final expectedHorizon =
        ev['horizon_events'] as Map<String, dynamic>? ?? const {};
    final actualHorizon =
        actual['horizon_events'] as Map<String, dynamic>? ?? const {};
    for (final field in const [
      'has_rise_or_set_through_eclipse',
      'grast_uday',
      'grast_ast',
    ]) {
      failures += _compareBool(
        date,
        'horizon_events.$field',
        expectedHorizon[field],
        actualHorizon[field],
      );
    }
    final expectedBoundary =
        ev['ritual_boundary'] as Map<String, dynamic>? ?? const {};
    final actualBoundary =
        actual['ritual_boundary'] as Map<String, dynamic>? ?? const {};
    failures += _compareBool(
      date,
      'ritual_boundary.is_chudamani_yoga',
      expectedBoundary['is_chudamani_yoga'],
      actualBoundary['is_chudamani_yoga'],
    );

    final expectedPunya = ev['punya_kaal'] as Map<String, dynamic>? ?? const {};
    final actualPunya =
        actual['punya_kaal'] as Map<String, dynamic>? ?? const {};
    failures += _compareBool(
      date,
      'punya_kaal.applicable',
      expectedPunya['applicable'],
      actualPunya['applicable'],
    );
    failures += _compareJd(
      date,
      'punya_kaal.start_jd',
      _jd(expectedPunya['start_jd']),
      _jd(actualPunya['start_jd']),
    );
    failures += _compareJd(
      date,
      'punya_kaal.end_jd',
      _jd(expectedPunya['end_jd']),
      _jd(actualPunya['end_jd']),
    );

    final expectedPost =
        ev['post_eclipse_ritual'] as Map<String, dynamic>? ?? const {};
    final actualPost =
        actual['post_eclipse_ritual'] as Map<String, dynamic>? ?? const {};
    for (final field in const [
      'applicable',
      'snana_required',
      'fresh_food_after_eclipse',
    ]) {
      failures += _compareBool(
        date,
        'post_eclipse_ritual.$field',
        expectedPost[field],
        actualPost[field],
      );
    }
    for (final field in const [
      'local_visible_end_jd',
      'astronomical_moksha_jd',
      'snana_homa_after_jd',
      'food_allowed_after_jd',
    ]) {
      final postDelta = _jdDeltaMinutes(
        _jd(expectedPost[field]),
        _jd(actualPost[field]),
      );
      if (postDelta != null && postDelta > maxDeltaMinutes) {
        maxDeltaMinutes = postDelta;
        maxDeltaLabel = '$date post_eclipse_ritual.$field';
      }
      failures += _compareJd(
        date,
        'post_eclipse_ritual.$field',
        _jd(expectedPost[field]),
        _jd(actualPost[field]),
      );
    }
  }

  if (failures > 0) {
    print('eclipse public field mismatches: $failures');
    exitCode = 1;
  } else {
    print('eclipse public fields within 5 minutes');
    print(
        'max_delta=${maxDeltaMinutes.toStringAsFixed(3)} minutes field=$maxDeltaLabel');
  }
}

double? _jd(Object? value) {
  if (value is num) return value.toDouble();
  return null;
}

double? _jdDeltaMinutes(double? expected, double? actual) {
  if (expected == null || actual == null) return null;
  return (actual - expected).abs() * 1440.0;
}

int _compareBool(String date, String field, Object? expected, Object? actual) {
  if (expected is! bool) return 0;
  if (actual == expected) return 0;
  print('$date $field expected=$expected actual=$actual');
  return 1;
}

int _compareJd(String date, String field, double? expected, double? actual) {
  if (expected == null) return 0;
  if (actual == null) {
    print('$date $field missing expected=$expected');
    return 1;
  }
  final minutes = ((actual - expected).abs() * 1440.0);
  if (minutes <= 5.0) return 0;
  print(
      '$date $field delta=${minutes.toStringAsFixed(2)}m expected=$expected actual=$actual');
  return 1;
}
