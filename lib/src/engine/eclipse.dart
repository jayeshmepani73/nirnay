import 'dart:ffi';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:intl/intl.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class EclipseService {
  EclipseService(this.jme) : sunService = SunService(jme);

  static const double _nirnayLunarMinimumMagnitude = 1.0 / 16.0;
  static const double _nirnaySolarMinimumMagnitude = 1.0 / 12.0;
  static const double _minimumRitualVisibleDurationJd = 12.0 / 1440.0;

  static final DateFormat _dateKeyFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateIsoFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy hh:mm:ss a');

  static bool _timezonesInitialized = false;

  final JmeEph jme;
  final SunService sunService;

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
      builder: (tret, retFlag) =>
          _buildSolarEvent(tret, retFlag, latitude, longitude, timezone),
    );
  }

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
      builder: (tret, retFlag) =>
          _buildLunarEvent(tret, retFlag, latitude, longitude, timezone),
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
    required Map<String, dynamic>? Function(
      Pointer<Double> tret,
      int retFlag,
    ) builder,
  }) {
    final startJd = jme.bindings
        .jme_julian_day(startYear, 1, 1, 0.0, JME_CALENDAR_GREGORIAN);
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
        if (event == null) {
          cursor = jd + 0.01;
          continue;
        }

        final hash =
            '${event['type']}:${(event['jd'] as double).toStringAsFixed(6)}'
                .toLowerCase();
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

  Map<String, dynamic>? _buildLunarEvent(
    Pointer<Double> globalTret,
    int retFlag,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final geo = _newGeoPos(latitude, longitude);
    final error = calloc<Char>(256);
    final attr = calloc<Double>(40);
    final localTret = calloc<Double>(10);
    final localAttr = calloc<Double>(20);

    try {
      final jdMax = globalTret[0];
      final retHow = jme.bindings.jme_lun_eclipse_how(
        jdMax,
        JME_CALC_HIGH_PRECISION,
        geo,
        attr,
        error,
      );
      final retLoc = jme.bindings.jme_lun_eclipse_when_loc(
        jdMax - 1.0,
        JME_CALC_HIGH_PRECISION,
        geo,
        localTret,
        localAttr,
        0,
        error,
      );

      final contactsFromSameEvent =
          retLoc > 0 && localTret[0] > 0 && (localTret[0] - jdMax).abs() < 0.5;

      final globalContacts = <String, double?>{
        'penumbral_begin_jd': globalTret[2] > 0 ? globalTret[2] : null,
        'partial_begin_jd': globalTret[4] > 0 ? globalTret[4] : null,
        'total_begin_jd': globalTret[6] > 0 ? globalTret[6] : null,
        'maximum_jd': jdMax,
        'total_end_jd': globalTret[7] > 0 ? globalTret[7] : null,
        'partial_end_jd': globalTret[5] > 0 ? globalTret[5] : null,
        'penumbral_end_jd': globalTret[3] > 0 ? globalTret[3] : null,
      };

      final localContacts = <String, double?>{
        'penumbral_begin_jd':
            contactsFromSameEvent && localTret[2] > 0 ? localTret[2] : null,
        'partial_begin_jd':
            contactsFromSameEvent && localTret[4] > 0 ? localTret[4] : null,
        'total_begin_jd':
            contactsFromSameEvent && localTret[6] > 0 ? localTret[6] : null,
        'total_end_jd':
            contactsFromSameEvent && localTret[7] > 0 ? localTret[7] : null,
        'partial_end_jd':
            contactsFromSameEvent && localTret[5] > 0 ? localTret[5] : null,
        'penumbral_end_jd':
            contactsFromSameEvent && localTret[3] > 0 ? localTret[3] : null,
      };

      final visibilityStartJd =
          retLoc > 0 && localTret[8] > 0 ? localTret[8] : null;
      final visibilityEndJd =
          retLoc > 0 && localTret[9] > 0 ? localTret[9] : null;

      final hasLocalPartialWindow = localContacts['partial_begin_jd'] != null &&
          localContacts['partial_end_jd'] != null &&
          localContacts['partial_end_jd']! > localContacts['partial_begin_jd']!;
      final hasLocalTotalWindow = localContacts['total_begin_jd'] != null &&
          localContacts['total_end_jd'] != null &&
          localContacts['total_end_jd']! > localContacts['total_begin_jd']!;

      final globalType = _lunarTypeFromCode(retFlag);
      String? localType;
      if (hasLocalTotalWindow) {
        localType = 'Total';
      } else if (hasLocalPartialWindow) {
        localType = 'Partial';
      } else if (contactsFromSameEvent &&
          visibilityStartJd != null &&
          visibilityEndJd != null) {
        localType = 'Penumbral';
      }

      final localMaximum = _jdToLocalDateTime(jdMax, timezone);

      final hasRitualPhase = hasLocalPartialWindow || hasLocalTotalWindow;
      final hasNativeVisibilityWindow = visibilityStartJd != null &&
          visibilityEndJd != null &&
          visibilityEndJd > visibilityStartJd;
      final hasLocalContacts = hasNativeVisibilityWindow || hasRitualPhase;
      final astroVisible =
          localAttr[8].round() == JME_ECLIPSE_VISIBLE || hasRitualPhase;
      final meetsRitualMagnitude = attr[0] >= _nirnayLunarMinimumMagnitude;

      var ritualVisibleStartJd =
          _maxJd(visibilityStartJd, localContacts['partial_begin_jd']);
      var ritualVisibleEndJd =
          _minJd(visibilityEndJd, localContacts['partial_end_jd']);
      if (ritualVisibleStartJd == null ||
          ritualVisibleEndJd == null ||
          ritualVisibleEndJd <= ritualVisibleStartJd) {
        ritualVisibleStartJd = localContacts['partial_begin_jd'];
        ritualVisibleEndJd = localContacts['partial_end_jd'];
      }

      final visibleDuration =
          ritualVisibleStartJd != null && ritualVisibleEndJd != null
              ? ritualVisibleEndJd - ritualVisibleStartJd
              : 0.0;
      final meetsDurationThreshold =
          visibleDuration > _minimumRitualVisibleDurationJd;

      final isPenumbralOnly = (retHow & _lunarPenumbralFlag()) != 0 &&
          (retHow & JME_ECLIPSE_LUNAR_PARTIAL) == 0 &&
          (retHow & JME_ECLIPSE_LUNAR_TOTAL) == 0;

      final isVisible = contactsFromSameEvent &&
          astroVisible &&
          hasRitualPhase &&
          hasLocalContacts &&
          meetsRitualMagnitude &&
          meetsDurationThreshold &&
          !isPenumbralOnly;

      final ritualBoundary = _buildRitualBoundaryPayload(
        'Lunar',
        ritualVisibleStartJd,
        ritualVisibleEndJd,
        latitude,
        longitude,
        timezone,
        isVisible,
      );

      return {
        'type': 'Lunar',
        'eclipse_type': globalType,
        'global_eclipse_type': globalType,
        'local_eclipse_type': localType,
        'date': _dateKeyFormat.format(localMaximum),
        'date_iso': _dateIsoFormat.format(localMaximum),
        'datetime': _dateTimeFormat.format(localMaximum),
        'jd': jdMax,
        'magnitudes': {
          'umbral': attr[0],
          'penumbral': attr[1],
          'ritual_minimum': _nirnayLunarMinimumMagnitude,
          'meets_ritual_minimum': meetsRitualMagnitude,
        },
        'contacts': _formatContactTimes(globalContacts, timezone),
        'durations': {
          'penumbral_seconds': _durationSeconds(
            globalContacts['penumbral_begin_jd'],
            globalContacts['penumbral_end_jd'],
          ),
          'partial_seconds': _durationSeconds(
            globalContacts['partial_begin_jd'],
            globalContacts['partial_end_jd'],
          ),
          'total_seconds': _durationSeconds(
            globalContacts['total_begin_jd'],
            globalContacts['total_end_jd'],
          ),
        },
        'visibility': {
          'visible': isVisible,
          'astronomical_visible': astroVisible,
          'unaided_eye_ritual_visible': isVisible,
          'telescope_only': astroVisible && !isVisible,
          'meets_ritual_magnitude': meetsRitualMagnitude,
          'ritual_magnitude_minimum': _nirnayLunarMinimumMagnitude,
          'local_eclipse_type': localType,
          'retflag': retHow,
          'window': _formatVisibilityWindow(
            isVisible ? ritualVisibleStartJd : null,
            isVisible ? ritualVisibleEndJd : null,
            timezone,
          ),
          'penumbral_window': _formatVisibilityWindow(
            isVisible ? visibilityStartJd : null,
            isVisible ? visibilityEndJd : null,
            timezone,
          ),
        },
        'sutak': _buildSutak(
          startJd: ritualVisibleStartJd,
          endJd: ritualVisibleEndJd,
          praharsBefore: 3,
          latitude: latitude,
          longitude: longitude,
          timezone: timezone,
          isVisible: isVisible,
        ),
        'ritual_boundary': ritualBoundary,
        'post_eclipse_ritual': _buildPostEclipseRitualPayload(
            ritualVisibleEndJd, timezone, isVisible),
        'retflag': retFlag,
      };
    } finally {
      calloc.free(localAttr);
      calloc.free(localTret);
      calloc.free(attr);
      calloc.free(error);
      calloc.free(geo);
    }
  }

  Map<String, dynamic>? _buildSolarEvent(
    Pointer<Double> globalTret,
    int retFlag,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final geo = _newGeoPos(latitude, longitude);
    final error = calloc<Char>(256);
    final attr = calloc<Double>(40);
    final localTret = calloc<Double>(10);
    final localAttr = calloc<Double>(20);

    try {
      final jdMax = globalTret[0];
      final retLoc = jme.bindings.jme_sol_eclipse_when_loc(
        jdMax - 1.0,
        JME_CALC_HIGH_PRECISION,
        geo,
        localTret,
        localAttr,
        0,
        error,
      );
      final contactsFromSameEvent =
          retLoc > 0 && localTret[0] > 0 && (localTret[0] - jdMax).abs() < 0.5;
      final localMaximumJd = contactsFromSameEvent ? localTret[0] : jdMax;
      final retHow = jme.bindings.jme_sol_eclipse_how(
        localMaximumJd,
        JME_CALC_HIGH_PRECISION,
        geo,
        attr,
        error,
      );

      final globalType = _solarTypeFromCode(retFlag);
      final localType =
          contactsFromSameEvent ? _solarTypeFromCode(retLoc) : null;

      final globalContacts = <String, double?>{
        'first_contact_jd': globalTret[2] > 0 ? globalTret[2] : null,
        'second_contact_jd': globalTret[4] > 0 ? globalTret[4] : null,
        'maximum_jd': jdMax,
        'third_contact_jd': globalTret[5] > 0 ? globalTret[5] : null,
        'fourth_contact_jd': globalTret[3] > 0 ? globalTret[3] : null,
        'sunrise_jd': null,
        'sunset_jd': null,
      };
      final localContacts = <String, double?>{
        'first_contact_jd':
            contactsFromSameEvent && localTret[2] > 0 ? localTret[2] : null,
        'second_contact_jd':
            contactsFromSameEvent && localTret[4] > 0 ? localTret[4] : null,
        'maximum_jd': contactsFromSameEvent ? localMaximumJd : null,
        'third_contact_jd':
            contactsFromSameEvent && localTret[5] > 0 ? localTret[5] : null,
        'fourth_contact_jd':
            contactsFromSameEvent && localTret[3] > 0 ? localTret[3] : null,
        'sunrise_jd': null,
        'sunset_jd': null,
      };

      final localMaximum = _jdToLocalDateTime(localMaximumJd, timezone);

      final astroVisible = localAttr[8].round() == JME_ECLIPSE_VISIBLE;
      final diskMagnitude = math.max(attr[0], localAttr[0]);
      final hasVisibleDiskMagnitude = diskMagnitude > 0.0;
      final meetsRitualMagnitude =
          diskMagnitude >= _nirnaySolarMinimumMagnitude;
      final visibilityWindowStartJd =
          localContacts['first_contact_jd'] ?? localContacts['sunrise_jd'];
      final visibilityWindowEndJd =
          localContacts['fourth_contact_jd'] ?? localContacts['sunset_jd'];
      final hasVisibleWindow = visibilityWindowStartJd != null &&
          visibilityWindowEndJd != null &&
          visibilityWindowEndJd > visibilityWindowStartJd;

      final visibleDuration = hasVisibleWindow
          ? visibilityWindowEndJd - visibilityWindowStartJd
          : 0.0;
      final meetsDurationThreshold =
          visibleDuration > _minimumRitualVisibleDurationJd;

      final isVisible = contactsFromSameEvent &&
          astroVisible &&
          hasVisibleDiskMagnitude &&
          hasVisibleWindow &&
          meetsRitualMagnitude &&
          meetsDurationThreshold;

      final sep = attr[2];
      final sunR = attr[3] / 7200.0;
      final moonR = attr[4] / 7200.0;
      final obscuration = _calculateSolarObscuration(sep, sunR, moonR);

      final ritualBoundary = _buildRitualBoundaryPayload(
        'Solar',
        visibilityWindowStartJd,
        visibilityWindowEndJd,
        latitude,
        longitude,
        timezone,
        isVisible,
      );

      return {
        'type': 'Solar',
        'eclipse_type': globalType,
        'global_eclipse_type': globalType,
        'local_eclipse_type': localType,
        'date': _dateKeyFormat.format(localMaximum),
        'date_iso': _dateIsoFormat.format(localMaximum),
        'datetime': _dateTimeFormat.format(localMaximum),
        'jd': localMaximumJd,
        'magnitudes': {
          'eclipse': attr[0],
          'local_eclipse': localAttr[0],
          'obscuration': obscuration,
          'ritual_minimum': _nirnaySolarMinimumMagnitude,
          'meets_ritual_minimum': meetsRitualMagnitude,
        },
        'contacts': _formatContactTimes(localContacts, timezone),
        'global_contacts': _formatContactTimes(globalContacts, timezone),
        'durations': {
          'partial_seconds':
              _durationSeconds(visibilityWindowStartJd, visibilityWindowEndJd),
          'total_seconds': _durationSeconds(
            localContacts['second_contact_jd'],
            localContacts['third_contact_jd'],
          ),
        },
        'visibility': {
          'visible': isVisible,
          'astronomical_visible': astroVisible,
          'unaided_eye_ritual_visible': isVisible,
          'telescope_only': astroVisible && !isVisible,
          'meets_ritual_magnitude': meetsRitualMagnitude,
          'ritual_magnitude_minimum': _nirnaySolarMinimumMagnitude,
          'local_eclipse_type': localType,
          'retflag': retHow,
          'window': _formatVisibilityWindow(
            isVisible ? visibilityWindowStartJd : null,
            isVisible ? visibilityWindowEndJd : null,
            timezone,
          ),
        },
        'sutak': _buildSutak(
          startJd: visibilityWindowStartJd,
          endJd: visibilityWindowEndJd,
          praharsBefore: 4,
          latitude: latitude,
          longitude: longitude,
          timezone: timezone,
          isVisible: isVisible,
        ),
        'ritual_boundary': ritualBoundary,
        'post_eclipse_ritual': _buildPostEclipseRitualPayload(
          visibilityWindowEndJd,
          timezone,
          isVisible,
        ),
        'retflag': retFlag,
      };
    } finally {
      calloc.free(localAttr);
      calloc.free(localTret);
      calloc.free(attr);
      calloc.free(error);
      calloc.free(geo);
    }
  }

  Map<String, dynamic> _formatVisibilityWindow(
    double? startJd,
    double? endJd,
    String timezone,
  ) {
    return {
      'start_jd': startJd,
      'start': startJd != null
          ? _dateTimeFormat.format(_jdToLocalDateTime(startJd, timezone))
          : null,
      'end_jd': endJd,
      'end': endJd != null
          ? _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone))
          : null,
    };
  }

  Map<String, dynamic> _formatContactTimes(
    Map<String, double?> contacts,
    String timezone,
  ) {
    final out = <String, dynamic>{};
    for (final entry in contacts.entries) {
      if (entry.value == null) {
        out[entry.key] = null;
        continue;
      }
      out[entry.key] = {
        'jd': entry.value,
        'time':
            _dateTimeFormat.format(_jdToLocalDateTime(entry.value!, timezone)),
      };
    }
    return out;
  }

  double _durationSeconds(double? fromJd, double? toJd) {
    if (fromJd == null || toJd == null || toJd < fromJd) {
      return 0.0;
    }
    return (toJd - fromJd) * 86400.0;
  }

  Map<String, dynamic> _buildSutak({
    required double? startJd,
    required double? endJd,
    required int praharsBefore,
    required double latitude,
    required double longitude,
    required String timezone,
    required bool isVisible,
  }) {
    if (!isVisible || startJd == null || endJd == null) {
      return {
        'applicable': false,
        'reason': 'Eclipse not visible at location.',
        'reason_key': 'eclipse_not_visible_at_location',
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

    final anchors = _resolveSutakAnchors(
      startJd,
      latitude,
      longitude,
      timezone,
      praharsBefore,
    );
    final sutakStartJd = anchors['start_jd'];
    final relaxedStartJd = anchors['relaxed_start_jd'];

    if (sutakStartJd == null || relaxedStartJd == null) {
      return {
        'applicable': false,
        'reason': 'Unable to resolve local prahara boundaries for sutak.',
        'reason_key': 'sutak_boundary_resolution_failed',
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

    return {
      'applicable': true,
      'start_jd': sutakStartJd,
      'end_jd': endJd,
      'start':
          _dateTimeFormat.format(_jdToLocalDateTime(sutakStartJd, timezone)),
      'end': _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone)),
      'relaxed_start_jd': relaxedStartJd,
      'relaxed_end_jd': endJd,
      'relaxed_start':
          _dateTimeFormat.format(_jdToLocalDateTime(relaxedStartJd, timezone)),
      'relaxed_end':
          _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone)),
      'duration_hours': (startJd - sutakStartJd) * 24.0,
    };
  }

  Map<String, dynamic> _buildRitualBoundaryPayload(
    String eclipseKind,
    double? visibleStartJd,
    double? visibleEndJd,
    double latitude,
    double longitude,
    String timezone,
    bool isVisible,
  ) {
    if (!isVisible || visibleStartJd == null || visibleEndJd == null) {
      return {
        'type': 'not_applicable',
        'grast_uday': false,
        'grast_ast': false,
        'rule': 'no_ritual_boundary_rule_without_local_ritual_visibility',
      };
    }

    final start = _jdToLocalDateTime(visibleStartJd, timezone) as tz.TZDateTime;
    final end = _jdToLocalDateTime(visibleEndJd, timezone) as tz.TZDateTime;
    final startSun = sunService.getSunriseSunsetJd(
      _dateTimeToJd(
          tz.TZDateTime(start.location, start.year, start.month, start.day)),
      latitude,
      longitude,
    );
    final endSun = sunService.getSunriseSunsetJd(
      _dateTimeToJd(tz.TZDateTime(end.location, end.year, end.month, end.day)),
      latitude,
      longitude,
    );

    final startSunrise = _jdToLocalDateTime(startSun['sunrise']!, timezone);
    final startSunset = _jdToLocalDateTime(startSun['sunset']!, timezone);
    final endSunrise = _jdToLocalDateTime(endSun['sunrise']!, timezone);
    final endSunset = _jdToLocalDateTime(endSun['sunset']!, timezone);

    final grastUday = visibleStartJd < _dateTimeToJd(startSunrise) &&
        visibleEndJd > _dateTimeToJd(startSunrise);
    final grastAst = visibleStartJd < _dateTimeToJd(endSunset) &&
        visibleEndJd > _dateTimeToJd(endSunset);

    String type;
    if (grastUday && grastAst) {
      type = 'grast_uday_and_grast_ast';
    } else if (grastUday) {
      type = 'grast_uday';
    } else if (grastAst) {
      type = 'grast_ast';
    } else {
      type = 'ordinary_visible_eclipse';
    }

    final instructions = switch ((grastUday, grastAst, eclipseKind)) {
      (true, _, 'Lunar') =>
        'Lunar Grastodaya: 4-prahar vedha applies. Do not eat on the previous day.',
      (true, _, 'Solar') =>
        'Solar Grastodaya: stop food from previous night. After eclipse release, bathe and see the pure sun disc before eating.',
      (_, true, 'Lunar') =>
        'Lunar Grastasta: Eat only when moon rises again in the evening.',
      (_, true, 'Solar') =>
        'Solar Grastasta: do not eat that day or following night. Next day after sunrise, bathe, see pure sun disc, then eat.',
      _ =>
        'Ordinary $eclipseKind Eclipse: Observe standard ${eclipseKind == 'Lunar' ? 3 : 4}-prahara Sutak.',
    };

    return {
      'type': type,
      'scriptural_instructions': instructions,
      'grast_uday': grastUday,
      'grast_ast': grastAst,
      'visible_start_jd': visibleStartJd,
      'visible_start': _dateTimeFormat.format(start),
      'visible_end_jd': visibleEndJd,
      'visible_end': _dateTimeFormat.format(end),
      'sunrise_jd': _dateTimeToJd(grastUday ? startSunrise : endSunrise),
      'sunrise': _dateTimeFormat.format(grastUday ? startSunrise : endSunrise),
      'sunset_jd': _dateTimeToJd(grastAst ? endSunset : startSunset),
      'sunset': _dateTimeFormat.format(grastAst ? endSunset : startSunset),
      'rule': 'visible_at_sunrise_or_sunset_boundary',
    };
  }

  Map<String, dynamic> _buildPostEclipseRitualPayload(
    double? visibleEndJd,
    String timezone,
    bool isVisible,
  ) {
    if (!isVisible || visibleEndJd == null) {
      return {
        'applicable': false,
        'snana_required': false,
        'fresh_food_after_eclipse': false,
      };
    }

    return {
      'applicable': true,
      'snana_required': true,
      'fresh_food_after_eclipse': true,
      'starts_after_jd': visibleEndJd,
      'starts_after':
          _dateTimeFormat.format(_jdToLocalDateTime(visibleEndJd, timezone)),
    };
  }

  Map<String, double?> _resolveSutakAnchors(
    double eclipseStartJd,
    double lat,
    double lon,
    String timezoneName,
    int praharsBefore,
  ) {
    final boundaries =
        _buildPraharBoundaries(eclipseStartJd, lat, lon, timezoneName);
    if (boundaries.length < 2) {
      return {'start_jd': null, 'relaxed_start_jd': null};
    }

    var eventJd = eclipseStartJd;
    for (final boundaryJd in boundaries) {
      if ((boundaryJd - eventJd).abs() * 86400.0 <= 120.0) {
        eventJd = boundaryJd;
        break;
      }
    }

    int? containingIndex;
    for (var i = 0; i < boundaries.length - 1; i++) {
      if (eventJd >= boundaries[i] && eventJd < boundaries[i + 1]) {
        containingIndex = i;
        break;
      }
    }
    if (containingIndex == null && eventJd == boundaries.last) {
      containingIndex = boundaries.length - 2;
    }
    if (containingIndex == null) {
      return {'start_jd': null, 'relaxed_start_jd': null};
    }

    final startBoundaryIndex = containingIndex - praharsBefore;
    final containingPraharDurationJd =
        boundaries[containingIndex + 1] - boundaries[containingIndex];

    return {
      'start_jd':
          startBoundaryIndex >= 0 ? boundaries[startBoundaryIndex] : null,
      'relaxed_start_jd': eclipseStartJd - containingPraharDurationJd,
    };
  }

  List<double> _buildPraharBoundaries(
    double eventJd,
    double lat,
    double lon,
    String timezoneName,
  ) {
    final localStart =
        _jdToLocalDateTime(eventJd, timezoneName) as tz.TZDateTime;
    final localMidnight = tz.TZDateTime(
      localStart.location,
      localStart.year,
      localStart.month,
      localStart.day,
    );
    final localMidnightJd = _dateTimeToJd(localMidnight);

    final prevSun =
        sunService.getSunriseSunsetJd(localMidnightJd - 1.0, lat, lon);
    final currSun = sunService.getSunriseSunsetJd(localMidnightJd, lat, lon);
    final nextSun =
        sunService.getSunriseSunsetJd(localMidnightJd + 1.0, lat, lon);

    return [
      ..._praharaSegmentBoundaries(prevSun['sunrise']!, prevSun['sunset']!, 4),
      ..._praharaSegmentBoundaries(prevSun['sunset']!, currSun['sunrise']!, 4),
      ..._praharaSegmentBoundaries(currSun['sunrise']!, currSun['sunset']!, 4),
      ..._praharaSegmentBoundaries(currSun['sunset']!, nextSun['sunrise']!, 4),
      nextSun['sunrise']!,
    ];
  }

  List<double> _praharaSegmentBoundaries(
    double startJd,
    double endJd,
    int parts,
  ) {
    final step = (endJd - startJd) / parts;
    return List<double>.generate(parts, (i) => startJd + (i * step));
  }

  Pointer<Double> _newGeoPos(double latitude, double longitude,
      [double elevation = 0.0]) {
    final geopos = calloc<Double>(3);
    geopos[0] = longitude;
    geopos[1] = latitude;
    geopos[2] = elevation;
    return geopos;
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

  double _dateTimeToJd(DateTime time) {
    final utc = time.toUtc();
    final hourDecimal = utc.hour +
        (utc.minute / 60.0) +
        ((utc.second +
                (utc.millisecond / 1000.0) +
                (utc.microsecond / 1000000.0)) /
            3600.0);
    return jme.bindings.jme_julian_day(
      utc.year,
      utc.month,
      utc.day,
      hourDecimal,
      JME_CALENDAR_GREGORIAN,
    );
  }

  double? _maxJd(double? a, double? b) {
    if (a == null || a <= 0) {
      return (b != null && b > 0) ? b : null;
    }
    if (b == null || b <= 0) {
      return a;
    }
    return a > b ? a : b;
  }

  double? _minJd(double? a, double? b) {
    if (a == null || a <= 0) {
      return (b != null && b > 0) ? b : null;
    }
    if (b == null || b <= 0) {
      return a;
    }
    return a < b ? a : b;
  }

  int _lunarPenumbralFlag() => JME_ECLIPSE_LUNAR_PENUMBRAL;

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

  double _calculateSolarObscuration(double sep, double sunR, double moonR) {
    if (sunR <= 0.0 || moonR <= 0.0) {
      return 0.0;
    }
    if (sep >= (sunR + moonR)) {
      return 0.0;
    }
    if (sep <= (sunR - moonR).abs()) {
      if (moonR >= sunR) {
        return 1.0;
      }
      return math.min(1.0, (moonR * moonR) / (sunR * sunR));
    }

    var x1 =
        ((sep * sep) + (sunR * sunR) - (moonR * moonR)) / (2.0 * sep * sunR);
    var x2 =
        ((sep * sep) + (moonR * moonR) - (sunR * sunR)) / (2.0 * sep * moonR);
    x1 = x1.clamp(-1.0, 1.0);
    x2 = x2.clamp(-1.0, 1.0);

    final part1 = sunR * sunR * math.acos(x1);
    final part2 = moonR * moonR * math.acos(x2);
    final radicand = (-sep + sunR + moonR) *
        (sep + sunR - moonR) *
        (sep - sunR + moonR) *
        (sep + sunR + moonR);
    final part3 = 0.5 * math.sqrt(math.max(0.0, radicand));
    final overlapArea = part1 + part2 - part3;
    final sunArea = math.pi * sunR * sunR;

    return (overlapArea / sunArea).clamp(0.0, 1.0);
  }
}
