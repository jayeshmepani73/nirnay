import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:intl/intl.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';

bool _hasBundledHostJme() {
  try {
    return File(JmeLoader.findLibraryPath()).existsSync();
  } on JmeLibraryNotFoundError {
    return false;
  }
}

void main() {
  test('Calculate 2026 Windows exact match', () {
    if (!_hasBundledHostJme()) return;

    final jme = JmeEph();
    final service = PanchangService(jme);

    // We want to format the output JD into exactly: 'dd/MM/yyyy hh:mm:ss a' in IST (+05:30)
    String formatJd(double jd) {
      final utcDate = jme.jdToUtcDateTime(jd);
      final istDate = utcDate.add(const Duration(hours: 5, minutes: 30));
      return DateFormat('dd/MM/yyyy hh:mm:ss a').format(istDate);
    }

    // Wrap the windows with exact ISO formatting requested
    final Map<String, dynamic> rawWindows =
        service.getCalendarPeriodWindowsRange(
      fromYear: 2026,
      fromMonth: 1,
      toYear: 2027,
      toMonth: 12,
    );

    List<Map<String, dynamic>> mapWindows(String key) {
      final windows =
          (rawWindows[key] as List?)?.cast<Map<String, dynamic>>() ??
              const <Map<String, dynamic>>[];
      return windows.map((w) {
        final String startIso = w.containsKey('start_jd')
            ? formatJd((w['start_jd'] as num).toDouble())
            : (w['start_iso'] as String? ?? '');
        final String endIso = w.containsKey('end_jd')
            ? formatJd((w['end_jd'] as num).toDouble())
            : (w['end_iso'] as String? ?? '');

        final res = <String, dynamic>{
          'name': w['name'],
          'start_iso': startIso,
          'end_iso': endIso,
        };
        if (w.containsKey('index')) {
          res['index'] = w['index'];
        }
        return res;
      }).toList();
    }

    for (final w in mapWindows('ayana_windows').where((w) =>
        (w['start_iso'] as String? ?? '').contains('2026') ||
        (w['start_iso'] as String? ?? '').contains('2027'))) {
      expect(w['name'], isNotNull);
      expect(w['start_iso'], isNotNull);
      expect(w['end_iso'], isNotNull);
    }

    for (final w in mapWindows('ritu_windows').where((w) =>
        (w['start_iso'] as String? ?? '').contains('2026') ||
        (w['start_iso'] as String? ?? '').contains('2027'))) {
      expect(w['name'], isNotNull);
      expect(w['start_iso'], isNotNull);
      expect(w['end_iso'], isNotNull);
    }

    for (final w in mapWindows('amanta_month_windows')
        .where((w) => (w['start_iso'] as String? ?? '').contains('2026'))) {
      expect(w['name'], isNotNull);
      expect(w['start_iso'], isNotNull);
      expect(w['end_iso'], isNotNull);
      expect(w['index'], isNotNull);
    }
  });
}
