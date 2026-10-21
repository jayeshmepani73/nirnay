/// Port of `astrology/panchanga/muhurta/hora_calculator.py`.
library;

import '../../core/core.dart' show formatDateTime, formatDuration, formatTime;
import '../../core/enums.dart';
import '../../core/py_compat.dart';

/// `int(dt.timestamp())`.
int _ts(PyDateTime dt) => pyInt(dt.timestamp());

/// `int(round(d)) if abs(d - round(d)) < 1e-9 else d`.
num _wholeOr(double d) => (d - pyRound(d)).abs() < 1e-9 ? pyRound(d) : d;

/// `min(11, x)` on ints.
int _min11(int x) => x < 11 ? x : 11;

/// Hora Calculator - Handles planetary hour divisions.
/// Ported 1:1 from PHP panchang-core.
class HoraCalculator {
  Map<String, Object?> calculateHora(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    PyDateTime current,
    int varaIdx,
  ) {
    final seq = Hora.getSequence(Vara.of(varaIdx));
    final isDay =
        sunrise.compareTo(current) <= 0 && current.compareTo(sunset) < 0;

    double horaDur;
    int horaIdx;
    int baseOff;
    if (isDay) {
      final durTotal = _ts(sunset) - _ts(sunrise);
      final elapsed = _ts(current) - _ts(sunrise);
      horaDur = durTotal / 12.0;
      horaIdx = _min11(pyInt(pyFloorDiv(elapsed.toDouble(), horaDur)));
      baseOff = 0;
    } else {
      final durTotal = _ts(nextSunrise) - _ts(sunset);
      final elapsed = _ts(current) - _ts(sunset);
      horaDur = durTotal / 12.0;
      horaIdx = _min11(pyInt(pyFloorDiv(elapsed.toDouble(), horaDur)));
      baseOff = 12;
    }

    final currentHora = seq[pyIntMod(baseOff + horaIdx, 24)];

    return {
      'hora_number': baseOff + horaIdx + 1,
      'is_day_hora': isDay,
      'ruler': currentHora.getName(),
      'hora_duration_seconds': _wholeOr(horaDur),
      'hora_duration_minutes': formatDuration(horaDur / 60.0),
    };
  }

  List<Map<String, Object?>> calculateHoraTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) {
    final seq = Hora.getSequence(Vara.of(varaIdx));
    final dayDur = (_ts(sunset) - _ts(sunrise)) / 12.0;
    final nightDur = (_ts(nextSunrise) - _ts(sunset)) / 12.0;

    final rows = <Map<String, Object?>>[];
    for (var i = 0; i < 24; i++) {
      final isDay = i < 12;
      final dur = isDay ? dayDur : nightDur;
      final start = isDay
          ? sunrise.addMicros(pyTimedeltaMicros(seconds: i * dayDur))
          : sunset.addMicros(pyTimedeltaMicros(seconds: (i - 12) * nightDur));
      rows.add(_buildRow(start, dur, {
        'hora_number': i + 1,
        'is_day_hora': isDay,
        'ruler': seq[i].getName(),
      }));
    }
    return rows;
  }

  Map<String, Object?> _buildRow(
    PyDateTime start,
    double duration,
    Map<String, Object?> payload,
  ) {
    final end = start.addMicros(pyTimedeltaMicros(seconds: duration));
    return {
      ...payload,
      'start': formatTime(start),
      'end': formatTime(end),
      'start_iso': formatDateTime(start),
      'end_iso': formatDateTime(end),
      'duration_seconds': _wholeOr(duration),
    };
  }
}
