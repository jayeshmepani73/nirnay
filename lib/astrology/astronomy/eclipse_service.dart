/// Port of `astronomy/eclipse_service.py`.
///
/// This mirrors the Python service exactly; the Python service follows the
/// panchang-core PHP `EclipseService`. `lib/src/engine/eclipse.dart` is the
/// engine used by the panchang screens and follows the same PHP reference.
// ignore_for_file: prefer_int_literals
library;

import 'dart:math' as math;

import '../core/core.dart' show formatDateTime;
import '../core/py_compat.dart';
import '../core/py_tz.dart';
import 'jme_compat.dart' as jme;
import 'sun_service.dart';

typedef EclipsePayload = Map<String, Object?>;

/// Python `bool(d.get(k, False))` for the bool values used here.
bool _truthy(Object? v) => v == true;

/// `EclipseService`.
class EclipseService {
  EclipseService({SunService? sunService})
      : sunService = sunService ?? SunService();

  static const double nirnayLunarEclipseMinimumMagnitude = 1.0 / 16.0;
  static const double nirnaySolarEclipseMinimumMagnitude = 1.0 / 12.0;

  /// Half a ghati (12 minutes) as a fraction of a day; equal counts as valid.
  static const double nirnayMinimumVisibleDurationDays = 12.0 / 1440.0;
  static const int eclipseLunarPenumbral = jme.eclipseLunarPenumbral;
  static const int maxSearchIterations = 2000;

  /// English texts from panchang-core `src/Core/Localization.php` ('String'
  /// en dictionary and its en overrides, and 'EclipseInstructions').
  static const Map<String, String> strings = {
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

  static const Map<String, String> eclipseInstructions = {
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
  final SunService sunService;
  final Map<String, List<EclipsePayload>> _yearCache = {};

  List<EclipsePayload> getEclipsesForYear(
      int year, double lat, double lon, String tz) {
    final cacheKey = '$year|${pyFormatF(lat, 6)}|${pyFormatF(lon, 6)}|$tz';
    final hit = _yearCache[cacheKey];
    if (hit != null) {
      return hit;
    }
    final start = jme.julday(year, 1, 1, 0.0);
    final end = jme.julday(year + 1, 1, 1, 0.0);
    final events = _getEclipsesForJdRange(start, end, lat, lon, tz);
    _yearCache[cacheKey] = events;
    return events;
  }

  /// Eclipses whose maximum lies in [start, endExclusive) (aware datetimes).
  List<EclipsePayload> getEclipsesForDateRange(PyDateTime start,
          PyDateTime endExclusive, double lat, double lon, String tz) =>
      _getEclipsesForJdRange(
          _datetimeToJd(start), _datetimeToJd(endExclusive), lat, lon, tz);

  List<EclipsePayload> _getEclipsesForJdRange(
      double start, double end, double lat, double lon, String tz) {
    if (end <= start) {
      return [];
    }
    final events = <EclipsePayload>[];
    final seen = <String, bool>{};
    for (final series in const ['lunar', 'solar']) {
      var cursor = start - 1e-6;
      var iteration = 0;
      while (cursor < end && iteration < maxSearchIterations) {
        iteration += 1;
        final pick = series == 'lunar'
            ? nextLunarEclipse(cursor, lat, lon, tz)
            : nextSolarEclipse(cursor, lat, lon, tz);
        if (pick == null) {
          cursor += 1.0;
          continue;
        }
        final jd = pick['jd']! as double;
        if (jd >= end) {
          break;
        }
        if (jd <= cursor) {
          cursor += 1.0;
          continue;
        }
        final hashKey =
            '${pyLower(pick['type']! as String)}:${pyFormatF(jd, 6)}';
        if (!seen.containsKey(hashKey)) {
          events.add(pick);
          seen[hashKey] = true;
        }
        cursor = jd + 25.0;
      }
    }
    // Python `list.sort(key=jd)` is stable.
    final indexed = [for (var i = 0; i < events.length; i++) (i, events[i])];
    indexed.sort((a, b) {
      final c = (a.$2['jd']! as double).compareTo(b.$2['jd']! as double);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return [for (final e in indexed) e.$2];
  }

  EclipsePayload? nextLunarEclipse(
      double startJd, double lat, double lon, String tz) {
    final (retFlag, tret, _) =
        jme.lunEclipseWhen(startJd, jme.calcHighPrecision, false);
    if (retFlag <= 0 || tret[0] <= startJd) {
      return null;
    }
    return _buildLunarEvent(tret, retFlag, lat, lon, tz);
  }

  EclipsePayload? nextSolarEclipse(
      double startJd, double lat, double lon, String tz) {
    final (retFlag, tret, _) =
        jme.solEclipseWhenGlob(startJd, jme.calcHighPrecision, 0, false);
    if (retFlag <= 0 || tret[0] <= startJd) {
      return null;
    }
    return _buildSolarEvent(tret, retFlag, lat, lon, tz);
  }

  EclipsePayload _buildLunarEvent(
      List<double> globalTret, int retFlag, double lat, double lon, String tz) {
    final geo = [lon, lat, 0.0];
    final jdMax = globalTret[0];
    final (retHow, attr, _) =
        jme.lunEclipseHow(jdMax, jme.calcHighPrecision, geo);
    final (retLoc, tretLoc, attrLoc, _) =
        jme.lunEclipseWhenLoc(jdMax - 1.0, jme.calcHighPrecision, geo, false);
    final same =
        retLoc > 0 && tretLoc[0] > 0 && (tretLoc[0] - jdMax).abs() < 0.5;

    final g = <String, double?>{
      'penumbral_begin_jd': _positiveOrNone(globalTret[2]),
      'partial_begin_jd': _positiveOrNone(globalTret[4]),
      'total_begin_jd': _positiveOrNone(globalTret[6]),
      'maximum_jd': jdMax,
      'total_end_jd': _positiveOrNone(globalTret[7]),
      'partial_end_jd': _positiveOrNone(globalTret[5]),
      'penumbral_end_jd': _positiveOrNone(globalTret[3]),
    };
    final l = <String, double?>{
      'penumbral_begin_jd': same ? _positiveOrNone(tretLoc[2]) : null,
      'partial_begin_jd': same ? _positiveOrNone(tretLoc[4]) : null,
      'total_begin_jd': same ? _positiveOrNone(tretLoc[6]) : null,
      'total_end_jd': same ? _positiveOrNone(tretLoc[7]) : null,
      'partial_end_jd': same ? _positiveOrNone(tretLoc[5]) : null,
      'penumbral_end_jd': same ? _positiveOrNone(tretLoc[3]) : null,
    };
    final visibilityStartJd = same && tretLoc[8] > 0 ? tretLoc[8] : null;
    final visibilityEndJd = same && tretLoc[9] > 0 ? tretLoc[9] : null;

    // Astronomical umbral phase uses global contacts (local partial end can be
    // truncated at moonset).
    final pb = g['partial_begin_jd'];
    final pe = g['partial_end_jd'];
    final mokshaJd = pe;

    final hasLp = l['partial_begin_jd'] != null &&
        l['partial_end_jd'] != null &&
        l['partial_end_jd']! > l['partial_begin_jd']!;
    final hasLt = l['total_begin_jd'] != null &&
        l['total_end_jd'] != null &&
        l['total_end_jd']! > l['total_begin_jd']!;

    final globalType = _lunarTypeFromCode(retFlag);
    String? localType;
    if (hasLt) {
      localType = 'Total';
    } else if (hasLp) {
      localType = 'Partial';
    } else if (same && visibilityStartJd != null && visibilityEndJd != null) {
      localType = 'Penumbral';
    }

    final dt = sunService.jdToDatetime(jdMax, tz);
    final hasRitualPhase = hasLp || hasLt;
    final hasNativeVisibility = visibilityStartJd != null &&
        visibilityEndJd != null &&
        visibilityEndJd > visibilityStartJd;
    // attrLoc[8] is the visibility enum; only meaningful for the same event.
    final jmeVisibilityFlag = same && pyInt(attrLoc[8]) == jme.eclipseVisible;
    final astroVisible =
        same && (jmeVisibilityFlag || hasNativeVisibility || hasRitualPhase);
    final meetsRitualMagnitude = attr[0] >= nirnayLunarEclipseMinimumMagnitude;
    final sunHorizon =
        _resolveLunarHorizonEventsNear(pb ?? jdMax, pe ?? jdMax, lat, lon, tz);
    final sunHorizonWide = _resolveLunarHorizonEventsNear(
        (pb ?? jdMax) - 0.5, (pe ?? jdMax) + 0.5, lat, lon, tz);
    final ritualMoonriseJd = _resolveRitualLunarHorizonJd(
        pb, pe, visibilityStartJd, sunHorizon.$1 ?? sunHorizonWide.$1);
    final ritualMoonsetJd = _resolveRitualLunarHorizonJd(
        pb, pe, visibilityEndJd, sunHorizon.$2 ?? sunHorizonWide.$2);
    var ritualStart = _maxJd(pb, ritualMoonriseJd ?? visibilityStartJd);
    var ritualEnd = _minJd(pe, ritualMoonsetJd ?? visibilityEndJd);
    final hasValidRitualIntersection =
        ritualStart != null && ritualEnd != null && ritualEnd > ritualStart;
    if (!hasValidRitualIntersection) {
      ritualStart = null;
      ritualEnd = null;
    }
    final visibleDuration =
        hasValidRitualIntersection ? ritualEnd! - ritualStart! : 0.0;
    final meetsDurationThreshold =
        visibleDuration >= nirnayMinimumVisibleDurationDays;
    // Sequential enum codes: equality with the penumbral code, never bit flags.
    final isPenumbralOnly = retHow == eclipseLunarPenumbral;
    final isVisible = same &&
        astroVisible &&
        hasRitualPhase &&
        hasValidRitualIntersection &&
        meetsRitualMagnitude &&
        meetsDurationThreshold &&
        !isPenumbralOnly;
    final ritualReasonKey = _resolveRitualReasonKey(
      isVisible,
      same && astroVisible,
      isPenumbralOnly,
      hasRitualPhase,
      hasValidRitualIntersection,
      meetsRitualMagnitude,
      meetsDurationThreshold,
    );
    // Vedh/sutak from sparsha (partial begin) to astronomical moksha.
    final sutakStartAnchor = pb ?? ritualStart;
    final sutakEndAnchor = mokshaJd ?? ritualEnd;
    final ritualBoundary = _buildRitualBoundaryPayload(
        'Lunar',
        ritualStart,
        ritualEnd,
        lat,
        lon,
        tz,
        isVisible,
        pb,
        pe,
        ritualMoonriseJd,
        ritualMoonsetJd);
    final sutakPraharCount = _resolveSutakPraharCount('Lunar', ritualBoundary);
    final isGrastAst = _truthy(ritualBoundary['grast_ast']);
    final isGrastUday = _truthy(ritualBoundary['grast_uday']);
    final sutakPayload = _sutak(
      sutakStartAnchor,
      sutakEndAnchor,
      sutakPraharCount,
      lat,
      lon,
      tz,
      isVisible,
      isGrastAst ? 'lunar' : null,
    );
    final horizonEvents = _buildHorizonEventsPayload(
      'Lunar',
      isVisible,
      isGrastUday,
      isGrastAst,
      pb,
      mokshaJd,
      ritualStart,
      ritualEnd,
      ritualMoonriseJd,
      ritualMoonsetJd,
      null,
      null,
      tz,
    );

    // Local penumbral sky window: geometric penumbral phase intersected with
    // the Moon above the horizon.
    final penumbralHorizon = _resolveLunarHorizonEventsNear(
      g['penumbral_begin_jd'] ?? (pb ?? jdMax),
      g['penumbral_end_jd'] ?? (pe ?? jdMax),
      lat,
      lon,
      tz,
    );
    final localPenumbralMoonriseJd = penumbralHorizon.$1 ?? ritualMoonriseJd;
    final localPenumbralMoonsetJd = penumbralHorizon.$2 ?? ritualMoonsetJd;
    final localPenumbralStartJd =
        _maxJd(g['penumbral_begin_jd'], localPenumbralMoonriseJd);
    final localPenumbralEndJd =
        _minJd(g['penumbral_end_jd'], localPenumbralMoonsetJd);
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
      'date': _isoDate(dt),
      'datetime': dt.strftime('%d/%m/%Y %I:%M:%S %p'),
      'jd': jdMax,
      'magnitudes': {
        'umbral': attr[0],
        'penumbral': attr[1],
        'ritual_minimum': nirnayLunarEclipseMinimumMagnitude,
        'meets_ritual_minimum': meetsRitualMagnitude,
      },
      'contacts': _formatContacts(g, tz),
      'durations': {
        'penumbral_seconds':
            _durationSeconds(g['penumbral_begin_jd'], g['penumbral_end_jd']),
        'partial_seconds': _durationSeconds(pb, pe),
        'total_seconds':
            _durationSeconds(g['total_begin_jd'], g['total_end_jd']),
      },
      'literally_visible': _buildLiterallyVisiblePayload(
          isVisible, ritualStart, ritualEnd, tz, horizonEvents),
      'horizon_events': horizonEvents,
      'ritual': _buildRitualTimelinePayload(
          isVisible, pb, jdMax, mokshaJd, sutakPayload, tz),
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
        'ritual_magnitude_minimum': nirnayLunarEclipseMinimumMagnitude,
        'ritual_reason_key': ritualReasonKey,
        'ritual_reason': strings[ritualReasonKey],
        'local_eclipse_type': localType,
        'retflag': retHow,
        'window': _formatVisibilityWindow(
            isVisible ? ritualStart : null, isVisible ? ritualEnd : null, tz),
        'penumbral_window': _formatVisibilityWindow(
            showPenumbralWindow ? localPenumbralStartJd : null,
            showPenumbralWindow ? localPenumbralEndJd : null,
            tz),
      },
      'sutak': sutakPayload,
      'ritual_boundary': ritualBoundary,
      'punya_kaal': _buildPunyaKaalPayload(
          isVisible, ritualStart, ritualEnd, isGrastUday, tz),
      'post_eclipse_ritual': _buildPostEclipseRitualPayload(ritualEnd, 'Lunar',
          lat, lon, tz, isVisible, ritualBoundary, mokshaJd),
      'retflag': retFlag,
    };
  }

  EclipsePayload _buildSolarEvent(
      List<double> globalTret, int retFlag, double lat, double lon, String tz) {
    final geo = [lon, lat, 0.0];
    final jdMax = globalTret[0];
    final (retLoc, tretLoc, attrLoc, _) =
        jme.solEclipseWhenLoc(jdMax - 1.0, jme.calcHighPrecision, geo, false);
    final same =
        retLoc > 0 && tretLoc[0] > 0 && (tretLoc[0] - jdMax).abs() < 0.5;
    final localMaxJd = same ? tretLoc[0] : jdMax;
    final (retHow, attr, _) =
        jme.solEclipseHow(localMaxJd, jme.calcHighPrecision, geo);
    final dt = sunService.jdToDatetime(localMaxJd, tz);
    final g = <String, double?>{
      'first_contact_jd': _positiveOrNone(globalTret[2]),
      'second_contact_jd': _positiveOrNone(globalTret[4]),
      'maximum_jd': jdMax,
      'third_contact_jd': _positiveOrNone(globalTret[5]),
      'fourth_contact_jd': _positiveOrNone(globalTret[3]),
      'sunrise_jd': null,
      'sunset_jd': null,
    };
    final l = <String, double?>{
      'first_contact_jd': same ? _positiveOrNone(tretLoc[2]) : null,
      'second_contact_jd': same ? _positiveOrNone(tretLoc[4]) : null,
      'maximum_jd': same ? localMaxJd : null,
      'third_contact_jd': same ? _positiveOrNone(tretLoc[5]) : null,
      'fourth_contact_jd': same ? _positiveOrNone(tretLoc[3]) : null,
      'sunrise_jd': null,
      'sunset_jd': null,
    };
    final dayStart = dt.replace(hour: 0, minute: 0, second: 0, microsecond: 0);
    final (localSunrise, localSunset) =
        _sunriseSunsetForDate(dayStart, lat, lon, tz);
    final localSunriseJd = _datetimeToJd(localSunrise);
    final localSunsetJd = _datetimeToJd(localSunset);

    // attrLoc[8] is the visibility enum; attrLoc[0] the local disk magnitude.
    final jmeVisibilityFlag = same && pyInt(attrLoc[8]) == jme.eclipseVisible;
    final localDiskMagnitude = same ? attrLoc[0] : 0.0;
    final hasVisibleDisk = localDiskMagnitude > 0.0;
    final meetsRitualMagnitude =
        same && localDiskMagnitude >= nirnaySolarEclipseMinimumMagnitude;
    final first = l['first_contact_jd'];
    final fourth = l['fourth_contact_jd'];
    // Visible window is clipped to local sunrise/sunset (rise/set truncation).
    var visibilityStart = _maxJd(first, localSunriseJd);
    var visibilityEnd = _minJd(fourth, localSunsetJd);
    final hasVisibleWindow = visibilityStart != null &&
        visibilityEnd != null &&
        visibilityEnd > visibilityStart;
    if (!hasVisibleWindow) {
      visibilityStart = null;
      visibilityEnd = null;
    }
    final astroVisible =
        same && (jmeVisibilityFlag || (hasVisibleDisk && hasVisibleWindow));
    final visibleDuration =
        hasVisibleWindow ? visibilityEnd! - visibilityStart! : 0.0;
    final meetsDurationThreshold =
        visibleDuration >= nirnayMinimumVisibleDurationDays;
    final isVisible = same &&
        astroVisible &&
        hasVisibleDisk &&
        hasVisibleWindow &&
        meetsRitualMagnitude &&
        meetsDurationThreshold;
    final ritualReasonKey = _resolveRitualReasonKey(
      isVisible,
      same && astroVisible,
      false,
      hasVisibleDisk,
      hasVisibleWindow,
      meetsRitualMagnitude,
      meetsDurationThreshold,
    );
    // Vedh from sparsha (first contact), sutak ends at moksha (fourth contact).
    final sutakStartAnchor = first ?? visibilityStart;
    final sutakEndAnchor = fourth ?? visibilityEnd;
    final sep = attr[2];
    final sunR = attr[3] / 7200.0;
    final moonR = attr[4] / 7200.0;
    final obscuration = _calculateSolarObscuration(sep, sunR, moonR);
    final ritualBoundary = _buildRitualBoundaryPayload('Solar', visibilityStart,
        visibilityEnd, lat, lon, tz, isVisible, first, fourth);
    final isGrastAst = _truthy(ritualBoundary['grast_ast']);
    final isGrastUday = _truthy(ritualBoundary['grast_uday']);
    final sutakPayload = _sutak(
      sutakStartAnchor,
      sutakEndAnchor,
      4,
      lat,
      lon,
      tz,
      isVisible,
      isGrastAst ? 'solar' : null,
    );
    final solarHorizon = _resolveSolarHorizonEventsNear(
        first ?? localMaxJd, fourth ?? localMaxJd, lat, lon, tz);
    final horizonEvents = _buildHorizonEventsPayload(
      'Solar',
      isVisible,
      isGrastUday,
      isGrastAst,
      first,
      fourth,
      visibilityStart,
      visibilityEnd,
      null,
      null,
      solarHorizon.$1,
      solarHorizon.$2,
      tz,
    );
    final globalType = _solarTypeFromCode(retFlag);
    final localType = same ? _solarTypeFromCode(retLoc) : null;

    return {
      'type': 'Solar',
      'eclipse_type': globalType,
      'global_eclipse_type': globalType,
      'local_eclipse_type': localType,
      'date': _isoDate(dt),
      'datetime': dt.strftime('%d/%m/%Y %I:%M:%S %p'),
      'jd': localMaxJd,
      'magnitudes': {
        'eclipse': attr[0],
        'local_eclipse': localDiskMagnitude,
        'obscuration': obscuration,
        'ritual_minimum': nirnaySolarEclipseMinimumMagnitude,
        'meets_ritual_minimum': meetsRitualMagnitude,
      },
      'contacts': _formatContacts(l, tz),
      'global_contacts': _formatContacts(g, tz),
      'durations': {
        'partial_seconds': _durationSeconds(visibilityStart, visibilityEnd),
        'total_seconds':
            _durationSeconds(l['second_contact_jd'], l['third_contact_jd']),
      },
      'literally_visible': _buildLiterallyVisiblePayload(
          isVisible, visibilityStart, visibilityEnd, tz, horizonEvents),
      'horizon_events': horizonEvents,
      'ritual': _buildRitualTimelinePayload(
          isVisible, first, localMaxJd, fourth, sutakPayload, tz),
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
        'ritual_magnitude_minimum': nirnaySolarEclipseMinimumMagnitude,
        'ritual_reason_key': ritualReasonKey,
        'ritual_reason': strings[ritualReasonKey],
        'local_eclipse_type': localType,
        'retflag': retHow,
        'window': _formatVisibilityWindow(isVisible ? visibilityStart : null,
            isVisible ? visibilityEnd : null, tz),
      },
      'sutak': sutakPayload,
      'ritual_boundary': ritualBoundary,
      'punya_kaal': _buildPunyaKaalPayload(
          isVisible, visibilityStart, visibilityEnd, isGrastUday, tz),
      'post_eclipse_ritual': _buildPostEclipseRitualPayload(visibilityEnd,
          'Solar', lat, lon, tz, isVisible, ritualBoundary, fourth),
      'retflag': retFlag,
    };
  }

  String _lunarTypeFromCode(int code) {
    if (code == jme.eclipseLunarTotal) {
      return 'Total';
    }
    if (code == jme.eclipseLunarPartial) {
      return 'Partial';
    }
    return 'Penumbral';
  }

  String _solarTypeFromCode(int code) {
    if (code == jme.eclipseSolarTotal) {
      return 'Total';
    }
    if (code == jme.eclipseSolarAnnular) {
      return 'Annular';
    }
    if (code == jme.eclipseSolarHybrid) {
      return 'Hybrid';
    }
    return 'Partial';
  }

  /// `dt.date().isoformat()`.
  static String _isoDate(PyDateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}'
      '-${dt.month.toString().padLeft(2, '0')}'
      '-${dt.day.toString().padLeft(2, '0')}';

  EclipsePayload _formatContacts(Map<String, double?> contacts, String tz) => {
        for (final e in contacts.entries)
          e.key: e.value == null
              ? null
              : {
                  'jd': e.value,
                  'time': formatDateTime(sunService.jdToDatetime(e.value!, tz)),
                },
      };

  EclipsePayload _formatVisibilityWindow(
          double? startJd, double? endJd, String tz) =>
      {
        'start_jd': startJd,
        'start': startJd != null
            ? formatDateTime(sunService.jdToDatetime(startJd, tz))
            : null,
        'end_jd': endJd,
        'end': endJd != null
            ? formatDateTime(sunService.jdToDatetime(endJd, tz))
            : null,
      };

  double _durationSeconds(double? fromJd, double? toJd) {
    if (fromJd == null || toJd == null || toJd < fromJd) {
      return 0.0;
    }
    return (toJd - fromJd) * 86400.0;
  }

  String _resolveRitualReasonKey(
    bool isVisible,
    bool astroVisible,
    bool isPenumbralOnly,
    bool hasRitualPhase,
    bool hasValidIntersection,
    bool meetsMagnitude,
    bool meetsDuration,
  ) {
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

  EclipsePayload _buildLiterallyVisiblePayload(
      bool inSky, double? startJd, double? endJd, String tz,
      [EclipsePayload? horizonEvents]) {
    final hasWindow =
        inSky && startJd != null && endJd != null && endJd > startJd;
    final payload = <String, Object?>{
      'in_sky': hasWindow,
      'above_local_horizon': hasWindow,
      'potentially_visible_to_unaided_eye': hasWindow,
      'meaning_key': 'literally_visible_geometric_above_horizon',
      'meaning': strings['literally_visible_geometric_above_horizon'],
      'window': _formatVisibilityWindow(
          hasWindow ? startJd : null, hasWindow ? endJd : null, tz),
      'duration_seconds': hasWindow ? _durationSeconds(startJd, endJd) : 0.0,
    };
    if (horizonEvents != null &&
        horizonEvents.isNotEmpty &&
        _truthy(horizonEvents['has_rise_or_set_through_eclipse'])) {
      payload['bounded_by_horizon_events'] =
          horizonEvents.containsKey('events') ? horizonEvents['events'] : [];
    }
    return payload;
  }

  EclipsePayload _buildHorizonEventsPayload(
    String eclipseKind,
    bool isVisible,
    bool grastUday,
    bool grastAst,
    double? sparshaJd,
    double? mokshaJd,
    double? literalStartJd,
    double? literalEndJd,
    double? moonriseJd,
    double? moonsetJd,
    double? sunriseJd,
    double? sunsetJd,
    String tz,
  ) {
    final events = <EclipsePayload>[];

    void add(String eventType, double? jd, String role) {
      if (jd == null) {
        return;
      }
      final instant = _formatInstant(jd, tz);
      if (instant == null) {
        return;
      }
      instant.addAll({
        'type': eventType,
        'role': role,
        'during_eclipse': true,
        'clips_literal_visibility_start': literalStartJd != null &&
            (jd - literalStartJd).abs() < (30.0 / 86400.0),
        'clips_literal_visibility_end': literalEndJd != null &&
            (jd - literalEndJd).abs() < (30.0 / 86400.0),
      });
      events.add(instant);
    }

    bool inside(double? x) =>
        x != null &&
        sparshaJd != null &&
        mokshaJd != null &&
        sparshaJd < x &&
        x < mokshaJd;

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
    final byType = <String, EclipsePayload?>{
      'moonrise': null,
      'moonset': null,
      'sunrise': null,
      'sunset': null,
    };
    for (final event in events) {
      byType[event['type']! as String] = event;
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

  EclipsePayload _buildPunyaKaalPayload(bool isVisible, double? visibleStartJd,
      double? visibleEndJd, bool isGrastUday, String tz) {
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
      'start': formatDateTime(sunService.jdToDatetime(visibleStartJd, tz)),
      'end': formatDateTime(sunService.jdToDatetime(visibleEndJd, tz)),
      'rule_key': isGrastUday
          ? 'punya_from_grast_udaya_to_visible_end'
          : 'punya_while_locally_visible',
      'note': isGrastUday
          ? strings['punya_not_before_grast_udaya']
          : strings['punya_while_eclipse_visible'],
    };
  }

  static EclipsePayload _sutakNotApplicable(String reason, String reasonKey) =>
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

  EclipsePayload _sutak(double? startJd, double? endJd, int praharsBefore,
      double lat, double lon, String tz, bool isVisible,
      [String? grastAstKind]) {
    if (!isVisible || startJd == null || endJd == null) {
      return _sutakNotApplicable(strings['eclipse_not_visible_at_location']!,
          'eclipse_not_visible_at_location');
    }
    final anchors = _resolveSutakAnchors(startJd, lat, lon, tz, praharsBefore);
    final sutakStart = anchors.$1;
    final relaxedStart = anchors.$2;
    if (sutakStart == null || relaxedStart == null) {
      return _sutakNotApplicable(
          'Unable to resolve local prahara boundaries for sutak.',
          'sutak_boundary_resolution_failed');
    }
    final String endScopeKey;
    if (grastAstKind == 'lunar') {
      endScopeKey = 'snana_homa_after_moksha_food_after_next_moonrise';
    } else if (grastAstKind == 'solar') {
      endScopeKey = 'snana_homa_after_next_sunrise_food_after_pure_sun';
    } else {
      endScopeKey = 'snana_homa_and_food_after_moksha';
    }
    String fmt(double jd) => formatDateTime(sunService.jdToDatetime(jd, tz));
    return {
      'applicable': true,
      'standard_prahars_before': praharsBefore,
      'relaxed_prahars_before': 1,
      'sparsha_jd': startJd,
      'sparsha': fmt(startJd),
      'start_jd': sutakStart,
      'end_jd': endJd,
      'start': fmt(sutakStart),
      'end': fmt(endJd),
      'end_scope_key': endScopeKey,
      'end_scope': strings[endScopeKey],
      'profile_key': 'standard_sutak',
      'profile_name': strings['standard_sutak'],
      'relaxed_start_jd': relaxedStart,
      'relaxed_end_jd': endJd,
      'relaxed_start': fmt(relaxedStart),
      'relaxed_end': fmt(endJd),
      'relaxed_profile_key': 'sutak_for_children_elderly_sick',
      'relaxed_profile_name': strings['sutak_for_children_elderly_sick'],
      'duration_hours': (startJd - sutakStart) * 24.0,
    };
  }

  EclipsePayload? _formatInstant(double? jd, String tz) {
    if (jd == null) {
      return null;
    }
    return {
      'jd': jd,
      'time': formatDateTime(sunService.jdToDatetime(jd, tz)),
    };
  }

  /// Python `d.get(k)`.
  static Object? _get(EclipsePayload d, String k) => d[k];

  EclipsePayload _buildRitualTimelinePayload(
      bool applicable,
      double? sparshaJd,
      double madhyaJd,
      double? mokshaJd,
      EclipsePayload sutakPayload,
      String tz) {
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
    final sparsha = _formatInstant(sparshaJd, tz) ?? <String, Object?>{};
    sparsha.addAll({
      'meaning_key': 'ritual_sparsha',
      'meaning': strings['ritual_sparsha']
    });
    final madhya = _formatInstant(madhyaJd, tz) ?? <String, Object?>{};
    madhya.addAll(
        {'meaning_key': 'ritual_madhya', 'meaning': strings['ritual_madhya']});
    final moksha = _formatInstant(mokshaJd, tz) ?? <String, Object?>{};
    moksha.addAll(
        {'meaning_key': 'ritual_moksha', 'meaning': strings['ritual_moksha']});
    final s = sutakPayload;
    return {
      'applicable': true,
      'sparsha': sparsha,
      'madhya': madhya,
      'moksha': moksha,
      'sutak': {
        'start_jd': _get(s, 'start_jd'),
        'start': _get(s, 'start'),
        'end_jd': _get(s, 'end_jd') ?? mokshaJd,
        'end': _get(s, 'end'),
        'prahars_before': _get(s, 'standard_prahars_before'),
        'meaning_key': 'ritual_standard_sutak',
        'meaning': strings['ritual_standard_sutak'],
        'end_scope_key': _get(s, 'end_scope_key'),
        'end_scope': _get(s, 'end_scope'),
      },
      'relaxed_sutak': {
        'start_jd': _get(s, 'relaxed_start_jd'),
        'start': _get(s, 'relaxed_start'),
        'end_jd': _get(s, 'relaxed_end_jd') ?? mokshaJd,
        'end': _get(s, 'relaxed_end'),
        'prahars_before': _get(s, 'relaxed_prahars_before') ?? 1,
        'meaning_key': 'ritual_relaxed_sutak',
        'meaning': strings['ritual_relaxed_sutak'],
      },
    };
  }

  EclipsePayload _buildRitualBoundaryPayload(
    String eclipseKind,
    double? visibleStartJd,
    double? visibleEndJd,
    double lat,
    double lon,
    String tz,
    bool isVisible, [
    double? phaseBeginJd,
    double? phaseEndJd,
    double? moonriseJd,
    double? moonsetJd,
  ]) {
    if (!isVisible || visibleStartJd == null || visibleEndJd == null) {
      return {
        'type': 'not_applicable',
        'type_key': 'not_applicable',
        'type_name': strings['not_applicable'],
        'grast_uday': false,
        'grast_ast': false,
        'rule': 'no_ritual_boundary_rule_without_local_ritual_visibility',
      };
    }
    final start = sunService.jdToDatetime(visibleStartJd, tz);
    final end = sunService.jdToDatetime(visibleEndJd, tz);
    final tzinfo = PyTzZone(tz);
    final startDay =
        tzinfo.localize(PyDateTime(start.year, start.month, start.day));
    final endDay = tzinfo.localize(PyDateTime(end.year, end.month, end.day));
    final (startSunrise, startSunset) =
        _sunriseSunsetForDate(startDay, lat, lon, tz);
    final (endSunrise, endSunset) = _sunriseSunsetForDate(endDay, lat, lon, tz);

    final sparshaJd = phaseBeginJd ?? visibleStartJd;
    final mokshaJd = phaseEndJd ?? visibleEndJd;
    final bool grastUday;
    final bool grastAst;
    final String rule;
    if (eclipseKind == 'Lunar') {
      // Lunar grast uses moonrise/moonset against the umbral (partial) phase.
      grastUday =
          moonriseJd != null && sparshaJd < moonriseJd && moonriseJd < mokshaJd;
      grastAst =
          moonsetJd != null && sparshaJd < moonsetJd && moonsetJd < mokshaJd;
      rule = 'lunar_grast_uses_moonrise_moonset_vs_partial_phase';
    } else {
      final startSunriseJd = _datetimeToJd(startSunrise);
      final endSunsetJd = _datetimeToJd(endSunset);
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
    final isChudamaniYoga = _isChudamaniYoga(eclipseKind, visibleStartJd, tz);

    final String boundaryType;
    if (grastUday && grastAst) {
      boundaryType = 'grast_uday_and_grast_ast';
    } else if (grastUday) {
      boundaryType = 'grast_uday';
    } else if (grastAst) {
      boundaryType = 'grast_ast';
    } else {
      boundaryType = 'ordinary_visible_eclipse';
    }

    final isSolar = eclipseKind == 'Solar';
    String fmt(double jd) => formatDateTime(sunService.jdToDatetime(jd, tz));
    final payload = <String, Object?>{
      'type': boundaryType,
      'type_key': boundaryType,
      'type_name': strings[boundaryType],
      'instruction_key': instructionKey,
      'scriptural_instructions': eclipseInstructions[instructionKey],
      'grast_uday': grastUday,
      'grast_ast': grastAst,
      'is_chudamani_yoga': isChudamaniYoga,
      'visible_start_jd': visibleStartJd,
      'visible_start': formatDateTime(start),
      'visible_end_jd': visibleEndJd,
      'visible_end': formatDateTime(end),
      'sunrise_jd':
          _datetimeToJd(grastUday && isSolar ? startSunrise : endSunrise),
      'sunset_jd': _datetimeToJd(grastAst && isSolar ? endSunset : startSunset),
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
        payload['sunrise_during_eclipse_jd'] = _datetimeToJd(startSunrise);
        payload['sunrise_during_eclipse'] = formatDateTime(startSunrise);
      }
      if (grastAst) {
        payload['sunset_during_eclipse_jd'] = _datetimeToJd(endSunset);
        payload['sunset_during_eclipse'] = formatDateTime(endSunset);
      }
    }
    payload['astronomical_sparsha_jd'] = sparshaJd;
    payload['astronomical_sparsha'] = fmt(sparshaJd);
    payload['astronomical_moksha_jd'] = mokshaJd;
    payload['astronomical_moksha'] = fmt(mokshaJd);
    return payload;
  }

  EclipsePayload _buildPostEclipseRitualPayload(
    double? visibleEndJd,
    String eclipseKind,
    double lat,
    double lon,
    String tz,
    bool isVisible, [
    EclipsePayload? ritualBoundary,
    double? astronomicalMokshaJd,
  ]) {
    ritualBoundary ??= {};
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

    if (_truthy(ritualBoundary['grast_ast'])) {
      if (eclipseKind == 'Solar') {
        final nextSunriseJd = _nextSunriseAfter(visibleEndJd, lat, lon, tz);
        snanaAfterJd = nextSunriseJd;
        foodAfterJd = nextSunriseJd;
        completionRequirementKey =
            'after_next_sunrise_bathe_see_pure_sun_disc_then_eat';
        foodAllowedAfterKey = 'next_local_sunrise';
      } else {
        foodAfterJd =
            _nextMoonriseAfter(visibleEndJd, lat, lon, tz) ?? mokshaJd;
        completionRequirementKey = 'after_moonrise_again_then_eat';
        foodAllowedAfterKey = 'next_local_moonrise';
      }
    } else if (_truthy(ritualBoundary['grast_uday']) &&
        eclipseKind == 'Solar') {
      completionRequirementKey = 'see_pure_sun_disc_after_moksha_then_eat';
    }
    String fmt(double jd) => formatDateTime(sunService.jdToDatetime(jd, tz));

    return {
      'applicable': true,
      'snana_required': true,
      'fresh_food_after_eclipse': true,
      'boundary_type': boundaryType,
      'local_visible_end_jd': visibleEndJd,
      'local_visible_end': fmt(visibleEndJd),
      'astronomical_moksha_jd': mokshaJd,
      'astronomical_moksha': fmt(mokshaJd),
      'snana_homa_after_jd': snanaAfterJd,
      'snana_homa_after': fmt(snanaAfterJd),
      'food_allowed_after_jd': foodAfterJd,
      'food_allowed_after': fmt(foodAfterJd),
      'food_allowed_after_key': foodAllowedAfterKey,
      'ritual_completion_requirement_key': completionRequirementKey,
      'ritual_completion_requirement': strings[completionRequirementKey],
    };
  }

  int _resolveSutakPraharCount(
      String eclipseKind, EclipsePayload ritualBoundary) {
    if (eclipseKind == 'Solar') {
      return 4;
    }
    return _truthy(ritualBoundary['grast_uday']) ? 4 : 3;
  }

  bool _isChudamaniYoga(String eclipseKind, double referenceJd, String tz) {
    // Python weekday(): Monday=0 ... Sunday=6.
    final weekday = sunService.jdToDatetime(referenceJd, tz).weekday();
    if (eclipseKind == 'Solar') {
      return weekday == 6;
    }
    if (eclipseKind == 'Lunar') {
      return weekday == 0;
    }
    return false;
  }

  double _nextSunriseAfter(double jd, double lat, double lon, String tz) {
    final time = sunService.jdToDatetime(jd, tz);
    final dayStart =
        PyTzZone(tz).localize(PyDateTime(time.year, time.month, time.day));
    final (todaySunrise, _) = _sunriseSunsetForDate(dayStart, lat, lon, tz);
    if (todaySunrise.compareTo(time) > 0) {
      return _datetimeToJd(todaySunrise);
    }
    // pytz quirk: aware + timedelta keeps the original offset.
    final nextDay = dayStart.addMicros(86400000000);
    final (nextSunrise, _) = _sunriseSunsetForDate(nextDay, lat, lon, tz);
    return _datetimeToJd(nextSunrise);
  }

  EclipsePayload _riseBirth(
          PyDateTime day, double lat, double lon, String tz) =>
      {
        'year': day.year,
        'month': day.month,
        'day': day.day,
        'hour': 0,
        'minute': 0,
        'second': 0,
        'timezone': tz,
        'latitude': lat,
        'longitude': lon,
        'elevation': 0.0,
      };

  double? _nextMoonriseAfter(double jd, double lat, double lon, String tz) {
    final time = sunService.jdToDatetime(jd, tz);
    for (final offsetDays in const [0, 1, 2]) {
      final day = time.addMicros(offsetDays * 86400000000);
      final (moonrise, _) =
          sunService.getMoonriseMoonset(_riseBirth(day, lat, lon, tz));
      if (moonrise != null && moonrise.compareTo(time) > 0) {
        return _datetimeToJd(moonrise);
      }
    }
    return null;
  }

  /// Returns (sunrise_jd, sunset_jd).
  (double?, double?) _resolveSolarHorizonEventsNear(double phaseBeginJd,
      double phaseEndJd, double lat, double lon, String tz) {
    final center =
        sunService.jdToDatetime((phaseBeginJd + phaseEndJd) / 2.0, tz);
    final centerDay = PyTzZone(tz)
        .localize(PyDateTime(center.year, center.month, center.day));
    double? sunriseJd;
    double? sunsetJd;
    for (final offsetDays in const [-1, 0, 1]) {
      final day = centerDay.addMicros(offsetDays * 86400000000);
      final (sunrise, sunset) = _sunriseSunsetForDate(day, lat, lon, tz);
      final sr = _datetimeToJd(sunrise);
      final ss = _datetimeToJd(sunset);
      if (phaseBeginJd < sr && sr < phaseEndJd) {
        sunriseJd = sr;
      }
      if (phaseBeginJd < ss && ss < phaseEndJd) {
        sunsetJd = ss;
      }
    }
    return (sunriseJd, sunsetJd);
  }

  /// Returns (moonrise_jd, moonset_jd).
  (double?, double?) _resolveLunarHorizonEventsNear(double phaseBeginJd,
      double phaseEndJd, double lat, double lon, String tz) {
    final center =
        sunService.jdToDatetime((phaseBeginJd + phaseEndJd) / 2.0, tz);
    final centerDay = PyTzZone(tz)
        .localize(PyDateTime(center.year, center.month, center.day));
    double? moonriseJd;
    double? moonsetJd;
    for (final offsetDays in const [-1, 0, 1]) {
      final day = centerDay.addMicros(offsetDays * 86400000000);
      final (moonrise, moonset) =
          sunService.getMoonriseMoonset(_riseBirth(day, lat, lon, tz));
      if (moonrise != null) {
        final c = _datetimeToJd(moonrise);
        if (phaseBeginJd < c && c < phaseEndJd) {
          moonriseJd = c;
        }
      }
      if (moonset != null) {
        final c = _datetimeToJd(moonset);
        if (phaseBeginJd < c && c < phaseEndJd) {
          moonsetJd = c;
        }
      }
    }
    return (moonriseJd, moonsetJd);
  }

  double? _resolveRitualLunarHorizonJd(double? partialBeginJd,
      double? partialEndJd, double? jmeVisibilityBoundJd, double? horizonJd) {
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

  /// UTC microseconds of 1970-01-01 counted like `PyDateTime.utcMicros`.
  static final int _unixEpochMicros = PyDateTime(1970, 1, 1).wallMicros;

  /// Whole seconds since the Unix epoch, floored (Carbon getTimestamp).
  int _timestamp(PyDateTime dt) {
    final micros = dt.utcMicros - _unixEpochMicros;
    final q = micros ~/ 1000000;
    return (micros % 1000000 != 0 && micros < 0) ? q - 1 : q;
  }

  /// Carbon: (ts_end - ts_start) + (u_end - u_start) / 1e6.
  double _preciseSecondsBetween(PyDateTime start, PyDateTime end) =>
      (_timestamp(end) - _timestamp(start)) +
      (end.microsecond - start.microsecond) / 1000000;

  /// Returns (start_jd, relaxed_start_jd).
  (double?, double?) _resolveSutakAnchors(double eclipseStartJd, double lat,
      double lon, String tz, int praharsBefore) {
    final eventStart = sunService.jdToDatetime(eclipseStartJd, tz);
    final boundaries = _buildPraharBoundaries(eventStart, lat, lon, tz);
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
    for (var idx = 0; idx < count - 1; idx++) {
      final segmentStartTs = _timestamp(boundaries[idx]);
      final segmentEndTs = _timestamp(boundaries[idx + 1]);
      if (eventTs >= segmentStartTs && eventTs < segmentEndTs) {
        containingIndex = idx;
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
    final segmentDurationSeconds = math.max(
        0.0,
        _preciseSecondsBetween(
            boundaries[containingIndex], boundaries[containingIndex + 1]));
    final relaxedStart = segmentDurationSeconds > 0.0
        ? _addFloatSeconds(eventStart, -segmentDurationSeconds)
        : null;
    return (
      startBoundaryIndex >= 0
          ? _datetimeToJd(boundaries[startBoundaryIndex])
          : null,
      relaxedStart != null ? _datetimeToJd(relaxedStart) : null,
    );
  }

  List<PyDateTime> _buildPraharBoundaries(
      PyDateTime eventStart, double lat, double lon, String tz) {
    final currentDay = PyTzZone(tz).localize(
        PyDateTime(eventStart.year, eventStart.month, eventStart.day));
    // pytz quirk: +/- timedelta keeps currentDay's offset (only the date is
    // used below).
    final previousDay = currentDay.addMicros(-86400000000);
    final nextDay = currentDay.addMicros(86400000000);
    final (previousSunrise, previousSunset) =
        _sunriseSunsetForDate(previousDay, lat, lon, tz);
    final (currentSunrise, currentSunset) =
        _sunriseSunsetForDate(currentDay, lat, lon, tz);
    final (nextSunrise, _) = _sunriseSunsetForDate(nextDay, lat, lon, tz);
    return [
      ..._praharaSegmentBoundaries(previousSunrise, previousSunset, 4),
      ..._praharaSegmentBoundaries(previousSunset, currentSunrise, 4),
      ..._praharaSegmentBoundaries(currentSunrise, currentSunset, 4),
      ..._praharaSegmentBoundaries(currentSunset, nextSunrise, 4),
      nextSunrise,
    ];
  }

  List<PyDateTime> _praharaSegmentBoundaries(
      PyDateTime start, PyDateTime end, int parts) {
    final durationSeconds = _preciseSecondsBetween(start, end);
    final stepSeconds = durationSeconds / parts;
    return [
      for (var idx = 0; idx < parts; idx++)
        _addFloatSeconds(start, idx * stepSeconds),
    ];
  }

  /// PHP round() to an integer: halves are rounded away from zero.
  static int _roundHalfAwayFromZero(double value) {
    if (value >= 0.0) {
      return (value + 0.5).floor();
    }
    return (value - 0.5).ceil();
  }

  PyDateTime _addFloatSeconds(PyDateTime time, double seconds) {
    final micros = _roundHalfAwayFromZero(seconds * 1000000);
    // pytz quirk: the wall time moves and the original offset is kept.
    return time.addMicros(micros);
  }

  (PyDateTime, PyDateTime) _sunriseSunsetForDate(
          PyDateTime date, double lat, double lon, String tz) =>
      sunService.getSunriseSunset(_riseBirth(date, lat, lon, tz));

  double _datetimeToJd(PyDateTime dt) {
    final utc = dt.astimezoneUtc();
    final hourDecimal = utc.hour +
        utc.minute / 60.0 +
        (utc.second + utc.microsecond / 1000000) / 3600.0;
    return jme.julday(utc.year, utc.month, utc.day, hourDecimal);
  }

  double? _positiveOrNone(double value) =>
      (value != 0.0 && value > 0) ? value : null;

  double? _maxJd(double? a, double? b) {
    if (a == null) {
      return b;
    }
    if (b == null) {
      return a;
    }
    // Python max(a, b): b only when b > a.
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
    x1 = math.max(-1.0, math.min(1.0, x1));
    x2 = math.max(-1.0, math.min(1.0, x2));
    final part1 = sunR * sunR * math.acos(x1);
    final part2 = moonR * moonR * math.acos(x2);
    final radicand = (-sep + sunR + moonR) *
        (sep + sunR - moonR) *
        (sep - sunR + moonR) *
        (sep + sunR + moonR);
    final part3 = 0.5 * math.sqrt(math.max(0.0, radicand));
    final overlapArea = part1 + part2 - part3;
    final sunArea = math.pi * sunR * sunR;
    return math.max(0.0, math.min(1.0, overlapArea / sunArea));
  }
}
