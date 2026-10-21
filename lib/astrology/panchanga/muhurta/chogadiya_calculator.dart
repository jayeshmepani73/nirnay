/// Port of `astrology/panchanga/muhurta/chogadiya_calculator.py`.
library;

import '../../core/core.dart' show formatDateTime, formatDuration;
import '../../core/enums.dart';
import '../../core/py_compat.dart';

/// Chogadiya Calculator - Handles 1/8th day divisions.
/// Ported 1:1 from PHP panchang-core.
class ChogadiyaCalculator {
  Map<String, Object?> calculateChogadiya(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    PyDateTime current,
    int varaIdx,
  ) {
    final vara = Vara.of(varaIdx);
    final isDay =
        sunrise.compareTo(current) <= 0 && current.compareTo(sunset) < 0;

    int durationTotal;
    int elapsed;
    String mode;
    if (isDay) {
      durationTotal = pyInt(sunset.timestamp()) - pyInt(sunrise.timestamp());
      elapsed = pyInt(current.timestamp()) - pyInt(sunrise.timestamp());
      mode = 'Day';
    } else {
      durationTotal =
          pyInt(nextSunrise.timestamp()) - pyInt(sunset.timestamp());
      elapsed = pyInt(current.timestamp()) - pyInt(sunset.timestamp());
      mode = 'Night';
    }

    final divDuration = durationTotal / 8.0;
    var divIdx = pyInt(pyFloorDiv(elapsed.toDouble(), divDuration));
    if (divIdx >= 8) {
      divIdx = 7;
    } else if (divIdx < 0) {
      divIdx = 0;
    }

    final pattern = isDay
        ? Choghadiya.getDaySequence(vara)
        : Choghadiya.getNightSequence(vara);
    final choghadiya = pattern[divIdx];

    return {
      'mode': mode,
      'division': divIdx + 1,
      'name': choghadiya.name_,
      'is_auspicious': choghadiya.isAuspicious(),
      'division_duration_minutes': formatDuration(divDuration / 60.0),
    };
  }

  List<Map<String, Object?>> calculateChogadiyaTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) {
    final vara = Vara.of(varaIdx);
    final rows = <Map<String, Object?>>[];
    final dayDuration =
        (pyInt(sunset.timestamp()) - pyInt(sunrise.timestamp())) / 8.0;
    final nightDuration =
        (pyInt(nextSunrise.timestamp()) - pyInt(sunset.timestamp())) / 8.0;
    final dayPattern = Choghadiya.getDaySequence(vara);
    final nightPattern = Choghadiya.getNightSequence(vara);

    for (var i = 0; i < 8; i++) {
      final start = _addFloatSeconds(sunrise, i * dayDuration);
      final choghadiya = dayPattern[i];
      rows.add(_buildTimedRow(start, dayDuration, {
        'mode': 'Day',
        'division': i + 1,
        'name': choghadiya.name_,
        'is_auspicious': choghadiya.isAuspicious(),
      }));
    }

    for (var i = 0; i < 8; i++) {
      final start = _addFloatSeconds(sunset, i * nightDuration);
      final choghadiya = nightPattern[i];
      rows.add(_buildTimedRow(start, nightDuration, {
        'mode': 'Night',
        'division': i + 1,
        'name': choghadiya.name_,
        'is_auspicious': choghadiya.isAuspicious(),
      }));
    }

    return rows;
  }

  PyDateTime _addFloatSeconds(PyDateTime dt, double seconds) {
    final whole = pyInt(seconds);
    final fraction = seconds - whole;
    return dt.addMicros(
      pyTimedeltaMicros(
        seconds: whole,
        microseconds: pyInt(fraction * 1000000),
      ),
    );
  }

  Map<String, Object?> _buildTimedRow(
    PyDateTime start,
    double duration,
    Map<String, Object?> payload,
  ) {
    final end = _addFloatSeconds(start, duration);
    return {
      ...payload,
      'start': start.strftime('%I:%M:%S %p'),
      'end': end.strftime('%I:%M:%S %p'),
      'start_iso': formatDateTime(start),
      'end_iso': formatDateTime(end),
      'duration_seconds': duration,
    };
  }
}
