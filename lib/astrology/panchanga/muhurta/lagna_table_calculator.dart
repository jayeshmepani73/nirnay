/// Port of `astrology/panchanga/muhurta/lagna_table_calculator.py`.
///
/// The Python class takes the JME module; the port calls `jme_compat`
/// directly, as the other ported services do.
library;

import '../../astronomy/jme_compat.dart' as jme;
import '../../core/core.dart' show formatDateTime, formatTime, normalize;
import '../../core/enums.dart';
import '../../core/py_compat.dart';
import '../../core/py_tz.dart';

/// Lagna Table Calculator - Handles ascendant sign transitions.
/// Ported 1:1 from PHP panchang-core.
class LagnaTableCalculator {
  Map<String, Object?> calculateLagna(
    PyDateTime current,
    double ayanamsaDeg,
    double lat,
    double lon,
  ) {
    final jd = _toJd(current);
    final (_, ascmc) = jme.houses(jd, lat, lon);
    final nirayana = normalize(ascmc[0] - ayanamsaDeg);
    final signIdx = pyIntMod(pyInt(pyFloorDiv(nirayana, 30)), 12);
    return {
      'lagna_longitude_nirayana': nirayana,
      'lagna_longitude_sayana': normalize(ascmc[0]),
      'sign_index': signIdx,
      'sign_name': Rasi.of(signIdx).getName(),
      'degree_in_sign': pyMod(nirayana, 30),
      'ayanamsa_applied': ayanamsaDeg,
    };
  }

  List<Map<String, Object?>> calculateLagnaTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    double ayanamsaDeg,
    double lat,
    double lon,
  ) {
    final jdStart = _toJd(sunrise);
    final jdSunset = _toJd(sunset);
    final jdEnd = _toJd(nextSunrise);
    final tz = sunrise;
    const epsilon = 1.0 / 86400.0;
    var activeSign = _getSignIdx(jdStart, lat, lon, ayanamsaDeg);
    var currJd =
        _findPrevTransition(jdStart, activeSign, lat, lon, ayanamsaDeg);
    final lagnas = <Map<String, Object?>>[];
    for (var i = 0; i < 16; i++) {
      if (currJd >= jdEnd) {
        break;
      }
      final (nextJd, nextSign) = _findNextTransition(
        currJd + epsilon,
        activeSign,
        lat,
        lon,
        ayanamsaDeg,
      );
      if (nextJd > jdStart && currJd < jdEnd) {
        final vsJd = pyMax(currJd, jdStart);
        final veJd = pyMin(nextJd, jdEnd);

        (String, String) fmtJd(double jd) {
          final dt = _jdToDatetime(jd, tz);
          return (formatTime(dt), formatDateTime(dt));
        }

        final (sT, sIso) = fmtJd(currJd);
        final (eT, eIso) = fmtJd(nextJd);
        final (vsT, vsIso) = fmtJd(vsJd);
        final (veT, veIso) = fmtJd(veJd);
        lagnas.add({
          'lagna_number': activeSign + 1,
          'sign_name': Rasi.of(activeSign).getName(),
          'sign_index': activeSign,
          'start': sT,
          'start_iso': sIso,
          'start_jd': currJd,
          'end': eT,
          'end_iso': eIso,
          'end_jd': nextJd,
          'visible_start': vsT,
          'visible_start_iso': vsIso,
          'visible_start_jd': vsJd,
          'visible_end': veT,
          'visible_end_iso': veIso,
          'visible_end_jd': veJd,
          'is_partial_start': currJd < jdStart,
          'is_partial_end': nextJd > jdEnd,
          'duration_minutes': (nextJd - currJd) * 1440.0,
          'visible_duration_minutes': (veJd - vsJd) * 1440.0,
          'is_day_lagna': vsJd < jdSunset,
        });
      }
      currJd = nextJd;
      activeSign = nextSign;
    }
    return lagnas;
  }

  double _toJd(PyDateTime dt) {
    final u = dt.astimezoneUtc();
    return jme.julday(
      u.year,
      u.month,
      u.day,
      u.hour + u.minute / 60.0 + u.second / 3600.0,
    );
  }

  /// `datetime.fromtimestamp(floor(ts), pytz.UTC).astimezone(tz) +
  /// timedelta(microseconds=...)`, where `tz` is the tzinfo of [tzOf].
  PyDateTime _jdToDatetime(double jd, PyDateTime tzOf) {
    final unixTimestamp = (jd - 2440587.5) * 86400.0;
    if (unixTimestamp.isNaN) {
      throw PyValueError('cannot convert float NaN to integer');
    }
    if (unixTimestamp.isInfinite) {
      throw PyOverflowError('cannot convert float infinity to integer');
    }
    final seconds = unixTimestamp.floorToDouble();
    final microseconds = pyInt((unixTimestamp - seconds) * 1000000);
    final utc = pyFromTimestampUtcMicros(seconds);
    final PyDateTime local;
    if (!tzOf.isAware) {
      local = PyDateTime.fromOrdinalMicros(utc, 0, 'UTC').astimezoneLocal();
    } else if (tzOf.pytzZone != null) {
      local = PyTzZone(tzOf.pytzZone!).fromUtcMicros(utc);
    } else {
      local = PyDateTime.fromOrdinalMicros(utc, 0, 'UTC')
          .withOffset(tzOf.utcOffsetMicros!, tzOf.tzName);
    }
    return local.addMicros(pyTimedeltaMicros(microseconds: microseconds));
  }

  double _getAsc(double jd, double lat, double lon, double ayan) =>
      normalize(jme.houses(jd, lat, lon).$2[0] - ayan);

  int _getSignIdx(double jd, double lat, double lon, double ayan) =>
      pyIntMod(pyInt(pyFloorDiv(_getAsc(jd, lat, lon, ayan), 30)), 12);

  double _findPrevTransition(
    double jd,
    int currSign,
    double lat,
    double lon,
    double ayan,
  ) {
    const step = 120.0 / 86400.0;
    var high = jd;
    var low = jd - step;
    for (var i = 0; i < 720; i++) {
      if (_getSignIdx(low, lat, lon, ayan) != currSign) {
        return _refine(low, high, currSign, lat, lon, ayan);
      }
      high = low;
      low = low - step;
    }
    return jd;
  }

  (double, int) _findNextTransition(
    double jd,
    int currSign,
    double lat,
    double lon,
    double ayan,
  ) {
    const step = 120.0 / 86400.0;
    var low = jd;
    var high = jd + step;
    for (var i = 0; i < 720; i++) {
      final nextSign = _getSignIdx(high, lat, lon, ayan);
      if (nextSign != currSign) {
        return (_refine(low, high, nextSign, lat, lon, ayan), nextSign);
      }
      low = high;
      high = high + step;
    }
    return (jd + 0.1, currSign);
  }

  double _refine(
    double low,
    double high,
    int targetSign,
    double lat,
    double lon,
    double ayan,
  ) {
    final targetAngle = targetSign * 30.0;
    var lo = low;
    var hi = high;
    for (var i = 0; i < 70; i++) {
      final mid = (lo + hi) / 2.0;
      if (normalize(_getAsc(mid, lat, lon, ayan) - targetAngle) < 180.0) {
        hi = mid;
      } else {
        lo = mid;
      }
    }
    return hi;
  }
}
