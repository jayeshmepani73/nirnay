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

  /// Eclipse texts from panchang-core (English dictionary and
  /// EclipseInstructions).
  static const Map<String, String> _strings = {
    'ritually_applicable_visible_umbral':
        'Ritually applicable: local umbral phase meets magnitude and half-ghati duration floors.',
    'penumbral_not_ritually_observed':
        'Penumbral (mandya) eclipse is not ritually observed.',
    'eclipse_not_visible_at_location': 'Eclipse not visible at location',
    'angulalp_below_ritual_magnitude':
        'Angulalp: magnitude below ritual minimum (lunar 1/16, solar 1/12).',
    'visible_duration_below_half_ghati':
        'Local visible duration is less than half a ghati (12 minutes).',
    'literally_visible_geometric_above_horizon':
        'Local umbral phase while the body is geometrically above the local horizon (potential unaided-eye visibility; weather/twilight not modelled). Separate from sparsha/madhya/moksha.',
    'ritual_sparsha':
        'Sparsha: umbral/partial contact begins. Vedh/sutak is counted from this. No snana or fresh food yet.',
    'ritual_madhya': 'Madhya (grahan madhya): mid-eclipse / maximum covering.',
    'ritual_moksha':
        'Moksha: umbral/partial release. After this, bathe and take fresh food (grastasta may delay food further).',
    'ritual_standard_sutak':
        'Standard sutak: from N prahars before sparsha until moksha.',
    'ritual_relaxed_sutak':
        'Relaxed sutak (children, elderly, sick): from 1 prahar before sparsha until moksha.',
    'snana_homa_and_food_after_moksha':
        'Sutak end is moksha: snana/homa and food resume after moksha.',
    'snana_homa_after_moksha_food_after_next_moonrise':
        'Sutak end is moksha for snana/homa only; food remains prohibited until the next local moonrise.',
    'snana_homa_after_next_sunrise_food_after_pure_sun':
        'Sutak end is moksha for timing reference; for grastasta, snana and food wait until next sunrise with pure sun darshan.',
    'standard_sutak': 'standard Sutak',
    'sutak_for_children_elderly_sick':
        'Sutak for children, elderly, and the sick',
    'punya_while_eclipse_visible':
        'Punya kaal lasts while the eclipse is locally visible.',
    'punya_not_before_grast_udaya':
        'On grastodaya, punya does not begin before rise; it runs from local visibility start to end.',
    'not_applicable': 'Not applicable',
    'ordinary_visible_eclipse': 'Ordinary visible eclipse',
    'grast_ast': 'Grastasta (setting while eclipsed)',
    'grast_uday': 'Grastodaya (rising while eclipsed)',
    'grast_uday_and_grast_ast': 'Grastodaya and Grastasta',
    'snana_after_moksha_then_fresh_food':
        'After eclipse release, bathe and take fresh food.',
    'see_pure_sun_disc_after_moksha_then_eat':
        'After eclipse release, bathe and eat only after seeing the pure sun disc.',
    'after_next_sunrise_bathe_see_pure_sun_disc_then_eat':
        'After next sunrise, bathe and eat only after seeing the pure sun disc.',
    'after_moonrise_again_then_eat': 'Eat only after the moon rises again.',
  };

  static const Map<String, String> _instructions = {
    'lunar_grastodaya':
        'Lunar Grastodaya: vedha is 4 prahars before sparsha (not moonrise). Do not eat on the previous day. Snana after moksha.',
    'solar_grastodaya':
        'Solar Grastodaya: stop food from the previous night. After moksha, bathe and eat only after seeing the pure sun disc.',
    'lunar_grastasta':
        'Lunar Grastasta: do not eat that night (and until next moonrise). Know moksha from jyotish; snana/homa after moksha; eat only after the moon rises again.',
    'solar_grastasta':
        'Solar Grastasta: do not eat that day or following night. Next day after sunrise, bathe, see the pure sun disc, then eat.',
    'ordinary_visible':
        'Ordinary visible eclipse: solar vedha 4 prahars before sparsha prahar; lunar vedha 3 prahars (4 if grastodaya). Children/elderly/sick: 1 prahar.',
    'not_applicable':
        'No religious duties: not visible here, penumbral only, angulalp (below magnitude floor), or visible duration under half-ghati (12 minutes).',
  };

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
  }) =>
      _findEclipses(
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

  List<Map<String, dynamic>> findLunarEclipses(
    int startYear,
    int endYear, {
    required double latitude,
    required double longitude,
    String timezone = 'Asia/Kolkata',
  }) =>
      _findEclipses(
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
    final startJd =
        jme.bindings.jme_julian_day(startYear, 1, 1, 0, JME_CALENDAR_GREGORIAN);
    final endJd = jme.bindings
        .jme_julian_day(endYear + 1, 1, 1, 0, JME_CALENDAR_GREGORIAN);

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
          cursor = jd + 25.0;
          continue;
        }

        final hash =
            '${event['type']}:${(event['jd'] as double).toStringAsFixed(6)}'
                .toLowerCase();
        if (seen.add(hash)) {
          events.add(event);
        }

        cursor = jd + 25.0;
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
          contactsFromSameEvent && localTret[8] > 0 ? localTret[8] : null;
      final visibilityEndJd =
          contactsFromSameEvent && localTret[9] > 0 ? localTret[9] : null;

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
      final hasNativeVisibility = visibilityStartJd != null &&
          visibilityEndJd != null &&
          visibilityEndJd > visibilityStartJd;
      // localAttr[8] is the visibility enum; only meaningful for the same event.
      final jmeVisibilityFlag =
          contactsFromSameEvent && localAttr[8].toInt() == JME_ECLIPSE_VISIBLE;
      final astroVisible = contactsFromSameEvent &&
          (jmeVisibilityFlag || hasNativeVisibility || hasRitualPhase);
      final meetsRitualMagnitude = attr[0] >= _nirnayLunarMinimumMagnitude;

      // Astronomical umbral phase uses global contacts (the local partial end
      // can be truncated at moonset).
      final astronomicalPartialBeginJd = globalContacts['partial_begin_jd'];
      final astronomicalPartialEndJd = globalContacts['partial_end_jd'];
      final lunarHorizon = _resolveLunarHorizonEventsNear(
        astronomicalPartialBeginJd ?? jdMax,
        astronomicalPartialEndJd ?? jdMax,
        latitude,
        longitude,
        timezone,
      );
      final lunarHorizonWide = _resolveLunarHorizonEventsNear(
        (astronomicalPartialBeginJd ?? jdMax) - 0.5,
        (astronomicalPartialEndJd ?? jdMax) + 0.5,
        latitude,
        longitude,
        timezone,
      );
      final ritualMoonriseJd = _resolveRitualLunarHorizonJd(
        astronomicalPartialBeginJd,
        astronomicalPartialEndJd,
        visibilityStartJd,
        lunarHorizon['moonrise_jd'] ?? lunarHorizonWide['moonrise_jd'],
      );
      final ritualMoonsetJd = _resolveRitualLunarHorizonJd(
        astronomicalPartialBeginJd,
        astronomicalPartialEndJd,
        visibilityEndJd,
        lunarHorizon['moonset_jd'] ?? lunarHorizonWide['moonset_jd'],
      );
      var ritualVisibleStartJd = _maxJd(
        astronomicalPartialBeginJd,
        ritualMoonriseJd ?? visibilityStartJd,
      );
      var ritualVisibleEndJd = _minJd(
        astronomicalPartialEndJd,
        ritualMoonsetJd ?? visibilityEndJd,
      );
      final hasValidRitualIntersection = ritualVisibleStartJd != null &&
          ritualVisibleEndJd != null &&
          ritualVisibleEndJd > ritualVisibleStartJd;
      if (!hasValidRitualIntersection) {
        ritualVisibleStartJd = null;
        ritualVisibleEndJd = null;
      }
      final visibleDuration = hasValidRitualIntersection
          ? ritualVisibleEndJd! - ritualVisibleStartJd!
          : 0.0;
      final meetsDurationThreshold =
          visibleDuration >= _minimumRitualVisibleDurationJd;

      // JME lunar eclipse codes are sequential values, not bit flags.
      final isPenumbralOnly = retHow == _lunarPenumbralFlag();

      final isVisible = contactsFromSameEvent &&
          astroVisible &&
          hasRitualPhase &&
          hasValidRitualIntersection &&
          meetsRitualMagnitude &&
          meetsDurationThreshold &&
          !isPenumbralOnly;
      final ritualReasonKey = _resolveRitualReasonKey(
        isVisible: isVisible,
        astroVisible: contactsFromSameEvent && astroVisible,
        isPenumbralOnly: isPenumbralOnly,
        hasRitualPhase: hasRitualPhase,
        hasValidIntersection: hasValidRitualIntersection,
        meetsMagnitude: meetsRitualMagnitude,
        meetsDuration: meetsDurationThreshold,
      );

      final ritualBoundary = _buildRitualBoundaryPayload(
        'Lunar',
        ritualVisibleStartJd,
        ritualVisibleEndJd,
        latitude,
        longitude,
        timezone,
        isVisible,
        phaseBeginJd: astronomicalPartialBeginJd,
        phaseEndJd: astronomicalPartialEndJd,
        moonriseJd: ritualMoonriseJd,
        moonsetJd: ritualMoonsetJd,
      );
      final sutakPraharCount =
          _resolveSutakPraharCount('Lunar', ritualBoundary);
      final sutakPayload = _buildSutak(
        startJd: astronomicalPartialBeginJd ?? ritualVisibleStartJd,
        endJd: astronomicalPartialEndJd ?? ritualVisibleEndJd,
        praharsBefore: sutakPraharCount,
        latitude: latitude,
        longitude: longitude,
        timezone: timezone,
        isVisible: isVisible,
        grastAstKind: ritualBoundary['grast_ast'] == true ? 'lunar' : null,
      );
      final horizonEvents = _buildHorizonEventsPayload(
        'Lunar',
        isVisible,
        ritualBoundary['grast_uday'] == true,
        ritualBoundary['grast_ast'] == true,
        astronomicalPartialBeginJd,
        astronomicalPartialEndJd,
        ritualVisibleStartJd,
        ritualVisibleEndJd,
        ritualMoonriseJd,
        ritualMoonsetJd,
        null,
        null,
        timezone,
      );

      // Local penumbral sky window: geometric penumbral phase intersected with
      // the Moon above the horizon.
      final penumbralHorizon = _resolveLunarHorizonEventsNear(
        globalContacts['penumbral_begin_jd'] ??
            astronomicalPartialBeginJd ??
            jdMax,
        globalContacts['penumbral_end_jd'] ?? astronomicalPartialEndJd ?? jdMax,
        latitude,
        longitude,
        timezone,
      );
      final localPenumbralStartJd = _maxJd(
        globalContacts['penumbral_begin_jd'],
        penumbralHorizon['moonrise_jd'] ?? ritualMoonriseJd,
      );
      final localPenumbralEndJd = _minJd(
        globalContacts['penumbral_end_jd'],
        penumbralHorizon['moonset_jd'] ?? ritualMoonsetJd,
      );
      final hasLocalPenumbralWindow = localPenumbralStartJd != null &&
          localPenumbralEndJd != null &&
          localPenumbralEndJd > localPenumbralStartJd;
      final showPenumbralWindow =
          (isVisible || astroVisible) && hasLocalPenumbralWindow;

      return {
        'type': 'Lunar',
        'eclipse_type': globalType,
        'global_eclipse_type': globalType,
        'local_eclipse_type': localType,
        'date': _dateIsoFormat.format(localMaximum),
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
        'literally_visible': _buildLiterallyVisiblePayload(
          isVisible,
          ritualVisibleStartJd,
          ritualVisibleEndJd,
          timezone,
          horizonEvents,
        ),
        'horizon_events': horizonEvents,
        'ritual': _buildRitualTimelinePayload(
          isVisible,
          astronomicalPartialBeginJd,
          jdMax,
          astronomicalPartialEndJd,
          sutakPayload,
          timezone,
        ),
        'visibility': {
          'visible': isVisible,
          'above_local_horizon': isVisible,
          'literally_visible_in_sky': isVisible,
          'potentially_visible_to_unaided_eye': isVisible,
          'astronomically_visible': astroVisible,
          'ritually_applicable': isVisible,
          'ritually_visible_by_horizon_and_magnitude_rules': isVisible,
          'below_ritual_magnitude': astroVisible && !meetsRitualMagnitude,
          'below_ritual_duration': astroVisible &&
              hasValidRitualIntersection &&
              !meetsDurationThreshold,
          'meets_ritual_magnitude': meetsRitualMagnitude,
          'ritual_magnitude_minimum': _nirnayLunarMinimumMagnitude,
          'ritual_reason_key': ritualReasonKey,
          'ritual_reason': _strings[ritualReasonKey],
          'local_eclipse_type': localType,
          'retflag': retHow,
          'window': _formatVisibilityWindow(
            isVisible ? ritualVisibleStartJd : null,
            isVisible ? ritualVisibleEndJd : null,
            timezone,
          ),
          'penumbral_window': _formatVisibilityWindow(
            showPenumbralWindow ? localPenumbralStartJd : null,
            showPenumbralWindow ? localPenumbralEndJd : null,
            timezone,
          ),
        },
        'sutak': sutakPayload,
        'ritual_boundary': ritualBoundary,
        'punya_kaal': _buildPunyaKaalPayload(
          isVisible,
          ritualVisibleStartJd,
          ritualVisibleEndJd,
          ritualBoundary['grast_uday'] == true,
          timezone,
        ),
        'post_eclipse_ritual': _buildPostEclipseRitualPayload(
          ritualVisibleEndJd,
          'Lunar',
          latitude,
          longitude,
          timezone,
          isVisible,
          ritualBoundary,
          astronomicalPartialEndJd,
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
      final daySun = _sunriseSunsetJdForDate(
        localMaximum.year,
        localMaximum.month,
        localMaximum.day,
        latitude,
        longitude,
        timezone,
      );
      final localSunriseJd = daySun.$1;
      final localSunsetJd = daySun.$2;

      // localAttr[8] is the visibility enum; only meaningful for the same event.
      final jmeVisibilityFlag =
          contactsFromSameEvent && localAttr[8].toInt() == JME_ECLIPSE_VISIBLE;
      // Ritual magnitude uses local disk magnitude only (not max of global/local).
      final localDiskMagnitude = contactsFromSameEvent ? localAttr[0] : 0.0;
      final hasVisibleDiskMagnitude = localDiskMagnitude > 0.0;
      final meetsRitualMagnitude = contactsFromSameEvent &&
          localDiskMagnitude >= _nirnaySolarMinimumMagnitude;
      // Visible window is clipped to local sunrise/sunset (rise/set truncation).
      var visibilityWindowStartJd =
          _maxJd(localContacts['first_contact_jd'], localSunriseJd);
      var visibilityWindowEndJd =
          _minJd(localContacts['fourth_contact_jd'], localSunsetJd);
      final hasVisibleWindow = visibilityWindowStartJd != null &&
          visibilityWindowEndJd != null &&
          visibilityWindowEndJd > visibilityWindowStartJd;
      if (!hasVisibleWindow) {
        visibilityWindowStartJd = null;
        visibilityWindowEndJd = null;
      }

      final astroVisible = contactsFromSameEvent &&
          (jmeVisibilityFlag || (hasVisibleDiskMagnitude && hasVisibleWindow));

      final visibleDuration = hasVisibleWindow
          ? visibilityWindowEndJd! - visibilityWindowStartJd!
          : 0.0;
      final meetsDurationThreshold =
          visibleDuration >= _minimumRitualVisibleDurationJd;

      final isVisible = contactsFromSameEvent &&
          astroVisible &&
          hasVisibleDiskMagnitude &&
          hasVisibleWindow &&
          meetsRitualMagnitude &&
          meetsDurationThreshold;
      final ritualReasonKey = _resolveRitualReasonKey(
        isVisible: isVisible,
        astroVisible: contactsFromSameEvent && astroVisible,
        isPenumbralOnly: false,
        hasRitualPhase: hasVisibleDiskMagnitude,
        hasValidIntersection: hasVisibleWindow,
        meetsMagnitude: meetsRitualMagnitude,
        meetsDuration: meetsDurationThreshold,
      );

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
        phaseBeginJd: localContacts['first_contact_jd'],
        phaseEndJd: localContacts['fourth_contact_jd'],
      );
      final sutakPayload = _buildSutak(
        startJd: localContacts['first_contact_jd'] ?? visibilityWindowStartJd,
        endJd: localContacts['fourth_contact_jd'] ?? visibilityWindowEndJd,
        praharsBefore: 4,
        latitude: latitude,
        longitude: longitude,
        timezone: timezone,
        isVisible: isVisible,
        grastAstKind: ritualBoundary['grast_ast'] == true ? 'solar' : null,
      );
      final solarHorizon = _resolveSolarHorizonEventsNear(
        localContacts['first_contact_jd'] ?? localMaximumJd,
        localContacts['fourth_contact_jd'] ?? localMaximumJd,
        latitude,
        longitude,
        timezone,
      );
      final horizonEvents = _buildHorizonEventsPayload(
        'Solar',
        isVisible,
        ritualBoundary['grast_uday'] == true,
        ritualBoundary['grast_ast'] == true,
        localContacts['first_contact_jd'],
        localContacts['fourth_contact_jd'],
        visibilityWindowStartJd,
        visibilityWindowEndJd,
        null,
        null,
        solarHorizon['sunrise_jd'],
        solarHorizon['sunset_jd'],
        timezone,
      );

      return {
        'type': 'Solar',
        'eclipse_type': globalType,
        'global_eclipse_type': globalType,
        'local_eclipse_type': localType,
        'date': _dateIsoFormat.format(localMaximum),
        'datetime': _dateTimeFormat.format(localMaximum),
        'jd': localMaximumJd,
        'magnitudes': {
          'eclipse': attr[0],
          'local_eclipse': localDiskMagnitude,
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
        'literally_visible': _buildLiterallyVisiblePayload(
          isVisible,
          visibilityWindowStartJd,
          visibilityWindowEndJd,
          timezone,
          horizonEvents,
        ),
        'horizon_events': horizonEvents,
        'ritual': _buildRitualTimelinePayload(
          isVisible,
          localContacts['first_contact_jd'],
          localMaximumJd,
          localContacts['fourth_contact_jd'],
          sutakPayload,
          timezone,
        ),
        'visibility': {
          'visible': isVisible,
          'above_local_horizon': isVisible,
          'literally_visible_in_sky': isVisible,
          'potentially_visible_to_unaided_eye': isVisible,
          'astronomically_visible': astroVisible,
          'ritually_applicable': isVisible,
          'ritually_visible_by_horizon_and_magnitude_rules': isVisible,
          'below_ritual_magnitude': astroVisible && !meetsRitualMagnitude,
          'below_ritual_duration':
              astroVisible && hasVisibleWindow && !meetsDurationThreshold,
          'meets_ritual_magnitude': meetsRitualMagnitude,
          'ritual_magnitude_minimum': _nirnaySolarMinimumMagnitude,
          'ritual_reason_key': ritualReasonKey,
          'ritual_reason': _strings[ritualReasonKey],
          'local_eclipse_type': localType,
          'retflag': retHow,
          'window': _formatVisibilityWindow(
            isVisible ? visibilityWindowStartJd : null,
            isVisible ? visibilityWindowEndJd : null,
            timezone,
          ),
        },
        'sutak': sutakPayload,
        'ritual_boundary': ritualBoundary,
        'punya_kaal': _buildPunyaKaalPayload(
          isVisible,
          visibilityWindowStartJd,
          visibilityWindowEndJd,
          ritualBoundary['grast_uday'] == true,
          timezone,
        ),
        'post_eclipse_ritual': _buildPostEclipseRitualPayload(
          visibilityWindowEndJd,
          'Solar',
          latitude,
          longitude,
          timezone,
          isVisible,
          ritualBoundary,
          localContacts['fourth_contact_jd'],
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
  ) =>
      {
        'start_jd': startJd,
        'start': startJd != null
            ? _dateTimeFormat.format(_jdToLocalDateTime(startJd, timezone))
            : null,
        'end_jd': endJd,
        'end': endJd != null
            ? _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone))
            : null,
      };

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
      return 0;
    }
    return (toJd - fromJd) * 86400.0;
  }

  Map<String, dynamic> _buildLiterallyVisiblePayload(
    bool inSky,
    double? startJd,
    double? endJd,
    String timezone,
    Map<String, dynamic>? horizonEvents,
  ) {
    final hasWindow =
        inSky && startJd != null && endJd != null && endJd > startJd;
    final payload = <String, dynamic>{
      'in_sky': hasWindow,
      'above_local_horizon': hasWindow,
      'potentially_visible_to_unaided_eye': hasWindow,
      'meaning_key': 'literally_visible_geometric_above_horizon',
      'meaning': _strings['literally_visible_geometric_above_horizon'],
      'window': _formatVisibilityWindow(
        hasWindow ? startJd : null,
        hasWindow ? endJd : null,
        timezone,
      ),
      'duration_seconds': hasWindow ? _durationSeconds(startJd, endJd) : 0.0,
    };

    if (horizonEvents != null &&
        horizonEvents.isNotEmpty &&
        horizonEvents['has_rise_or_set_through_eclipse'] == true) {
      payload['bounded_by_horizon_events'] =
          horizonEvents['events'] ?? <dynamic>[];
    }

    return payload;
  }

  Map<String, dynamic> _buildHorizonEventsPayload(
    String eclipseKind,
    bool isVisible,
    bool grastUday,
    bool grastAst,
    double? sparshaJd,
    double? mokshaJd,
    double? literalVisibleStartJd,
    double? literalVisibleEndJd,
    double? moonriseJd,
    double? moonsetJd,
    double? sunriseJd,
    double? sunsetJd,
    String timezone,
  ) {
    final events = <Map<String, dynamic>>[];

    void add(
      String type,
      double? jd,
      String role,
    ) {
      if (jd == null) {
        return;
      }
      final instant = _formatInstant(jd, timezone);
      if (instant == null) {
        return;
      }
      events.add({
        ...instant,
        'type': type,
        'role': role,
        'during_eclipse': true,
        'clips_literal_visibility_start': literalVisibleStartJd != null &&
            (jd - literalVisibleStartJd).abs() < (30.0 / 86400.0),
        'clips_literal_visibility_end': literalVisibleEndJd != null &&
            (jd - literalVisibleEndJd).abs() < (30.0 / 86400.0),
      });
    }

    bool inside(double? x) =>
        x != null &&
        sparshaJd != null &&
        mokshaJd != null &&
        sparshaJd < x &&
        x < mokshaJd;

    // Events are listed whenever the grast flags or the phase window allow;
    // the ritual visibility flag does not gate them.
    if (eclipseKind == 'Lunar') {
      if (grastUday) {
        add('moonrise', moonriseJd, 'grast_uday');
      }
      if (grastAst) {
        add('moonset', moonsetJd, 'grast_ast');
      }
      if (!grastUday && inside(moonriseJd)) {
        add('moonrise', moonriseJd, 'during_eclipse');
      }
      if (!grastAst && inside(moonsetJd)) {
        add('moonset', moonsetJd, 'during_eclipse');
      }
    } else {
      if (grastUday) {
        add('sunrise', sunriseJd, 'grast_uday');
      }
      if (grastAst) {
        add('sunset', sunsetJd, 'grast_ast');
      }
      if (!grastUday && inside(sunriseJd)) {
        add('sunrise', sunriseJd, 'during_eclipse');
      }
      if (!grastAst && inside(sunsetJd)) {
        add('sunset', sunsetJd, 'during_eclipse');
      }
    }

    // The last event of each type wins.
    final byType = <String, Map<String, dynamic>?>{
      'moonrise': null,
      'moonset': null,
      'sunrise': null,
      'sunset': null,
    };
    for (final event in events) {
      byType[event['type'] as String] = event;
    }

    return {
      'has_rise_or_set_through_eclipse': events.isNotEmpty,
      'grast_uday': grastUday,
      'grast_ast': grastAst,
      'eclipse_kind': eclipseKind,
      'moonrise': byType['moonrise'],
      'moonset': byType['moonset'],
      'sunrise': byType['sunrise'],
      'sunset': byType['sunset'],
      'events': events,
    };
  }

  Map<String, dynamic>? _formatInstant(double? jd, String timezone) {
    if (jd == null) {
      return null;
    }
    return {
      'jd': jd,
      'time': _dateTimeFormat.format(_jdToLocalDateTime(jd, timezone)),
    };
  }

  Map<String, dynamic> _buildRitualTimelinePayload(
    bool applicable,
    double? sparshaJd,
    double? madhyaJd,
    double? mokshaJd,
    Map<String, dynamic> sutakPayload,
    String timezone,
  ) {
    if (!applicable || sparshaJd == null || mokshaJd == null) {
      return {
        'applicable': false,
        'sparsha': null,
        'madhya': null,
        'moksha': null,
        'sutak': null,
        'relaxed_sutak': null,
      };
    }

    return {
      'applicable': true,
      'sparsha': {
        ...?_formatInstant(sparshaJd, timezone),
        'meaning_key': 'ritual_sparsha',
        'meaning': _strings['ritual_sparsha'],
      },
      'madhya': {
        ...?_formatInstant(madhyaJd, timezone),
        'meaning_key': 'ritual_madhya',
        'meaning': _strings['ritual_madhya'],
      },
      'moksha': {
        ...?_formatInstant(mokshaJd, timezone),
        'meaning_key': 'ritual_moksha',
        'meaning': _strings['ritual_moksha'],
      },
      'sutak': {
        'start_jd': sutakPayload['start_jd'],
        'start': sutakPayload['start'],
        'end_jd': sutakPayload['end_jd'] ?? mokshaJd,
        'end': sutakPayload['end'],
        'prahars_before': sutakPayload['standard_prahars_before'],
        'meaning_key': 'ritual_standard_sutak',
        'meaning': _strings['ritual_standard_sutak'],
        'end_scope_key': sutakPayload['end_scope_key'],
        'end_scope': sutakPayload['end_scope'],
      },
      'relaxed_sutak': {
        'start_jd': sutakPayload['relaxed_start_jd'],
        'start': sutakPayload['relaxed_start'],
        'end_jd': sutakPayload['relaxed_end_jd'] ?? mokshaJd,
        'end': sutakPayload['relaxed_end'],
        'prahars_before': sutakPayload['relaxed_prahars_before'] ?? 1,
        'meaning_key': 'ritual_relaxed_sutak',
        'meaning': _strings['ritual_relaxed_sutak'],
      },
    };
  }

  Map<String, dynamic> _buildPunyaKaalPayload(
    bool isVisible,
    double? visibleStartJd,
    double? visibleEndJd,
    bool isGrastUday,
    String timezone,
  ) {
    if (!isVisible || visibleStartJd == null || visibleEndJd == null) {
      return {
        'applicable': false,
        'start_jd': null,
        'end_jd': null,
        'start': null,
        'end': null,
        'rule_key': 'no_punya_without_local_ritual_visibility',
      };
    }
    return {
      'applicable': true,
      'start_jd': visibleStartJd,
      'end_jd': visibleEndJd,
      'start':
          _dateTimeFormat.format(_jdToLocalDateTime(visibleStartJd, timezone)),
      'end': _dateTimeFormat.format(_jdToLocalDateTime(visibleEndJd, timezone)),
      'rule_key': isGrastUday
          ? 'punya_from_grast_udaya_to_visible_end'
          : 'punya_while_locally_visible',
      'note': isGrastUday
          ? _strings['punya_not_before_grast_udaya']
          : _strings['punya_while_eclipse_visible'],
    };
  }

  static Map<String, dynamic> _sutakNotApplicable(
    String? reason,
    String reasonKey,
  ) =>
      {
        'applicable': false,
        'reason': reason,
        'reason_key': reasonKey,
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

  Map<String, dynamic> _buildSutak({
    required double? startJd,
    required double? endJd,
    required int praharsBefore,
    required double latitude,
    required double longitude,
    required String timezone,
    required bool isVisible,
    String? grastAstKind,
  }) {
    if (!isVisible || startJd == null || endJd == null) {
      return _sutakNotApplicable(
        _strings['eclipse_not_visible_at_location'],
        'eclipse_not_visible_at_location',
      );
    }

    final anchors = _resolveSutakAnchors(
      startJd,
      latitude,
      longitude,
      timezone,
      praharsBefore,
    );
    final sutakStartJd = anchors.$1;
    final relaxedStartJd = anchors.$2;

    if (sutakStartJd == null || relaxedStartJd == null) {
      return _sutakNotApplicable(
        'Unable to resolve local prahara boundaries for sutak.',
        'sutak_boundary_resolution_failed',
      );
    }

    final endScopeKey = switch (grastAstKind) {
      'lunar' => 'snana_homa_after_moksha_food_after_next_moonrise',
      'solar' => 'snana_homa_after_next_sunrise_food_after_pure_sun',
      _ => 'snana_homa_and_food_after_moksha',
    };

    return {
      'applicable': true,
      'standard_prahars_before': praharsBefore,
      'relaxed_prahars_before': 1,
      'sparsha_jd': startJd,
      'sparsha': _dateTimeFormat.format(_jdToLocalDateTime(startJd, timezone)),
      'start_jd': sutakStartJd,
      'end_jd': endJd,
      'start':
          _dateTimeFormat.format(_jdToLocalDateTime(sutakStartJd, timezone)),
      'end': _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone)),
      'end_scope_key': endScopeKey,
      'end_scope': _strings[endScopeKey],
      'profile_key': 'standard_sutak',
      'profile_name': _strings['standard_sutak'],
      'relaxed_start_jd': relaxedStartJd,
      'relaxed_end_jd': endJd,
      'relaxed_start':
          _dateTimeFormat.format(_jdToLocalDateTime(relaxedStartJd, timezone)),
      'relaxed_end':
          _dateTimeFormat.format(_jdToLocalDateTime(endJd, timezone)),
      'relaxed_profile_key': 'sutak_for_children_elderly_sick',
      'relaxed_profile_name': _strings['sutak_for_children_elderly_sick'],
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
    bool isVisible, {
    double? phaseBeginJd,
    double? phaseEndJd,
    double? moonriseJd,
    double? moonsetJd,
  }) {
    if (!isVisible || visibleStartJd == null || visibleEndJd == null) {
      return {
        'type': 'not_applicable',
        'type_key': 'not_applicable',
        'type_name': _strings['not_applicable'],
        'grast_uday': false,
        'grast_ast': false,
        'rule': 'no_ritual_boundary_rule_without_local_ritual_visibility',
      };
    }

    final start = _jdToLocalDateTime(visibleStartJd, timezone);
    final end = _jdToLocalDateTime(visibleEndJd, timezone);
    final startSun = _sunriseSunsetJdForDate(
        start.year, start.month, start.day, latitude, longitude, timezone);
    final endSun = _sunriseSunsetJdForDate(
        end.year, end.month, end.day, latitude, longitude, timezone);
    final startSunriseJd = startSun.$1;
    final startSunsetJd = startSun.$2;
    final endSunriseJd = endSun.$1;
    final endSunsetJd = endSun.$2;

    final sparshaJd = phaseBeginJd ?? visibleStartJd;
    final mokshaJd = phaseEndJd ?? visibleEndJd;
    late final bool grastUday;
    late final bool grastAst;
    late final String rule;
    if (eclipseKind == 'Lunar') {
      // Lunar grast uses moonrise/moonset against the umbral (partial) phase.
      grastUday =
          moonriseJd != null && sparshaJd < moonriseJd && moonriseJd < mokshaJd;
      grastAst =
          moonsetJd != null && sparshaJd < moonsetJd && moonsetJd < mokshaJd;
      rule = 'lunar_grast_uses_moonrise_moonset_vs_partial_phase';
    } else {
      grastUday = sparshaJd < startSunriseJd && startSunriseJd < mokshaJd;
      grastAst = sparshaJd < endSunsetJd && endSunsetJd < mokshaJd;
      rule = 'solar_grast_uses_sunrise_sunset_vs_eclipse_phase';
    }

    final String instructionKey;
    if (grastUday && eclipseKind == 'Lunar') {
      instructionKey = 'lunar_grastodaya';
    } else if (grastUday && eclipseKind == 'Solar') {
      instructionKey = 'solar_grastodaya';
    } else if (grastAst && eclipseKind == 'Lunar') {
      instructionKey = 'lunar_grastasta';
    } else if (grastAst && eclipseKind == 'Solar') {
      instructionKey = 'solar_grastasta';
    } else {
      instructionKey = 'ordinary_visible';
    }

    final isChudamaniYoga =
        _isChudamaniYoga(eclipseKind, visibleStartJd, timezone);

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

    final isSolar = eclipseKind == 'Solar';
    String fmt(double jd) =>
        _dateTimeFormat.format(_jdToLocalDateTime(jd, timezone));

    final payload = <String, dynamic>{
      'type': type,
      'type_key': type,
      'type_name': _strings[type],
      'instruction_key': instructionKey,
      'scriptural_instructions': _instructions[instructionKey],
      'grast_uday': grastUday,
      'grast_ast': grastAst,
      'is_chudamani_yoga': isChudamaniYoga,
      'visible_start_jd': visibleStartJd,
      'visible_start': _dateTimeFormat.format(start),
      'visible_end_jd': visibleEndJd,
      'visible_end': _dateTimeFormat.format(end),
      'sunrise_jd': grastUday && isSolar ? startSunriseJd : endSunriseJd,
      'sunset_jd': grastAst && isSolar ? endSunsetJd : startSunsetJd,
      'rule': rule,
    };
    if (eclipseKind == 'Lunar') {
      payload['moonrise_jd'] = moonriseJd;
      payload['moonrise'] = moonriseJd != null ? fmt(moonriseJd) : null;
      payload['moonset_jd'] = moonsetJd;
      payload['moonset'] = moonsetJd != null ? fmt(moonsetJd) : null;
    } else {
      // Explicit solar rise/set through the eclipse when grast applies.
      if (grastUday) {
        payload['sunrise_during_eclipse_jd'] = startSunriseJd;
        payload['sunrise_during_eclipse'] = fmt(startSunriseJd);
      }
      if (grastAst) {
        payload['sunset_during_eclipse_jd'] = endSunsetJd;
        payload['sunset_during_eclipse'] = fmt(endSunsetJd);
      }
    }
    payload['astronomical_sparsha_jd'] = sparshaJd;
    payload['astronomical_sparsha'] = fmt(sparshaJd);
    payload['astronomical_moksha_jd'] = mokshaJd;
    payload['astronomical_moksha'] = fmt(mokshaJd);
    return payload;
  }

  Map<String, dynamic> _buildPostEclipseRitualPayload(
    double? visibleEndJd,
    String eclipseKind,
    double latitude,
    double longitude,
    String timezone,
    bool isVisible,
    Map<String, dynamic> ritualBoundary,
    double? astronomicalMokshaJd,
  ) {
    if (!isVisible || visibleEndJd == null) {
      return {
        'applicable': false,
        'snana_required': false,
        'fresh_food_after_eclipse': false,
        'boundary_type': null,
        'ritual_completion_requirement_key': null,
        'ritual_completion_requirement': null,
      };
    }

    final mokshaJd = astronomicalMokshaJd ?? visibleEndJd;
    final boundaryType =
        '${ritualBoundary['type'] ?? 'ordinary_visible_eclipse'}';
    var snanaAfterJd = mokshaJd;
    var foodAfterJd = mokshaJd;
    var completionRequirementKey = 'snana_after_moksha_then_fresh_food';
    var foodAllowedAfterKey = 'astronomical_moksha';

    if (ritualBoundary['grast_ast'] == true) {
      if (eclipseKind == 'Solar') {
        final nextSunriseJd =
            _nextSunriseAfter(visibleEndJd, latitude, longitude, timezone);
        snanaAfterJd = nextSunriseJd;
        foodAfterJd = nextSunriseJd;
        completionRequirementKey =
            'after_next_sunrise_bathe_see_pure_sun_disc_then_eat';
        foodAllowedAfterKey = 'next_local_sunrise';
      } else {
        foodAfterJd = _nextMoonriseAfter(
              visibleEndJd,
              latitude,
              longitude,
              timezone,
            ) ??
            mokshaJd;
        completionRequirementKey = 'after_moonrise_again_then_eat';
        foodAllowedAfterKey = 'next_local_moonrise';
      }
    } else if (ritualBoundary['grast_uday'] == true && eclipseKind == 'Solar') {
      completionRequirementKey = 'see_pure_sun_disc_after_moksha_then_eat';
    }

    return {
      'applicable': true,
      'snana_required': true,
      'fresh_food_after_eclipse': true,
      'boundary_type': boundaryType,
      'local_visible_end_jd': visibleEndJd,
      'local_visible_end':
          _dateTimeFormat.format(_jdToLocalDateTime(visibleEndJd, timezone)),
      'astronomical_moksha_jd': mokshaJd,
      'astronomical_moksha':
          _dateTimeFormat.format(_jdToLocalDateTime(mokshaJd, timezone)),
      'snana_homa_after_jd': snanaAfterJd,
      'snana_homa_after':
          _dateTimeFormat.format(_jdToLocalDateTime(snanaAfterJd, timezone)),
      'food_allowed_after_jd': foodAfterJd,
      'food_allowed_after':
          _dateTimeFormat.format(_jdToLocalDateTime(foodAfterJd, timezone)),
      'food_allowed_after_key': foodAllowedAfterKey,
      'ritual_completion_requirement_key': completionRequirementKey,
      'ritual_completion_requirement': _strings[completionRequirementKey],
    };
  }

  String _resolveRitualReasonKey({
    required bool isVisible,
    required bool astroVisible,
    required bool isPenumbralOnly,
    required bool hasRitualPhase,
    required bool hasValidIntersection,
    required bool meetsMagnitude,
    required bool meetsDuration,
  }) {
    if (isVisible) {
      return 'ritually_applicable_visible_umbral';
    }
    if (isPenumbralOnly) {
      return 'penumbral_not_ritually_observed';
    }
    if (!astroVisible || !hasValidIntersection || !hasRitualPhase) {
      return 'eclipse_not_visible_at_location';
    }
    if (!meetsMagnitude) {
      return 'angulalp_below_ritual_magnitude';
    }
    if (!meetsDuration) {
      return 'visible_duration_below_half_ghati';
    }
    return 'eclipse_not_visible_at_location';
  }

  int _resolveSutakPraharCount(
    String eclipseKind,
    Map<String, dynamic> ritualBoundary,
  ) {
    if (eclipseKind == 'Solar') {
      return 4;
    }
    return ritualBoundary['grast_uday'] == true ? 4 : 3;
  }

  bool _isChudamaniYoga(
    String eclipseKind,
    double referenceJd,
    String timezone,
  ) {
    final weekday = _jdToLocalDateTime(referenceJd, timezone).weekday;
    // DateTime: Monday=1 ... Sunday=7
    if (eclipseKind == 'Solar') {
      return weekday == DateTime.sunday;
    }
    if (eclipseKind == 'Lunar') {
      return weekday == DateTime.monday;
    }
    return false;
  }

  double _nextSunriseAfter(
    double jd,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final time = _jdToLocalDateTime(jd, timezone);
    final today = _sunriseSunsetJdForDate(
        time.year, time.month, time.day, latitude, longitude, timezone);
    if (_jdToUtcFloor(today.$1).isAfter(time)) {
      return today.$1;
    }
    final next = DateTime.utc(time.year, time.month, time.day + 1);
    return _sunriseSunsetJdForDate(
            next.year, next.month, next.day, latitude, longitude, timezone)
        .$1;
  }

  double? _nextMoonriseAfter(
    double jd,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final time = _jdToLocalDateTime(jd, timezone);
    for (var offsetDays = 0; offsetDays <= 2; offsetDays++) {
      final day = DateTime.utc(time.year, time.month, time.day + offsetDays);
      final moon = _moonriseMoonsetJdForDate(
          day.year, day.month, day.day, latitude, longitude, timezone);
      final moonriseJd = moon.$1;
      if (moonriseJd != null && _jdToUtcFloor(moonriseJd).isAfter(time)) {
        return moonriseJd;
      }
    }
    return null;
  }

  Map<String, double?> _resolveSolarHorizonEventsNear(
    double phaseBeginJd,
    double phaseEndJd,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final center =
        _jdToLocalDateTime((phaseBeginJd + phaseEndJd) / 2.0, timezone);
    double? sunriseJd;
    double? sunsetJd;

    for (final offsetDays in const [-1, 0, 1]) {
      final day =
          DateTime.utc(center.year, center.month, center.day + offsetDays);
      final sun = _sunriseSunsetJdForDate(
          day.year, day.month, day.day, latitude, longitude, timezone);
      final sr = sun.$1;
      final ss = sun.$2;
      if (phaseBeginJd < sr && sr < phaseEndJd) {
        sunriseJd = sr;
      }
      if (phaseBeginJd < ss && ss < phaseEndJd) {
        sunsetJd = ss;
      }
    }

    return {'sunrise_jd': sunriseJd, 'sunset_jd': sunsetJd};
  }

  Map<String, double?> _resolveLunarHorizonEventsNear(
    double phaseBeginJd,
    double phaseEndJd,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final center =
        _jdToLocalDateTime((phaseBeginJd + phaseEndJd) / 2.0, timezone);
    double? moonriseJd;
    double? moonsetJd;

    for (final offsetDays in const [-1, 0, 1]) {
      final day =
          DateTime.utc(center.year, center.month, center.day + offsetDays);
      final moon = _moonriseMoonsetJdForDate(
          day.year, day.month, day.day, latitude, longitude, timezone);
      final mr = moon.$1;
      final ms = moon.$2;
      if (mr != null && phaseBeginJd < mr && mr < phaseEndJd) {
        moonriseJd = mr;
      }
      if (ms != null && phaseBeginJd < ms && ms < phaseEndJd) {
        moonsetJd = ms;
      }
    }

    return {'moonrise_jd': moonriseJd, 'moonset_jd': moonsetJd};
  }

  double? _resolveRitualLunarHorizonJd(
    double? partialBeginJd,
    double? partialEndJd,
    double? jmeVisibilityBoundJd,
    double? horizonJd,
  ) {
    if (partialBeginJd == null || partialEndJd == null) {
      return horizonJd ?? jmeVisibilityBoundJd;
    }
    if (horizonJd != null &&
        partialBeginJd < horizonJd &&
        horizonJd < partialEndJd) {
      return horizonJd;
    }
    if (jmeVisibilityBoundJd != null &&
        partialBeginJd < jmeVisibilityBoundJd &&
        jmeVisibilityBoundJd < partialEndJd) {
      return jmeVisibilityBoundJd;
    }
    return null;
  }

  /// Whole seconds since the Unix epoch, floored (Carbon getTimestamp).
  static int _timestamp(DateTime t) {
    final micros = t.microsecondsSinceEpoch;
    final q = micros ~/ 1000000;
    return (micros % 1000000 != 0 && micros < 0) ? q - 1 : q;
  }

  /// Sub-second part in microseconds (Carbon `u`).
  static int _microPart(DateTime t) => t.microsecondsSinceEpoch % 1000000;

  /// Carbon: (ts_end - ts_start) + (u_end - u_start) / 1e6.
  static double _preciseSecondsBetween(DateTime start, DateTime end) =>
      (_timestamp(end) - _timestamp(start)) +
      (_microPart(end) - _microPart(start)) / 1000000;

  /// PHP round() to an integer: halves are rounded away from zero.
  static int _roundHalfAwayFromZero(double value) {
    if (value >= 0.0) {
      return (value + 0.5).floor();
    }
    return (value - 0.5).ceil();
  }

  static DateTime _addFloatSeconds(DateTime time, double seconds) =>
      time.add(Duration(microseconds: _roundHalfAwayFromZero(seconds * 1e6)));

  /// Returns (start_jd, relaxed_start_jd).
  (double?, double?) _resolveSutakAnchors(
    double eclipseStartJd,
    double lat,
    double lon,
    String timezoneName,
    int praharsBefore,
  ) {
    final eventStart = _jdToLocalDateTime(eclipseStartJd, timezoneName);
    final boundaries =
        _buildPraharBoundaries(eventStart, lat, lon, timezoneName);
    final count = boundaries.length;
    if (count < 2) {
      return (null, null);
    }

    var eventTs = _timestamp(eventStart);
    for (final boundary in boundaries) {
      final boundaryTs = _timestamp(boundary);
      if ((boundaryTs - eventTs).abs() <= 120) {
        eventTs = boundaryTs;
        break;
      }
    }

    int? containingIndex;
    for (var i = 0; i < count - 1; i++) {
      if (eventTs >= _timestamp(boundaries[i]) &&
          eventTs < _timestamp(boundaries[i + 1])) {
        containingIndex = i;
        break;
      }
    }
    if (containingIndex == null &&
        eventTs == _timestamp(boundaries[count - 1])) {
      containingIndex = count - 2;
    }
    if (containingIndex == null) {
      return (null, null);
    }

    final startBoundaryIndex = containingIndex - praharsBefore;
    final segmentSeconds = _preciseSecondsBetween(
      boundaries[containingIndex],
      boundaries[containingIndex + 1],
    );
    final segmentDurationSeconds = segmentSeconds > 0.0 ? segmentSeconds : 0.0;
    final relaxedStart = segmentDurationSeconds > 0.0
        ? _addFloatSeconds(eventStart, -segmentDurationSeconds)
        : null;

    return (
      startBoundaryIndex >= 0
          ? _dateTimeToJd(boundaries[startBoundaryIndex])
          : null,
      relaxedStart != null ? _dateTimeToJd(relaxedStart) : null,
    );
  }

  List<DateTime> _buildPraharBoundaries(
    DateTime eventStart,
    double lat,
    double lon,
    String timezoneName,
  ) {
    DateTime rt(double jd) => _jdToUtcFloor(jd);
    final prevDay =
        DateTime.utc(eventStart.year, eventStart.month, eventStart.day - 1);
    final nextDay =
        DateTime.utc(eventStart.year, eventStart.month, eventStart.day + 1);
    final prevSun = _sunriseSunsetJdForDate(
        prevDay.year, prevDay.month, prevDay.day, lat, lon, timezoneName);
    final currSun = _sunriseSunsetJdForDate(eventStart.year, eventStart.month,
        eventStart.day, lat, lon, timezoneName);
    final nextSun = _sunriseSunsetJdForDate(
        nextDay.year, nextDay.month, nextDay.day, lat, lon, timezoneName);

    return [
      ..._praharaSegmentBoundaries(rt(prevSun.$1), rt(prevSun.$2), 4),
      ..._praharaSegmentBoundaries(rt(prevSun.$2), rt(currSun.$1), 4),
      ..._praharaSegmentBoundaries(rt(currSun.$1), rt(currSun.$2), 4),
      ..._praharaSegmentBoundaries(rt(currSun.$2), rt(nextSun.$1), 4),
      rt(nextSun.$1),
    ];
  }

  List<DateTime> _praharaSegmentBoundaries(
    DateTime start,
    DateTime end,
    int parts,
  ) {
    final stepSeconds = _preciseSecondsBetween(start, end) / parts;
    return List<DateTime>.generate(
      parts,
      (i) => _addFloatSeconds(start, i * stepSeconds),
    );
  }

  /// Local midnight of a civil date as a Julian Day (UT).
  double _localMidnightJd(int year, int month, int day, String timezone) {
    _ensureTimezones();
    return _dateTimeToJd(
        tz.TZDateTime(_resolveLocation(timezone), year, month, day));
  }

  /// Round-trips a JD through a microsecond-floored instant, as the
  /// reference does when it converts rise/set times to dates and back.
  double _floorJd(double jd) => _dateTimeToJd(_jdToUtcFloor(jd));

  /// (sunrise_jd, sunset_jd) for a local civil date.
  (double, double) _sunriseSunsetJdForDate(
    int year,
    int month,
    int day,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final sun = sunService.getSunriseSunsetJd(
      _localMidnightJd(year, month, day, timezone),
      latitude,
      longitude,
    );
    return (_floorJd(sun['sunrise']!), _floorJd(sun['sunset']!));
  }

  /// (moonrise_jd, moonset_jd) for a local civil date.
  (double?, double?) _moonriseMoonsetJdForDate(
    int year,
    int month,
    int day,
    double latitude,
    double longitude,
    String timezone,
  ) {
    final moon = sunService.getMoonriseMoonsetJd(
      _localMidnightJd(year, month, day, timezone),
      latitude,
      longitude,
    );
    final mr = moon['moonrise'];
    final ms = moon['moonset'];
    return (
      mr != null ? _floorJd(mr) : null,
      ms != null ? _floorJd(ms) : null,
    );
  }

  Pointer<Double> _newGeoPos(double latitude, double longitude,
      [double elevation = 0.0]) {
    final geopos = calloc<Double>(3);
    geopos[0] = longitude;
    geopos[1] = latitude;
    geopos[2] = elevation;
    return geopos;
  }

  static void _ensureTimezones() {
    if (!_timezonesInitialized) {
      tz_data.initializeTimeZones();
      _timezonesInitialized = true;
    }
  }

  /// UTC instant of a JD with the seconds fraction floored to microseconds.
  DateTime _jdToUtcFloor(double jd) => using((arena) {
        final y = arena<Int>();
        final m = arena<Int>();
        final d = arena<Int>();
        final h = arena<Int>();
        final mi = arena<Int>();
        final s = arena<Double>();
        jme.bindings
            .jme_jd_to_utc(jd, JME_CALENDAR_GREGORIAN, y, m, d, h, mi, s);
        final sec = s.value.floor();
        final micros = ((s.value - sec) * 1000000.0).floor();
        return DateTime.utc(
            y.value, m.value, d.value, h.value, mi.value, sec, 0, micros);
      });

  tz.TZDateTime _jdToLocalDateTime(double jd, String timezone) {
    _ensureTimezones();
    return tz.TZDateTime.from(_jdToUtcFloor(jd), _resolveLocation(timezone));
  }

  tz.Location _resolveLocation(String timezone) {
    try {
      return tz.getLocation(timezone);
    } on Object catch (_) {
      return tz.UTC;
    }
  }

  double _dateTimeToJd(DateTime time) {
    final utc = time.toUtc();
    final hourDecimal = utc.hour +
        (utc.minute / 60.0) +
        ((utc.second + ((utc.millisecond * 1000 + utc.microsecond) / 1000000)) /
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
    if (a == null) {
      return b;
    }
    if (b == null) {
      return a;
    }
    return b > a ? b : a;
  }

  double? _minJd(double? a, double? b) {
    if (a == null) {
      return b;
    }
    if (b == null) {
      return a;
    }
    return b < a ? b : a;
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
      return 0;
    }
    if (sep >= (sunR + moonR)) {
      return 0;
    }
    if (sep <= (sunR - moonR).abs()) {
      if (moonR >= sunR) {
        return 1;
      }
      return math.min(1, (moonR * moonR) / (sunR * sunR));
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
