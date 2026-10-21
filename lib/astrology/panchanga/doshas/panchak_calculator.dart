/// Port of `astrology/panchanga/doshas/panchak_calculator.py`.
library;

import '../../astronomy/interval_tracker.dart';
import '../../core/py_compat.dart';

/// Panchak Calculator - Handles moon longitude range detection.
/// Ported 1:1 from PHP panchang-core.
class PanchakCalculator {
  PanchakCalculator(this.intervalTracker);

  final IntervalTracker intervalTracker;

  static const Map<int, String> weekdayTypes = {
    0: 'Roga Panchaka',
    1: 'Raja Panchaka',
    2: 'Agni Panchaka',
    5: 'Chora Panchaka',
    6: 'Mrityu Panchaka',
  };

  Map<String, Object?> calculatePanchak(
    double jdStart,
    double jdEnd,
    String tz,
  ) {
    final windows = intervalTracker.collectMoonLongitudeRangeWindows(
      jdStart,
      jdEnd,
      300,
      360,
      tz,
    );

    for (final window in windows) {
      for (final key in const ['start', 'end']) {
        final value = window[key];
        if (value is String && value.contains('T')) {
          window[key] = pyFromIsoformat(value).strftime('%d/%m/%Y %I:%M:%S %p');
        }
      }
      window['range'] = 'Dhanishta Pada 3 through Revati';
      window['range_key'] = 'dhanishta_pada_3_to_revati';
      final weekdayIndex =
          _weekdayIndexFromJd(pyFloatOf(pyMapGet(window, 'start_jd')), tz);
      window['start_weekday'] =
          _localizedWeekdayFromJd(pyFloatOf(pyMapGet(window, 'start_jd')), tz);
      window['current_running_weekday'] = _localizedWeekdayFromJd(
        pyFloatOf(pyMapGet(window, 'visible_start_jd')),
        tz,
      );
      window['weekday_type_key'] =
          weekdayTypes[weekdayIndex] ?? 'Shubha Panchaka';
      window['weekday_type'] = window['weekday_type_key']!;
      window['classification_lock'] = 'entry_weekday';
    }

    return {
      'rule_system': 'moon_dhanishta_pada_3_to_revati',
      'weekday_type_rule_system': 'panchak_start_weekday_type_table',
      'is_complete_system': true,
      'moon_longitude_start': 300,
      'moon_longitude_end': 360,
      'is_present': windows.isNotEmpty,
      'window_count': windows.length,
      'current_weekday_type':
          windows.isNotEmpty ? windows[0]['weekday_type'] : null,
      'current_weekday_type_key':
          windows.isNotEmpty ? windows[0]['weekday_type_key'] : null,
      'windows': windows,
    };
  }

  int _weekdayIndexFromJd(double jd, String tz) {
    final dt = intervalTracker.sunService.jdToDatetimePublic(jd, tz);
    return pyIntMod(dt.weekday() + 1, 7);
  }

  String _localizedWeekdayFromJd(double jd, String tz) =>
      intervalTracker.sunService.jdToDatetimePublic(jd, tz).strftime('%A');
}
