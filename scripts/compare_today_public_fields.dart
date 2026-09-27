import 'dart:convert';
import 'dart:io';

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

const _defaultCoreRoot =
    '/home/shreesoftech/projects/test1/astro_packages/user-ffi-wrappers/panchang-core';
const _lat = 23.2472446;
const _lon = 69.668339;

void main(List<String> args) {
  final coreRoot = Platform.environment['PANCHANG_CORE_ROOT'] ??
      (args.isNotEmpty ? args.first : _defaultCoreRoot);
  final corePath = '$coreRoot/scripts/output/amanta/en/today.json';
  final core =
      jsonDecode(File(corePath).readAsStringSync()) as Map<String, dynamic>;
  final today = core['today'] as Map<String, dynamic>;
  final expected = today['details'] as Map<String, dynamic>;
  final date = DateTime.parse(today['date'] as String);

  final service = PanchangService(JmeEph()..configureEngine('MOSHIER'));
  final actual = service.getTodayPanchang(
    latitude: _lat,
    longitude: _lon,
    time: DateTime(date.year, date.month, date.day, 12),
  );
  final actualMonth = service.getMonthCalendar(
    year: date.year,
    month: date.month,
    latitude: _lat,
    longitude: _lon,
  )['${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}'] as Map<String, dynamic>;
  final dayKey = '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
  final actualDay = actualMonth[dayKey] as Map<String, dynamic>;

  var failures = 0;
  failures += _compareMapFields(
    'hindu_calendar',
    expected['Hindu_Calendar'] as Map<String, dynamic>,
    actualDay['hindu_calendar'] as Map<String, dynamic>,
    const [
      'Nirayana_Ayana',
      'Nirayana_Ritu',
      'Nirayana_Ayana_Key',
      'Nirayana_Ritu_Key',
      'Sayana_Ayana',
      'Sayana_Ritu',
      'Sayana_Ayana_Key',
      'Sayana_Ritu_Key',
      'Ayana_System',
      'Ritu_System',
      'Sayana_Ayana_System',
      'Sayana_Ritu_System',
      'Month_Amanta',
      'Month_Purnimanta',
      'Is_Adhika',
      'Is_Kshaya',
      'Amanta_Index',
      'Purnimanta_Index',
      'Calendar_Type',
    ],
  );

  final details = actual['classical_karmakala_details'] as Map<String, dynamic>;
  failures += _compareDivision(
    'Daylight_Fivefold_Division',
    expected['Daylight_Fivefold_Division'] as List,
    details['daylight_fivefold_division'] as List,
  );
  failures += _compareDivision(
    'Nighttime_Fivefold_Division',
    expected['Nighttime_Fivefold_Division'] as List,
    details['nighttime_fivefold_division'] as List,
  );
  failures += _compareDivision(
    'DayNight_Tenfold_Kala_Division',
    expected['DayNight_Tenfold_Kala_Division'] as List,
    details['day_night_tenfold_kala_division'] as List,
  );

  if (failures > 0) {
    stderr.writeln(
        'today public field comparison failed: $failures mismatch(es)');
    exitCode = 1;
    return;
  }

  print('today ayana/ritu and fivefold/tenfold fields match panchang-core');
}

int _compareMapFields(
  String label,
  Map<String, dynamic> expected,
  Map<String, dynamic> actual,
  List<String> fields,
) {
  var failures = 0;
  for (final field in fields) {
    if (expected[field] != actual[field]) {
      stderr.writeln(
        '$label.$field expected=${expected[field]} actual=${actual[field]}',
      );
      failures++;
    }
  }
  return failures;
}

int _compareDivision(
    String label, List<dynamic> expected, List<dynamic> actual) {
  var failures = 0;
  if (expected.length != actual.length) {
    stderr.writeln(
        '$label length expected=${expected.length} actual=${actual.length}');
    return 1;
  }
  for (var i = 0; i < expected.length; i++) {
    final e = expected[i] as Map<String, dynamic>;
    final a = actual[i] as Map<String, dynamic>;
    failures += _compareMapFields(label, e, a, const [
      'period',
      'period_key',
      'name',
      'name_key',
      'division_number',
      'muhurta_start',
      'muhurta_end',
      'muhurta_count',
    ]);
    failures += _compareFormattedTime(
      '$label[$i].start_iso',
      e['start_iso'],
      a['start_iso'],
    );
    failures += _compareFormattedTime(
      '$label[$i].end_iso',
      e['end_iso'],
      a['end_iso'],
    );
    failures += _compareSeconds(
      '$label[$i].duration_seconds',
      e['duration_seconds'],
      a['duration_seconds'],
    );
  }
  return failures;
}

int _compareFormattedTime(String label, Object? expected, Object? actual) {
  final e = _parseCoreDateTime(expected?.toString());
  final a = _parseCoreDateTime(actual?.toString());
  if (e == null || a == null) {
    if (expected != actual) {
      stderr.writeln('$label expected=$expected actual=$actual');
      return 1;
    }
    return 0;
  }
  final delta = e.difference(a).inMilliseconds.abs();
  if (delta > 1000) {
    stderr.writeln('$label expected=$expected actual=$actual');
    return 1;
  }
  return 0;
}

DateTime? _parseCoreDateTime(String? value) {
  if (value == null || value.isEmpty) return null;
  final match = RegExp(
    r'^(\d{2})/(\d{2})/(\d{4}) (\d{2}):(\d{2}):(\d{2}) (AM|PM)$',
  ).firstMatch(value);
  if (match == null) return null;

  var hour = int.parse(match.group(4)!);
  final meridiem = match.group(7)!;
  if (meridiem == 'PM' && hour != 12) hour += 12;
  if (meridiem == 'AM' && hour == 12) hour = 0;
  return DateTime(
    int.parse(match.group(3)!),
    int.parse(match.group(2)!),
    int.parse(match.group(1)!),
    hour,
    int.parse(match.group(5)!),
    int.parse(match.group(6)!),
  );
}

int _compareSeconds(String label, Object? expected, Object? actual) {
  final e = (expected as num?)?.toDouble();
  final a = (actual as num?)?.toDouble();
  if (e == null || a == null) {
    if (e != a) {
      stderr.writeln('$label expected=$expected actual=$actual');
      return 1;
    }
    return 0;
  }
  if ((e - a).abs() > 1.0) {
    stderr.writeln('$label expected=$e actual=$a');
    return 1;
  }
  return 0;
}
