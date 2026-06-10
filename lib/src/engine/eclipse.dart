import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:intl/intl.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class EclipseService {
  EclipseService(this.jme);

  static const double _nirnayLunarMinimumMagnitude = 1.0 / 16.0;
  static const double _nirnaySolarMinimumMagnitude = 1.0 / 12.0;

  static final DateFormat _dateKeyFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy hh:mm:ss a');

  static bool _timezonesInitialized = false;

  final JmeEph jme;

  /// Search for solar eclipses in a year range.
  List<Map<String, dynamic>> findSolarEclipses(
    int startYear,
    int endYear, {
    required double latitude,
    required double longitude,
    String timezone = 'Asia/Kolkata',
  }) {
    return _findEclipses(
      startYear: startYear,
      endYear: endYear,
      finder: (cursor, tret, error) => jme.bindings.jme_sol_eclipse_when_glob(
        cursor,
        JME_CALC_HIGH_PRECISION,
        0,
        tret,
        0,
        error,
      ),
      builder: (tret, retFlag) => _buildSolarEvent(
        tret,
        retFlag,
        latitude,
        longitude,
        timezone,
      ),
    );
  }

  /// Search for lunar eclipses in a year range.
  List<Map<String, dynamic>> findLunarEclipses(
    int startYear,
    int endYear, {
    required double latitude,
    required double longitude,
    String timezone = 'Asia/Kolkata',
  }) {
    return _findEclipses(
      startYear: startYear,
      endYear: endYear,
      finder: (cursor, tret, error) => jme.bindings.jme_lun_eclipse_when(
        cursor,
        JME_CALC_HIGH_PRECISION,
        0,
        tret,
        0,
        error,
      ),
      builder: (tret, retFlag) => _buildLunarEvent(
        tret,
        retFlag,
        latitude,
        longitude,
        timezone,
      ),
    );
  }

  List<Map<String, dynamic>> _findEclipses({
    required int startYear,
    required int endYear,
    required int Function(
      double cursor,
      Pointer<Double> tret,
      Pointer<Char> error,
    ) finder,
    required Map<String, dynamic> Function(
      Pointer<Double> tret,
      int retFlag,
    ) builder,
  }) {
    final startJd =
        jme.bindings.jme_julian_day(startYear, 1, 1, 0.0, JME_CALENDAR_GREGORIAN);
    final endJd = jme.bindings
        .jme_julian_day(endYear + 1, 1, 1, 0.0, JME_CALENDAR_GREGORIAN);

    final events = <Map<String, dynamic>>[];
    final seen = <String>{};
    var cursor = startJd - 1e-6;
    var iteration = 0;

    while (cursor < endJd && iteration < 2000) {
      iteration++;
      final tret = calloc<Double>(10);
      final error = calloc<Char>(256);

      try {
        final retFlag = finder(cursor, tret, error);
        final jd = tret[0];

        if (retFlag <= 0 || jd <= cursor) {
          cursor += 1.0;
          continue;
        }

        if (jd >= endJd) {
          break;
        }

        final event = builder(tret, retFlag);
        final hash = '${event['series']}:${jd.toStringAsFixed(6)}';
        if (seen.add(hash)) {
          events.add(event);
        }

        cursor = jd + 0.01;
      } finally {
        calloc.free(error);
        calloc.free(tret);
      }
    }

    events.sort((a, b) => (a['jd'] as double).compareTo(b['jd'] as double));
    return events;
  }

  Map<String, dynamic> _buildSolarEvent(
    Pointer<Double> globalTret,
    int retFlag,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final geopos = _newGeoPos(latitude, longitude);
    final localTret = calloc<Double>(10);
    final localAttr = calloc<Double>(20);
    final howAttr = calloc<Double>(40);
    final error = calloc<Char>(256);

    try {
      final jdMax = globalTret[0];
      final retLoc = jme.bindings.jme_sol_eclipse_when_loc(
        jdMax - 1.0,
        JME_CALC_HIGH_PRECISION,
        geopos,
        localTret,
        localAttr,
        0,
        error,
      );

      final sameEvent = retLoc > 0 &&
          localTret[0] > 0 &&
          (localTret[0] - jdMax).abs() < 0.5;
      final localMaximumJd = sameEvent ? localTret[0] : jdMax;

      final retHow = jme.bindings.jme_sol_eclipse_how(
        localMaximumJd,
        JME_CALC_HIGH_PRECISION,
        geopos,
        howAttr,
        error,
      );

      final visibilityStartJd = sameEvent && localTret[2] > 0 ? localTret[2] : 0.0;
      final visibilityEndJd = sameEvent && localTret[3] > 0 ? localTret[3] : 0.0;
      final hasVisibleWindow =
          visibilityStartJd > 0 && visibilityEndJd > visibilityStartJd;
      final diskMagnitude = [
        if (howAttr[0].isFinite) howAttr[0],
        if (localAttr[0].isFinite) localAttr[0],
      ].fold<double>(0.0, (maxValue, value) => value > maxValue ? value : maxValue);

      final astroVisible = sameEvent && localAttr[8].round() == JME_ECLIPSE_VISIBLE;
      final isVisible = sameEvent &&
          astroVisible &&
          diskMagnitude > 0.0 &&
          hasVisibleWindow &&
          diskMagnitude >= _nirnaySolarMinimumMagnitude;

      final localMaximum = _jdToLocalDateTime(localMaximumJd, timezone);

      return {
        'series': 'solar',
        'type': 'Solar',
        'eclipse_type': _solarTypeFromCode(retFlag),
        'local_eclipse_type': sameEvent ? _solarTypeFromCode(retLoc) : null,
        'date': _dateKeyFormat.format(localMaximum),
        'date_iso': DateFormat('yyyy-MM-dd').format(localMaximum),
        'datetime': _dateTimeFormat.format(localMaximum),
        'jd': localMaximumJd,
        'retflag': retFlag,
        'magnitudes': {
          'eclipse': howAttr[0],
          'local_eclipse': localAttr[0],
          'ritual_minimum': _nirnaySolarMinimumMagnitude,
          'meets_ritual_minimum': diskMagnitude >= _nirnaySolarMinimumMagnitude,
        },
        'visibility': {
          'visible': isVisible,
          'astronomical_visible': astroVisible,
          'retflag': retHow,
          'window': _formatVisibilityWindow(
            isVisible ? visibilityStartJd : null,
            isVisible ? visibilityEndJd : null,
            timezone,
          ),
        },
        'sutak': _buildSutak(
          startJd: isVisible ? visibilityStartJd : null,
          endJd: isVisible ? visibilityEndJd : null,
          preHours: 12.0,
          timezone: timezone,
          isVisible: isVisible,
        ),
      };
    } finally {
      calloc.free(error);
      calloc.free(howAttr);
      calloc.free(localAttr);
      calloc.free(localTret);
      calloc.free(geopos);
    }
  }

  Map<String, dynamic> _buildLunarEvent(
    Pointer<Double> globalTret,
    int retFlag,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final geopos = _newGeoPos(latitude, longitude);
    final localTret = calloc<Double>(10);
    final localAttr = calloc<Double>(20);
    final howAttr = calloc<Double>(40);
    final error = calloc<Char>(256);

    try {
      final jdMax = globalTret[0];
      final retHow = jme.bindings.jme_lun_eclipse_how(
        jdMax,
        JME_CALC_HIGH_PRECISION,
        geopos,
        howAttr,
        error,
      );
      final retLoc = jme.bindings.jme_lun_eclipse_when_loc(
        jdMax - 1.0,
        JME_CALC_HIGH_PRECISION,
        geopos,
        localTret,
        localAttr,
        0,
        error,
      );

      final sameEvent = retLoc > 0 &&
          localTret[0] > 0 &&
          (localTret[0] - jdMax).abs() < 0.5;
      final partialBegin = sameEvent && localTret[4] > 0 ? localTret[4] : 0.0;
      final partialEnd = sameEvent && localTret[5] > 0 ? localTret[5] : 0.0;
      final totalBegin = sameEvent && localTret[6] > 0 ? localTret[6] : 0.0;
      final totalEnd = sameEvent && localTret[7] > 0 ? localTret[7] : 0.0;
      final visibleStart = sameEvent && localTret[8] > 0 ? localTret[8] : 0.0;
      final visibleEnd = sameEvent && localTret[9] > 0 ? localTret[9] : 0.0;

      final hasLocalPartialWindow = partialBegin > 0 && partialEnd > partialBegin;
      final hasLocalTotalWindow = totalBegin > 0 && totalEnd > totalBegin;
      final astroVisible =
          (sameEvent && localAttr[8].round() == JME_ECLIPSE_VISIBLE) ||
              hasLocalPartialWindow ||
              hasLocalTotalWindow;
      final meetsRitualMagnitude =
          howAttr[0] >= _nirnayLunarMinimumMagnitude;

      final ritualVisibleStart = _maxJd(visibleStart, partialBegin) ?? partialBegin;
      final ritualVisibleEnd = _minJd(visibleEnd, partialEnd) ?? partialEnd;
      final hasRitualWindow = ritualVisibleStart > 0 &&
          ritualVisibleEnd > ritualVisibleStart;

      final isVisible = sameEvent &&
          astroVisible &&
          hasRitualWindow &&
          meetsRitualMagnitude;

      final localType = hasLocalTotalWindow
          ? 'Total'
          : hasLocalPartialWindow
              ? 'Partial'
              : sameEvent && visibleStart > 0 && visibleEnd > visibleStart
                  ? 'Penumbral'
                  : null;

      final localMaximum = _jdToLocalDateTime(jdMax, timezone);

      return {
        'series': 'lunar',
        'type': 'Lunar',
        'eclipse_type': _lunarTypeFromCode(retFlag),
        'local_eclipse_type': localType,
        'date': _dateKeyFormat.format(localMaximum),
        'date_iso': DateFormat('yyyy-MM-dd').format(localMaximum),
        'datetime': _dateTimeFormat.format(localMaximum),
        'jd': jdMax,
        'retflag': retFlag,
        'magnitudes': {
          'umbral': howAttr[0],
          'penumbral': howAttr[1],
          'ritual_minimum': _nirnayLunarMinimumMagnitude,
          'meets_ritual_minimum': meetsRitualMagnitude,
        },
        'visibility': {
          'visible': isVisible,
          'astronomical_visible': astroVisible,
          'retflag': retHow,
          'window': _formatVisibilityWindow(
            isVisible ? ritualVisibleStart : null,
            isVisible ? ritualVisibleEnd : null,
            timezone,
          ),
        },
        'sutak': _buildSutak(
          startJd: isVisible ? ritualVisibleStart : null,
          endJd: isVisible ? ritualVisibleEnd : null,
          preHours: 9.0,
          timezone: timezone,
          isVisible: isVisible,
        ),
      };
    } finally {
      calloc.free(error);
      calloc.free(howAttr);
      calloc.free(localAttr);
      calloc.free(localTret);
      calloc.free(geopos);
    }
  }

  Pointer<Double> _newGeoPos(double latitude, double longitude,
      [double elevation = 0.0]) {
    final geopos = calloc<Double>(3);
    geopos[0] = longitude;
    geopos[1] = latitude;
    geopos[2] = elevation;
    return geopos;
  }

  Map<String, dynamic> _formatVisibilityWindow(
    double? startJd,
    double? endJd,
    String timezone,
  ) {
    return {
      'start_jd': startJd,
      'start':
          startJd != null ? _dateTimeFormat.format(_jdToLocalDateTime(startJd, timezone)) : null,
      'end_jd': endJd,
      'end':
          endJd != null ? _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone)) : null,
    };
  }

  Map<String, dynamic> _buildSutak({
    required double? startJd,
    required double? endJd,
    required double preHours,
    required String timezone,
    required bool isVisible,
  }) {
    if (!isVisible || startJd == null || endJd == null || endJd <= startJd) {
      return {
        'applicable': false,
        'start_jd': null,
        'end_jd': null,
        'start': null,
        'end': null,
        'relaxed_start_jd': null,
        'relaxed_end_jd': null,
        'relaxed_start': null,
        'relaxed_end': null,
        'duration_hours': 0.0,
      };
    }

    final sutakStartJd = startJd - (preHours / 24.0);
    final relaxedStartJd = startJd - (3.0 / 24.0);

    return {
      'applicable': true,
      'start_jd': sutakStartJd,
      'end_jd': endJd,
      'start': _dateTimeFormat.format(_jdToLocalDateTime(sutakStartJd, timezone)),
      'end': _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone)),
      'relaxed_start_jd': relaxedStartJd,
      'relaxed_end_jd': endJd,
      'relaxed_start':
          _dateTimeFormat.format(_jdToLocalDateTime(relaxedStartJd, timezone)),
      'relaxed_end': _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone)),
      'duration_hours': preHours,
    };
  }

  DateTime _jdToLocalDateTime(double jd, String timezone) {
    if (!_timezonesInitialized) {
      tz_data.initializeTimeZones();
      _timezonesInitialized = true;
    }

    final utc = jme.jdToUtcDateTime(jd);
    final location = _resolveLocation(timezone);
    return tz.TZDateTime.from(utc, location);
  }

  tz.Location _resolveLocation(String timezone) {
    try {
      return tz.getLocation(timezone);
    } catch (_) {
      return tz.UTC;
    }
  }

  double? _maxJd(double? a, double? b) {
    if (a == null || a <= 0) return b != null && b > 0 ? b : null;
    if (b == null || b <= 0) return a;
    return a > b ? a : b;
  }

  double? _minJd(double? a, double? b) {
    if (a == null || a <= 0) return b != null && b > 0 ? b : null;
    if (b == null || b <= 0) return a;
    return a < b ? a : b;
  }

  String _solarTypeFromCode(int code) {
    switch (code) {
      case JME_ECLIPSE_SOLAR_TOTAL:
        return 'Total';
      case JME_ECLIPSE_SOLAR_ANNULAR:
        return 'Annular';
      case JME_ECLIPSE_SOLAR_HYBRID:
        return 'Hybrid';
      default:
        return 'Partial';
    }
  }

  String _lunarTypeFromCode(int code) {
    switch (code) {
      case JME_ECLIPSE_LUNAR_TOTAL:
        return 'Total';
      case JME_ECLIPSE_LUNAR_PARTIAL:
        return 'Partial';
      default:
        return 'Penumbral';
    }
  }
}
