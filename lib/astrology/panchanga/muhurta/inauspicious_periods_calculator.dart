/// Port of `astrology/panchanga/muhurta/inauspicious_periods_calculator.py`.
library;

import '../../core/core.dart' show formatDateTime, formatDuration, formatTime;
import '../../core/enums.dart';
import '../../core/py_compat.dart';
import '../../core/py_tz.dart';
import 'inauspicious_periods_calculator_data.dart' as data;

/// `int(dt.timestamp())`.
int _ts(PyDateTime dt) => pyInt(dt.timestamp());

/// `d[key]`, raising KeyError for a missing key.
V _item<V>(Map<int, V> m, int key) {
  final v = m[key];
  if (v == null) {
    throw PyKeyError(key);
  }
  return v;
}

/// C `_PyTime_Round` with `_PyTime_ROUND_HALF_EVEN`.
double _roundHalfEven(double x) {
  var rounded = x.roundToDouble();
  if ((x - rounded).abs() == 0.5) {
    rounded = 2.0 * (x / 2.0).roundToDouble();
  }
  return rounded;
}

/// `datetime.datetime.fromtimestamp(unix, pytz.UTC)` as microseconds since
/// 0001-01-01 (CPython splits the float into seconds and microseconds,
/// rounding half to even).
int _fromTimestampUtcMicros(double d) {
  if (d.isNaN) {
    throw PyValueError('Invalid value NaN (not a number)');
  }
  var intpart = d.truncateToDouble();
  var floatpart = (d - intpart) * 1e6;
  floatpart = _roundHalfEven(floatpart);
  if (floatpart >= 1e6) {
    floatpart -= 1e6;
    intpart += 1.0;
  } else if (floatpart < 0) {
    floatpart += 1e6;
    intpart -= 1.0;
  }
  if (!(intpart >= -9223372036854775808.0 && intpart < 9223372036854775808.0)) {
    throw PyOverflowError('timestamp out of range for platform time_t');
  }
  final secs = intpart.toInt();
  // gmtime's proleptic Gregorian year (days from civil, Hinnant).
  final z = pyIntFloorDiv(secs, 86400) + 719468;
  final era = pyIntFloorDiv(z, 146097);
  final doe = z - era * 146097;
  final yoe = (doe - doe ~/ 1460 + doe ~/ 36524 - doe ~/ 146096) ~/ 365;
  final doy = doe - (365 * yoe + yoe ~/ 4 - yoe ~/ 100);
  final mp = (5 * doy + 2) ~/ 153;
  final year = yoe + era * 400 + (mp >= 10 ? 1 : 0);
  if (year - 1900 > 2147483647 || year - 1900 < -2147483648) {
    throw PyOSError(75, 'Value too large for defined data type');
  }
  if (year < 1 || year > 9999) {
    throw PyValueError('year $year is out of range');
  }
  return (secs + 62135596800) * 1000000 + floatpart.toInt();
}

/// Inauspicious Periods Calculator - Handles Rahu Kaal, Gulika, Yamaganda,
/// Varjyam, Amrita Kaal, Pradosha Kaal. Ported 1:1 from PHP panchang-core.
class InauspiciousPeriodsCalculator {
  static const int periodGhatis = data.periodGhatis;

  static const Map<int, Map<String, Object>> nakshatraAmritaVarjyamOffsets =
      data.nakshatraAmritaVarjyamOffsets;

  Map<String, Object?> calculateBadTimes(
    PyDateTime sunrise,
    PyDateTime sunset,
    int varaIdx,
  ) {
    final dayDur = _ts(sunset) - _ts(sunrise);
    final part = dayDur / 8.0;

    const rahuParts = {1: 2, 2: 7, 3: 5, 4: 6, 5: 4, 6: 3, 0: 8};
    const gulikaParts = {1: 6, 2: 5, 3: 4, 4: 3, 5: 2, 6: 1, 0: 7};
    const yamaParts = {1: 4, 2: 3, 3: 2, 4: 1, 5: 7, 6: 6, 0: 5};

    Map<String, Object?> buildT(int pIdx) {
      final s = _addFloatSeconds(sunrise, (pIdx - 1) * part);
      final e = _addFloatSeconds(s, part);

      String displayIso(PyDateTime dt) {
        var displayDt = sunrise.replace(
            hour: dt.hour, minute: dt.minute, second: dt.second);
        if (displayDt.compareTo(sunrise.addMicros(-60000000)) < 0) {
          displayDt = displayDt.addMicros(86400000000);
        }
        return formatDateTime(displayDt);
      }

      return {
        'start': formatTime(s),
        'end': formatTime(e),
        'duration_min': formatDuration(part / 60.0),
        'start_iso': displayIso(s),
        'end_iso': displayIso(e),
      };
    }

    return {
      'Rahu Kaal': buildT(_item(rahuParts, varaIdx)),
      'Gulika': buildT(_item(gulikaParts, varaIdx)),
      'Yamaganda': buildT(_item(yamaParts, varaIdx)),
    };
  }

  PyDateTime _addFloatSeconds(PyDateTime dt, double seconds) {
    final whole = pyFloor(seconds);
    final fraction = seconds - whole;
    return dt.addMicros(
      pyTimedeltaMicros(
        seconds: whole,
        microseconds: pyInt(fraction * 1000000),
      ),
    );
  }

  Map<String, Object?> calculateVarjyam(
    int nakIdx,
    double nakStartJd,
    double nakEndJd,
    String tz,
  ) {
    final windows = calculateNakshatraPeriodWindows(
      'varjyam',
      nakIdx,
      nakStartJd,
      nakEndJd,
      tz,
      nakStartJd,
      nakEndJd,
    );
    return windows.isNotEmpty ? windows[0] : {'is_available': false};
  }

  List<Map<String, Object?>> calculateNakshatraPeriodWindows(
    String typeStr,
    int nakIdx,
    double nakStartJd,
    double nakEndJd,
    String tz,
    double scopeStartJd,
    double scopeEndJd, {
    bool includePartial = true,
  }) {
    final idx = pyIntMod(pyIntMod(nakIdx, 27) + 27, 27);
    final config = _item(nakshatraAmritaVarjyamOffsets, idx);
    final offsets =
        config[typeStr == 'amrita_kaal' ? 'amrita' : 'varjyam']! as List<int>;

    final windows = <Map<String, Object?>>[];
    for (final off in offsets) {
      final w = _buildWindow(
        typeStr,
        idx,
        nakStartJd,
        nakEndJd,
        off,
        tz,
        scopeStartJd,
        scopeEndJd,
        includePartial,
      );
      if (w != null && w.isNotEmpty) {
        windows.add(w);
      }
    }
    return windows;
  }

  Map<String, Object?> calculatePradoshaKaal(
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int tithiNum,
  ) {
    final isTrayodashi = tithiNum == 13;
    final nightDurationSeconds = _ts(nextSunrise) - _ts(sunset);
    if (nightDurationSeconds <= 0) {
      throw PyValueError(
        'Next sunrise must be after sunset for Pradosha calculation.',
      );
    }

    final nightMuhurtaSeconds = nightDurationSeconds / 15.0;
    final duration = 3.0 * nightMuhurtaSeconds;
    final start = sunset;
    final end = _addFloatSeconds(sunset, duration);

    return {
      'name': 'Pradosha Kaal',
      'pradosha_start': formatTime(start),
      'pradosha_end': formatTime(end),
      'pradosha_start_iso': formatDateTime(start),
      'pradosha_end_iso': formatDateTime(end),
      'duration_seconds': duration,
      'duration_muhurtas': 3.0,
      'night_muhurta_seconds': nightMuhurtaSeconds,
      'night_duration_seconds': nightDurationSeconds,
      'calculation_basis': 'dynamic_ratrimana_3_muhurta_from_local_sunset',
      'is_auspicious': isTrayodashi,
    };
  }

  Map<String, Object?>? _buildWindow(
    String typeStr,
    int nakIdx,
    double nakStartJd,
    double nakEndJd,
    int offGhati,
    String tzStr,
    double scopeStartJd,
    double scopeEndJd,
    bool includePartial,
  ) {
    final endGhati = offGhati + periodGhatis;
    if (offGhati < 0 || endGhati > 60) {
      throw PyValueError(
        'Nakshatra period must lie within the 60 ghatis of its Nakshatra.',
      );
    }
    final nakDur = nakEndJd - nakStartJd;
    final perDur = nakDur * periodGhatis / 60.0;
    final winStart = nakStartJd + (nakDur * offGhati / 60.0);
    final winEnd =
        endGhati == 60 ? nakEndJd : nakStartJd + (nakDur * endGhati / 60.0);

    if (winStart >= scopeEndJd || winEnd <= scopeStartJd) {
      return null;
    }

    final visStart = includePartial ? pyMax(winStart, scopeStartJd) : winStart;
    final visEnd = includePartial ? pyMin(winEnd, scopeEndJd) : winEnd;

    if (!includePartial && (winStart < scopeStartJd || winEnd > scopeEndJd)) {
      return null;
    }
    if (visEnd <= visStart) {
      return null;
    }

    PyDateTime jdToDt(double jd) {
      final unix = (jd - 2440587.5) * 86400.0;
      final utc = _fromTimestampUtcMicros(unix);
      return PyTzZone(tzStr).fromUtcMicros(utc);
    }

    final prefix = typeStr == 'amrita_kaal' ? 'amrita_kaal' : 'varjyam';
    final sDt = jdToDt(winStart);
    final eDt = jdToDt(winEnd);

    final visSDt = jdToDt(visStart);
    final visEDt = jdToDt(visEnd);
    final nakSDt = jdToDt(nakStartJd);
    final nakEDt = jdToDt(nakEndJd);

    return {
      '${prefix}_start': formatTime(sDt),
      '${prefix}_end': formatTime(eDt),
      '${prefix}_start_iso': formatDateTime(sDt),
      '${prefix}_end_iso': formatDateTime(eDt),
      'type': typeStr,
      'duration_minutes': formatDuration(perDur * 1440.0),
      'duration_seconds_raw': perDur * 86400.0,
      'duration_ghati': periodGhatis,
      'offset_ghati': offGhati,
      'nakshatra_start_jd': nakStartJd,
      'nakshatra_end_jd': nakEndJd,
      'nakshatra_start_iso': formatDateTime(nakSDt),
      'nakshatra_end_iso': formatDateTime(nakEDt),
      'nakshatra_duration_seconds_raw': nakDur * 86400.0,
      'nakshatra_index': nakIdx,
      'nakshatra_name': Nakshatra.of(nakIdx).getName(),
      'window_start_jd': winStart,
      'window_end_jd': winEnd,
      'window_start_iso': formatDateTime(sDt),
      'window_end_iso': formatDateTime(eDt),
      'visible_start_jd': visStart,
      'visible_end_jd': visEnd,
      'visible_start_iso': formatDateTime(visSDt),
      'visible_end_iso': formatDateTime(visEDt),
      'is_partial_start': visStart > winStart,
      'is_partial_end': visEnd < winEnd,
      'is_auspicious': typeStr == 'amrita_kaal',
    };
  }
}
