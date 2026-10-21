/// Port of `astrology/panchanga/muhurta/panchaka_rahita_table_calculator.py`.
///
/// Interval maps carry Python values. `tz` is a zone name, a [PyTzZone], a
/// fixed `(offset microseconds, name)` record (as `get_tzinfo` gives), or null for system local time.
library;

import '../../astronomy/service.dart' show pyIntOf;
import '../../core/core.dart' show formatDateTime, formatTime;
import '../../core/enums.dart';
import '../../core/py_compat.dart';
import '../../core/py_tz.dart';
import 'panchaka_rahita_table_calculator_data.dart' as data;

/// `dict.get(key, default)`.
Object? _get(Map<String, Object?> m, String key, [Object? dflt]) =>
    m.containsKey(key) ? m[key] : dflt;

class PanchakaRahitaTableCalculator {
  static const Map<int, Map<String, Object>> panchakaDefs = data.panchakaDefs;

  List<Map<String, Object?>> calculatePanchakaRahitaTable(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
    List<Map<String, Object?>> lagnaTable,
    List<Map<String, Object?>> tithiIntervals,
    List<Map<String, Object?>> nakshatraIntervals,
    Object? tz,
  ) {
    final jdSunrise = _datetimeToJd(sunrise);
    final jdSunset = _datetimeToJd(sunset);
    final jdNextSunrise = _datetimeToJd(nextSunrise);

    if (jdNextSunrise <= jdSunrise) {
      return [];
    }

    final varaNum = pyIntMod(varaIdx, 7) + 1; // 1=Sun... 7=Sat

    // 1. Collect all boundary points in [jd_sunrise, jd_next_sunrise]
    final boundaryMap = <int, double>{};

    void addPoint(double jd) {
      if (jdSunrise <= jd && jd <= jdNextSunrise) {
        final key = pyRound(jd * 86400.0);
        boundaryMap[key] = jd;
      }
    }

    addPoint(jdSunrise);
    addPoint(jdNextSunrise);

    double lagnaStart(Map<String, Object?> l) =>
        pyFloatOf(_get(l, 'visible_start_jd', _get(l, 'start_jd', 0.0)));
    double lagnaEnd(Map<String, Object?> l) =>
        pyFloatOf(_get(l, 'visible_end_jd', _get(l, 'end_jd', 0.0)));
    double start(Map<String, Object?> m) => pyFloatOf(_get(m, 'start_jd', 0.0));
    double end(Map<String, Object?> m) => pyFloatOf(_get(m, 'end_jd', 0.0));

    for (final lagna in lagnaTable) {
      final s = lagnaStart(lagna);
      final e = lagnaEnd(lagna);
      addPoint(s);
      addPoint(e);
    }

    for (final tithi in tithiIntervals) {
      final s = start(tithi);
      final e = end(tithi);
      addPoint(s);
      addPoint(e);
    }

    for (final nak in nakshatraIntervals) {
      final s = start(nak);
      final e = end(nak);
      addPoint(s);
      addPoint(e);
    }

    final sortedJds = boundaryMap.values.toList()..sort();
    if (sortedJds.isEmpty) {
      return [];
    }

    // Merge boundary points within 5 seconds
    final mergedJds = [sortedJds[0]];
    for (var i = 1; i < sortedJds.length; i++) {
      final curr = sortedJds[i];
      final prev = mergedJds.last;
      if ((curr - prev) * 86400.0 > 5.0) {
        mergedJds.add(curr);
      }
    }

    if ((jdNextSunrise - mergedJds.last) * 86400.0 <= 5.0) {
      mergedJds[mergedJds.length - 1] = jdNextSunrise;
    } else {
      mergedJds.add(jdNextSunrise);
    }

    final table = <Map<String, Object?>>[];
    for (var i = 0; i < mergedJds.length - 1; i++) {
      final sJd = mergedJds[i];
      final eJd = mergedJds[i + 1];
      final midJd = (sJd + eJd) / 2.0;

      // Find active Lagna
      Map<String, Object?>? activeLagna;
      for (final lagna in lagnaTable) {
        final lS = lagnaStart(lagna);
        final lE = lagnaEnd(lagna);
        if (lS <= midJd && midJd <= lE) {
          activeLagna = lagna;
          break;
        }
      }
      if (activeLagna == null && lagnaTable.isNotEmpty) {
        activeLagna = lagnaTable[0];
      }

      // Find active Tithi
      Map<String, Object?>? activeTithi;
      for (final tithi in tithiIntervals) {
        final tS = start(tithi);
        final tE = end(tithi);
        if (tS <= midJd && midJd <= tE) {
          activeTithi = tithi;
          break;
        }
      }

      // Find active Nakshatra
      Map<String, Object?>? activeNak;
      for (final nak in nakshatraIntervals) {
        final nS = start(nak);
        final nE = end(nak);
        if (nS <= midJd && midJd <= nE) {
          activeNak = nak;
          break;
        }
      }

      final tithiNum =
          pyTruthy(activeTithi) ? pyIntOf(_get(activeTithi!, 'index', 1)!) : 1;
      final nakIdx =
          pyTruthy(activeNak) ? pyIntOf(_get(activeNak!, 'index', 0)!) : 0;
      final nakNum = nakIdx + 1; // 1..27
      final lagnaNum = pyTruthy(activeLagna)
          ? pyIntOf(_get(activeLagna!, 'lagna_number', 1)!)
          : 1;

      final totalSum = tithiNum + varaNum + nakNum + lagnaNum;
      final remainder = pyIntMod(totalSum, 9);
      final defn = panchakaDefs[remainder] ?? panchakaDefs[0]!;
      final hasDosha = defn['has_dosha']! as bool;
      final isAuspicious = !hasDosha;

      final startDt = _jdToDatetime(sJd, tz);
      final endDt = _jdToDatetime(eJd, tz);

      final quality = isAuspicious ? 'Auspicious' : 'Inauspicious';
      final nature = quality.toLowerCase();

      table.add({
        'name': defn['name'],
        'panchaka_name': defn['name'],
        'short_name': defn['short_name'],
        'english_name': defn['english'],
        'type': nature,
        'nature': nature,
        'quality': quality,
        'severity': defn['severity'],
        'has_dosha': hasDosha,
        'is_auspicious': isAuspicious,
        'start': formatTime(startDt),
        'end': formatTime(endDt),
        'start_time': formatTime(startDt),
        'end_time': formatTime(endDt),
        'start_iso': formatDateTime(startDt),
        'end_iso': formatDateTime(endDt),
        'start_jd': sJd,
        'end_jd': eJd,
        'duration_minutes': (eJd - sJd) * 1440.0,
        'is_day_period': midJd < jdSunset,
        'period': midJd < jdSunset ? 'Day' : 'Night',
        'tithi': tithiNum,
        'tithi_name':
            pyTruthy(activeTithi) ? _get(activeTithi!, 'name', '') : '',
        'nakshatra': nakNum,
        'nakshatra_name':
            pyTruthy(activeNak) ? _get(activeNak!, 'name', '') : '',
        'lagna': lagnaNum,
        'lagna_name':
            pyTruthy(activeLagna) ? _get(activeLagna!, 'sign_name', '') : '',
        'vara': varaNum,
        'vara_name': Vara.of(pyIntMod(varaIdx, 7)).getName(),
        'sum': totalSum,
        'remainder': remainder,
      });
    }

    return table;
  }

  double _datetimeToJd(PyDateTime dt) {
    final dtUtc = dt.isAware ? dt.astimezoneUtc() : dt;
    final ts = dtUtc.timestamp();
    return ts / 86400.0 + 2440587.5;
  }

  PyDateTime _jdToDatetime(double jd, Object? tz) {
    final ts = (jd - 2440587.5) * 86400.0;
    if (ts.isNaN) {
      throw PyValueError('cannot convert float NaN to integer');
    }
    if (ts.isInfinite) {
      throw PyOverflowError('cannot convert float infinity to integer');
    }
    var sec = ts.floorToDouble();
    var usec = pyRound((ts - sec) * 1000000);
    if (usec >= 1000000) {
      sec += 1;
      usec -= 1000000;
    }
    final dt = PyDateTime.fromOrdinalMicros(
      pyFromTimestampUtcMicros(sec),
      0,
      'UTC',
      'UTC',
    ).replace(microsecond: usec);
    final zone = tz is String ? PyTzZone(tz) : tz;
    if (zone == null) {
      return dt.astimezoneLocal();
    }
    if (zone is PyTzZone) {
      return zone.fromUtcMicros(dt.utcMicros);
    }
    final (offset, name) = zone as (int, String);
    return dt.withOffset(offset, name);
  }
}
