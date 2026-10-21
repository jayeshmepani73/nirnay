/// Port of `astrology/panchanga/muhurta/daily_periods_calculator.py`.
library;

import '../../core/core.dart' show formatDateTime, formatDuration, formatTime;
import '../../core/enums.dart';
import '../../core/py_compat.dart';

/// `dt + datetime.timedelta(seconds=s)`.
PyDateTime _plus(PyDateTime dt, num s) =>
    dt.addMicros(pyTimedeltaMicros(seconds: s));

/// `dt - datetime.timedelta(seconds=s)`.
PyDateTime _minus(PyDateTime dt, num s) =>
    dt.addMicros(-pyTimedeltaMicros(seconds: s));

/// `int(dt.timestamp())`.
int _ts(PyDateTime dt) => pyInt(dt.timestamp());

/// Daily Periods Calculator - Handles Abhijit, Brahma, Dur, Nishita, Vijaya,
/// Godhuli, Sandhya, Prahara. Ported 1:1 from PHP panchang-core.
class DailyPeriodsCalculator {
  Map<String, Object?> calculateAbhijitMuhurta(
    PyDateTime sunrise,
    PyDateTime sunset,
  ) {
    final daySeconds = _ts(sunset) - _ts(sunrise);
    final muhurtaDuration = daySeconds / 15.0;

    final abhijitStart = _plus(sunrise, 7 * muhurtaDuration);
    final abhijitEnd = _plus(abhijitStart, muhurtaDuration);
    final daylightMidpoint = _plus(sunrise, daySeconds / 2.0);

    return {
      'source': 'Muhūrta Chintāmaṇi / Nārada Saṁhitā',
      'abhijit_start': formatTime(abhijitStart),
      'abhijit_end': formatTime(abhijitEnd),
      'daylight_midpoint': formatTime(daylightMidpoint),
      'muhurta_duration_minutes': formatDuration(muhurtaDuration / 60.0),
      'muhurta_number': '8th of 15 (Abhijit)',
      'abhijit_start_iso': formatDateTime(abhijitStart),
      'abhijit_end_iso': formatDateTime(abhijitEnd),
      'daylight_midpoint_iso': formatDateTime(daylightMidpoint),
    };
  }

  Map<String, Object?> calculateBrahmaMuhurta(
    PyDateTime previousSunset,
    PyDateTime sunrise,
  ) {
    const fixedMuhurtaSec = 48.0 * 60.0;
    final fixedStart = _minus(sunrise, pyInt(fixedMuhurtaSec * 2));
    final fixedEnd = _minus(sunrise, pyInt(fixedMuhurtaSec));

    final nightSeconds = _ts(sunrise) - _ts(previousSunset);
    if (nightSeconds <= 0) {
      throw PyValueError(
        'Previous sunset must be before sunrise for Brahma Muhurta.',
      );
    }

    final nightMuhurtaSec = nightSeconds / 15.0;
    final start = _minus(sunrise, 2.0 * nightMuhurtaSec);
    final end = _minus(sunrise, 1.0 * nightMuhurtaSec);

    return {
      'source': 'Night divided into 15 Muhurtas; Brahma Muhurta is the '
          'penultimate night Muhurta before sunrise',
      'calculation_convention': 'dynamic_night_muhurta',
      'calculation_convention_label': 'Dynamic night Muhurta convention',
      'previous_sunset_iso': formatDateTime(previousSunset),
      'sunrise_iso': formatDateTime(sunrise),
      'brahma_muhurta_start': formatTime(start),
      'brahma_muhurta_end': formatTime(end),
      'duration_minutes': nightMuhurtaSec / 60.0,
      'duration_seconds': nightMuhurtaSec,
      'night_duration_seconds': nightSeconds,
      'significance': 'Most auspicious time for meditation, study, and '
          'spiritual practices. Sattvik period filled with purity, calmness, '
          'and clarity.',
      'brahma_muhurta_start_iso': formatDateTime(start),
      'brahma_muhurta_end_iso': formatDateTime(end),
      'fixed_48_minute_convention': {
        'calculation_convention': 'fixed_48_minute_muhurta',
        'calculation_convention_label': 'Fixed 48-minute Muhurta convention',
        'brahma_muhurta_start': formatTime(fixedStart),
        'brahma_muhurta_end': formatTime(fixedEnd),
        'duration_minutes': 48,
        'duration_seconds': pyInt(fixedMuhurtaSec),
        'brahma_muhurta_start_iso': formatDateTime(fixedStart),
        'brahma_muhurta_end_iso': formatDateTime(fixedEnd),
      },
    };
  }

  List<Map<String, Object?>> calculateMuhurtaTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) {
    final rows = <Map<String, Object?>>[];
    final dayDur = (_ts(sunset) - _ts(sunrise)) / 15.0;
    final nightDur = (_ts(nextSunrise) - _ts(sunset)) / 15.0;

    final daySequence = Muhurta.getDaySequence();
    final nightSequence = Muhurta.getNightSequence();

    for (var i = 0; i < 15; i++) {
      final s = _plus(sunrise, i * dayDur);
      final muhurta = daySequence[i];
      rows.add(_buildRow(s, dayDur, {
        'period': 'Day',
        'muhurta_number': i + 1,
        'index': muhurta.value,
        'name': muhurta.getName(),
        'quality': muhurta.getBaseQuality(),
        'is_auspicious': muhurta.isBaseAuspicious(),
      }));
    }

    for (var i = 0; i < 15; i++) {
      final s = _plus(sunset, i * nightDur);
      final muhurta = nightSequence[i];
      rows.add(_buildRow(s, nightDur, {
        'period': 'Night',
        'muhurta_number': i + 1,
        'index': muhurta.value,
        'name': muhurta.getName(),
        'quality': muhurta.getBaseQuality(),
        'is_auspicious': muhurta.isBaseAuspicious(),
      }));
    }
    return rows;
  }

  List<Map<String, Object?>> calculateDurMuhurta(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) {
    final badIndexes = Muhurta.getWeekdayDurMuhurtaIndexes(varaIdx).toSet();
    final full = calculateMuhurtaTable(sunrise, sunset, nextSunrise);
    final dur = <Map<String, Object?>>[];
    for (final row in full) {
      if (badIndexes.contains(row['index'])) {
        row['is_auspicious'] = false;
        dur.add(row);
      }
    }
    return dur;
  }

  Map<String, Object?> calculateNishitaMuhurta(
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) {
    final nightDur = _ts(nextSunrise) - _ts(sunset);
    final muhurtaDur = nightDur / 15.0;
    final start = _plus(sunset, 7 * muhurtaDur);
    final end = _plus(start, muhurtaDur);
    final mid = _plus(start, muhurtaDur / 2.0);

    return {
      'source': '15-part night Muhurta model',
      'nishita_start': formatTime(start),
      'nishita_end': formatTime(end),
      'nishita_start_iso': formatDateTime(start),
      'nishita_end_iso': formatDateTime(end),
      'nishita_start_jd': _toJd(start),
      'nishita_end_jd': _toJd(end),
      'night_midpoint': formatTime(mid),
      'night_midpoint_iso': formatDateTime(mid),
      'muhurta_duration_minutes': formatDuration(muhurtaDur / 60.0),
      'muhurta_number': '8th of 15 (Nishita)',
    };
  }

  Map<String, Object?> calculateVijayaMuhurta(
    PyDateTime sunrise,
    PyDateTime sunset,
  ) {
    final dayDur = _ts(sunset) - _ts(sunrise);
    final muhurtaDur = dayDur / 15.0;
    final start = _plus(sunrise, 10 * muhurtaDur);
    final end = _plus(start, muhurtaDur);
    return {
      'source': '30 Muhurta day division',
      'vijaya_start': formatTime(start),
      'vijaya_end': formatTime(end),
      'vijaya_start_iso': formatDateTime(start),
      'vijaya_end_iso': formatDateTime(end),
      'muhurta_duration_minutes': formatDuration(muhurtaDur / 60.0),
      'muhurta_number': '11th of 15 (Vijaya)',
    };
  }

  Map<String, Object?> calculateGodhuliMuhurta(
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) {
    final nightDur = _ts(nextSunrise) - _ts(sunset);
    final dur = nightDur / 30.0;
    final start = sunset;
    final end = _plus(start, dur);
    return {
      'source': 'Observed Panchang convention; tradition-dependent',
      'godhuli_start': formatTime(start),
      'godhuli_end': formatTime(end),
      'godhuli_start_iso': formatDateTime(start),
      'godhuli_end_iso': formatDateTime(end),
      'duration_minutes': formatDuration(dur / 60.0),
    };
  }

  Map<String, Object?> calculateSandhya(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    PyDateTime solarNoon,
  ) {
    if (sunset.compareTo(sunrise) <= 0) {
      throw PyValueError(
        'Sunset must be after sunrise for Sandhya calculation.',
      );
    }
    if (nextSunrise.compareTo(sunset) <= 0) {
      throw PyValueError(
        'Next sunrise must be after sunset for Sandhya calculation.',
      );
    }

    const ghatiSeconds = 24.0 * 60.0;
    final nightSeconds = _ts(nextSunrise) - _ts(sunset);
    final dynamicNightGhatiSeconds = nightSeconds / 30.0;
    const sandhyaGhatikas = 3.0;
    final sandhyaDuration = sandhyaGhatikas * dynamicNightGhatiSeconds;
    const madhyahnaHalf = 1.5 * ghatiSeconds;

    Map<String, Object?> buildP(PyDateTime s, PyDateTime e) {
      final durationSeconds = _ts(e) - _ts(s);
      return {
        'start': formatTime(s),
        'end': formatTime(e),
        'start_iso': formatDateTime(s),
        'end_iso': formatDateTime(e),
        'duration_seconds': durationSeconds,
        'duration_human': formatDuration(durationSeconds / 60.0),
      };
    }

    return {
      'source': 'Published Panchang dynamic night-ghati Sandhya convention',
      'calculation_basis': 'dynamic_ratrimana_30_ghati_sandhya',
      'fixed_ghati_minutes': 24.0,
      'dynamic_night_ghati_seconds': dynamicNightGhatiSeconds,
      'sandhya_ghatikas': sandhyaGhatikas,
      'pratah_sandhya': buildP(
        _addFloatSeconds(sunrise, -sandhyaDuration),
        sunrise,
      ),
      'madhyahna_sandhya': buildP(
        _minus(solarNoon, madhyahnaHalf),
        _plus(solarNoon, madhyahnaHalf),
      ),
      'sayahna_sandhya': buildP(
        sunset,
        _addFloatSeconds(sunset, sandhyaDuration),
      ),
    };
  }

  List<Map<String, Object?>> calculateDaylightFivefoldDivision(
    PyDateTime sunrise,
    PyDateTime sunset,
  ) =>
      _buildFivefoldDivision(
        sunrise,
        sunset,
        'day',
        ['Pratah', 'Sangava', 'Madhyahna', 'Aparahna', 'Sayahna'],
      );

  List<Map<String, Object?>> calculateNighttimeFivefoldDivision(
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) =>
      _buildFivefoldDivision(
        sunset,
        nextSunrise,
        'night',
        ['Pradosha', 'Ratri', 'Nishitha', 'Usha', 'Arunodaya'],
        [3, 4, 1, 5, 2],
      );

  List<Map<String, Object?>> calculateTenKalaDivision(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) =>
      [
        ...calculateDaylightFivefoldDivision(sunrise, sunset),
        ...calculateNighttimeFivefoldDivision(sunset, nextSunrise),
      ];

  List<Map<String, Object?>> calculatePrahara(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
  ) {
    final dayDur = (_ts(sunset) - _ts(sunrise)) / 4.0;
    final nightDur = (_ts(nextSunrise) - _ts(sunset)) / 4.0;
    const dayNames = [
      'Morning Watch',
      'Forenoon Watch',
      'Midday Watch',
      'Afternoon Watch',
    ];
    const nightNames = [
      'Dusk Watch',
      'Midnight Watch',
      'Late Night Watch',
      'Dawn Watch',
    ];

    final praharas = <Map<String, Object?>>[];
    for (var i = 0; i < 4; i++) {
      final s = _plus(sunrise, i * dayDur);
      praharas.add(_buildRow(
        s,
        dayDur,
        {'period': 'Day', 'prahara_number': i + 1, 'name': dayNames[i]},
      ));
    }
    for (var i = 0; i < 4; i++) {
      final s = _plus(sunset, i * nightDur);
      praharas.add(_buildRow(
        s,
        nightDur,
        {'period': 'Night', 'prahara_number': i + 5, 'name': nightNames[i]},
      ));
    }
    return praharas;
  }

  List<Map<String, Object?>> _buildFivefoldDivision(
    PyDateTime start,
    PyDateTime end,
    String period,
    List<String> names, [
    List<int>? muhurtaParts,
  ]) {
    final totalSeconds = _ts(end) - _ts(start);
    final parts = muhurtaParts ?? List<int>.filled(names.length, 1);
    if (parts.length != names.length) {
      throw PyValueError('Muhurta part count must match fivefold names.');
    }
    final unitDuration =
        totalSeconds / parts.fold<int>(0, (a, b) => a + b).toDouble();
    final rows = <Map<String, Object?>>[];
    var offset = 0.0;
    for (var index = 0; index < names.length; index++) {
      final name = names[index];
      final duration = unitDuration * parts[index];
      final divisionStart = _addFloatSeconds(start, offset);
      rows.add(_buildRow(divisionStart, duration, {
        'period': period == 'day' ? 'Day' : 'Night',
        'period_key': period,
        'name': name,
        'name_key': name,
        'division_number': index + 1,
      }));
      offset += duration;
    }
    return rows;
  }

  Map<String, Object?> _buildRow(
    PyDateTime start,
    double duration,
    Map<String, Object?> payload,
  ) {
    final end = _addFloatSeconds(start, duration);
    return {
      ...payload,
      'start': formatTime(start),
      'end': formatTime(end),
      'start_iso': formatDateTime(start),
      'end_iso': formatDateTime(end),
      'duration_seconds': (duration - pyRound(duration)).abs() < 1e-9
          ? pyRound(duration)
          : duration,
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

  double _toJd(PyDateTime dt) {
    final u = dt.isAware ? dt.toUtc() : dt;
    var year = u.year;
    var month = u.month;
    final day = u.day;
    final hour = u.hour +
        u.minute / 60.0 +
        u.second / 3600.0 +
        u.microsecond / 3600000000.0;
    if (month <= 2) {
      year -= 1;
      month += 12;
    }
    final a = pyIntFloorDiv(year, 100);
    final b = 2 - a + pyIntFloorDiv(a, 4);
    return pyInt(365.25 * (year + 4716)) +
        pyInt(30.6001 * (month + 1)) +
        day +
        b -
        1524.5 +
        hour / 24.0;
  }
}
