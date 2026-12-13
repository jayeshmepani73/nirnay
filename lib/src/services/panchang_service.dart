import 'package:nirnay_flutter/src/core/zodiac_division.dart';

import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/core/math.dart';
import 'package:nirnay_flutter/src/engine/sun.dart';
import 'package:nirnay_flutter/src/engine/panchanga.dart';
import 'package:nirnay_flutter/src/engine/kala_nirnaya.dart';
import 'package:nirnay_flutter/src/engine/eclipse.dart';
import 'package:nirnay_flutter/src/engine/hindu_month.dart';
import 'package:nirnay_flutter/src/engine/solar_windows.dart';
import 'package:nirnay_flutter/src/engine/window_builder.dart';
import 'package:nirnay_flutter/src/engine/civil_windows.dart';
import 'package:nirnay_flutter/src/engine/almanac/almanac_builder.dart';
import 'package:nirnay_flutter/src/engine/almanac/shraddha_engine.dart';
import 'package:nirnay_flutter/src/engine/bhadra.dart';
import 'package:nirnay_flutter/src/engine/civil_calendar.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';
import 'package:nirnay_flutter/src/engine/festival_rule_engine.dart';
import 'package:nirnay_flutter/src/engine/muhurta_engine.dart';
import 'package:nirnay_flutter/src/engine/classical_periods.dart';
import 'package:nirnay_flutter/src/engine/festival_data.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';
import 'package:nirnay_flutter/src/services/engine_worker.dart';

class PanchangService {
  PanchangService(this.jme)
      : sunService = SunService(jme),
        panchanga = PanchangaEngine(),
        nirnaya = KalaNirnayaEngine(0, 0),
        eclipseService = EclipseService(jme),
        hinduMonthService = HinduMonthService(SunService(jme)),
        solarWindows = SolarWindowBuilder(SunService(jme)),
        windowBuilder = WindowBuilder(SunService(jme)),
        civilWindows = CivilWindowBuilder(),
        ruleEngine = FestivalRuleEngine(jme: jme),
        classicalPeriods = ClassicalPeriodsEngine(jme);
  static const List<String> _varaNames = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  /// Static cache to avoid re-calculating the same days within an Isolate or main thread session.
  static final Map<String, Map<String, dynamic>> _snapshotCache = {};

  final JmeEph jme;
  final SunService sunService;
  final PanchangaEngine panchanga;
  final KalaNirnayaEngine nirnaya;
  final EclipseService eclipseService;
  final HinduMonthService hinduMonthService;
  final SolarWindowBuilder solarWindows;
  final WindowBuilder windowBuilder;
  final CivilWindowBuilder civilWindows;
  final FestivalRuleEngine ruleEngine;
  final ClassicalPeriodsEngine classicalPeriods;

  /// Native JME/JPL work is kept single-flight. The FFI layer is process-wide
  /// and can crash the app if multiple workers enter the native ephemeris at
  /// the same time.
  /// Runs a panchang task on the engine worker. Background tasks
  /// (prefetch) wait behind every foreground one, so a screen the user
  /// opens is never queued behind a warm-up.
  static Future<T> computeTask<T>(
    String taskType,
    Map<String, dynamic> params,
    String? jplKernelPath, {
    bool background = false,
  }) async {
    final result = await _executeIsolate(taskType, params, jplKernelPath,
        background: background);
    return result as T;
  }

  static Future<dynamic> _executeIsolate(
    String taskType,
    Map<String, dynamic> params,
    String? jplKernelPath, {
    bool background = false,
  }) {
    final payload = {
      'type': taskType,
      'params': params,
      'jplPath': jplKernelPath,
    };
    return EngineWorker.run(_panchangWorker, payload, background: background);
  }

  List<Map<String, dynamic>> _filterWindowsToRange(
    List<Map<String, dynamic>> source,
    double rangeStartJd,
    double rangeEndJd,
  ) =>
      source
          .where((window) =>
              (window['start_jd'] as double) < rangeEndJd &&
              (window['end_jd'] as double) > rangeStartJd)
          .toList(growable: false);

  Map<String, dynamic> _activeWindowAtJd(
    List<Map<String, dynamic>> windows,
    double jd, {
    required int fallbackIndex,
  }) {
    for (final window in windows) {
      final startJd = window['start_jd'] as double;
      final endJd = window['end_jd'] as double;
      if (startJd <= jd && endJd > jd) {
        return window;
      }
    }

    return {
      'index': fallbackIndex,
      'start_jd': jd,
      'end_jd': jd,
    };
  }

  List<Map<String, dynamic>> _formatNamedWindows(
    List<Map<String, dynamic>> windows,
    String Function(int index) nameBuilder, {
    int Function(int index)? indexTransform,
    int Function(int index)? phaseIndexTransform,
    String Function(int index)? aliasBuilder,
  }) =>
      windows.map((window) {
        final rawIndex = window['index'] as int;
        final formattedIndex = indexTransform?.call(rawIndex) ?? rawIndex;
        final formatted = <String, dynamic>{
          'name': nameBuilder(rawIndex),
          'alias': aliasBuilder?.call(rawIndex),
          'start_jd': window['start_jd'],
          'end_jd': window['end_jd'],
          'start_iso':
              OutputFormatter.formatJdIso(jme, window['start_jd'] as double),
          'end_iso':
              OutputFormatter.formatJdIso(jme, window['end_jd'] as double),
          'start_time':
              OutputFormatter.formatJdTime(jme, window['start_jd'] as double),
          'end_time':
              OutputFormatter.formatJdTime(jme, window['end_jd'] as double),
        };
        if (indexTransform != null) {
          formatted['index'] = formattedIndex;
        } else {
          formatted['index'] = rawIndex;
        }
        if (phaseIndexTransform != null) {
          formatted['phase_index'] = phaseIndexTransform(rawIndex);
        }
        return formatted;
      }).toList(growable: false);

  /// Moon rashi segments from [sunriseJd, nextSunriseJd), clipped to the
  /// panchang day. Usually 1 segment; 2 when the Moon changes sign mid-day.
  List<Map<String, dynamic>> _buildMoonSignSegments({
    required double sunriseJd,
    required double nextSunriseJd,
  }) {
    final rawWindows = _filterWindowsToRange(
      windowBuilder.buildMoonSignWindows(
        sunriseJd - 0.5,
        nextSunriseJd + 0.5,
      ),
      sunriseJd,
      nextSunriseJd,
    );
    if (rawWindows.isEmpty) {
      final moonLon = sunService.getBodyLongitude(sunriseJd, JME_BODY_MOON);
      final sign = rashiIndex(moonLon);
      return [
        {
          'index': sign,
          'name': OutputFormatter.signName(sign),
          'start_jd': sunriseJd,
          'end_jd': nextSunriseJd,
          'start_time': OutputFormatter.formatJdTime(jme, sunriseJd),
          'end_time': OutputFormatter.formatJdTime(jme, nextSunriseJd),
          'start_iso': OutputFormatter.formatJdIso(jme, sunriseJd),
          'end_iso': OutputFormatter.formatJdIso(jme, nextSunriseJd),
          'till_time': OutputFormatter.formatJdTime(jme, nextSunriseJd),
          'from_time': OutputFormatter.formatJdTime(jme, sunriseJd),
        },
      ];
    }

    return rawWindows.map((window) {
      final rawIndex = window['index'] as int;
      final startJd = (window['start_jd'] as num).toDouble();
      final endJd = (window['end_jd'] as num).toDouble();
      // Clip to the local panchang day [sunrise, next_sunrise).
      final clippedStart = startJd < sunriseJd ? sunriseJd : startJd;
      final clippedEnd = endJd > nextSunriseJd ? nextSunriseJd : endJd;
      return {
        'index': rawIndex,
        'name': OutputFormatter.signName(rawIndex),
        'start_jd': clippedStart,
        'end_jd': clippedEnd,
        'start_time': OutputFormatter.formatJdTime(jme, clippedStart),
        'end_time': OutputFormatter.formatJdTime(jme, clippedEnd),
        'start_iso': OutputFormatter.formatJdIso(jme, clippedStart),
        'end_iso': OutputFormatter.formatJdIso(jme, clippedEnd),
        'till_time': OutputFormatter.formatJdTime(jme, clippedEnd),
        'from_time': OutputFormatter.formatJdTime(jme, clippedStart),
      };
    }).toList(growable: false);
  }

  /// Dual-line display when the Moon changes rashi during the day, e.g.
  /// "Vrischika till 07:30:12 AM\nDhanu from 07:30:12 AM".
  String _formatMoonSignDisplay(
    List<Map<String, dynamic>> segments, {
    String? fallbackName,
  }) {
    if (segments.isEmpty) {
      return fallbackName ?? '';
    }
    if (segments.length == 1) {
      return segments.first['name']?.toString() ?? fallbackName ?? '';
    }
    final lines = <String>[];
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final name = seg['name']?.toString() ?? '';
      if (name.isEmpty) continue;
      if (i == 0) {
        lines.add('$name till ${seg['till_time']}');
      } else {
        lines.add('$name from ${seg['from_time']}');
      }
    }
    return lines.join('\n');
  }

  Map<String, dynamic> _buildMonthCalendarTithiDisplay(
    Map<String, dynamic> snapshot,
  ) {
    final sunriseTithi = snapshot['Tithi'] as Map<String, dynamic>? ?? const {};
    final windows =
        (snapshot['Tithi_Windows'] as List?)?.cast<Map<String, dynamic>>() ??
            const [];
    final ctx =
        snapshot['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final sunriseJd = (ctx['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final nextSunriseJd = (ctx['next_sunrise_jd'] as num?)?.toDouble() ?? 0.0;

    final sunriseIndex = sunriseTithi['index'] as int? ?? 0;
    final indexes = <int>[sunriseIndex];
    final phaseIndexes = <int>[((sunriseIndex - 1) % 15) + 1];
    final names = <String>[sunriseTithi['name']?.toString() ?? ''];
    Map<String, dynamic>? kshayaTithi;

    for (final window in windows) {
      final windowIndex = window['index'] as int? ?? 0;
      if (windowIndex == 0 || windowIndex == sunriseIndex) {
        continue;
      }

      final windowStartJd = (window['start_jd'] as num?)?.toDouble() ?? 0.0;
      final windowEndJd = (window['end_jd'] as num?)?.toDouble() ?? 0.0;
      if (windowStartJd <= sunriseJd) {
        continue;
      }

      if (windowEndJd < nextSunriseJd) {
        final paksha = windowIndex > 15 ? 'Krishna' : 'Shukla';
        indexes.add(windowIndex);
        phaseIndexes.add(
          (window['phase_index'] as int?) ??
              (windowIndex > 15 ? windowIndex - 15 : windowIndex),
        );
        names.add(window['name']?.toString() ?? '');
        kshayaTithi = {
          'index': windowIndex,
          'phase_index': (window['phase_index'] as int?) ??
              (windowIndex > 15 ? windowIndex - 15 : windowIndex),
          'name': window['name'],
          'paksha': paksha,
          'paksha_name': OutputFormatter.pakshaNameEn(paksha),
          'start_jd': windowStartJd,
          'end_jd': windowEndJd,
          'start_iso': window['start_iso'],
          'end_iso': window['end_iso'],
        };
      }
    }

    return {
      'display': indexes.join('/'),
      'indexes': indexes,
      'phase_indexes': phaseIndexes,
      'names': names,
      'has_multiple_tithis': indexes.length > 1,
      'has_kshaya_tithi': kshayaTithi != null,
      'kshaya_tithi': kshayaTithi,
    };
  }

  Map<String, dynamic> _decorateSnapshotWithEkadashiObservance(
    Map<String, dynamic> snapshot,
  ) {
    final observance = _buildEkadashiObservance(snapshot);
    if (observance == null) {
      return snapshot;
    }

    return {
      ...snapshot,
      'Ekadashi_Observance': observance,
      'Dharma_Sindhu': {
        'Ekadashi_Observance': observance,
      },
    };
  }

  Map<String, dynamic>? _buildEkadashiObservance(
    Map<String, dynamic> snapshot,
  ) {
    final tithi = snapshot['Tithi'] as Map<String, dynamic>? ?? const {};
    final ctx =
        snapshot['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final windows =
        (snapshot['Tithi_Windows'] as List?)?.cast<Map<String, dynamic>>() ??
            const [];
    final hinduCalendar =
        snapshot['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};

    final tithiNumber = (tithi['index'] as int?) ?? 0;
    final phaseTithi = ((tithiNumber - 1) % 15) + 1;
    if (phaseTithi != 11 && phaseTithi != 12) {
      return null;
    }

    final tithiStartJd = (ctx['tithi_start_jd'] as num?)?.toDouble();
    final tithiEndJd = (ctx['tithi_end_jd'] as num?)?.toDouble();
    final prevTithiEndJd = (ctx['prev_tithi_end_jd'] as num?)?.toDouble();
    final sunriseJd = (ctx['sunrise_jd'] as num?)?.toDouble();
    final nextSunriseJd = (ctx['next_sunrise_jd'] as num?)?.toDouble();
    final previousSunriseJd = (ctx['previous_sunrise_jd'] as num?)?.toDouble();
    final thirdSunriseJd = (ctx['third_sunrise_jd'] as num?)?.toDouble();
    final dvadashiEndJd =
        phaseTithi == 11 ? _findTithiWindowEnd(windows, tithiNumber + 1) : null;
    final dashamiStartJd = phaseTithi == 11
        ? _findTithiWindowStart(windows, tithiNumber - 1)
        : null;
    final followingPakshaEndVriddhi =
        phaseTithi == 11 && tithiEndJd != null && sunriseJd != null
            ? _followingPakshaEndTithiHasVriddhi(
                tithiNumber,
                tithiEndJd,
                sunriseJd,
                (ctx['observer_latitude'] as num?)?.toDouble(),
                (ctx['observer_longitude'] as num?)?.toDouble(),
              )
            : null;

    if (tithiStartJd == null ||
        tithiEndJd == null ||
        prevTithiEndJd == null ||
        sunriseJd == null ||
        nextSunriseJd == null) {
      return null;
    }

    final viddha = nirnaya.determineViddhaTithi(
      tithiNumber,
      tithiStartJd,
      tithiEndJd,
      sunriseJd,
      nextSunriseJd,
      prevTithiEndJd,
    );

    final smarta = phaseTithi == 11
        ? nirnaya.determineEkadashi(
            tithiStartJd,
            tithiEndJd,
            prevTithiEndJd,
            tithiEndJd,
            sunriseJd,
            nextSunriseJd,
            tradition: 'Smarta',
            previousSunriseJd: previousSunriseJd,
            sunsetJd: (ctx['sunset_jd'] as num?)?.toDouble(),
            dvadashiEndJd: dvadashiEndJd,
            thirdSunriseJd: thirdSunriseJd,
            dashamiStartJd: dashamiStartJd,
            followingPakshaEndVriddhi: followingPakshaEndVriddhi,
          )
        : null;
    final vaishnava = phaseTithi == 11
        ? nirnaya.determineEkadashi(
            tithiStartJd,
            tithiEndJd,
            prevTithiEndJd,
            tithiEndJd,
            sunriseJd,
            nextSunriseJd,
            tradition: 'Vaishnava',
            previousSunriseJd: previousSunriseJd,
            sunsetJd: (ctx['sunset_jd'] as num?)?.toDouble(),
            dvadashiEndJd: dvadashiEndJd,
            thirdSunriseJd: thirdSunriseJd,
            dashamiStartJd: dashamiStartJd,
            followingPakshaEndVriddhi: followingPakshaEndVriddhi,
          )
        : null;

    Map<String, dynamic>? parana;
    if (phaseTithi == 11) {
      if (dvadashiEndJd != null) {
        parana = _buildEkadashiParanaPayload(
          dvadashiStartJd: tithiEndJd,
          dvadashiEndJd: dvadashiEndJd,
          sunriseJd: nextSunriseJd,
          startsTomorrow: true,
          monthAmanta: hinduCalendar['Month_Amanta']?.toString(),
          paksha: tithi['paksha']?.toString(),
          paranaDaySunsetJd: (ctx['next_sunset_jd'] as num?)?.toDouble(),
        );
      }
    } else {
      parana = _buildEkadashiParanaPayload(
        dvadashiStartJd: tithiStartJd,
        dvadashiEndJd: tithiEndJd,
        sunriseJd: sunriseJd,
        startsTomorrow: false,
        monthAmanta: hinduCalendar['Month_Amanta']?.toString(),
        paksha: tithi['paksha']?.toString(),
        paranaDaySunsetJd: (ctx['sunset_jd'] as num?)?.toDouble(),
      );
    }

    return {
      'phase_tithi_number': phaseTithi,
      'phase_tithi_name': phaseTithi == 11 ? 'Ekadashi' : 'Dwadashi',
      'phase_tithi_name_key': phaseTithi == 11 ? 'Ekadashi' : 'Dwadashi',
      'viddha_tithi_analysis': _localizeViddhaAnalysis(viddha),
      'ekadashi_smarta': _localizeEkadashiNirnaya(smarta),
      'ekadashi_vaishnava': _localizeEkadashiNirnaya(vaishnava),
      'fasting_guidance': _buildFastingGuidance(
          phaseTithi,
          hinduCalendar['Month_Amanta']?.toString(),
          tithi['paksha']?.toString()),
      'parana': parana,
    };
  }

  Map<String, dynamic> _buildFastingGuidance(
      int phaseTithi, String? monthAmanta, String? paksha) {
    final guidanceKeys = <String>[
      'satsangi_ekadashi_standard_fast_guidance',
      'satsangi_ekadashi_unable_allowance_guidance',
    ];

    var normalizedMonth =
        (monthAmanta ?? '').replaceAll(RegExp(r'\s*\(.*?\)\s*'), '').trim();
    normalizedMonth = normalizedMonth
        .replaceAll('Ā', 'A')
        .replaceAll('ā', 'a')
        .replaceAll('Ś', 'Sh')
        .replaceAll('ś', 'sh')
        .replaceAll('Ṣ', 'Sh')
        .replaceAll('ṣ', 'sh');
    normalizedMonth =
        normalizedMonth.replaceAll(RegExp('[^A-Za-z]'), '').toLowerCase();

    if (phaseTithi == 11 &&
        paksha == 'Shukla' &&
        normalizedMonth == 'kartika') {
      guidanceKeys.add('satsangi_prabodhini_strict_fast_guidance');
    }

    return {
      'profile': 'satsangi_jeevan_ekadashi',
      'guidance_keys': guidanceKeys,
      'guidance': guidanceKeys.map(_nirnayaLabel).toList(),
      'source_refs': [
        'Satsangi Jeevan 3.32.84-87',
        'Satsangi Jeevan 3.32.160-175'
      ],
    };
  }

  double? _findTithiWindowEnd(
    List<Map<String, dynamic>> windows,
    int absoluteTithiIndex,
  ) {
    for (final window in windows) {
      if ((window['index'] as int?) == absoluteTithiIndex) {
        return (window['end_jd'] as num?)?.toDouble();
      }
    }

    return null;
  }

  double? _findTithiWindowStart(
    List<Map<String, dynamic>> windows,
    int absoluteTithiIndex,
  ) {
    for (final window in windows) {
      if ((window['index'] as int?) == absoluteTithiIndex) {
        return (window['start_jd'] as num?)?.toDouble();
      }
    }

    return null;
  }

  bool _followingPakshaEndTithiHasVriddhi(
    int ekadashiTithiNumber,
    double searchFromJd,
    double sunriseJd,
    double? observerLatitude,
    double? observerLongitude,
  ) {
    if (observerLatitude == null || observerLongitude == null) {
      return false;
    }

    final pakshaEndTithiNumber = ekadashiTithiNumber <= 15 ? 15 : 30;
    final pakshaEndStartAngle = (pakshaEndTithiNumber - 1) * 12.0;
    final pakshaEndEndAngle = pakshaEndTithiNumber * 12.0;

    final pakshaEndStartJd = TransitEngine.findAngleCrossing(
      searchFromJd + 0.000001,
      pakshaEndStartAngle,
      1,
      (jd) => TransitEngine.getMoonSunAngle(jme, jd),
    );
    final pakshaEndEndJd = TransitEngine.findAngleCrossing(
      pakshaEndStartJd + 0.000001,
      pakshaEndEndAngle,
      1,
      (jd) => TransitEngine.getMoonSunAngle(jme, jd),
    );

    var sunrisesInPakshaEnd = 0;
    for (var dayOffset = 1; dayOffset <= 7; dayOffset++) {
      final futureSunriseJd = sunService.getSunriseSunsetJd(
        sunriseJd + dayOffset,
        observerLatitude,
        observerLongitude,
      )['sunrise'];
      if (futureSunriseJd != null &&
          pakshaEndStartJd <= futureSunriseJd &&
          futureSunriseJd < pakshaEndEndJd) {
        sunrisesInPakshaEnd++;
      }
    }

    return sunrisesInPakshaEnd >= 2;
  }

  Map<String, Map<String, String>> _formatTwilights(
      Map<String, Map<String, double>> raw) {
    final formatted = <String, Map<String, String>>{};
    raw.forEach((key, value) {
      formatted[key] = {
        'dawn': OutputFormatter.formatJdTime(jme, value['dawn'] ?? 0.0),
        'dusk': OutputFormatter.formatJdTime(jme, value['dusk'] ?? 0.0),
      };
    });
    return formatted;
  }

  Map<String, String> _formatSolarTransits(Map<String, double> raw) => {
        'noon': OutputFormatter.formatJdTime(jme, raw['solar_noon'] ?? 0.0),
        'midnight':
            OutputFormatter.formatJdTime(jme, raw['solar_midnight'] ?? 0.0),
      };

  Map<String, dynamic> _buildEkadashiParanaPayload({
    required double dvadashiStartJd,
    required double dvadashiEndJd,
    required double sunriseJd,
    required bool startsTomorrow,
    String? monthAmanta,
    String? paksha,
    double? paranaDaySunsetJd,
  }) {
    final activeRestrictions =
        nirnaya.activeRestrictedNakshatraPadas(monthAmanta, paksha);
    final hariVasaraEndJd =
        dvadashiStartJd + ((dvadashiEndJd - dvadashiStartJd) / 4.0);
    final paranaStartJd = math.max(sunriseJd, hariVasaraEndJd);
    // Restricted padas are collected over the whole parana span, including
    // a pada that begins after the next sunrise (panchang-core
    // collectNakshatraPadaIntervals(paranaStart, dvadashiEnd)).
    final padaWindows = windowBuilder.buildNakshatraPadaWindows(
      paranaStartJd - 0.02,
      dvadashiEndJd + 0.02,
    );
    final nakshatraPadas = <Map<String, dynamic>>[
      for (final window in padaWindows)
        {
          'name': OutputFormatter.nakshatraPadaName(window['index'] as int),
          'start_jd': window['start_jd'],
          'end_jd': window['end_jd'],
        },
    ];
    final restrictedWindows = _collectEkadashiRestrictedWindows(
      nakshatraPadas,
      paranaStartJd,
      dvadashiEndJd,
      activeRestrictions,
    );

    final payload = nirnaya.buildParanaPayload(
      dvadashiStartJd,
      dvadashiEndJd,
      sunriseJd,
      startsTomorrow: startsTomorrow,
      monthAmanta: monthAmanta,
      paksha: paksha,
      restrictedWindows: restrictedWindows,
      paranaDaySunsetJd: paranaDaySunsetJd,
    );

    return _formatParanaPayload(payload);
  }

  List<Map<String, dynamic>> _collectEkadashiRestrictedWindows(
    List<Map<String, dynamic>> nakshatraPadas,
    double rangeStartJd,
    double rangeEndJd,
    Map<String, List<int>> activeRestrictions,
  ) {
    if (activeRestrictions.isEmpty || rangeEndJd <= rangeStartJd) {
      return const [];
    }

    final blocked = <Map<String, dynamic>>[];
    for (final interval in nakshatraPadas) {
      final name = interval['name']?.toString() ?? '';
      final match = RegExp(r'^(.*?)\s+Pada\s+(\d+)$').firstMatch(name);
      if (match == null) {
        continue;
      }

      final nakshatra = match.group(1)?.trim() ?? '';
      final pada = int.tryParse(match.group(2) ?? '');
      if (pada == null ||
          !activeRestrictions.containsKey(nakshatra) ||
          !activeRestrictions[nakshatra]!.contains(pada)) {
        continue;
      }

      final startJd = (interval['start_jd'] as num?)?.toDouble();
      final endJd = (interval['end_jd'] as num?)?.toDouble();
      if (startJd == null || endJd == null) {
        continue;
      }

      final clippedStart = math.max(rangeStartJd, startJd);
      final clippedEnd = math.min(rangeEndJd, endJd);
      if (clippedEnd <= clippedStart) {
        continue;
      }

      blocked.add({
        'nakshatra': nakshatra,
        'pada': pada,
        'start_jd': clippedStart,
        'end_jd': clippedEnd,
      });
    }

    blocked.sort(
        (a, b) => (a['start_jd'] as double).compareTo(b['start_jd'] as double));
    return blocked;
  }

  Map<String, dynamic> _localizeViddhaAnalysis(Map<String, dynamic> analysis) =>
      {
        ...analysis,
        'status_label': _nirnayaLabel(analysis['status']?.toString()),
        'tithi_name_label': analysis['tithi_name']?.toString(),
      };

  Map<String, dynamic>? _localizeEkadashiNirnaya(
    Map<String, dynamic>? report,
  ) {
    if (report == null) {
      return null;
    }

    return {
      ...report,
      'tradition_label': _nirnayaLabel(report['tradition']?.toString()),
      'status_label': _nirnayaLabel(report['status']?.toString()),
      'fasting_day_label': _nirnayaLabel(report['fasting_day']?.toString()),
    };
  }

  Map<String, dynamic> _formatParanaPayload(Map<String, dynamic> payload) {
    Map<String, dynamic> formatWindow(Map<String, dynamic> window) => {
          ...window,
          if (window['start_jd'] != null)
            'start': OutputFormatter.formatJdIso(
              jme,
              (window['start_jd'] as num).toDouble(),
            ),
          if (window['end_jd'] != null)
            'end': OutputFormatter.formatJdIso(
              jme,
              (window['end_jd'] as num).toDouble(),
            ),
        };

    final restrictedWindows =
        ((payload['restricted_windows'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(formatWindow)
            .toList(growable: false);
    final paranaWindows = ((payload['parana_windows'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(formatWindow)
        .toList(growable: false);
    final preferredWindows =
        ((payload['preferred_parana_windows'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(formatWindow)
            .toList(growable: false);

    final formatted = {
      ...payload,
      'hari_vasara_start': OutputFormatter.formatJdIso(
        jme,
        (payload['hari_vasara_start_jd'] as num).toDouble(),
      ),
      'hari_vasara_end': OutputFormatter.formatJdIso(
        jme,
        (payload['hari_vasara_end_jd'] as num).toDouble(),
      ),
      'hari_vasara_classification_label':
          _nirnayaLabel(payload['hari_vasara_classification']?.toString()),
      'parana_start': payload['parana_start_jd'] != null
          ? OutputFormatter.formatJdIso(
              jme,
              (payload['parana_start_jd'] as num).toDouble(),
            )
          : null,
      'parana_end': payload['parana_end_jd'] != null
          ? OutputFormatter.formatJdIso(
              jme,
              (payload['parana_end_jd'] as num).toDouble(),
            )
          : null,
      'preferred_parana_start': payload['preferred_parana_start_jd'] != null
          ? OutputFormatter.formatJdIso(
              jme,
              (payload['preferred_parana_start_jd'] as num).toDouble(),
            )
          : null,
      'preferred_parana_end': payload['preferred_parana_end_jd'] != null
          ? OutputFormatter.formatJdIso(
              jme,
              (payload['preferred_parana_end_jd'] as num).toDouble(),
            )
          : null,
      'restricted_windows': restrictedWindows,
      'parana_windows': paranaWindows,
      'preferred_parana_windows': preferredWindows,
    };

    final daytimePreference =
        formatted['daytime_preference_rule'] as Map<String, dynamic>?;
    if (daytimePreference != null) {
      formatted['daytime_preference_rule'] = {
        ...daytimePreference,
        'rule_label': _nirnayaLabel(daytimePreference['rule_key']?.toString()),
      };
    }

    return formatted;
  }

  String? _nirnayaLabel(String? raw) {
    if (raw == null || raw.isEmpty) {
      return raw;
    }

    const labels = {
      'Shuddha': 'Shuddha',
      'Viddha': 'Viddha',
      'Kshaya': 'Kshaya',
      'Smarta': 'Smarta',
      'Vaishnava': 'Vaishnava',
      'Today': 'Today',
      'Next Day': 'Next Day',
      'Tomorrow': 'Tomorrow',
      'Tomorrow_Mahadvadashi': 'Tomorrow Mahadwadashi',
      'Shuddha_Ekadashi': 'Shuddha Ekadashi',
      'Viddha_Ekadashi': 'Viddha Ekadashi',
      'Vriddhi_Ekadashi': 'Vriddhi Ekadashi',
      'Kshaya_Ekadashi': 'Kshaya Ekadashi',
      'Ekadashi_Next_Day': 'Ekadashi Next Day',
      'Unmillani_Mahadvadashi': 'Unmillani Mahadwadashi',
      'Harivasara': 'Harivasara',
      'Tithyavasara': 'Tithyavasara',
      'pratah_kala_first_six_ghatis': 'Pratah Kala First Six Ghatis',
      'standard_dvadashi_parana': 'Standard Dwadashi Parana',
      'satsangi_ekadashi_standard_fast_guidance': 'Standard Fast Guidance',
      'satsangi_ekadashi_unable_allowance_guidance':
          'Unable Allowance Guidance',
      'satsangi_prabodhini_strict_fast_guidance':
          'Prabodhini Strict Fast Guidance',
    };

    return labels[raw] ?? raw.replaceAll('_', ' ');
  }

  /// Helper API: Calculate festival/month snapshot for a specific civil day.
  Map<String, dynamic> _getDailySnapshot(
    DateTime date,
    double lat,
    double lon, {
    bool lightweight = false,
    String calendarType = 'amanta',
    DateTime? moment,
  }) {
    final normalizedCalendarType =
        calendarType.toLowerCase() == 'purnimanta' ? 'purnimanta' : 'amanta';
    final civilDate = DateTime(date.year, date.month, date.day);
    final startJd = _toJdStartOfDay(civilDate);
    final endJd = startJd + 1.0;

    // HIGH SPEED OPTIMIZATION:
    // For yearly lists and calendar grids, we don't need the exact second of sunrise.
    // Using 6:00 AM (startJd + 0.25) as a proxy for sunrise saves 3 heavy iterative searches per day.
    final double sunrise;
    final double sunset;
    final double previousSunrise;
    final double nextSunrise;
    final double thirdSunrise;

    final riseSet = sunService.getSunriseSunsetJd(startJd, lat, lon);
    final previousRiseSet =
        sunService.getSunriseSunsetJd(startJd - 1.0, lat, lon);
    final nextRiseSet = sunService.getSunriseSunsetJd(startJd + 1.0, lat, lon);
    final thirdRiseSet = sunService.getSunriseSunsetJd(startJd + 2.0, lat, lon);
    sunrise = riseSet['sunrise']!;
    sunset = riseSet['sunset']!;
    previousSunrise = previousRiseSet['sunrise']!;
    nextSunrise = nextRiseSet['sunrise']!;
    thirdSunrise = thirdRiseSet['sunrise']!;

    // Festival/vrat resolution needs Moonset_JD for Chandra Darshana
    // visibility, so lightweight snapshots must still carry moonrise/moonset.
    final moonRiseSet = sunService.getMoonriseMoonsetJd(startJd, lat, lon);
    final previousMoonRiseSet =
        sunService.getMoonriseMoonsetJd(startJd - 1.0, lat, lon);

    final sunLonAtSunrise = sunService.getBodyLongitude(sunrise, JME_BODY_SUN);
    final moonLonAtSunrise =
        sunService.getBodyLongitude(sunrise, JME_BODY_MOON);

    final sunLonAtSunset = sunService.getBodyLongitude(sunset, JME_BODY_SUN);
    final moonLonAtSunset = sunService.getBodyLongitude(sunset, JME_BODY_MOON);
    var moonSunAngleAtSunset = (moonLonAtSunset - sunLonAtSunset) % 360.0;
    if (moonSunAngleAtSunset < 0) moonSunAngleAtSunset += 360.0;
    final moonIlluminationAtSunset =
        (1.0 - math.cos(moonSunAngleAtSunset * math.pi / 180.0)) / 2.0;
    final previousSunset = (previousRiseSet['sunset']! as num).toDouble();
    final prevSunLonAtSunset =
        sunService.getBodyLongitude(previousSunset, JME_BODY_SUN);
    final prevMoonLonAtSunset =
        sunService.getBodyLongitude(previousSunset, JME_BODY_MOON);
    var prevMoonSunAngleAtSunset =
        (prevMoonLonAtSunset - prevSunLonAtSunset) % 360.0;
    if (prevMoonSunAngleAtSunset < 0) {
      prevMoonSunAngleAtSunset += 360.0;
    }
    final prevMoonIlluminationAtSunset =
        (1.0 - math.cos(prevMoonSunAngleAtSunset * math.pi / 180.0)) / 2.0;

    final tithiIndex =
        panchanga.calculateTithi(sunLonAtSunrise, moonLonAtSunrise);
    final paksha = tithiIndex <= 15 ? 'Shukla' : 'Krishna';
    final nakshatraIndex = panchanga.calculateNakshatra(moonLonAtSunrise);
    final yogaIndex =
        panchanga.calculateYoga(sunLonAtSunrise, moonLonAtSunrise);
    final karanaIndex =
        panchanga.calculateKarana(sunLonAtSunrise, moonLonAtSunrise);
    final varaIndex = panchanga.calculateVara(
      civilDate.add(const Duration(hours: 12)),
      sunrise,
      startJd + 0.5,
    );

    // HIGH SPEED OPTIMIZATION:
    // Hindu Month boundary search is very expensive.
    // For lists, we use a cached value or a simpler lookup if possible.
    final hinduMonth = hinduMonthService.getTrueHinduMonth(sunrise);

    final tithiWindows = _filterWindowsToRange(
      windowBuilder.buildTithiWindows(sunrise - 1.0, nextSunrise + 1.0),
      sunrise,
      nextSunrise,
    );
    final nakshatraWindows = _filterWindowsToRange(
      windowBuilder.buildNakshatraWindows(sunrise - 1.0, nextSunrise + 1.0),
      sunrise,
      nextSunrise,
    );

    final List<Map<String, dynamic>> nakshatraPadaWindows;
    final List<Map<String, dynamic>> yogaWindows;
    final List<Map<String, dynamic>> karanaWindows;

    // Nakshatra padas are required for Vaishnava Ekadashi even in lightweight
    // yearly mode (ISKCON / Mahadwadashi derivation).
    nakshatraPadaWindows = _filterWindowsToRange(
      windowBuilder.buildNakshatraPadaWindows(sunrise - 0.5, nextSunrise + 0.5),
      sunrise,
      nextSunrise,
    );
    if (lightweight) {
      // Vyatipata and Vaidhriti shraddha need the yoga timeline even on the
      // yearly pass. Karana windows stay off in that mode.
      yogaWindows = _filterWindowsToRange(
        windowBuilder.buildYogaWindows(sunrise - 1.0, nextSunrise + 1.0),
        sunrise,
        nextSunrise,
      );
      karanaWindows = const [];
    } else {
      yogaWindows = _filterWindowsToRange(
        windowBuilder.buildYogaWindows(sunrise - 1.0, nextSunrise + 1.0),
        sunrise,
        nextSunrise,
      );
      karanaWindows = _filterWindowsToRange(
        windowBuilder.buildKaranaWindows(sunrise - 1.0, nextSunrise + 1.0),
        sunrise,
        nextSunrise,
      );
    }

    final activeTithiWindow = _activeWindowAtJd(
      tithiWindows,
      sunrise,
      fallbackIndex: tithiIndex,
    );

    // Find the nakshatra window active at sunrise for Varjyam/Amrita calculations
    Map<String, dynamic>? activeNakshatraWindow;
    for (final w in nakshatraWindows) {
      final wStart = w['start_jd'] as double;
      final wEnd = w['end_jd'] as double;
      if (sunrise >= wStart && sunrise < wEnd) {
        activeNakshatraWindow = w;
        break;
      }
    }
    if (activeNakshatraWindow == null && nakshatraWindows.isNotEmpty) {
      // Fallback to first overlapping
      activeNakshatraWindow = nakshatraWindows.firstWhere(
        (w) =>
            (w['end_jd'] as double) > sunrise &&
            (w['start_jd'] as double) < nextSunrise,
        orElse: () => nakshatraWindows.first,
      );
    }

    final nakshatraPada = panchanga.calculateNakshatraPada(moonLonAtSunrise);

    final currentSign =
        rashiIndex(sunService.getBodyLongitude(startJd, JME_BODY_SUN));
    final nextSign =
        rashiIndex(sunService.getBodyLongitude(endJd, JME_BODY_SUN));
    double? sankrantiJd;
    int? sankrantiRashi;
    if (currentSign != nextSign) {
      final targetAngle = nextSign * 30.0;
      final crossing = TransitEngine.findAngleCrossing(
        startJd,
        targetAngle,
        1,
        (jd) => sunService.getBodyLongitude(jd, JME_BODY_SUN),
      );
      if (crossing >= startJd && crossing < endJd) {
        sankrantiJd = crossing;
        sankrantiRashi = nextSign;
      }
    }
    final moonriseDate = moonRiseSet['moonrise'] != null
        ? OutputFormatter.formatJdLocalDate(jme, moonRiseSet['moonrise']!)
        : null;
    final moonsetDate = moonRiseSet['moonset'] != null
        ? OutputFormatter.formatJdLocalDate(jme, moonRiseSet['moonset']!)
        : null;
    final moonsetDayRelation = moonriseDate != null && moonsetDate != null
        ? (moonriseDate == moonsetDate ? 'same_day' : 'next_day')
        : null;

    // Era years from Amānta month start (Chaitradi / Kartika) — panchang-core 11.0.0.
    final amantaStartJd =
        (hinduMonth['Start_Amavasya_JD'] as num?)?.toDouble() ??
            (hinduMonth['Amanta_Start_JD'] as num?)?.toDouble();
    final amantaIndex = (hinduMonth['Amanta_Index'] as num?)?.toInt() ?? 0;
    late final Map<String, int> eraYears;
    if (amantaStartJd != null) {
      final amantaStartLocal = jme.jdToUtcDateTime(amantaStartJd).toLocal();
      eraYears = CivilCalendarService.resolveEraYearsFromAmantaContext(
        amantaStartLocal,
        amantaIndex,
      );
    } else {
      // Fallback civil approximation if month start JD missing.
      final civil = CivilCalendarService.getSamvat(
        civilDate.year,
        civilDate.month,
      );
      final v = civil['Vikram_Samvat'] as int;
      eraYears = {
        'Vikram_Samvat': v,
        'Saka_Samvat': civil['Saka_Samvat'] as int,
        'Kali_Samvat': CivilCalendarService.getKaliSamvat(v),
        'Gujarati_Samvat':
            CivilCalendarService.getGujaratiSamvat(v, amantaIndex),
      };
    }
    final vikramSamvat = eraYears['Vikram_Samvat']!;
    final sakaSamvat = eraYears['Saka_Samvat']!;
    final kaliSamvat = eraYears['Kali_Samvat']!;
    final gujaratiSamvat = eraYears['Gujarati_Samvat']!;
    final samvatsaraFields = CivilCalendarService.buildSamvatsaraCalendarFields(
      vikramSamvat: vikramSamvat,
      sakaSamvat: sakaSamvat,
      gujaratiSamvat: gujaratiSamvat,
      date: civilDate,
      jupiterSiderealLongitude: (jd) => sunService.getBodyLongitude(
        jd,
        JME_BODY_JUPITER_BARYCENTER,
      ),
    );
    // Existing fields only: nirayana Ayana/Ritu from sidereal sunrise sun.
    final ayana = CivilCalendarService.getAyana(sunLonAtSunrise);
    final ritu = CivilCalendarService.getRitu(sunLonAtSunrise);
    final ayanamsaDeg =
        ayanamsaUt(jme, moment == null ? sunrise : _toJd(moment));
    final sayanaSunLon = AstroMath.normalize(sunLonAtSunrise + ayanamsaDeg);
    final sayanaAyana = CivilCalendarService.getAyana(sayanaSunLon);
    final sayanaRitu = CivilCalendarService.getRitu(sayanaSunLon);
    final ayanaKey = _ayanaKey(ayana);
    final rituKey = _rituKey(ritu);
    final sayanaAyanaKey = _ayanaKey(sayanaAyana);
    final sayanaRituKey = _rituKey(sayanaRitu);
    final ayanaLabel = _ayanaLabel(ayanaKey);
    final rituLabel = _rituLabel(rituKey);
    final sayanaAyanaLabel = _ayanaLabel(sayanaAyanaKey);
    final sayanaRituLabel = _rituLabel(sayanaRituKey);

    final snapshot = {
      'Tithi': {
        'index': tithiIndex,
        'name': OutputFormatter.tithiLabelEn(tithiIndex),
        'paksha': paksha,
        'paksha_name': OutputFormatter.pakshaNameEn(paksha),
      },
      'Vara': {
        'index': varaIndex,
        'name': _varaNames[varaIndex],
      },
      'Nakshatra': {
        'index': nakshatraIndex + 1,
        'name': OutputFormatter.nakshatraName(nakshatraIndex),
        'pada': nakshatraPada,
      },
      'Yoga': {
        'index': yogaIndex + 1,
        'name': OutputFormatter.yogaName(yogaIndex),
      },
      'Karana': {
        'index': karanaIndex,
        'name': OutputFormatter.karanaName(karanaIndex),
      },
      'Sun_Sign': OutputFormatter.signName(rashiIndex(sunLonAtSunrise)),
      'Sun_Sign_Index': rashiIndex(sunLonAtSunrise),
      'Moon_Sign': OutputFormatter.signName(rashiIndex(moonLonAtSunrise)),
      'Moon_Sign_Index': rashiIndex(moonLonAtSunrise),
      // Full-day moon rashi segments (sunrise → next sunrise). Populated for
      // high-precision day detail so the UI can show "A till X / B from Y".
      'Moon_Sign_Segments': lightweight
          ? const <Map<String, dynamic>>[]
          : _buildMoonSignSegments(
              sunriseJd: sunrise,
              nextSunriseJd: nextSunrise,
            ),
      'Hindu_Calendar': {
        'Calendar_Type': normalizedCalendarType,
        'Ayana': ayanaLabel,
        'Ritu': rituLabel,
        'Ayana_Key': ayanaKey,
        'Ritu_Key': rituKey,
        'Nirayana_Ayana': ayanaLabel,
        'Nirayana_Ritu': rituLabel,
        'Nirayana_Ayana_Key': ayanaKey,
        'Nirayana_Ritu_Key': rituKey,
        'Sayana_Ayana': sayanaAyanaLabel,
        'Sayana_Ritu': sayanaRituLabel,
        'Sayana_Ayana_Key': sayanaAyanaKey,
        'Sayana_Ritu_Key': sayanaRituKey,
        'Ayana_System': 'Nirayana (Sidereal)',
        'Ritu_System': 'Nirayana (Sidereal)',
        'Sayana_Ayana_System': 'Sayana (Tropical)',
        'Sayana_Ritu_System': 'Sayana (Tropical)',
        'Vikram_Samvat': vikramSamvat,
        'Gujarati_Samvat': gujaratiSamvat,
        'Saka_Samvat': sakaSamvat,
        'Kali_Samvat': kaliSamvat,
        ...samvatsaraFields,
        'Month_Amanta': hinduMonth['Month_Amanta'],
        'Month_Amanta_En': hinduMonth['Month_Amanta'],
        'Month_Purnimanta': hinduMonth['Month_Purnimanta'],
        'Month_Purnimanta_En': hinduMonth['Month_Purnimanta'],
        'Is_Adhika': hinduMonth['Is_Adhika'],
        'Is_Nija': hinduMonth['Is_Nija'],
        'Is_Kshaya': hinduMonth['Is_Kshaya'],
        'Amanta_Index': hinduMonth['Amanta_Index'],
        'Purnimanta_Index': hinduMonth['Purnimanta_Index'],
      },
      'Bhadra': lightweight
          ? <Map<String, dynamic>>[]
          : BhadraEngine.findBhadraPeriods(
              sunrise,
              nextSunrise,
              tithiIndex,
              paksha,
              (jd) => TransitEngine.getMoonSunAngle(jme, jd),
              (jd) => TransitEngine.getMoonLongitude(jme, jd),
            ),
      'sunrise': OutputFormatter.formatJdTime(jme, sunrise),
      'sunset': OutputFormatter.formatJdTime(jme, sunset),
      'moonrise': moonRiseSet['moonrise'] != null
          ? OutputFormatter.formatJdTime(jme, moonRiseSet['moonrise']!)
          : null,
      'moonset': moonRiseSet['moonset'] != null
          ? OutputFormatter.formatJdTime(jme, moonRiseSet['moonset']!)
          : null,
      'moonrise_full': moonRiseSet['moonrise'] != null
          ? OutputFormatter.formatJdIso(jme, moonRiseSet['moonrise']!)
          : null,
      'moonset_full': moonRiseSet['moonset'] != null
          ? OutputFormatter.formatJdIso(jme, moonRiseSet['moonset']!)
          : null,
      'Moonrise_JD': moonRiseSet['moonrise'],
      'Moonset_JD': moonRiseSet['moonset'],
      'Moonrise_Date': moonriseDate,
      'Moonset_Date': moonsetDate,
      'Moonrise_ISO': moonRiseSet['moonrise'] != null
          ? OutputFormatter.formatJdIso(jme, moonRiseSet['moonrise']!)
          : null,
      'Moonset_ISO': moonRiseSet['moonset'] != null
          ? OutputFormatter.formatJdIso(jme, moonRiseSet['moonset']!)
          : null,
      'Moonset_Day_Relation': moonsetDayRelation,
      'Moon_Visibility': {
        'starts_at': moonRiseSet['moonrise'] != null
            ? OutputFormatter.formatJdTime(jme, moonRiseSet['moonrise']!)
            : null,
        'starts_on': moonriseDate,
        'starts_iso': moonRiseSet['moonrise'] != null
            ? OutputFormatter.formatJdIso(jme, moonRiseSet['moonrise']!)
            : null,
        'ends_at': moonRiseSet['moonset'] != null
            ? OutputFormatter.formatJdTime(jme, moonRiseSet['moonset']!)
            : null,
        'ends_on': moonsetDate,
        'ends_iso': moonRiseSet['moonset'] != null
            ? OutputFormatter.formatJdIso(jme, moonRiseSet['moonset']!)
            : null,
        'ends_day_relation': moonsetDayRelation,
      },
      'Resolution_Context': {
        'observer_latitude': lat,
        'observer_longitude': lon,
        'observer_elevation_m': 0.0,
        'observer_timezone': 'Asia/Kolkata',
        'sunrise_jd': sunrise,
        'previous_sunrise_jd': previousSunrise,
        'previous_sunset_jd': previousSunset,
        'sunset_jd': sunset,
        'next_sunrise_jd': nextSunrise,
        'next_sunset_jd': nextRiseSet['sunset'],
        'third_sunrise_jd': thirdSunrise,
        'prev_sunset_jd': previousSunset,
        'prev_moonset_jd': previousMoonRiseSet['moonset'],
        'prev_moon_sun_elongation_at_sunset_degrees': prevMoonSunAngleAtSunset,
        'prev_moon_illumination_at_sunset_percent':
            prevMoonIlluminationAtSunset * 100.0,
        'moon_sun_elongation_at_sunset_degrees': moonSunAngleAtSunset,
        'moon_illumination_at_sunset_fraction': moonIlluminationAtSunset,
        'moon_illumination_at_sunset_percent': moonIlluminationAtSunset * 100.0,
        'tithi_start_jd': activeTithiWindow['start_jd'],
        'tithi_end_jd': activeTithiWindow['end_jd'],
        'prev_tithi_end_jd': activeTithiWindow['start_jd'],
        'tithi_index_abs': tithiIndex,
        'tithi_index_phase': tithiIndex > 15 ? tithiIndex - 15 : tithiIndex,
        'paksha': paksha,
        'sunrise_iso': OutputFormatter.formatJdIso(jme, sunrise),
        'previous_sunrise_iso':
            OutputFormatter.formatJdIso(jme, previousSunrise),
        'sunset_iso': OutputFormatter.formatJdIso(jme, sunset),
        'next_sunrise_iso': OutputFormatter.formatJdIso(jme, nextSunrise),
        'third_sunrise_iso': OutputFormatter.formatJdIso(jme, thirdSunrise),
        'sankranti_rashi': sankrantiRashi,
        'sankranti_jd': sankrantiJd,
      },
      'Active_Nakshatra_Window': activeNakshatraWindow,
      'Nakshatra_Windows_Raw': nakshatraWindows,
      'Tithi_Windows': _formatNamedWindows(
        tithiWindows,
        OutputFormatter.tithiNameEn,
        indexTransform: (index) => index,
        phaseIndexTransform: (index) => index > 15 ? index - 15 : index,
        aliasBuilder: OutputFormatter.tithiAlias,
      ),
      'Nakshatra_Windows': _formatNamedWindows(
        nakshatraWindows,
        OutputFormatter.nakshatraName,
        indexTransform: (index) => index + 1,
        aliasBuilder: OutputFormatter.nakshatraAlias,
      ),
      'Nakshatra_Padas': _formatNamedWindows(
        nakshatraPadaWindows,
        OutputFormatter.nakshatraPadaName,
      ),
      'Yoga_Windows': _formatNamedWindows(
        yogaWindows,
        OutputFormatter.yogaName,
        indexTransform: (index) => index + 1,
      ),
      'Karana_Windows': _formatNamedWindows(
        karanaWindows,
        OutputFormatter.karanaName,
      ),
    };

    return _decorateSnapshotWithEkadashiObservance(snapshot);
  }

  /// 3. Yearly Festivals (The third API)
  Map<String, dynamic> getYearlyFestivals(
    int year,
    double lat,
    double lon, {
    String calendarType = 'amanta',
  }) =>
      _resolveYearlyRules(year, lat, lon,
          isVratOnly: false, calendarType: calendarType);

  static String _formatShraddhaCategory(String rawCategory) {
    if (rawCategory.isEmpty) return 'Shraddha';
    return rawCategory[0].toUpperCase() +
        rawCategory.substring(1).toLowerCase();
  }

  static String _shraddhaDescription(String category, String label) {
    final cat = category.toLowerCase();
    switch (cat) {
      case 'manvadi':
        return 'Manvadi Shraddha: ancestral rite marking the commencement of a Manvantara era.';
      case 'yugadi':
        return 'Yugadi Shraddha: ancestral rite commemorating the dawn of a Yuga era.';
      case 'amavasya':
        return 'Amavasya Shraddha: monthly ancestral rite performed on the sacred New Moon day.';
      case 'mahalaya':
        return 'Mahalaya Shraddha: Pitru Paksha ancestral offering performed during the dark fortnight.';
      case 'ashtaka':
        return 'Ashtaka Shraddha: classical ancestral rite observed on Krishna Paksha Ashtami in Hemanta and Shishira.';
      case 'anvashtaka':
        return 'Anvashtaka Shraddha: classical ancestral rite observed on Krishna Paksha Navami following Ashtaka.';
      case 'purvedyu':
        return 'Purvedyu Shraddha: classical ancestral rite observed on Krishna Paksha Saptami preceding Ashtaka.';
      case 'sankranti':
        return 'Sankranti Shraddha: sacred ancestral offering during the transit of the Sun into a new rashi.';
      case 'vaidhriti':
        return 'Vaidhriti Shraddha: Ṣaṇṇavati ancestral rite performed during the qualifying presence of Vaidhriti Yoga in Aparahna.';
      case 'vyatipata':
        return 'Vyatipata Shraddha: Ṣaṇṇavati ancestral rite performed during the qualifying presence of Vyatipata Yoga in Aparahna.';
      default:
        return 'Ṣaṇṇavati Shraddha ancestral offering.';
    }
  }

  /// 4. Yearly Vrats (The fourth API)
  /// Ṣaṇṇavati dates for one civil year. Each item is one membership on one date.
  Map<String, dynamic> getYearlyShraddha(int year, double lat, double lon) {
    final items = <Map<String, dynamic>>[];
    final cache = <String, Map<String, dynamic>>{};
    Map<String, dynamic> snap(DateTime day) {
      final key = _dateKey(day);
      return cache.putIfAbsent(
        key,
        () => _getDailySnapshot(
          DateTime(day.year, day.month, day.day),
          lat,
          lon,
          lightweight: true,
        ),
      );
    }

    var cursor = DateTime(year, 1, 1);
    final end = DateTime(year, 12, 31);
    while (!cursor.isAfter(end)) {
      try {
        final today = snap(cursor);
        final resolved = resolveShannavatiForDate(
          date: cursor,
          today: today,
          tomorrow: snap(cursor.add(const Duration(days: 1))),
          yesterday: snap(cursor.subtract(const Duration(days: 1))),
          fetchHistoricalSnapshot: snap,
          yogaWindows: today['Yoga_Windows'] as List<dynamic>?,
          hinduCalendar:
              (today['Hindu_Calendar'] as Map?)?.cast<String, dynamic>() ??
                  const <String, dynamic>{},
        );
        final memberships = resolved['memberships'];
        if (memberships is List) {
          final iso = _dateKey(cursor);
          for (final raw in memberships.whereType<Map<dynamic, dynamic>>()) {
            final label =
                (raw['label'] ?? raw['name'] ?? 'Shraddha').toString();
            final category = (raw['category'] ?? '').toString();
            final formattedCategory = _formatShraddhaCategory(category);

            final ruleAliases = (raw['aliases'] as List?)
                    ?.map((e) => e.toString().trim())
                    .where((e) => e.isNotEmpty && !e.startsWith('shannavati.'))
                    .toList() ??
                <String>[];

            final aliases = <String>[
              ...ruleAliases,
              if (formattedCategory.isNotEmpty &&
                  !ruleAliases.contains(formattedCategory) &&
                  !label
                      .toLowerCase()
                      .contains(formattedCategory.toLowerCase()))
                formattedCategory,
            ];

            final description = _shraddhaDescription(category, label);

            items.add({
              'name': label,
              'date': iso,
              'description': description,
              'aliases': aliases,
            });
          }
        }
      } on Object {
        // One civil day must not drop the rest of the year.
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return {
      'items': items,
      'metadata': {'total_festivals': items.length},
    };
  }

  Map<String, dynamic> getYearlyVrats(
    int year,
    double lat,
    double lon, {
    String calendarType = 'amanta',
  }) =>
      _resolveYearlyRules(year, lat, lon,
          isVratOnly: true, calendarType: calendarType);

  /// 5. High-Precision Daily Panchang (For Details)
  Map<String, dynamic> getDailyPanchang({
    required DateTime date,
    required double latitude,
    required double longitude,
  }) {
    final hasExplicitTime = date.hour != 0 ||
        date.minute != 0 ||
        date.second != 0 ||
        date.millisecond != 0 ||
        date.microsecond != 0;
    final snapshot = _getDailySnapshot(
      date,
      latitude,
      longitude,
      lightweight: false,
      moment: hasExplicitTime ? date : null,
    );

    final liveMomentJd = hasExplicitTime ? _toJd(date) : null;
    final liveSunSign = liveMomentJd != null
        ? OutputFormatter.signName(
            (sunService.getBodyLongitude(liveMomentJd, JME_BODY_SUN) / 30)
                .floor(),
          )
        : snapshot['Sun_Sign'];
    // Moon sign for the day is always sunrise-based (panchang day). When the
    // Moon changes rashi mid-day, Moon_Sign_Segments / moon_sign_display show
    // both signs with till/from times. Optional live sign is only moon_sign_now.
    final sunriseMoonSign = snapshot['Moon_Sign'] as String? ?? '';
    final liveMoonSign = liveMomentJd != null
        ? OutputFormatter.signName(
            (sunService.getBodyLongitude(liveMomentJd, JME_BODY_MOON) / 30)
                .floor(),
          )
        : sunriseMoonSign;

    final moonSignSegments = (snapshot['Moon_Sign_Segments'] as List?)
            ?.cast<Map<String, dynamic>>() ??
        const <Map<String, dynamic>>[];
    final moonSignDisplay = _formatMoonSignDisplay(
      moonSignSegments,
      fallbackName: sunriseMoonSign,
    );

    // Muhurta Engine Calculations
    final resCtx = snapshot['Resolution_Context'] as Map<String, dynamic>;
    final resSunriseJd = ((resCtx['sunrise_jd'] as num?) ?? 0.0).toDouble();
    final resSunsetJd = ((resCtx['sunset_jd'] as num?) ?? 0.0).toDouble();
    final resNextSunriseJd =
        ((resCtx['next_sunrise_jd'] as num?) ?? 0.0).toDouble();
    final resPrevSunsetJd =
        ((resCtx['previous_sunset_jd'] as num?) ?? 0.0).toDouble();
    final tithiMap = snapshot['Tithi'] as Map<String, dynamic>? ?? {};
    final resTithiIndex = (tithiMap['index'] as int?) ?? 0;
    final sunriseDt = jme.jdToUtcDateTime(resSunriseJd).toLocal();
    final sunsetDt = jme.jdToUtcDateTime(resSunsetJd).toLocal();
    final nextSunriseDt = jme.jdToUtcDateTime(resNextSunriseJd).toLocal();
    final weekday = sunriseDt.weekday % 7; // 0 = Sunday
    final muhurtaEngine = MuhurtaEngine(jme);
    final ayanamsa = ayanamsaUt(jme, resSunriseJd);
    final classicalPeriodsEngine = ClassicalPeriodsEngine(jme);
    final nakshatraWindows = (snapshot['Nakshatra_Windows_Raw'] as List?)
            ?.cast<Map<String, dynamic>>() ??
        const <Map<String, dynamic>>[];
    final classicalKarmakala =
        classicalPeriodsEngine.calculateAllSpecialWindows(
      resPrevSunsetJd,
      resSunriseJd,
      resSunsetJd,
      resNextSunriseJd,
      weekday,
      resTithiIndex,
      nakshatraWindows: nakshatraWindows,
    );
    final classicalKarmakalaDetails =
        classicalPeriodsEngine.calculateKarmakalaPayload(
      previousSunsetJd: resPrevSunsetJd,
      sunriseJd: resSunriseJd,
      sunsetJd: resSunsetJd,
      nextSunriseJd: resNextSunriseJd,
      weekday: weekday,
      tithiIndex: resTithiIndex,
      nakshatraWindows: nakshatraWindows,
    );
    final now = DateTime.now();
    final almanacMoment =
        !now.isBefore(sunriseDt) && now.isBefore(nextSunriseDt)
            ? now
            : sunriseDt;
    final almanac = buildAlmanacLayer(
      jme: jme,
      sunService: sunService,
      snapshot: snapshot,
      moment: almanacMoment,
      latitude: latitude,
      longitude: longitude,
      karmakalaDetails: classicalKarmakalaDetails,
      fetchSnapshot: _dayFetcher(
        today: snapshot,
        todayDate: DateTime(date.year, date.month, date.day),
        latitude: latitude,
        longitude: longitude,
      ),
    );
    almanac['almanac_moment_label'] =
        almanacMoment == sunriseDt ? 'At sunrise' : _clockLabel(almanacMoment);
    almanac['calendar_period_windows'] = getCalendarPeriodWindowsRange(
      fromYear: date.year,
      fromMonth: date.month,
      toYear: date.year,
      toMonth: date.month,
    );
    final lagnaTable = muhurtaEngine.calculateLagnaTable(
        sunriseDt, sunsetDt, nextSunriseDt, ayanamsa, latitude, longitude);
    final tithiWindowsList =
        (snapshot['Tithi_Windows'] as List?)?.cast<Map<String, dynamic>>() ??
            const <Map<String, dynamic>>[];
    final nakshatraWindowsList = (snapshot['Nakshatra_Windows'] as List?)
            ?.cast<Map<String, dynamic>>() ??
        const <Map<String, dynamic>>[];
    final panchakTable = muhurtaEngine.calculatePanchakaRahitaTable(
      sunrise: sunriseDt,
      sunset: sunsetDt,
      nextSunrise: nextSunriseDt,
      weekday: weekday,
      lagnaTable: lagnaTable,
      tithiWindows: tithiWindowsList,
      nakshatraWindows: nakshatraWindowsList,
    );

    return {
      ...snapshot,
      ...almanac,
      'Sun_Sign': liveSunSign,
      // Keep day Moon_Sign at sunrise; dual till/from lives in display fields.
      'Moon_Sign': sunriseMoonSign,
      'sun_sign': liveSunSign,
      'moon_sign': sunriseMoonSign,
      'moon_sign_now': liveMoonSign,
      'Moon_Sign_Segments': moonSignSegments,
      'moon_sign_segments': moonSignSegments,
      'moon_sign_display': moonSignDisplay,
      'Moon_Sign_Display': moonSignDisplay,
      'twilight_phases': _formatTwilights(
          sunService.getTwilightTimesJd(resSunriseJd, latitude, longitude)),
      'solar_transits': _formatSolarTransits(
          sunService.getSolarTransitsJd(resSunriseJd, latitude, longitude)),
      'classical_karmakala': classicalKarmakala,
      'classical_karmakala_details': classicalKarmakalaDetails,
      'Brahma_Muhurta': classicalKarmakalaDetails['brahma_muhurta'],
      'brahma_muhurta': classicalKarmakalaDetails['brahma_muhurta'],
      'Daylight_Fivefold_Division':
          classicalKarmakalaDetails['daylight_fivefold_division'],
      'Nighttime_Fivefold_Division':
          classicalKarmakalaDetails['nighttime_fivefold_division'],
      'DayNight_Tenfold_Kala_Division':
          classicalKarmakalaDetails['day_night_tenfold_kala_division'],
      'sunrise_iso': snapshot['Resolution_Context']['sunrise_iso'],
      'sunset_iso': snapshot['Resolution_Context']['sunset_iso'],
      'moonrise_date': snapshot['Moonrise_Date'],
      'moonset_date': snapshot['Moonset_Date'],
      'moonrise_iso': snapshot['Moonrise_ISO'],
      'moonset_iso': snapshot['Moonset_ISO'],
      'moonset_day_relation': snapshot['Moonset_Day_Relation'],
      'moon_visibility': snapshot['Moon_Visibility'],
      'choghadiya_table': muhurtaEngine.calculateChoghadiyaTable(
          sunriseDt, sunsetDt, nextSunriseDt, weekday),
      'hora_table': muhurtaEngine.calculateHoraTable(
          sunriseDt, sunsetDt, nextSunriseDt, weekday),
      'muhurta_table': muhurtaEngine.calculateMuhurtaTable(
          sunriseDt, sunsetDt, nextSunriseDt, weekday),
      'lagna_table': lagnaTable,
      'panchak_table': panchakTable,
      'Panchak_Table': panchakTable,
      'Panchaka_Rahita_Full_Day': panchakTable,
    };
  }

  Map<String, dynamic> _resolveYearlyRules(int year, double lat, double lon,
      {required bool isVratOnly,
      int? month,
      String calendarType = 'amanta',
      bool keepRecurringWeekdayVrats = false,
      DateTime? rangeStart,
      DateTime? rangeEnd,
      Set<String>? onlyNames}) {
    final normalizedCalendarType =
        calendarType.toLowerCase() == 'purnimanta' ? 'purnimanta' : 'amanta';
    final items = <Map<String, dynamic>>[];
    final seen = <String>{};

    final startReq = rangeStart ??
        (month != null ? DateTime(year, month, 1) : DateTime(year, 1, 1));
    final endReq = rangeEnd ??
        (month != null ? DateTime(year, month + 1, 0) : DateTime(year, 12, 31));

    // Expand the resolution range by 3 days to resolve boundary-crossing relative day/parent rules
    final startRes = startReq.subtract(const Duration(days: 3));
    final endRes = endReq.add(const Duration(days: 3));

    // 1. Pre-calculate snapshots for expanded range.
    // lightweight omits yoga/karana windows but still builds nakshatra-pada
    // windows needed for Vaishnava Ekadashi / ISKCON derivation.
    final snapshots = <String, Map<String, dynamic>>{};
    for (var d = startRes.subtract(const Duration(days: 2));
        d.isBefore(endRes.add(const Duration(days: 2)));
        d = d.add(const Duration(days: 1))) {
      final dateStr = d.toIso8601String().split('T').first;
      final cacheKey =
          '$dateStr|${lat.toStringAsFixed(6)}|${lon.toStringAsFixed(6)}|$normalizedCalendarType|light';
      snapshots[dateStr] = _snapshotCache.putIfAbsent(
        cacheKey,
        () => _getDailySnapshot(d, lat, lon,
            lightweight: true, calendarType: normalizedCalendarType),
      );
    }

    Map<String, dynamic> fetchSnapshot(DateTime d) {
      final key = d.toIso8601String().split('T').first;
      return snapshots[key] ?? const <String, dynamic>{};
    }

    // Counting rules (nth weekday of a lunar month) look back past the padded
    // range; compute those days on demand instead of treating them as absent.
    Map<String, dynamic> snapshotOn(DateTime d) {
      final dateStr = d.toIso8601String().split('T').first;
      return snapshots.putIfAbsent(
        dateStr,
        () => _snapshotCache.putIfAbsent(
          '$dateStr|${lat.toStringAsFixed(6)}|${lon.toStringAsFixed(6)}|$normalizedCalendarType|light',
          () => _getDailySnapshot(DateTime(d.year, d.month, d.day), lat, lon,
              lightweight: true, calendarType: normalizedCalendarType),
        ),
      );
    }

    // 2. Resolve Major Rules (Festivals/Major Vrats) for expanded range
    _expandFestivalRules().forEach((name, rules) {
      if (onlyNames != null && !onlyNames.contains(name)) return;
      final isFastingRule = rules['fasting'] == true;
      final ruleType = rules['type']?.toString() ?? 'tithi';

      if (rules['resolution_alias_of'] != null) return;
      if (!isVratOnly && isFastingRule) return;
      if (isVratOnly && !isFastingRule) return;
      if (isVratOnly && ruleType == 'weekday' && !keepRecurringWeekdayVrats) {
        return;
      }

      for (var date = startRes;
          date.isBefore(endRes.add(const Duration(days: 1)));
          date = date.add(const Duration(days: 1))) {
        final dateStr = date.toIso8601String().split('T')[0];
        final tomorrowStr =
            date.add(const Duration(days: 1)).toIso8601String().split('T')[0];
        final yesterdayStr = date
            .subtract(const Duration(days: 1))
            .toIso8601String()
            .split('T')[0];

        final todayDetails = snapshots[dateStr]!;
        final tomorrowDetails = snapshots[tomorrowStr]!;
        final yesterdayDetails = snapshots[yesterdayStr];
        final currentAmantaMonth =
            todayDetails['Hindu_Calendar']['Month_Amanta']?.toString();

        // Adhika Maas Filtering
        final type = ruleType;
        final calendar =
            todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
        final isAdhika = calendar['Is_Adhika'] == true;
        final adhikaAllowed =
            rules['allow_adhika'] == true || rules['allows_adhika'] == true;
        final adhikaOnly = rules['adhika_only'] == true;

        if (type == 'tithi') {
          if (isAdhika && !adhikaAllowed && !adhikaOnly) {
            continue; // Suppress regular tithi observances in Adhika month
          }
          if (!isAdhika && adhikaOnly) {
            continue; // Suppress Adhika-only observances in Nija month
          }
        }

        if (ruleEngine.monthRuleExcluded(rules, calendar)) {
          continue;
        }

        final hasMonthRule = rules['month_amanta'] != null ||
            rules['month_purnimanta'] != null ||
            rules['allowed_months_amanta'] != null ||
            rules['allowed_months_purnimanta'] != null;
        if (hasMonthRule) {
          final tomorrowCalendar =
              tomorrowDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
                  const {};
          final monthOk = _isKrishnaAmavasyaRule(rules)
              ? _namedAmavasyaAttributedMonthMatches(
                  rules,
                  todayDetails,
                  tomorrowDetails,
                )
              : ruleEngine.monthRuleMatches(rules, calendar) ||
                  _canResolveAcrossMonthBoundary(
                    rules,
                    tomorrowCalendar,
                    _usesClassicalResolver(rules),
                  );
          if (!monthOk) {
            continue;
          }
        }

        final requiredAyana = rules['require_ayana']?.toString() ?? '';
        if (requiredAyana.isNotEmpty &&
            !_calendarAyanaMatches(calendar, requiredAyana)) {
          continue;
        }
        final requiredSayanaRitu =
            rules['require_sayana_ritu']?.toString() ?? '';
        if (requiredSayanaRitu.isNotEmpty &&
            !_calendarSayanaRituMatches(calendar, requiredSayanaRitu)) {
          continue;
        }
        if (rules['sun_sign'] is num &&
            !_sunSignRuleMatches(
              (rules['sun_sign'] as num).toInt(),
              todayDetails,
            )) {
          continue;
        }

        final isClassical = _usesClassicalResolver(rules);
        final isNakshatra = rules['nakshatra_only'] == true;

        var isMatched = false;
        var observanceDateStr = '';
        Map<String, dynamic>? resolved;
        var isShiftedVaishnavaEkadashiName = false;

        if (isNakshatra) {
          resolved = ruleEngine.resolveNakshatraBasedFestival(
              name, rules, date, todayDetails, tomorrowDetails);
          observanceDateStr = resolved?['observance_date'] as String? ?? '';
          isMatched = observanceDateStr == dateStr;
          // Tamil Arudra: one winner per continuous Dhanu window (flowchart /
          // drik: prefer Purnima affinity, collapse vriddhi to last day).
          if (isMatched &&
              _shouldSuppressNakshatraForBetterSunSignCandidate(
                rules: rules,
                date: date,
                todayDetails: todayDetails,
                snapshots: snapshots,
                fetchSnapshot: fetchSnapshot,
              )) {
            isMatched = false;
          }
          if (!isMatched && resolved == null && yesterdayDetails != null) {
            final resolvedYesterday = ruleEngine.resolveNakshatraBasedFestival(
              name,
              rules,
              date.subtract(const Duration(days: 1)),
              yesterdayDetails,
              todayDetails,
            );
            if (resolvedYesterday != null &&
                resolvedYesterday['observance_date'] == dateStr &&
                !_shouldSuppressNakshatraForBetterSunSignCandidate(
                  rules: rules,
                  date: date,
                  todayDetails: todayDetails,
                  snapshots: snapshots,
                  fetchSnapshot: fetchSnapshot,
                )) {
              resolved = resolvedYesterday;
              observanceDateStr = dateStr;
              isMatched = true;
            }
          }
        } else if (isClassical) {
          resolved = ruleEngine.resolveMajorFestival(
              name, rules, date, todayDetails, tomorrowDetails, fetchSnapshot);
          observanceDateStr = resolved?['observance_date'] as String? ?? '';
          final decisionMeta =
              (resolved?['decision'] as Map<String, dynamic>?) ?? const {};
          // panchang-core emits a classical hit only when observance_date is
          // the civil day being scanned. A visibility flag or an Ekadashi
          // table result for a neighboring day is not an observance here.
          isMatched = observanceDateStr == dateStr ||
              decisionMeta['winning_reason_key'] == 'kshaya_next_day' ||
              decisionMeta['winning_reason'] == 'kshaya_next_day';

          // Suppress second-day Pradosh when previous civil day already won
          // the same tithi interval (panchang-core previousDayAlreadyWonSamePradoshInterval).
          if (isMatched &&
              observanceDateStr == dateStr &&
              resolved != null &&
              _previousDayAlreadyWonSamePradoshInterval(
                name: name,
                rules: rules,
                date: date,
                todayDetails: todayDetails,
                snapshots: snapshots,
                resolved: resolved,
              )) {
            isMatched = false;
          }

          // Govardhan/Bali: reject Kartika Pratipada without nearby Deepavali.
          if (isMatched &&
              _rejectDeepotsavGovardhanWithoutPrecedingDiwali(
                rules: rules,
                date: date,
                snapshots: snapshots,
                fetchSnapshot: fetchSnapshot,
              )) {
            isMatched = false;
          }

          if (!isMatched &&
              yesterdayDetails != null &&
              rules['prefer_higher_tithi_option'] != true &&
              rules['prefer_growth_before_score'] != true) {
            final resolvedYesterday = ruleEngine.resolveMajorFestival(
                name,
                rules,
                date.subtract(const Duration(days: 1)),
                yesterdayDetails,
                todayDetails,
                fetchSnapshot);
            if (resolvedYesterday != null &&
                resolvedYesterday['observance_date'] == dateStr &&
                !_rejectDeepotsavGovardhanWithoutPrecedingDiwali(
                  rules: rules,
                  date: date,
                  snapshots: snapshots,
                  fetchSnapshot: fetchSnapshot,
                )) {
              resolved = resolvedYesterday;
              observanceDateStr = dateStr;
              isMatched = true;
            }
          }

          // Validate that if target date is different and the rule type is tithi,
          // the target date's Is_Adhika status matches what the rule expects.
          if (isMatched && observanceDateStr != dateStr && type == 'tithi') {
            final targetDetails = snapshots[observanceDateStr];
            if (targetDetails != null) {
              final targetCalendar =
                  targetDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
                      const {};
              final targetIsAdhika = targetCalendar['Is_Adhika'] == true;
              if (targetIsAdhika && !adhikaAllowed && !adhikaOnly) {
                isMatched = false;
              }
              if (!targetIsAdhika && adhikaOnly) {
                isMatched = false;
              }
            }
          }
        } else if (type == 'shannavati_membership') {
          isMatched = _shannavatiMembershipMatches(
            rules: rules,
            date: date,
            todayDetails: todayDetails,
            tomorrowDetails: tomorrowDetails,
            yesterdayDetails: yesterdayDetails,
            snapshots: snapshots,
            fetchSnapshot: fetchSnapshot,
          );
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'anvadhan') {
          isMatched = _matchesAnvadhanRule(
            date,
            todayDetails,
            tomorrowDetails,
            snapshots[_dateKey(date.subtract(const Duration(days: 1)))],
            snapshots,
          );
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'day_after_anvadhan') {
          final previousDate = date.subtract(const Duration(days: 1));
          final previousKey = _dateKey(previousDate);
          final previousDetails = snapshots[previousKey];
          if (previousDetails != null &&
              _matchesAnvadhanRule(
                previousDate,
                previousDetails,
                todayDetails,
                snapshots[
                    _dateKey(previousDate.subtract(const Duration(days: 1)))],
                snapshots,
              )) {
            isMatched = true;
            observanceDateStr = dateStr;
          }
        } else if (type == 'brahma_savarni_manvadi') {
          isMatched = _matchesBrahmaSavarniManvadiRule(todayDetails);
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'sheetala_ashtami') {
          isMatched = _matchesSheetalaAshtamiRule(
            todayDetails,
            tomorrowDetails,
            yesterdayDetails,
            rules,
          );
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'attukal_pongal') {
          isMatched = _matchesAttukalPongalRule(todayDetails, tomorrowDetails);
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'chapchar_kut') {
          isMatched = _matchesChapcharKutRule(date, todayDetails, snapshots);
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'bhanu_saptami') {
          isMatched =
              _matchesBhanuSaptamiRule(date, todayDetails, tomorrowDetails);
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'kalashtami') {
          isMatched = _matchesKalashtamiRule(
            todayDetails,
            tomorrowDetails,
            yesterdayDetails,
          );
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'nth_weekday_in_month' ||
            type == 'weekday_in_month') {
          isMatched = _matchesWeekdayInLunarMonth(
              date, rules, todayDetails, snapshotOn);
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else if (type == 'solar_sankranti') {
          final yStr = date
              .subtract(const Duration(days: 1))
              .toIso8601String()
              .split('T')
              .first;
          isMatched = _shouldEmitSolarSankrantiToday(
            rules,
            todayDetails,
            snapshots[yStr],
          );
          if (isMatched) {
            observanceDateStr = dateStr;
          }
        } else {
          // Standard / non-classical rule
          if (ruleEngine.matchesFestivalRules(date, rules, todayDetails)) {
            isMatched = true;
            observanceDateStr = dateStr;
          }
        }

        if (!isMatched &&
            yesterdayDetails != null &&
            _matchesShiftedVaishnavaEkadashiName(
              rules,
              todayDetails,
              yesterdayDetails,
            )) {
          final yesterdayVaishnava = (yesterdayDetails['Ekadashi_Observance']
                      as Map<String, dynamic>?)?['ekadashi_vaishnava']
                  as Map<String, dynamic>? ??
              const {};
          resolved = {
            'festival_name': name,
            'required_tithi': rules['tithi'] is int ? rules['tithi'] : 11,
            'paksha': rules['paksha']?.toString() ??
                yesterdayDetails['Tithi']?['paksha']?.toString() ??
                'Shukla',
            'calendar_type':
                todayDetails['Hindu_Calendar']?['Calendar_Type']?.toString() ??
                    'amanta',
            'karmakala_type':
                rules['karmakala_type']?.toString() ?? 'arunodaya',
            'standard_date': yesterdayStr,
            'observance_date': dateStr,
            'observance_note':
                'Shifted to Dwadashi by Satsangijivan Ekadashi nirnay',
            'decision': {
              'winning_reason':
                  'vaishnava_satsangijivan_shifted_named_ekadashi',
              'ekadashi_selection': yesterdayVaishnava,
            },
          };
          isMatched = true;
          observanceDateStr = dateStr;
          isShiftedVaishnavaEkadashiName = true;
        }

        if (isMatched) {
          if (_rejectResolvedFestivalForDay(
            rules: rules,
            todayDetails: todayDetails,
            isShiftedVaishnavaEkadashiName: isShiftedVaishnavaEkadashiName,
          )) {
            continue;
          }

          var displayName = name;
          var displayDesc = (rules['description'] as String?) ?? '';
          var displayDeity = (rules['deity'] as String?) ?? '';
          var aliases = <String>[
            for (final e in ((rules['aliases'] as List?) ?? const []))
              e.toString()
          ];

          // Canonical identity vs public display label (mirrors FestivalPayloadPresentation).
          var identityKey = name;
          final rawIdentity = rules['identity_key'];
          if (rawIdentity is String && rawIdentity.isNotEmpty) {
            identityKey = rawIdentity;
          }

          // After Pradosh weekday classification, identity key becomes the named weekday form.
          String? weekdayClassifier;
          String? namingBasis;
          if (name == 'Pradosh Vrat' && resolved != null) {
            final dateObj =
                DateTime.parse(resolved['observance_date'] as String);
            final dayOfWeek = dateObj.weekday % 7;
            final names = {
              0: 'Ravi Pradosh Vrat',
              1: 'Soma Pradosh Vrat',
              2: 'Bhauma Pradosh Vrat',
              3: 'Budha Pradosh Vrat',
              4: 'Guru Pradosh Vrat',
              5: 'Shukra Pradosh Vrat',
              6: 'Shani Pradosh Vrat',
            };
            final descs = {
              0: 'Pradosh Vrat falling on a Sunday',
              1: 'Pradosh Vrat falling on a Monday',
              2: 'Pradosh Vrat falling on a Tuesday',
              3: 'Pradosh Vrat falling on a Wednesday',
              4: 'Pradosh Vrat falling on a Thursday',
              5: 'Pradosh Vrat falling on a Friday',
              6: 'Pradosh Vrat falling on a Saturday, highly auspicious for Lord Shiva and Shani',
            };
            identityKey = names[dayOfWeek] ?? 'Pradosh Vrat';
            displayName = _localizedFestivalName(identityKey);
            displayDesc = descs[dayOfWeek] ?? displayDesc;
            displayDeity = (dayOfWeek == 6) ? 'Shiva/Shani' : 'Shiva';
            aliases = ['Pradosh Vrat'];
            if (dayOfWeek == 6) aliases.add('Shani Trayodashi');
          } else if (_isAmavasyaNamedObservance(name)) {
            // Named Amavasya → may alias Amavasya.
            // Weekday names elevate generic Amavasya only (Mon/Tue/Sat).
            // Never attach Somavati/Shani onto Magha/Darsha rows.
            final aliasSet = <String>{
              for (final a in aliases) a,
            };
            if (name == 'Amavasya' && resolved != null) {
              final weekdayInfo = _amavasyaWeekdayClassifier(
                resolved['observance_date']?.toString() ?? '',
              );
              if (weekdayInfo != null) {
                identityKey = weekdayInfo['identity'] as String;
                displayName = _localizedFestivalName(identityKey);
                displayDesc =
                    weekdayInfo['description'] as String? ?? displayDesc;
                displayDeity = weekdayInfo['deity'] as String? ?? displayDeity;
                aliasSet.addAll(['Amavasya', 'Amas']);
                for (final extra
                    in (weekdayInfo['extra_aliases'] as List?) ?? const []) {
                  aliasSet.add(extra.toString());
                }
                weekdayClassifier = identityKey;
                namingBasis = 'vaar';
              } else {
                displayName = _localizedFestivalName(name);
              }
            } else {
              // Māsa-/event-named may alias → Amavasya.
              // Darsha stays its own technical subset identity.
              if (name != 'Darsha Amavasya' &&
                  name != 'Adhika Darsha Amavasya') {
                aliasSet.add('Amavasya');
              }
              final rawDisplay = rules['display_name'];
              if (rawDisplay is String && rawDisplay.isNotEmpty) {
                aliasSet.add(identityKey);
                aliasSet.add(name);
                displayName = _localizedFestivalName(rawDisplay);
              } else {
                displayName = _localizedFestivalName(name);
              }
            }
            aliases = aliasSet
                .where((a) => a != identityKey && a != displayName)
                .toList();
          } else {
            final rawDisplay = rules['display_name'];
            if (rawDisplay is String && rawDisplay.isNotEmpty) {
              // display_name is public label only — never overwrite identity_key.
              final merged = <String>{identityKey, name};
              for (final a in aliases) {
                merged.add(a);
              }
              aliases = merged.toList();
              displayName = _localizedFestivalName(rawDisplay);
            } else {
              displayName = _localizedFestivalName(name);
            }
          }

          final itemDateStr =
              observanceDateStr.isNotEmpty ? observanceDateStr : dateStr;
          final uniqueKey = '${identityKey}_$itemDateStr';
          if (!seen.contains(uniqueKey)) {
            seen.add(uniqueKey);

            int? tIdx;
            if (resolved != null) {
              tIdx = resolved['required_tithi'] as int?;
            } else if (rules['tithi'] is int) {
              tIdx = rules['tithi'] as int;
            }
            if (tIdx != null && rules['paksha'] == 'Krishna') tIdx += 15;

            final itemObj = {
              'name': displayName,
              'name_key': identityKey,
              'original_name': name,
              'description': displayDesc,
              'deity': displayDeity,
              'fasting': isFastingRule,
              'aliases': aliases,
              'is_major': isClassical || isNakshatra,
              'date': itemDateStr,
              'standard_date': resolved?['standard_date'],
              'observance_note': resolved?['observance_note'],
              'decision': resolved,
              'rules_applied': resolved ?? rules,
              if (weekdayClassifier != null || namingBasis != null)
                'calculation_basis': {
                  if (weekdayClassifier != null)
                    'weekday_classifier': weekdayClassifier,
                  if (weekdayClassifier != null)
                    'weekday_classifier_key': weekdayClassifier,
                  if (namingBasis != null) 'naming_basis': namingBasis,
                },
              'detail': {
                if (tIdx != null) 'tithi_index': tIdx,
                if (tIdx != null)
                  'tithi_name': OutputFormatter.tithiNameEn(tIdx),
                'Month_Amanta': currentAmantaMonth,
              },
            };
            items.add(_stripEnglishCompanionFields(
                _withFestivalTimingWindow(itemObj)));
          }
        }
      }
    });

    // Port of panchang-core FestivalService::appendDerivedVaishnavaObservances
    // for non-vrat Adhika/Purushottam month boundary observances.
    if (!isVratOnly) {
      for (var date = startRes;
          date.isBefore(endRes.add(const Duration(days: 1)));
          date = date.add(const Duration(days: 1))) {
        final dateStr = date.toIso8601String().split('T').first;
        final yesterdayStr = date
            .subtract(const Duration(days: 1))
            .toIso8601String()
            .split('T')
            .first;
        final tomorrowStr = date
            .add(const Duration(days: 1))
            .toIso8601String()
            .split('T')
            .first;

        final todayCalendar =
            snapshots[dateStr]?['Hindu_Calendar'] as Map<String, dynamic>? ??
                const {};
        final yesterdayCalendar = snapshots[yesterdayStr]?['Hindu_Calendar']
                as Map<String, dynamic>? ??
            const {};
        final tomorrowCalendar = snapshots[tomorrowStr]?['Hindu_Calendar']
                as Map<String, dynamic>? ??
            const {};

        final isAdhikaToday = todayCalendar['Is_Adhika'] == true;
        final isAdhikaYesterday = yesterdayCalendar['Is_Adhika'] == true;
        final isAdhikaTomorrow = tomorrowCalendar['Is_Adhika'] == true;

        if (isAdhikaToday && !isAdhikaYesterday) {
          _appendDerivedFestival(
            items: items,
            seen: seen,
            name: 'Purushottam Maas Begins',
            dateStr: dateStr,
            description:
                'Beginning of Purushottam Maas, the intercalary lunar month dedicated to Lord Vishnu',
            deity: 'Vishnu',
            reason: 'adhika_month_begin',
          );
        }

        if (isAdhikaToday && !isAdhikaTomorrow) {
          _appendDerivedFestival(
            items: items,
            seen: seen,
            name: 'Purushottam Maas Ends',
            dateStr: dateStr,
            description:
                'Conclusion of Purushottam Maas, the intercalary lunar month dedicated to Lord Vishnu',
            deity: 'Vishnu',
            reason: 'adhika_month_end',
          );
        }
      }
    }

    // Panchang-core's yearly vrat export includes named vrat rules only; generic
    // daily tithi fillers are intentionally not mixed into the parity API.

    if (isVratOnly) {
      for (var date = startRes;
          date.isBefore(endRes.add(const Duration(days: 1)));
          date = date.add(const Duration(days: 1))) {
        final dateStr = date.toIso8601String().split('T').first;
        final yesterdayStr = date
            .subtract(const Duration(days: 1))
            .toIso8601String()
            .split('T')
            .first;
        final todayDetails = snapshots[dateStr]!;
        final yesterdayDetails = snapshots[yesterdayStr];

        final todayVaishnava = (todayDetails['Ekadashi_Observance']
                    as Map<String, dynamic>?)?['ekadashi_vaishnava']
                as Map<String, dynamic>? ??
            const {};
        final yesterdayVaishnava = (yesterdayDetails?['Ekadashi_Observance']
                    as Map<String, dynamic>?)?['ekadashi_vaishnava']
                as Map<String, dynamic>? ??
            const {};
        if (todayVaishnava['fasting_day'] == 'Today') {
          final uniqueKey = 'ISKCON Ekadashi_$dateStr';
          if (!seen.contains(uniqueKey)) {
            seen.add(uniqueKey);
            items.add({
              'name': 'ISKCON Ekadashi',
              'name_key': 'ISKCON Ekadashi',
              'original_name': 'ISKCON Ekadashi',
              'date': dateStr,
              'description':
                  'Vaishnava / ISKCON Ekadashi fasting day resolved from sunrise and Arunodaya rules',
              'deity': 'Vishnu',
              'aliases': const ['Vaishnava Ekadashi'],
              'fasting': true,
              'is_major': true,
              'observance_note': null,
              'decision': {
                'winning_reason': 'vaishnava_ekadashi_today',
              },
              'detail': {
                'Month_Amanta':
                    todayDetails['Hindu_Calendar']?['Month_Amanta']?.toString(),
              },
            });
          }
        }

        // panchang-core: Tomorrow_Mahadvadashi emits Mahadwadashi only (not a second ISKCON).
        if (yesterdayVaishnava['fasting_day'] == 'Tomorrow_Mahadvadashi') {
          final mahadwadashi =
              _mahadwadashiSubtypeForVaishnavaDecision(yesterdayVaishnava);
          final uniqueKey = 'Mahadwadashi_$dateStr';
          if (!seen.contains(uniqueKey)) {
            seen.add(uniqueKey);
            items.add({
              'name': 'Mahadwadashi',
              'original_name': 'Mahadwadashi',
              'date': dateStr,
              'description': mahadwadashi['description'],
              'deity': 'Vishnu',
              'aliases': mahadwadashi['aliases'],
              'fasting': true,
              'is_major': true,
              'observance_note': null,
              'decision': {
                'winning_reason':
                    yesterdayVaishnava['status'] ?? 'Mahadvadashi',
              },
              'detail': {
                'Month_Amanta':
                    todayDetails['Hindu_Calendar']?['Month_Amanta']?.toString(),
              },
            });
          }
        }

        if (yesterdayVaishnava['fasting_day'] == 'Tomorrow' &&
            yesterdayVaishnava['case_key'] ==
                'vaishnava_satsangijivan_ekadashi_vriddhi_second_day') {
          final uniqueKey = 'Mahadwadashi_$dateStr';
          if (!seen.contains(uniqueKey)) {
            seen.add(uniqueKey);
            items.add({
              'name': 'Mahadwadashi',
              'original_name': 'Mahadwadashi',
              'date': dateStr,
              'description':
                  'Unmilini Mahadwadashi occurs when Ekadashi extends to a second sunrise and Dwadashi begins on the selected fasting day.',
              'deity': 'Vishnu',
              'aliases': const [
                'Unmilini Mahadwadashi',
                'Vaishnava Mahadwadashi'
              ],
              'fasting': true,
              'is_major': true,
              'observance_note': null,
              'decision': {
                'winning_reason': 'Unmilini_Mahadwadashi',
              },
              'detail': {
                'Month_Amanta':
                    todayDetails['Hindu_Calendar']?['Month_Amanta']?.toString(),
              },
            });
          }
        }

        if (todayVaishnava['fasting_day'] == 'Today' &&
            todayVaishnava['case_key'] ==
                'vaishnava_trisparsha_dwadashi_kshaya') {
          final uniqueKey = 'Mahadwadashi_$dateStr';
          if (!seen.contains(uniqueKey)) {
            seen.add(uniqueKey);
            items.add({
              'name': 'Mahadwadashi',
              'original_name': 'Mahadwadashi',
              'date': dateStr,
              'description':
                  'Trisparsha Mahadwadashi occurs when Ekadashi, a lost Dwadashi and Trayodashi meet within the same sunrise-to-sunrise day.',
              'deity': 'Vishnu',
              'aliases': const [
                'Trisparsha Mahadwadashi',
                'Vaishnava Mahadwadashi'
              ],
              'fasting': true,
              'is_major': true,
              'observance_note': null,
              'decision': {
                'winning_reason': 'Trisparsha_Mahadvadashi',
              },
              'detail': {
                'Month_Amanta':
                    todayDetails['Hindu_Calendar']?['Month_Amanta']?.toString(),
              },
            });
          }
        }

        if (_isVijayaMahadwadashi(todayDetails)) {
          final uniqueKey = 'Mahadwadashi_$dateStr';
          if (!seen.contains(uniqueKey)) {
            seen.add(uniqueKey);
            items.add({
              'name': 'Mahadwadashi',
              'original_name': 'Mahadwadashi',
              'date': dateStr,
              'description':
                  'Vijaya Mahadwadashi occurs when Shukla Dwadashi coincides with Shravana nakshatra.',
              'deity': 'Vishnu',
              'aliases': const [
                'Vijaya Mahadwadashi',
                'Vaishnava Mahadwadashi'
              ],
              'fasting': true,
              'is_major': true,
              'observance_note': null,
              'decision': {
                'winning_reason': 'Vijaya_Mahadvadashi',
              },
              'detail': {
                'Month_Amanta':
                    todayDetails['Hindu_Calendar']?['Month_Amanta']?.toString(),
              },
            });
          }
        }

        // Named-ekadashi → ISKCON (panchang-core FestivalDerivedObservances).
        final iskconKey = 'ISKCON Ekadashi_$dateStr';
        if (!seen.contains(iskconKey)) {
          for (final item in items) {
            final itemDate = item['date']?.toString() ??
                item['standard_date']?.toString() ??
                '';
            if (itemDate != dateStr) continue;

            final rawName =
                (item['name_key'] ?? item['original_name'] ?? item['name'])
                        ?.toString() ??
                    '';
            if (rawName.isEmpty ||
                rawName == 'ISKCON Ekadashi' ||
                rawName == 'Mahadwadashi' ||
                !rawName.contains('Ekadashi')) {
              continue;
            }

            final resolution = item['resolution'] as Map<String, dynamic>? ??
                item['decision'] as Map<String, dynamic>? ??
                const {};
            final observanceDate =
                resolution['observance_date']?.toString() ?? itemDate;
            if (observanceDate != dateStr) continue;

            final decision =
                resolution['decision'] as Map<String, dynamic>? ?? resolution;
            final ekadashiSelection =
                decision['ekadashi_selection'] as Map<String, dynamic>? ??
                    const {};
            final fastingDay =
                ekadashiSelection['fasting_day']?.toString() ?? '';
            if (fastingDay.isNotEmpty &&
                fastingDay != 'Today' &&
                !fastingDay.startsWith('Tomorrow')) {
              continue;
            }

            final winningReason = (item['rules_applied']
                        as Map<String, dynamic>?)?['winning_reason_key']
                    ?.toString() ??
                (item['rules_applied']
                        as Map<String, dynamic>?)?['winning_reason']
                    ?.toString() ??
                decision['winning_reason']?.toString() ??
                '';
            final shiftsToNextDay =
                winningReason == 'target_tithi_entry_before_madhyahna';
            final derivedDate = shiftsToNextDay
                ? date
                    .add(const Duration(days: 1))
                    .toIso8601String()
                    .split('T')
                    .first
                : dateStr;
            final derivedKey = 'ISKCON Ekadashi_$derivedDate';
            if (seen.contains(derivedKey)) break;

            seen.add(derivedKey);
            items.add({
              'name': 'ISKCON Ekadashi',
              'name_key': 'ISKCON Ekadashi',
              'original_name': 'ISKCON Ekadashi',
              'date': derivedDate,
              'description':
                  'Vaishnava / ISKCON Ekadashi fasting day resolved from sunrise and Arunodaya rules',
              'deity': 'Vishnu',
              'aliases': const ['Vaishnava Ekadashi'],
              'fasting': true,
              'is_major': true,
              'observance_note': null,
              'decision': {
                'winning_reason': fastingDay.isNotEmpty
                    ? 'vaishnava_ekadashi_from_named_ekadashi_selection'
                    : 'vaishnava_ekadashi_from_named_ekadashi',
              },
              'detail': {
                'Month_Amanta':
                    todayDetails['Hindu_Calendar']?['Month_Amanta']?.toString(),
              },
            });
            break;
          }
        }
      }
    }

    // 4. Post-process: Append relative day-after / day-before festivals
    final relativeItems = <Map<String, dynamic>>[];
    _expandFestivalRules().forEach((festName, rules) {
      if (rules['type'] == 'day_after') {
        final isFastingRule = rules['fasting'] == true;
        if (!isVratOnly && isFastingRule) return;
        if (isVratOnly && !isFastingRule) return;

        final parentName = (rules['parent_festival'] as String?) ?? '';
        final daysAfter = (rules['days_after'] as int?) ?? 1;
        if (parentName.isEmpty) return;

        final parentCandidates = <Map<String, dynamic>>[];
        final parentRulesLookup = _expandFestivalRules()[parentName];
        final parentAliases = (parentRulesLookup?['aliases'] as List?)
                ?.map((e) => e.toString())
                .toSet() ??
            <String>{};
        // Also include tradition variant aliases (e.g. Parashurama Jayanti satsangi).
        final traditions =
            parentRulesLookup?['traditions'] as Map<String, dynamic>?;
        if (traditions != null) {
          for (final variant in traditions.values) {
            if (variant is Map) {
              final vName = variant['variant_name']?.toString();
              if (vName != null && vName.isNotEmpty) {
                parentAliases.add(vName);
              }
              final vAliases = variant['aliases'];
              if (vAliases is List) {
                for (final a in vAliases) {
                  parentAliases.add(a.toString());
                }
              }
            }
          }
        }

        bool itemMatchesParent(Map<String, dynamic> item) {
          final parentOriginalName = item['original_name']?.toString();
          final parentDisplayName = item['name']?.toString();
          final parentDecisionName =
              (item['decision'] as Map<String, dynamic>?)?['festival_name']
                  ?.toString();
          if (parentOriginalName == parentName ||
              parentDisplayName == parentName ||
              parentDecisionName == parentName) {
            return true;
          }
          if (parentOriginalName != null &&
              parentAliases.contains(parentOriginalName)) {
            return true;
          }
          if (parentDisplayName != null &&
              parentAliases.contains(parentDisplayName)) {
            return true;
          }
          return false;
        }

        // Prefer parent already resolved in this pass (same-day link friendly).
        for (final item in items) {
          if (itemMatchesParent(item) &&
              !_previousDayHasStrongerParentResolution(
                  parentName,
                  DateTime.parse((item['date'] as String?) ??
                      (item['standard_date'] as String)),
                  snapshots)) {
            parentCandidates.add(item);
          }
        }

        // If parent not found, resolve it on the fly
        if (parentCandidates.isEmpty &&
            _expandFestivalRules().containsKey(parentName)) {
          final parentRules = _expandFestivalRules()[parentName]!;
          final parentRuleType = parentRules['type']?.toString() ?? 'tithi';
          final isParentClassical = _usesClassicalResolver(parentRules);
          final isParentNakshatra = parentRules['nakshatra_only'] == true;

          for (var d = startRes;
              d.isBefore(endRes.add(const Duration(days: 1)));
              d = d.add(const Duration(days: 1))) {
            final dStr = d.toIso8601String().split('T')[0];
            final tomStr =
                d.add(const Duration(days: 1)).toIso8601String().split('T')[0];
            if (!snapshots.containsKey(dStr) ||
                !snapshots.containsKey(tomStr)) {
              continue;
            }

            final todayDet = snapshots[dStr]!;
            final tomorrowDet = snapshots[tomStr]!;
            final calendar =
                todayDet['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};

            final parentType = parentRuleType;
            final pIsAdhika = calendar['Is_Adhika'] == true;
            final pAdhikaAllowed = parentRules['allow_adhika'] == true ||
                parentRules['allows_adhika'] == true;
            final pAdhikaOnly = parentRules['adhika_only'] == true;

            if (parentType == 'tithi') {
              if (pIsAdhika && !pAdhikaAllowed && !pAdhikaOnly) continue;
              if (!pIsAdhika && pAdhikaOnly) continue;
            }
            if (ruleEngine.monthRuleExcluded(parentRules, calendar)) continue;

            final hasMonthRule = parentRules['month_amanta'] != null ||
                parentRules['month_purnimanta'] != null ||
                parentRules['allowed_months_amanta'] != null ||
                parentRules['allowed_months_purnimanta'] != null;
            if (hasMonthRule) {
              final tomorrowCalendar =
                  tomorrowDet['Hindu_Calendar'] as Map<String, dynamic>? ??
                      const {};
              final monthOk = _isKrishnaAmavasyaRule(parentRules)
                  ? _namedAmavasyaAttributedMonthMatches(
                      parentRules,
                      todayDet,
                      tomorrowDet,
                    )
                  : ruleEngine.monthRuleMatches(parentRules, calendar) ||
                      _canResolveAcrossMonthBoundary(
                        parentRules,
                        tomorrowCalendar,
                        _usesClassicalResolver(parentRules),
                      );
              if (!monthOk) continue;
            }

            Map<String, dynamic>? resolved;
            var observanceDateStr = '';
            var isMatched = false;

            if (isParentNakshatra) {
              resolved = ruleEngine.resolveNakshatraBasedFestival(
                  parentName, parentRules, d, todayDet, tomorrowDet);
              observanceDateStr = resolved?['observance_date'] as String? ?? '';
              isMatched = observanceDateStr == dStr;
            } else if (isParentClassical) {
              resolved = ruleEngine.resolveMajorFestival(
                parentName,
                parentRules,
                d,
                todayDet,
                tomorrowDet,
                (lookupDate) =>
                    snapshots[lookupDate.toIso8601String().split('T').first] ??
                    const <String, dynamic>{},
              );
              observanceDateStr = resolved?['observance_date'] as String? ?? '';
              final decisionMeta =
                  (resolved?['decision'] as Map<String, dynamic>?) ?? const {};
              isMatched = observanceDateStr == dStr ||
                  decisionMeta['winning_reason_key'] == 'kshaya_next_day' ||
                  decisionMeta['winning_reason'] == 'kshaya_next_day';
            } else if (parentRules['type']?.toString() == 'solar_sankranti') {
              final yKey = d
                  .subtract(const Duration(days: 1))
                  .toIso8601String()
                  .split('T')
                  .first;
              isMatched = _shouldEmitSolarSankrantiToday(
                parentRules,
                todayDet,
                snapshots[yKey],
              );
              if (isMatched) observanceDateStr = dStr;
            } else {
              if (ruleEngine.matchesFestivalRules(d, parentRules, todayDet)) {
                isMatched = true;
                observanceDateStr = dStr;
              }
            }

            if (isMatched) {
              final finalDateStr =
                  observanceDateStr.isNotEmpty ? observanceDateStr : dStr;
              if (_previousDayHasStrongerParentResolution(
                  parentName, DateTime.parse(finalDateStr), snapshots)) {
                continue;
              }
              parentCandidates.add({
                'name': parentName,
                'original_name': parentName,
                'date': finalDateStr,
                'standard_date': finalDateStr,
                'detail': todayDet,
              });
            }
          }
        }

        for (final parentItem in parentCandidates) {
          final parentDateStr =
              (parentItem['date'] ?? parentItem['standard_date']) as String;
          final parentDate = DateTime.parse(parentDateStr);
          if (_previousDayHasStrongerParentResolution(
              parentName, parentDate, snapshots)) {
            continue;
          }
          // days_after == 0 (e.g. Chandan Yatra Begins) shares the parent civil day.
          final childDate = daysAfter == 0
              ? parentDate
              : parentDate.add(Duration(days: daysAfter));
          final childDateStr = childDate.toIso8601String().split('T').first;

          if (childDate.isBefore(startRes) || childDate.isAfter(endRes)) {
            continue;
          }

          final note = daysAfter == 0
              ? 'Linked to $parentName on the same observance day.'
              : 'Observed $daysAfter day(s) after $parentName';

          final itemObj = {
            'name': festName,
            'original_name': festName,
            'description': rules['description'] ?? '',
            'deity': rules['deity'] ?? '',
            'fasting': isFastingRule,
            'aliases': rules['aliases'],
            'is_major': false,
            'date': childDateStr,
            'standard_date': childDateStr,
            'tithi_index': parentItem['detail']?['tithi_index'],
            'observance_note': note,
            'decision': {
              'winning_reason': daysAfter == 0
                  ? 'same_day_linked_parent_festival'
                  : 'day_after_parent_festival',
              'parent_festival': parentName,
              'parent_observance_date': parentItem['date'],
              'days_after': daysAfter,
              'winning_score': 1000,
            },
            'rules_applied': rules,
            'detail': {
              'Month_Amanta': parentItem['detail']?['Month_Amanta'],
            },
          };
          final uniqueKey = '${festName}_$childDateStr';
          if (!seen.contains(uniqueKey)) {
            relativeItems.add(_withFestivalTimingWindow(itemObj));
            seen.add(uniqueKey);
          }
        }
      }
    });
    items.addAll(relativeItems);
    items.removeWhere((item) => _isWeakRelativeDayChild(item, snapshots));

    // Apply consolidation to prevent adjacent double observances and yearly single exceptions
    var consolidated = _consolidateAdjacentFestivalsByWinningScore(items);
    consolidated = _suppressRegularEkadashiOnAdhikaEkadashiDays(consolidated);
    consolidated = _consolidateYearlySingleObservanceFestivals(consolidated);
    if (month != null && onlyNames == null) {
      consolidated = _withoutYearlySingleObservanceLosers(
        consolidated,
        startReq,
        endReq,
        lat,
        lon,
        isVratOnly: isVratOnly,
        calendarType: normalizedCalendarType,
      );
    }
    // Alias-based deduplication (matches PHP FestivalService post-processing)
    consolidated = _deduplicateByAliasPerDate(consolidated);

    // Filter items to only keep those within the requested range (excluding the padding days)
    final startReqStr = startReq.toIso8601String().split('T').first;
    final endReqStr = endReq.toIso8601String().split('T').first;
    consolidated = consolidated.where((item) {
      final dateStr = item['date'] as String;
      return dateStr.compareTo(startReqStr) >= 0 &&
          dateStr.compareTo(endReqStr) <= 0;
    }).toList();

    consolidated
        .sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

    final recurringWeekdayVrats =
        isVratOnly ? _buildRecurringWeekdayVrats() : <Map<String, dynamic>>[];
    final compactWeekdayVrats = isVratOnly && !keepRecurringWeekdayVrats;
    final outputItems = compactWeekdayVrats
        ? _extractRecurringWeekdayVrats(consolidated)['items']
            as List<Map<String, dynamic>>
        : consolidated;

    final finalDates =
        outputItems.map((item) => item['date'] as String).toSet();
    final dayCount = finalDates.length;
    final entryCount = outputItems.length;
    final catalogFestivalCount = _catalogFestivalCount();
    final catalogVratCount = _catalogVratCount();

    return {
      'items': outputItems,
      if (isVratOnly) 'recurring_weekday_vrats': recurringWeekdayVrats,
      'metadata': {
        'calendar_type': normalizedCalendarType,
        'total_festivals': catalogFestivalCount,
        if (isVratOnly) 'total_vrats': catalogVratCount,
        if (isVratOnly) 'recurring_weekday_vrats': recurringWeekdayVrats,
        if (isVratOnly) 'vrat_day_count': dayCount,
        if (isVratOnly) 'vrat_entry_count': entryCount,
        if (!isVratOnly) 'festival_day_count': dayCount,
        if (!isVratOnly) 'festival_entry_count': entryCount,
        'day_count': dayCount,
        'entry_count': entryCount,
        'year': year,
      }
    };
  }

  Map<String, dynamic> _mahadwadashiSubtypeForVaishnavaDecision(
    Map<String, dynamic> decision,
  ) {
    final caseKey = decision['case_key']?.toString() ?? '';
    final status = decision['status']?.toString() ?? '';
    const subtypeByCase = {
      'vaishnava_satsangijivan_dwadashi_vriddhi_mahadvadashi':
          'Vanjuli Mahadwadashi',
      'vaishnava_kshaya_mahadvadashi': 'Unmilini Mahadwadashi',
      'vaishnava_unmillani_mahadvadashi': 'Unmilini Mahadwadashi',
      'vaishnava_satsangijivan_ekadashi_vriddhi_dwadashi_kshaya':
          'Pakshavarddhini Mahadwadashi',
      'vaishnava_pakshavarddhini_mahadvadashi': 'Pakshavarddhini Mahadwadashi',
      'vaishnava_satsangijivan_dashami_kshaya_mahadvadashi':
          'Vijaya Mahadwadashi',
      'vaishnava_dashami_55_ghati_vedha': 'Trisparsha Mahadwadashi',
      'vaishnava_trisparsha_dwadashi_kshaya': 'Trisparsha Mahadwadashi',
    };
    const subtypeByStatus = {
      'Dvadashi_Vriddhi_Mahadvadashi': 'Vanjuli Mahadwadashi',
      'Kshaya_Ekadashi': 'Unmilini Mahadwadashi',
      'Unmillani_Mahadvadashi': 'Unmilini Mahadwadashi',
      'Vriddhi_Ekadashi_Dvadashi_Kshaya': 'Pakshavarddhini Mahadwadashi',
      'Pakshavarddhini_Mahadvadashi': 'Pakshavarddhini Mahadwadashi',
      'Dashami_Kshaya': 'Vijaya Mahadwadashi',
      'Viddha_Ekadashi': 'Trisparsha Mahadwadashi',
      'Trisparsha_Mahadvadashi': 'Trisparsha Mahadwadashi',
    };
    final subtype = subtypeByCase[caseKey] ?? subtypeByStatus[status];
    final aliases = <String>['Vaishnava Mahadwadashi'];
    if (subtype != null) {
      aliases.insert(0, subtype);
    }

    return {
      'aliases': aliases,
      'description': subtype != null
          ? '$subtype fasting day observed in the Vaishnava Ekadashi tradition'
          : 'Mahadwadashi fasting day observed in the Vaishnava Ekadashi tradition',
    };
  }

  bool _isVijayaMahadwadashi(Map<String, dynamic> todayDetails) {
    final tithiIndex = (todayDetails['Ekadashi_Observance']
            as Map<String, dynamic>?)?['phase_tithi_number'] as int? ??
        todayDetails['Tithi']?['index'] as int? ??
        0;
    final phaseTithi = ((tithiIndex - 1) % 15) + 1;
    final paksha = todayDetails['Tithi']?['paksha']?.toString() ?? '';
    final nakshatra = todayDetails['Nakshatra']?['name']?.toString() ?? '';

    return phaseTithi == 12 && paksha == 'Shukla' && nakshatra == 'Shravana';
  }

  bool _matchesShiftedVaishnavaEkadashiName(
    Map<String, dynamic> rules,
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> yesterdayDetails,
  ) {
    // Mirror PHP: any fasting / ekadashi_nirnay / require_vaishnava tithi-11 rule.
    final isEkadashiRule = _ruleIncludesTithi(rules, 11) &&
        (rules['fasting'] == true ||
            rules['ekadashi_nirnay_table'] == true ||
            rules['require_vaishnava_ekadashi_today'] == true);
    if (!isEkadashiRule) {
      return false;
    }

    final yesterdayVaishnava = (yesterdayDetails['Ekadashi_Observance']
                as Map<String, dynamic>?)?['ekadashi_vaishnava']
            as Map<String, dynamic>? ??
        const {};
    final yesterdayFasting =
        yesterdayVaishnava['fasting_day']?.toString() ?? '';
    // Mahadvadashi / "Tomorrow" shifts place the named fast on the next civil day.
    if (yesterdayFasting != 'Tomorrow_Mahadvadashi' &&
        yesterdayFasting != 'Tomorrow') {
      return false;
    }

    final todayPhaseTithi = _phaseTithiNumberFromDetails(todayDetails);
    final yesterdayPhaseTithi = _phaseTithiNumberFromDetails(yesterdayDetails);
    if (yesterdayPhaseTithi != 11 ||
        (todayPhaseTithi != 12 && todayPhaseTithi != 11)) {
      return false;
    }
    if (yesterdayFasting == 'Tomorrow') {
      final todayVaishnava = (todayDetails['Ekadashi_Observance']
                  as Map<String, dynamic>?)?['ekadashi_vaishnava']
              as Map<String, dynamic>? ??
          const {};
      final todayIsFast = todayVaishnava['fasting_day']?.toString() == 'Today';
      if (!todayIsFast && todayPhaseTithi != 12) {
        return false;
      }
    }

    if (rules['paksha'] != null ||
        rules['paksha_amanta'] != null ||
        rules['paksha_purnimanta'] != null) {
      final calendar =
          yesterdayDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
              const {};
      final calendarType = calendar['Calendar_Type']?.toString().toLowerCase();
      final dynamic rulePaksha =
          calendarType == 'purnimanta' && rules['paksha_purnimanta'] != null
              ? rules['paksha_purnimanta']
              : calendarType != 'purnimanta' && rules['paksha_amanta'] != null
                  ? rules['paksha_amanta']
                  : rules['paksha'] ?? 'Shukla';
      final rulePakshas = rulePaksha == 'Both'
          ? const ['Shukla', 'Krishna']
          : rulePaksha is List
              ? rulePaksha.map((e) => e.toString()).toList()
              : [rulePaksha.toString()];
      final yesterdayPaksha =
          yesterdayDetails['Tithi']?['paksha']?.toString() ?? '';
      if (!rulePakshas.contains(yesterdayPaksha)) {
        return false;
      }
    }

    final hasMonthRule = rules['month_amanta'] != null ||
        rules['month_purnimanta'] != null ||
        rules['allowed_months_amanta'] != null ||
        rules['allowed_months_purnimanta'] != null;
    if (hasMonthRule) {
      final yesterdayCalendar =
          yesterdayDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
              const {};
      final todayCalendar =
          todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
      if (!ruleEngine.monthRuleMatches(rules, yesterdayCalendar) &&
          !ruleEngine.monthRuleMatches(rules, todayCalendar)) {
        return false;
      }
    }

    if (rules['adhika_only'] == true) {
      final todayAdhika = todayDetails['Hindu_Calendar']?['Is_Adhika'] == true;
      final yesterdayAdhika =
          yesterdayDetails['Hindu_Calendar']?['Is_Adhika'] == true;
      return todayAdhika || yesterdayAdhika;
    }

    return true;
  }

  int _catalogFestivalCount() {
    final identities = <String>{};
    FestivalData.festivals.forEach((key, definition) {
      if (definition['fasting'] == true) {
        return;
      }
      // Generic Amavasya expands to weekday identities at emit time.
      if (key == 'Amavasya') {
        identities.addAll(const [
          'Amavasya',
          'Somavati Amavasya',
          'Bhaumavati Amavasya',
          'Shani Amavasya',
        ]);
        return;
      }
      identities.add((definition['identity_key'] ?? key).toString());
    });
    return identities.length;
  }

  int _catalogVratCount() {
    final identities = <String>{};
    FestivalData.festivals.forEach((key, definition) {
      if (definition['fasting'] != true) {
        return;
      }
      if (key == 'Pradosh Vrat') {
        identities.addAll(const [
          'Ravi Pradosh Vrat',
          'Soma Pradosh Vrat',
          'Bhauma Pradosh Vrat',
          'Budha Pradosh Vrat',
          'Guru Pradosh Vrat',
          'Shukra Pradosh Vrat',
          'Shani Pradosh Vrat',
        ]);
        return;
      }
      identities.add((definition['identity_key'] ?? key).toString());
    });
    return identities.length;
  }

  Map<String, dynamic> _extractRecurringWeekdayVrats(
    List<Map<String, dynamic>> items,
  ) {
    final compacted = <Map<String, dynamic>>[];
    for (final item in items) {
      final basis = item['calculation_basis'];
      if (basis is Map && basis['type'] == 'weekday') {
        continue;
      }
      compacted.add(item);
    }
    return {'items': compacted};
  }

  String _ayanaKey(String value) {
    if (value.contains('Dakshinayana')) {
      return 'Dakshinayana';
    }
    return 'Uttarayana';
  }

  String _rituKey(String value) => switch (value) {
        'Vasanta' || 'Vasant' || 'Spring' || 'Vasanta (Spring)' => 'Vasanta',
        'Grishma' || 'Summer' || 'Grishma (Summer)' => 'Grishma',
        'Varsha' || 'Monsoon' || 'Varsha (Monsoon)' => 'Varsha',
        'Sharad' || 'Autumn' || 'Sharad (Autumn)' => 'Sharad',
        'Hemanta' ||
        'Hemant' ||
        'Pre-winter' ||
        'Hemanta (Pre-winter)' =>
          'Hemanta',
        'Shishira' ||
        'Shishir' ||
        'Winter' ||
        'Shishira (Winter)' =>
          'Shishira',
        _ => value,
      };

  String _ayanaLabel(String key) => switch (key) {
        'Dakshinayana' => 'Dakshinayana (Southward Course)',
        _ => 'Uttarayana (Northward Course)',
      };

  String _rituLabel(String key) => switch (key) {
        'Vasanta' => 'Vasanta (Spring)',
        'Grishma' => 'Grishma (Summer)',
        'Varsha' => 'Varsha (Monsoon)',
        'Sharad' => 'Sharad (Autumn)',
        'Hemanta' => 'Hemanta (Pre-winter)',
        'Shishira' => 'Shishira (Winter)',
        _ => key,
      };

  List<Map<String, dynamic>> _suppressRegularEkadashiOnAdhikaEkadashiDays(
      List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return items;
    }

    final adhikaEkadashiDates = <String>{};
    for (final item in items) {
      final name = (item['original_name'] ?? item['name']).toString();
      final rules = _expandFestivalRules()[name];
      final isEkadashi = name.contains('Ekadashi');
      final isAdhikaOnly = rules?['adhika_only'] == true;
      if (isEkadashi && isAdhikaOnly) {
        adhikaEkadashiDates.add(item['date'] as String);
      }
    }

    if (adhikaEkadashiDates.isEmpty) {
      return items;
    }

    return items.where((item) {
      final date = item['date'] as String;
      if (!adhikaEkadashiDates.contains(date)) {
        return true;
      }
      final name = (item['original_name'] ?? item['name']).toString();
      if (name == 'ISKCON Ekadashi') {
        return true;
      }
      if (!name.contains('Ekadashi')) {
        return true;
      }
      final rules = _expandFestivalRules()[name];
      return rules?['adhika_only'] == true;
    }).toList();
  }

  List<Map<String, dynamic>> _buildRecurringWeekdayVrats() {
    final rows = <Map<String, dynamic>>[];
    for (final entry in _expandFestivalRules().entries) {
      final rules = entry.value;
      if (rules['type'] != 'weekday' || rules['fasting'] != true) {
        continue;
      }

      final weekday = rules['weekday'] as int? ?? 99;
      rows.add({
        'name': entry.key,
        'name_key': entry.key,
        'description': rules['description'] ?? '',
        'deity': rules['deity'] ?? '',
        'fasting': true,
        'aliases': rules['aliases'] ?? const <String>[],
        'calculation_basis': {
          'type': 'weekday',
          'weekday': {
            'number': weekday,
            'name': _varaNames[weekday % 7],
            if (_currentLocale == 'en') 'english_name': _varaNames[weekday % 7],
          },
        },
      });
    }

    rows.sort((left, right) {
      final leftWeekday =
          left['calculation_basis']['weekday']['number'] as int? ?? 99;
      final rightWeekday =
          right['calculation_basis']['weekday']['number'] as int? ?? 99;
      if (leftWeekday != rightWeekday) {
        return leftWeekday.compareTo(rightWeekday);
      }
      return (left['name'] as String).compareTo(right['name'] as String);
    });
    return rows;
  }

  void _appendDerivedFestival({
    required List<Map<String, dynamic>> items,
    required Set<String> seen,
    required String name,
    required String dateStr,
    required String description,
    required String deity,
    required String reason,
  }) {
    final uniqueKey = '${name}_$dateStr';
    if (seen.contains(uniqueKey)) {
      return;
    }

    seen.add(uniqueKey);
    final decision = {
      'festival_name': name,
      'standard_date': dateStr,
      'observance_date': dateStr,
      'observance_note': null,
      'decision': {
        'winning_reason': reason,
        'winning_score': 1000,
      },
      'winning_reason': reason,
      'winning_score': 1000,
    };

    items.add({
      'name': name,
      'original_name': name,
      'name_key': name,
      'description': description,
      'deity': deity,
      'fasting': false,
      'aliases': const <String>[],
      'is_major': true,
      'date': dateStr,
      'standard_date': dateStr,
      'observance_note': null,
      'decision': decision,
      'rules_applied': decision,
      'detail': const <String, dynamic>{},
    });
  }

  /// 1. Today's Complete Details (The first API)
  /// Civil date whose sunrise anchors this instant.
  ///
  /// Midnight (00:00:00) is a civil-date lookup: panchang-core defaults
  /// `calculationAt` to that date's sunrise. Any other clock time before
  /// that sunrise still belongs to the previous sunrise-to-sunrise day.
  DateTime panchangAnchorDate(
      DateTime time, double latitude, double longitude) {
    final isCivilMidnight = time.hour == 0 &&
        time.minute == 0 &&
        time.second == 0 &&
        time.millisecond == 0 &&
        time.microsecond == 0;
    if (isCivilMidnight) {
      return DateTime(time.year, time.month, time.day);
    }

    final civil = DateTime(time.year, time.month, time.day);
    final sunrise = sunService.getSunriseSunsetJd(
      _toJdStartOfDay(civil),
      latitude,
      longitude,
    )['sunrise'];
    if (sunrise != null && _toJd(time) < sunrise) {
      return civil.subtract(const Duration(days: 1));
    }
    return civil;
  }

  /// First local instant (microseconds since the epoch) of civil [date]
  /// from which [panchangAnchorDate] returns [date] itself: the earliest
  /// microsecond whose UT Julian day is not before sunrise. Null when the
  /// day has no sunrise (then every instant anchors to [date]). Lets a
  /// caller resolve the panchang day of any instant of [date] without the
  /// engine.
  int? panchangDayBoundary(DateTime date, double latitude, double longitude) {
    final civil = DateTime(date.year, date.month, date.day);
    final sunrise = sunService.getSunriseSunsetJd(
      _toJdStartOfDay(civil),
      latitude,
      longitude,
    )['sunrise'];
    if (sunrise == null) return null;
    var us = ((sunrise - 2440587.5) * 86400e6).floor();
    DateTime at(int v) => DateTime.fromMicrosecondsSinceEpoch(v);
    while (_toJd(at(us)) >= sunrise) {
      us--;
    }
    while (_toJd(at(us)) < sunrise) {
      us++;
    }
    return us;
  }

  /// Numeric JD from a snapshot's Resolution_Context (0.0 when absent).
  static double _jdOrZero(Map<String, dynamic> snapshot, String key) {
    final ctx = snapshot['Resolution_Context'] as Map<String, dynamic>?;
    return ((ctx?[key] as num?) ?? 0.0).toDouble();
  }

  /// Keys of [getTodayPanchang] that need the yearly festival and vrat
  /// rules or the eclipse search; [getTodayPanchangCore] leaves them out.
  static const todayDeferredKeys = [
    'festivals',
    'vrats',
    'is_festival',
    'is_vrat',
    'is_eclipse',
    'Shannavati_Shraddha',
    'Mahadiksha_Guidance',
  ];

  /// Today's panchang without the parts that need the yearly festival and
  /// vrat rules or the eclipse search ([todayDeferredKeys] are absent and
  /// listed under `pending_sections`). Every value present is the same as
  /// in [getTodayPanchang].
  Map<String, dynamic> getTodayPanchangCore({
    required double latitude,
    required double longitude,
    required DateTime time,
  }) {
    final out = _buildToday(
        latitude: latitude, longitude: longitude, time: time, core: true);
    for (final k in todayDeferredKeys) {
      out.remove(k);
    }
    out['pending_sections'] = todayDeferredKeys;
    return out;
  }

  Map<String, dynamic> getTodayPanchang({
    required double latitude,
    required double longitude,
    required DateTime time,
    double elevation = 0.0,
  }) =>
      _buildToday(latitude: latitude, longitude: longitude, time: time);

  Map<String, dynamic> _buildToday({
    required double latitude,
    required double longitude,
    required DateTime time,
    bool core = false,
  }) {
    final anchor = panchangAnchorDate(time, latitude, longitude);
    final snapshot = _getDailySnapshot(anchor, latitude, longitude);

    final isoDate = DateTime(anchor.year, anchor.month, anchor.day)
        .toIso8601String()
        .split('T')
        .first;
    var festivals = <Map<String, dynamic>>[];
    var vrats = <Map<String, dynamic>>[];
    var eclipses = <String, dynamic>{};
    var twilightPhases = const <String, Map<String, String>>{};
    var solarTransits = const <String, String>{};
    final sidePayloadErrors = <String>[];

    if (!core) {
      try {
        final festivalData = _resolveYearlyRules(
            anchor.year, latitude, longitude,
            isVratOnly: false, month: anchor.month);
        festivals = (festivalData['items'] as List)
            .cast<Map<String, dynamic>>()
            .where((f) => f['date'] == isoDate)
            .toList();
      } on Object catch (e) {
        sidePayloadErrors.add('festivals: $e');
        print('Today festivals failed: $e');
      }
    }

    if (!core) {
      try {
        final vratData = _resolveYearlyRules(anchor.year, latitude, longitude,
            isVratOnly: true, month: anchor.month);
        vrats = (vratData['items'] as List)
            .cast<Map<String, dynamic>>()
            .where((v) => v['date'] == isoDate)
            .toList();
      } on Object catch (e) {
        sidePayloadErrors.add('vrats: $e');
        print('Today vrats failed: $e');
      }
    }

    if (!core) {
      try {
        eclipses = getEclipses(
          startYear: anchor.year,
          endYear: anchor.year,
          latitude: latitude,
          longitude: longitude,
          fromYear: anchor.year,
          fromMonth: anchor.month,
          toYear: anchor.year,
          toMonth: anchor.month,
        );
      } on Object catch (e) {
        sidePayloadErrors.add('eclipses: $e');
        print('Today eclipses failed: $e');
      }
    }

    final snapResCtx = snapshot['Resolution_Context'] as Map<String, dynamic>;
    final snapSunriseJd =
        ((snapResCtx['sunrise_jd'] as num?) ?? 0.0).toDouble();
    try {
      twilightPhases = _formatTwilights(
        sunService.getTwilightTimesJd(
          snapSunriseJd,
          latitude,
          longitude,
        ),
      );
    } on Object catch (e) {
      sidePayloadErrors.add('twilight_phases: $e');
      print('Today twilight phases failed: $e');
    }

    try {
      solarTransits = _formatSolarTransits(
        sunService.getSolarTransitsJd(
          snapSunriseJd,
          latitude,
          longitude,
        ),
      );
    } on Object catch (e) {
      sidePayloadErrors.add('solar_transits: $e');
      print('Today solar transits failed: $e');
    }

    var isEclipse = false;
    for (final entry in eclipses.entries) {
      if (_ddMmYyyyToIso(entry.key) == isoDate) {
        isEclipse = true;
        break;
      }
    }

    final tithiIdx = ((snapshot['Tithi']?['index'] as num?) ?? 0).toInt();
    final hinduCalendarBase =
        snapshot['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    final paksha = snapshot['Tithi']['paksha'] as String? ?? 'Shukla';
    final tithiDayNumber = tithiIdx > 15 ? tithiIdx - 15 : tithiIdx;
    final varaIndex =
        (snapshot['Vara']['index'] as num?)?.toInt() ?? (anchor.weekday % 7);
    final classicalDetails =
        ClassicalPeriodsEngine(jme).calculateKarmakalaPayload(
      previousSunsetJd: _jdOrZero(snapshot, 'previous_sunset_jd'),
      sunriseJd: _jdOrZero(snapshot, 'sunrise_jd'),
      sunsetJd: _jdOrZero(snapshot, 'sunset_jd'),
      nextSunriseJd: _jdOrZero(snapshot, 'next_sunrise_jd'),
      weekday: varaIndex,
      tithiIndex: ((snapshot['Tithi']?['index'] as num?) ?? 0).toInt(),
      nakshatraWindows: (snapshot['Nakshatra_Windows_Raw'] as List?)
              ?.cast<Map<String, dynamic>>() ??
          const <Map<String, dynamic>>[],
    );
    final almanac = buildAlmanacLayer(
      jme: jme,
      sunService: sunService,
      snapshot: snapshot,
      moment: time,
      latitude: latitude,
      longitude: longitude,
      festivals: festivals,
      vrats: vrats,
      eclipseToday: isEclipse,
      karmakalaDetails: classicalDetails,
      fetchSnapshot: _dayFetcher(
        today: snapshot,
        todayDate: DateTime(anchor.year, anchor.month, anchor.day),
        latitude: latitude,
        longitude: longitude,
      ),
    );
    almanac['calendar_period_windows'] = getCalendarPeriodWindowsRange(
      fromYear: anchor.year,
      fromMonth: anchor.month,
      toYear: anchor.year,
      toMonth: anchor.month,
    );

    return {
      'title': 'Today\'s Panchang',
      'metadata': {
        'time': time.toIso8601String(),
        'panchang_date': isoDate,
        'lat': latitude,
        'lon': longitude,
        if (sidePayloadErrors.isNotEmpty)
          'partial_payload_errors': sidePayloadErrors,
      },
      'is_ekadashi': tithiIdx == 11 || tithiIdx == 26,
      'is_purnima': tithiIdx == 15,
      'is_amavasya': tithiIdx == 30,
      'is_festival': festivals.isNotEmpty,
      'is_vrat': vrats.isNotEmpty,
      'is_eclipse': isEclipse,
      'hindu_calendar': {
        ...hinduCalendarBase,
        'Paksha': paksha,
        'Tithi_Day_Number': tithiDayNumber,
        'Is_Nija': hinduCalendarBase['Is_Nija'] ?? false,
      },
      'Ekadashi_Observance': snapshot['Ekadashi_Observance'],
      'Dharma_Sindhu': snapshot['Dharma_Sindhu'],
      'twilight_phases': twilightPhases,
      'solar_transits': solarTransits,
      'classical_karmakala':
          ClassicalPeriodsEngine(jme).calculateAllSpecialWindows(
        _jdOrZero(snapshot, 'previous_sunset_jd'),
        _jdOrZero(snapshot, 'sunrise_jd'),
        _jdOrZero(snapshot, 'sunset_jd'),
        _jdOrZero(snapshot, 'next_sunrise_jd'),
        varaIndex,
        ((snapshot['Tithi']?['index'] as num?) ?? 0).toInt(),
        nakshatraWindows: (snapshot['Nakshatra_Windows_Raw'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            const <Map<String, dynamic>>[],
      ),
      'classical_karmakala_details': classicalDetails,
      'Brahma_Muhurta': classicalDetails['brahma_muhurta'],
      'brahma_muhurta': classicalDetails['brahma_muhurta'],
      ...almanac,
      'sunrise_panchang': {
        ...((almanac['sunrise_panchang'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{}),
        'tithi': snapshot['Tithi']['index'],
        'tithi_name': snapshot['Tithi']['name'],
        'paksha': snapshot['Tithi']['paksha'],
        'nakshatra': snapshot['Nakshatra']['index'],
        'nakshatra_name': snapshot['Nakshatra']['name'],
        'yoga': snapshot['Yoga']['index'],
        'yoga_name': snapshot['Yoga']['name'],
        'karana': snapshot['Karana']['index'],
        'karana_name': snapshot['Karana']['name'],
        'vara': snapshot['Vara']['index'],
        'vara_name': snapshot['Vara']['name'],
        'sun_sign': snapshot['Sun_Sign'],
        'moon_sign': snapshot['Moon_Sign'],
        'sunrise': snapshot['Resolution_Context']['sunrise_jd'],
        'sunrise_time': snapshot['sunrise'],
        'sunset': snapshot['Resolution_Context']['sunset_jd'],
        'sunset_time': snapshot['sunset'],
        'moonrise_time': snapshot['moonrise_full'] ?? snapshot['moonrise'],
        'moonset_time': snapshot['moonset_full'] ?? snapshot['moonset'],
        ...((almanac['sunrise_limbs'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{}),
      },
    };
  }

  Map<String, dynamic> getTodayPanchangFallback({
    required double latitude,
    required double longitude,
    required DateTime time,
    required Object error,
  }) {
    final anchor = panchangAnchorDate(time, latitude, longitude);
    final snapshot = _getDailySnapshot(
      anchor,
      latitude,
      longitude,
      lightweight: true,
    );
    final tithiIdx = ((snapshot['Tithi']?['index'] as num?) ?? 0).toInt();
    final hinduCalendarBase =
        snapshot['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    final paksha = snapshot['Tithi']['paksha'] as String? ?? 'Shukla';
    final tithiDayNumber = tithiIdx > 15 ? tithiIdx - 15 : tithiIdx;
    var twilightPhases = const <String, Map<String, String>>{};
    var solarTransits = const <String, String>{};
    final fallbackPayloadErrors = <String>[];

    try {
      twilightPhases = _formatTwilights(
        sunService.getTwilightTimesJd(
          _jdOrZero(snapshot, 'sunrise_jd'),
          latitude,
          longitude,
        ),
      );
    } on Object catch (e) {
      fallbackPayloadErrors.add('twilight_phases: $e');
      print('Today fallback twilight phases failed: $e');
    }

    try {
      solarTransits = _formatSolarTransits(
        sunService.getSolarTransitsJd(
          _jdOrZero(snapshot, 'sunrise_jd'),
          latitude,
          longitude,
        ),
      );
    } on Object catch (e) {
      fallbackPayloadErrors.add('solar_transits: $e');
      print('Today fallback solar transits failed: $e');
    }

    return {
      'title': 'Today\'s Panchang',
      'metadata': {
        'time': time.toIso8601String(),
        'lat': latitude,
        'lon': longitude,
        'fallback_mode': true,
        'fallback_error': error.toString(),
        if (fallbackPayloadErrors.isNotEmpty)
          'partial_payload_errors': fallbackPayloadErrors,
      },
      'is_ekadashi': tithiIdx == 11 || tithiIdx == 26,
      'is_purnima': tithiIdx == 15,
      'is_amavasya': tithiIdx == 30,
      'is_festival': false,
      'is_vrat': false,
      'is_eclipse': false,
      'hindu_calendar': {
        ...hinduCalendarBase,
        'Paksha': paksha,
        'Tithi_Day_Number': tithiDayNumber,
        'Is_Nija': hinduCalendarBase['Is_Nija'] ?? false,
      },
      'Ekadashi_Observance': snapshot['Ekadashi_Observance'],
      'Dharma_Sindhu': snapshot['Dharma_Sindhu'],
      'sunrise_panchang': {
        'tithi': snapshot['Tithi']['index'],
        'tithi_name': snapshot['Tithi']['name'],
        'paksha': snapshot['Tithi']['paksha'],
        'nakshatra': snapshot['Nakshatra']['index'],
        'nakshatra_name': snapshot['Nakshatra']['name'],
        'yoga': snapshot['Yoga']['index'],
        'yoga_name': snapshot['Yoga']['name'],
        'karana': snapshot['Karana']['index'],
        'karana_name': snapshot['Karana']['name'],
        'vara': snapshot['Vara']['index'],
        'vara_name': snapshot['Vara']['name'],
        'sun_sign': snapshot['Sun_Sign'],
        'moon_sign': snapshot['Moon_Sign'],
        'sunrise': snapshot['Resolution_Context']['sunrise_jd'],
        'sunrise_time': snapshot['sunrise'],
        'sunset': snapshot['Resolution_Context']['sunset_jd'],
        'sunset_time': snapshot['sunset'],
        'moonrise_time': snapshot['moonrise_full'] ?? snapshot['moonrise'],
        'moonset_time': snapshot['moonset_full'] ?? snapshot['moonset'],
      },
      'twilight_phases': twilightPhases,
      'solar_transits': solarTransits,
      'classical_karmakala': const <String, dynamic>{},
      'classical_karmakala_details': const <String, dynamic>{},
      'current_panchang': {
        'tithi': snapshot['Tithi']['index'],
        'nakshatra': snapshot['Nakshatra']['index'],
      }
    };
  }

  /// 2. Monthly Calendar (The second API)
  Map<String, dynamic> getMonthCalendar({
    required int year,
    required int month,
    required double latitude,
    required double longitude,
    String calendarType = 'amanta',
  }) {
    final monthData = <String, dynamic>{};
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final monthKey =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

    // OPTIMIZATION: Instead of re-calculating the full year, just resolve rules
    // for this specific month range.
    final festivalData = _resolveYearlyRules(year, latitude, longitude,
        isVratOnly: false, month: month, calendarType: calendarType);
    // A month grid lists every weekday vrat on its day, as panchang-core does.
    final vratData = _resolveYearlyRules(year, latitude, longitude,
        isVratOnly: true,
        month: month,
        calendarType: calendarType,
        keepRecurringWeekdayVrats: true);

    final festivals =
        (festivalData['items'] as List).cast<Map<String, dynamic>>();
    final vrats = (vratData['items'] as List).cast<Map<String, dynamic>>();

    final eclipses = getEclipses(
      startYear: year,
      endYear: year,
      latitude: latitude,
      longitude: longitude,
      fromYear: year,
      fromMonth: month,
      toYear: year,
      toMonth: month,
    );
    final festivalsByDate = _groupObservancesByDate(festivals);
    final vratsByDate = _groupObservancesByDate(vrats);
    final eclipsesByDate = <String, List<Map<String, dynamic>>>{};
    for (final entry in eclipses.entries) {
      final isoDate = _ddMmYyyyToIso(entry.key);
      eclipsesByDate.putIfAbsent(isoDate, () => []).add({
        'name': '${entry.value['type']} Eclipse',
        ...(entry.value as Map<String, dynamic>),
      });
    }

    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d, 6, 0); // Sunrise proxy
      final dayKey =
          '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      monthData[dayKey] = _buildDailyCalendarPayload(
        date,
        latitude,
        longitude,
        festivals: festivalsByDate[dayKey] ?? const [],
        vrats: _withoutVinayakiOnVinayakaDay(
          vratsByDate[dayKey] ?? const [],
          festivalsByDate[dayKey] ?? const [],
        ),
        eclipses: eclipsesByDate[dayKey] ?? const [],
      );
    }

    return {monthKey: monthData};
  }

  /// Tithi-based vrata prescriptions for the day (panchang-core getDailyObservances).
  List<Map<String, dynamic>> _dailyObservances(Map<String, dynamic> tithi) {
    var index = tithi['index'] as int? ?? 0;
    final paksha = tithi['paksha'] as String? ?? '';
    if (index > 15) {
      index -= 15;
    }
    final rule = FestivalData.tithiVratas[index];
    if (rule == null) {
      return const [];
    }
    final benefit = index == 15
        ? (paksha == 'Shukla'
            ? rule['purnima_benefit']
            : rule['amavasya_benefit'])
        : rule['benefit'];
    return [
      {
        'name': rule['vrata'],
        'deity': rule['deity'],
        'benefit': benefit ?? '',
        'paksha': paksha,
        'paksha_name': OutputFormatter.pakshaNameEn(paksha),
      },
    ];
  }

  /// A day's festivals and vrats form one list in panchang-core, where Vinayaka
  /// Chaturthi supersedes the monthly Vinayaki Chaturthi on the same day.
  List<Map<String, dynamic>> _withoutVinayakiOnVinayakaDay(
    List<Map<String, dynamic>> vrats,
    List<Map<String, dynamic>> festivals,
  ) {
    String key(Map<String, dynamic> f) =>
        (f['name_key'] ?? f['name']).toString();
    if (!festivals.any((f) => key(f) == 'Vinayaka Chaturthi')) {
      return vrats;
    }
    return vrats.where((f) => key(f) != 'Vinayaki Chaturthi').toList();
  }

  Map<String, dynamic> _buildDailyCalendarPayload(
      DateTime date, double lat, double lon,
      {required List<Map<String, dynamic>> festivals,
      required List<Map<String, dynamic>> vrats,
      required List<Map<String, dynamic>> eclipses}) {
    final snapshot = _getDailySnapshot(date, lat, lon, lightweight: false);
    final tithi = snapshot['Tithi'] as Map<String, dynamic>;
    final hinduCalendarBase =
        snapshot['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    final paksha = tithi['paksha'] as String? ?? 'Shukla';
    final tithiIdx = tithi['index'] as int? ?? 0;
    final tithiDayNumber = tithiIdx > 15 ? tithiIdx - 15 : tithiIdx;
    final pakshaShort = paksha == 'Shukla' ? 'Shukla' : 'Krishna';
    final amantaMonth = hinduCalendarBase['Month_Amanta']?.toString() ?? '';
    final purnimantaMonth =
        hinduCalendarBase['Month_Purnimanta']?.toString() ?? '';

    return {
      'date': DateTime(date.year, date.month, date.day)
          .toIso8601String()
          .split('T')
          .first,
      'day': date.day,
      'tithi': {
        'index': tithiIdx,
        'name': tithi['name'],
        'paksha_name': tithi['paksha_name'],
      },
      'tithi_display': _buildMonthCalendarTithiDisplay(snapshot),
      'tithi_windows': snapshot['Tithi_Windows'],
      'nakshatra': snapshot['Nakshatra'],
      'nakshatra_windows': snapshot['Nakshatra_Windows'],
      'nakshatra_padas': snapshot['Nakshatra_Padas'],
      'yoga': snapshot['Yoga'],
      'yoga_windows': snapshot['Yoga_Windows'],
      'karana': snapshot['Karana'],
      'karana_windows': snapshot['Karana_Windows'],
      'vara': snapshot['Vara'],
      'sun_sign': snapshot['Sun_Sign'],
      'moon_sign': snapshot['Moon_Sign'],
      'sunrise': snapshot['sunrise'],
      'sunrise_iso': snapshot['Resolution_Context']['sunrise_iso'],
      'sunset': snapshot['sunset'],
      'sunset_iso': snapshot['Resolution_Context']['sunset_iso'],
      'moonrise': snapshot['moonrise'],
      'moonset': snapshot['moonset'],
      'moonrise_iso': snapshot['Moonrise_ISO'],
      'moonset_iso': snapshot['Moonset_ISO'],
      'moonrise_date': snapshot['Moonrise_Date'],
      'moonset_date': snapshot['Moonset_Date'],
      'moonset_day_relation': snapshot['Moonset_Day_Relation'],
      'moon_visibility': snapshot['Moon_Visibility'],
      'hindu_calendar': {
        ...hinduCalendarBase,
        'Paksha': paksha,
        'Paksha_Short': pakshaShort,
        'Tithi_Day_Number': tithiDayNumber,
        'Is_Nija': hinduCalendarBase['Is_Nija'] ?? false,
        'Lunar_Label_Amanta': '$amantaMonth $pakshaShort $tithiDayNumber',
        'Lunar_Label_Purnimanta':
            '$purnimantaMonth $pakshaShort $tithiDayNumber',
      },
      'festivals': festivals,
      'vrats': vrats,
      'daily_observances': _dailyObservances(tithi),
      'eclipses': eclipses,
      'is_purnima': tithiIdx == 15,
      'is_amavasya': tithiIdx == 30,
      'is_ekadashi': tithiIdx == 11 || tithiIdx == 26,
      'is_festival': festivals.isNotEmpty,
      'is_vrat': vrats.isNotEmpty,
      'is_eclipse': eclipses.isNotEmpty,
    };
  }

  Map<String, List<Map<String, dynamic>>> _groupObservancesByDate(
    List<Map<String, dynamic>> observances,
  ) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final entry in observances) {
      final date = entry['date'] as String?;
      if (date == null || date.isEmpty) {
        continue;
      }
      grouped.putIfAbsent(date, () => []).add(entry);
    }
    return grouped;
  }

  List<Map<String, dynamic>> _formatWindows(
          List<Map<String, dynamic>> windows) =>
      windows.map((w) {
        final res = <String, dynamic>{
          'name': w['name'],
          'start_iso': w.containsKey('start_jd')
              ? OutputFormatter.formatJdIso(jme, w['start_jd'] as double)
              : w['start_iso'],
          'end_iso': w.containsKey('end_jd')
              ? OutputFormatter.formatJdIso(jme, w['end_jd'] as double)
              : w['end_iso'],
        };
        if (w.containsKey('index')) {
          res['index'] = w['index'];
        }
        // panchang-core 11.0.0 public period fields
        if (w.containsKey('year')) {
          res['year'] = w['year'];
        }
        if (w.containsKey('era_year')) {
          res['era_year'] = w['era_year'];
        }
        if (w.containsKey('value')) {
          res['value'] = w['value'];
        }
        for (final meta in const [
          'brihaspati_model',
          'brihaspati_model_status',
          'brihaspati_model_family',
          'assignment_rule',
        ]) {
          if (w.containsKey(meta)) {
            res[meta] = w[meta];
          }
        }
        return res;
      }).toList();

  /// Helper API: Get Calendar Period Windows Range
  ///
  /// Era / Saṃvatsara windows (Vikram, Śaka, Kali, Gujarati, regional names)
  /// follow panchang-core 11.0.0: derived from Amānta lunar-month starts
  /// (Chaitradi / Kartika), not the civil April Gregorian approximation.
  Map<String, dynamic> getCalendarPeriodWindowsRange({
    required int fromYear,
    required int fromMonth,
    required int toYear,
    required int toMonth,
  }) {
    final start = DateTime(fromYear, fromMonth, 1);
    final end = DateTime(toYear, toMonth + 1, 0); // end of month
    final startJd = _toJd(start);
    final endJd = _toJd(end.add(const Duration(days: 1)));

    final amantaWindows = hinduMonthService.buildLunarMonthPeriodWindows(
        startJd, endJd, 0, 'Month_Amanta');
    final purnimantaWindows = hinduMonthService.buildLunarMonthPeriodWindows(
        startJd, endJd, 180, 'Month_Purnimanta');

    final base = <String, dynamic>{
      'ayana_windows':
          _formatWindows(solarWindows.buildAyanaWindows(startJd, endJd)),
      'ritu_windows':
          _formatWindows(solarWindows.buildRituWindows(startJd, endJd)),
      'amanta_month_windows': _formatWindows(amantaWindows),
      'purnimanta_month_windows': _formatWindows(purnimantaWindows),
    };

    // Amānta-based era years / Saṃvatsara names (11.0.0 parity).
    final vikramWindows = _buildChaitradiVikramSamvatWindows(amantaWindows);
    final sakaWindows = _buildSakaSamvatWindows(amantaWindows);
    final kaliWindows = _buildKaliSamvatWindows(amantaWindows);
    final gujaratiYearWindows = _buildGujaratiSamvatWindows(amantaWindows);
    final southNameWindows =
        _buildSamvatsaraNameWindows(amantaWindows, north: false);
    final northNameWindows =
        _buildSamvatsaraNameWindows(amantaWindows, north: true);
    final gujaratiNameWindows =
        _buildGujaratiSamvatsaraWindows(gujaratiYearWindows);

    base['vikram_samvat_windows'] = _formatWindows(vikramWindows);
    base['saka_samvat_windows'] = _formatWindows(sakaWindows);
    base['kali_samvat_windows'] = _formatWindows(kaliWindows);
    base['gujarati_samvat_windows'] = _formatWindows(gujaratiYearWindows);
    base['samvatsara_windows'] = _formatWindows(southNameWindows);
    base['samvatsara_south_windows'] = _formatWindows(southNameWindows);
    base['samvatsara_north_windows'] = _formatWindows(northNameWindows);
    base['samvatsara_gujarati_windows'] = _formatWindows(gujaratiNameWindows);

    // Bārhaspatya classical continuous approx (~21 Apr); multi-model projectors
    // live in panchang-core PHP.
    final brihaspati = civilWindows.buildCivilCalendarWindows(
      start,
      end.add(const Duration(days: 1)),
      CivilCalendarService.getSamvatsaraBrihaspati,
    );
    base['samvatsara_brihaspati_windows'] = _formatWindows(brihaspati);

    return base;
  }

  /// Chaitradi Vikram for one Amānta month window (start_jd + index).
  int _resolveChaitradiVikramFromAmantaWindow(Map<String, dynamic> window) {
    final startJd = (window['start_jd'] as num).toDouble();
    final index = (window['index'] as num?)?.toInt() ?? 0;
    final startLocal = jme.jdToUtcDateTime(startJd).toLocal();
    return CivilCalendarService.resolveChaitradiVikramSamvat(startLocal, index);
  }

  List<Map<String, dynamic>> _mergeAdjacentPeriodWindows(
    List<Map<String, dynamic>> windows,
  ) {
    if (windows.isEmpty) return windows;
    final merged = <Map<String, dynamic>>[
      Map<String, dynamic>.from(windows.first)
    ];
    for (var i = 1; i < windows.length; i++) {
      final prev = merged.last;
      final cur = windows[i];
      if (prev['value'] == cur['value']) {
        prev['end_jd'] = cur['end_jd'];
        if (cur.containsKey('end_iso')) {
          prev['end_iso'] = cur['end_iso'];
        }
      } else {
        merged.add(Map<String, dynamic>.from(cur));
      }
    }
    return merged;
  }

  List<Map<String, dynamic>> _buildChaitradiVikramSamvatWindows(
    List<Map<String, dynamic>> amantaWindows,
  ) {
    final windows = amantaWindows.map((window) {
      final vikram = _resolveChaitradiVikramFromAmantaWindow(window);
      final name = CivilCalendarService.getSamvatsaraNorth(vikram);
      return {
        'name': name,
        'value': vikram,
        'year': vikram,
        'era_year': vikram,
        'start_jd': window['start_jd'],
        'end_jd': window['end_jd'],
        'index': window['index'],
      };
    }).toList();
    return _mergeAdjacentPeriodWindows(windows);
  }

  List<Map<String, dynamic>> _buildSakaSamvatWindows(
    List<Map<String, dynamic>> amantaWindows,
  ) {
    final windows = amantaWindows.map((window) {
      final vikram = _resolveChaitradiVikramFromAmantaWindow(window);
      final saka = vikram - 135;
      final name = CivilCalendarService.getSamvatsaraSouth(vikram);
      return {
        'name': name,
        'value': saka,
        'year': saka,
        'era_year': saka,
        'start_jd': window['start_jd'],
        'end_jd': window['end_jd'],
        'index': window['index'],
      };
    }).toList();
    return _mergeAdjacentPeriodWindows(windows);
  }

  List<Map<String, dynamic>> _buildKaliSamvatWindows(
    List<Map<String, dynamic>> amantaWindows,
  ) {
    final windows = amantaWindows.map((window) {
      final vikram = _resolveChaitradiVikramFromAmantaWindow(window);
      final kali = CivilCalendarService.getKaliSamvat(vikram);
      return {
        'name': kali.toString(),
        'value': kali,
        'year': kali,
        'era_year': kali,
        'start_jd': window['start_jd'],
        'end_jd': window['end_jd'],
        'index': window['index'],
      };
    }).toList();
    return _mergeAdjacentPeriodWindows(windows);
  }

  List<Map<String, dynamic>> _buildGujaratiSamvatWindows(
    List<Map<String, dynamic>> amantaWindows,
  ) {
    final windows = amantaWindows.map((window) {
      final vikram = _resolveChaitradiVikramFromAmantaWindow(window);
      final index = (window['index'] as num?)?.toInt() ?? 0;
      final gujarati = CivilCalendarService.getGujaratiSamvat(vikram, index);
      return {
        'name': gujarati.toString(),
        'value': gujarati,
        'year': gujarati,
        'era_year': gujarati,
        'start_jd': window['start_jd'],
        'end_jd': window['end_jd'],
        'index': index,
      };
    }).toList();
    return _mergeAdjacentPeriodWindows(windows);
  }

  List<Map<String, dynamic>> _buildSamvatsaraNameWindows(
    List<Map<String, dynamic>> amantaWindows, {
    required bool north,
  }) {
    final windows = amantaWindows.map((window) {
      final vikram = _resolveChaitradiVikramFromAmantaWindow(window);
      final name = north
          ? CivilCalendarService.getSamvatsaraNorth(vikram)
          : CivilCalendarService.getSamvatsaraSouth(vikram);
      final eraYear = north ? vikram : vikram - 135;
      return {
        'name': name,
        'value': name,
        'year': eraYear,
        'era_year': eraYear,
        'start_jd': window['start_jd'],
        'end_jd': window['end_jd'],
        'index': window['index'],
      };
    }).toList();
    return _mergeAdjacentPeriodWindows(windows);
  }

  List<Map<String, dynamic>> _buildGujaratiSamvatsaraWindows(
    List<Map<String, dynamic>> gujaratiYearWindows,
  ) {
    final windows = gujaratiYearWindows.map((window) {
      final year = window['value'] as int;
      final name = CivilCalendarService.getSamvatsaraGujarati(year);
      return {
        'name': name,
        'value': name,
        'year': year,
        'era_year': year,
        'start_jd': window['start_jd'],
        'end_jd': window['end_jd'],
        if (window.containsKey('index')) 'index': window['index'],
      };
    }).toList();
    return _mergeAdjacentPeriodWindows(windows);
  }

  /// 5. Eclipses (The fifth API)
  final Map<String, (List<Map<String, dynamic>>, List<Map<String, dynamic>>)>
      _eclipseSearches = {};

  Map<String, dynamic> getEclipses({
    required int startYear,
    required int endYear,
    required double latitude,
    required double longitude,
    String timezone = 'Asia/Kolkata',
    int? fromYear,
    int? fromMonth,
    int? toYear,
    int? toMonth,
  }) {
    // The searches are pure in their inputs; repeat requests (today's
    // card, the eclipse list) reuse them.
    final (solarEvents, lunarEvents) = _eclipseSearches.putIfAbsent(
      '$startYear|$endYear|$latitude|$longitude|$timezone',
      () => (
        eclipseService.findSolarEclipses(
          startYear,
          endYear,
          latitude: latitude,
          longitude: longitude,
          timezone: timezone,
        ),
        eclipseService.findLunarEclipses(
          startYear,
          endYear,
          latitude: latitude,
          longitude: longitude,
          timezone: timezone,
        ),
      ),
    );

    final allEvents = [...solarEvents, ...lunarEvents]..sort(
        (a, b) => (a['jd'] as double).compareTo(b['jd'] as double),
      );

    final rangeStart = (fromYear != null && fromMonth != null)
        ? DateTime(fromYear, fromMonth, 1)
        : null;
    final rangeEndExclusive = (toYear != null && toMonth != null)
        ? DateTime(toYear, toMonth + 1, 1)
        : null;

    final result = <String, dynamic>{};

    for (final event in allEvents) {
      final visibility = event['visibility'] as Map<String, dynamic>?;
      if (visibility == null || visibility['visible'] != true) {
        continue;
      }

      // Engine dates are ISO (yyyy-MM-dd); this API keys on dd/MM/yyyy.
      final eventDateIso = event['date'] as String?;
      if (eventDateIso == null) {
        continue;
      }

      final eventDate = DateTime.parse(eventDateIso);
      if (rangeStart != null && eventDate.isBefore(rangeStart)) {
        continue;
      }
      if (rangeEndExclusive != null && !eventDate.isBefore(rangeEndExclusive)) {
        continue;
      }

      final window = visibility['window'] as Map<String, dynamic>?;
      if (window == null ||
          window['start_jd'] == null ||
          window['end_jd'] == null ||
          window['start'] == null ||
          window['end'] == null) {
        continue;
      }

      final durationSeconds =
          ((window['end_jd'] as num) - (window['start_jd'] as num)) * 86400.0;
      final sutak = event['sutak'] as Map<String, dynamic>? ?? const {};
      final contacts = event['contacts'] as Map<String, dynamic>? ?? const {};
      final isLunar = event['type'] == 'Lunar';
      final sparshaContact = isLunar
          ? contacts['partial_begin_jd'] as Map<String, dynamic>?
          : contacts['first_contact_jd'] as Map<String, dynamic>?;
      final madhyaContact = contacts['maximum_jd'] as Map<String, dynamic>?;
      final mokshaContact = isLunar
          ? contacts['partial_end_jd'] as Map<String, dynamic>?
          : contacts['fourth_contact_jd'] as Map<String, dynamic>?;
      final ritualBoundary =
          event['ritual_boundary'] as Map<String, dynamic>? ?? const {};
      final postEclipseRitual =
          event['post_eclipse_ritual'] as Map<String, dynamic>? ?? const {};
      final literalVisibility =
          event['literally_visible'] as Map<String, dynamic>? ?? const {};
      final horizonEvents =
          event['horizon_events'] as Map<String, dynamic>? ?? const {};
      final punyaKaal =
          event['punya_kaal'] as Map<String, dynamic>? ?? const {};
      final ritualPayload =
          event['ritual'] as Map<String, dynamic>? ?? const {};
      final resolvedRitualSparsha = ritualPayload['sparsha'] ??
          {
            'jd': sparshaContact?['jd'] ?? window['start_jd'],
            'time': sparshaContact?['time'] ?? window['start'],
            'meaning_key': 'ritual_sparsha',
          };
      final resolvedRitualMadhya = ritualPayload['madhya'] ??
          {
            'jd': madhyaContact?['jd'],
            'time': madhyaContact?['time'],
            'meaning_key': 'ritual_madhya',
          };
      final resolvedRitualMoksha = ritualPayload['moksha'] ??
          {
            'jd': mokshaContact?['jd'] ?? window['end_jd'],
            'time': mokshaContact?['time'] ?? window['end'],
            'meaning_key': 'ritual_moksha',
          };
      final ritualStartJd = (resolvedRitualSparsha['jd'] as num?)?.toDouble();
      final ritualEndJd = (resolvedRitualMoksha['jd'] as num?)?.toDouble();
      final ritualDurationSeconds = ritualStartJd != null && ritualEndJd != null
          ? math.max(0, (ritualEndJd - ritualStartJd) * 86400.0).toDouble()
          : null;

      final isoParts = eventDateIso.split('-');
      result['${isoParts[2]}/${isoParts[1]}/${isoParts[0]}'] = {
        'type': event['type'],
        'eclipse_type': event['eclipse_type'],
        'global_eclipse_type': event['global_eclipse_type'],
        'local_eclipse_type': event['local_eclipse_type'],
        'durations': _formatDuration(durationSeconds),
        'visibility_window': {
          'start_jd': window['start_jd'],
          'start': window['start'],
          'end_jd': window['end_jd'],
          'end': window['end'],
        },
        'ritual': {
          'applicable':
              ritualPayload['applicable'] ?? sutak['applicable'] == true,
          'duration_seconds': ritualDurationSeconds,
          'duration': ritualDurationSeconds != null
              ? _formatDuration(ritualDurationSeconds)
              : null,
          'duration_basis': 'sparsha_to_moksha',
          'sparsha': resolvedRitualSparsha,
          'madhya': resolvedRitualMadhya,
          'moksha': resolvedRitualMoksha,
          'sutak': ritualPayload['sutak'] ??
              {
                'start_jd': sutak['start_jd'],
                'start': sutak['start'],
                'end_jd': sutak['end_jd'],
                'end': sutak['end'],
                'prahars_before': sutak['standard_prahars_before'],
                'meaning_key': 'ritual_standard_sutak',
                'end_scope_key': sutak['end_scope_key'],
                'end_scope': sutak['end_scope'],
              },
          'relaxed_sutak': ritualPayload['relaxed_sutak'] ??
              {
                'start_jd': sutak['relaxed_start_jd'],
                'start': sutak['relaxed_start'],
                'end_jd': sutak['relaxed_end_jd'],
                'end': sutak['relaxed_end'],
                'prahars_before': sutak['relaxed_prahars_before'] ?? 1,
                'meaning_key': 'ritual_relaxed_sutak',
              },
        },
        'literally_visible': literalVisibility.isNotEmpty
            ? literalVisibility
            : {
                'in_sky': visibility['visible'] == true,
                'above_local_horizon': visibility['visible'] == true,
                'potentially_visible_to_unaided_eye':
                    visibility['visible'] == true,
                'meaning_key': 'literally_visible_geometric_above_horizon',
                'meaning':
                    'Local eclipse phase while the body is geometrically above the local horizon.',
                'window': {
                  'start_jd': window['start_jd'],
                  'start': window['start'],
                  'end_jd': window['end_jd'],
                  'end': window['end'],
                },
                'duration_seconds': durationSeconds,
              },
        'horizon_events': horizonEvents.isNotEmpty
            ? horizonEvents
            : {
                'has_rise_or_set_through_eclipse':
                    ritualBoundary['grast_uday'] == true ||
                        ritualBoundary['grast_ast'] == true,
                'grast_uday': ritualBoundary['grast_uday'],
                'grast_ast': ritualBoundary['grast_ast'],
                'eclipse_kind': event['type'],
                'moonrise': ritualBoundary['moonrise'],
                'moonset': ritualBoundary['moonset'],
                'sunrise': ritualBoundary['sunrise'],
                'sunset': ritualBoundary['sunset'],
                'events': const <Map<String, dynamic>>[],
              },
        'punya_kaal': punyaKaal.isNotEmpty
            ? punyaKaal
            : {
                'applicable': visibility['visible'] == true,
                'start_jd': window['start_jd'],
                'end_jd': window['end_jd'],
                'start': window['start'],
                'end': window['end'],
                'rule_key': 'punya_while_locally_visible',
                'note':
                    'Punya kaal lasts while the eclipse is locally visible.',
              },
        'sutak': {
          'applicable': sutak['applicable'],
          'start_jd': sutak['start_jd'],
          'start': sutak['start'],
          'end_jd': sutak['end_jd'],
          'end': sutak['end'],
          'relaxed_start_jd': sutak['relaxed_start_jd'],
          'relaxed_start': sutak['relaxed_start'],
          'relaxed_end_jd': sutak['relaxed_end_jd'],
          'relaxed_end': sutak['relaxed_end'],
          'duration_hours': sutak['duration_hours'],
          'reason': sutak['reason'],
          'reason_key': sutak['reason_key'],
        },
        'ritual_boundary': {
          'type': ritualBoundary['type'],
          'scriptural_instructions': ritualBoundary['scriptural_instructions'],
          'grast_uday': ritualBoundary['grast_uday'],
          'grast_ast': ritualBoundary['grast_ast'],
          'is_chudamani_yoga': ritualBoundary['is_chudamani_yoga'],
          'visible_start': ritualBoundary['visible_start'],
          'visible_end': ritualBoundary['visible_end'],
          'sunrise': ritualBoundary['sunrise'],
          'sunset': ritualBoundary['sunset'],
          'moonrise': ritualBoundary['moonrise'],
          'moonset': ritualBoundary['moonset'],
          'rule': ritualBoundary['rule'],
        },
        'post_eclipse_ritual': {
          'applicable': postEclipseRitual['applicable'],
          'snana_required': postEclipseRitual['snana_required'],
          'fresh_food_after_eclipse':
              postEclipseRitual['fresh_food_after_eclipse'],
          'boundary_type': postEclipseRitual['boundary_type'],
          'local_visible_end_jd': postEclipseRitual['local_visible_end_jd'],
          'local_visible_end': postEclipseRitual['local_visible_end'],
          'astronomical_moksha_jd': postEclipseRitual['astronomical_moksha_jd'],
          'astronomical_moksha': postEclipseRitual['astronomical_moksha'],
          'snana_homa_after_jd': postEclipseRitual['snana_homa_after_jd'],
          'snana_homa_after': postEclipseRitual['snana_homa_after'] ??
              postEclipseRitual['starts_after'],
          'food_allowed_after_jd': postEclipseRitual['food_allowed_after_jd'],
          'food_allowed_after': postEclipseRitual['food_allowed_after'] ??
              postEclipseRitual['starts_after'],
          'food_allowed_after_key': postEclipseRitual['food_allowed_after_key'],
          'ritual_completion_requirement_key':
              postEclipseRitual['ritual_completion_requirement_key'],
          'ritual_completion_requirement':
              postEclipseRitual['ritual_completion_requirement'],
          'starts_after': postEclipseRitual['starts_after'] ??
              postEclipseRitual['snana_homa_after'],
        },
      };
    }

    return result;
  }

  String _formatDuration(double seconds) {
    final hours = seconds ~/ 3600;
    final remainingAfterHours = seconds - (hours * 3600);
    final minutes = remainingAfterHours ~/ 60;
    final remainingSeconds = remainingAfterHours - (minutes * 60);
    final secondsString = remainingSeconds
        .toStringAsFixed(12)
        .replaceFirst(RegExp(r'\.?0+$'), '');

    return '${hours}h ${minutes}m ${secondsString.isEmpty ? '0' : secondsString}s';
  }

  String _ddMmYyyyToIso(String date) {
    final parts = date.split('/');
    if (parts.length != 3) {
      return date;
    }

    return '${parts[2].padLeft(4, '0')}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
  }

  double _toJd(DateTime t) => julianDayUt(jme, t);
  double _toJdStartOfDay(DateTime t) {
    final localStart = DateTime(t.year, t.month, t.day);
    return _toJd(localStart);
  }

  List<Map<String, dynamic>> _consolidateAdjacentFestivalsByWinningScore(
      List<Map<String, dynamic>> items) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final entry in items) {
      final name = (entry['original_name'] ?? entry['name']) as String;
      grouped.putIfAbsent(name, () => []).add(entry);
    }

    final remove = <Map<String, dynamic>>{};
    for (final group in grouped.values) {
      group
          .sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

      final clusters = <List<Map<String, dynamic>>>[];
      var current = <Map<String, dynamic>>[];
      DateTime? previousDate;

      for (final item in group) {
        final date = DateTime.parse(item['date'] as String);
        if (previousDate == null || date.difference(previousDate).inDays <= 1) {
          current.add(item);
        } else {
          clusters.add(current);
          current = [item];
        }
        previousDate = date;
      }
      clusters.add(current);

      for (final cluster in clusters) {
        if (cluster.length <= 1) {
          continue;
        }

        Map<String, dynamic>? best;
        for (final candidate in cluster) {
          final decision = candidate['decision'] as Map<String, dynamic>?;
          final decisionMeta =
              (decision?['decision'] as Map<String, dynamic>?) ?? decision;
          final score = (decisionMeta?['winning_score'] as int?) ?? -1;
          final reason = (decisionMeta?['winning_reason'] as String?) ?? '';
          final reasonKey =
              (decisionMeta?['winning_reason_key'] as String?) ?? reason;
          final date = candidate['date'] as String;
          final vriddhiPreference =
              (decisionMeta?['vriddhi_preference'] as String?) ?? '';
          final preferFirstKarmakala =
              decisionMeta?['prefer_first_karmakala'] == true;

          if (score < 0) {
            continue;
          }

          if (best == null ||
              _isStrongerFestivalDecision(score, reason, reasonKey, date,
                  vriddhiPreference, preferFirstKarmakala, best)) {
            best = {
              'item': candidate,
              'score': score,
              'reason': reason,
              'reason_key': reasonKey,
              'date': date,
              'vriddhi_preference': vriddhiPreference,
              'prefer_first_karmakala': preferFirstKarmakala,
            };
          }
        }

        final bestItem =
            best == null ? cluster.first : best['item'] as Map<String, dynamic>;
        for (final candidate in cluster) {
          if (candidate != bestItem) {
            remove.add(candidate);
          }
        }
      }
    }

    if (remove.isEmpty) {
      return items;
    }

    return items.where((item) => !remove.contains(item)).toList();
  }

  bool _isStrongerFestivalDecision(
      int score,
      String reason,
      String reasonKey,
      String date,
      String vriddhiPreference,
      bool preferFirstKarmakala,
      Map<String, dynamic> best) {
    final bestScore = best['score'] as int;
    final bestReason = best['reason'] as String;
    final bestReasonKey = best['reason_key'] as String;
    final bestDate = best['date'] as String;
    final bestVriddhiPreference = best['vriddhi_preference'] as String;
    final bestPreferFirstKarmakala =
        best['prefer_first_karmakala'] as bool? ?? false;

    // Bahukala-purva / prefer_first keeps earlier civil day.
    if (preferFirstKarmakala || bestPreferFirstKarmakala) {
      return date.compareTo(bestDate) < 0;
    }

    // Sankashti / Vinayaki: same Chaturthi often resolves twice at equal score.
    // Keep the earlier observance (PHP isStrongerFestivalDecision).
    bool isPurvaChaturthiFamily(String r) =>
        r.startsWith('sankashti_') || r.startsWith('vinayaki_');
    if (isPurvaChaturthiFamily(reasonKey) &&
        isPurvaChaturthiFamily(bestReasonKey)) {
      return date.compareTo(bestDate) < 0;
    }

    bool isChandraDarshanaReason(String r) => r.startsWith('chandra_darshana_');
    if (isChandraDarshanaReason(reasonKey) &&
        isChandraDarshanaReason(bestReasonKey)) {
      return date.compareTo(bestDate) < 0;
    }

    if (reasonKey == 'same_day_linked_parent_festival' &&
        bestReasonKey == 'same_day_linked_parent_festival') {
      return date.compareTo(bestDate) < 0;
    }

    int reasonRank(String r) {
      switch (r) {
        case 'target_at_karmakala':
          return 2;
        case 'target_during_observance':
          return 1;
        default:
          return 0;
      }
    }

    final sameScore = score == bestScore;
    final sameReason = reasonRank(reason) == reasonRank(bestReason);
    final sameVriddhiPreference = vriddhiPreference.isNotEmpty &&
        vriddhiPreference == bestVriddhiPreference;

    if (sameScore && sameReason && sameVriddhiPreference) {
      if (vriddhiPreference == 'first') {
        return date.compareTo(bestDate) < 0;
      }
      if (vriddhiPreference == 'last') {
        return date.compareTo(bestDate) > 0;
      }
    }

    return score > bestScore ||
        (score == bestScore && reasonRank(reason) > reasonRank(bestReason)) ||
        (score == bestScore &&
            reasonRank(reason) == reasonRank(bestReason) &&
            vriddhiPreference.isEmpty &&
            date.compareTo(bestDate) < 0);
  }

  bool _previousDayHasStrongerParentResolution(String parentName,
      DateTime candidateDate, Map<String, Map<String, dynamic>> snapshots) {
    final parentRules = _expandFestivalRules()[parentName];
    if (parentRules == null) return false;
    final isClassical = _usesClassicalResolver(parentRules);
    final isNakshatra = parentRules['nakshatra_only'] == true;
    if (!isClassical && !isNakshatra) return false;

    final candidateDateStr = candidateDate.toIso8601String().split('T').first;
    final tomorrowStr = candidateDate
        .add(const Duration(days: 1))
        .toIso8601String()
        .split('T')
        .first;
    final previousDate = candidateDate.subtract(const Duration(days: 1));
    final previousDateStr = previousDate.toIso8601String().split('T').first;

    final parentSnapshot = snapshots[candidateDateStr];
    final parentTomorrow = snapshots[tomorrowStr];
    final parentYesterday = snapshots[previousDateStr];
    if (parentSnapshot == null ||
        parentTomorrow == null ||
        parentYesterday == null) {
      return false;
    }

    final resolved = isClassical
        ? ruleEngine.resolveMajorFestival(
            parentName,
            parentRules,
            candidateDate,
            parentSnapshot,
            parentTomorrow,
            (lookupDate) =>
                snapshots[lookupDate.toIso8601String().split('T').first] ??
                const <String, dynamic>{})
        : ruleEngine.resolveNakshatraBasedFestival(parentName, parentRules,
            candidateDate, parentSnapshot, parentTomorrow);
    final previous = isClassical
        ? ruleEngine.resolveMajorFestival(
            parentName,
            parentRules,
            previousDate,
            parentYesterday,
            parentSnapshot,
            (lookupDate) =>
                snapshots[lookupDate.toIso8601String().split('T').first] ??
                const <String, dynamic>{})
        : ruleEngine.resolveNakshatraBasedFestival(parentName, parentRules,
            previousDate, parentYesterday, parentSnapshot);

    if (previous == null ||
        previous['observance_date']?.toString() != previousDateStr) {
      return false;
    }

    final currentDecision =
        (resolved?['decision'] as Map<String, dynamic>?) ?? const {};
    final previousDecision =
        (previous['decision'] as Map<String, dynamic>?) ?? const {};
    final currentReason = (currentDecision['winning_reason_key'] ??
                currentDecision['winning_reason'])
            ?.toString() ??
        '';
    final previousReason = (previousDecision['winning_reason_key'] ??
                previousDecision['winning_reason'])
            ?.toString() ??
        '';
    final currentScore =
        (currentDecision['winning_score'] as num?)?.toInt() ?? -1;
    final previousScore =
        (previousDecision['winning_score'] as num?)?.toInt() ?? -1;

    if (previousScore > currentScore && previousScore >= 0) {
      return true;
    }

    return (currentReason == 'target_at_sunrise' ||
            currentReason == 'target tithi at sunrise') &&
        (previousReason == 'target_at_karmakala' ||
            previousReason == 'target tithi at karmakala' ||
            previousReason == 'target_covers_full_karmakala');
  }

  bool _isWeakRelativeDayChild(
      Map<String, dynamic> item, Map<String, Map<String, dynamic>> snapshots) {
    final resolution = item['resolution'] as Map<String, dynamic>? ??
        item['decision'] as Map<String, dynamic>? ??
        const {};
    final decision =
        resolution['decision'] as Map<String, dynamic>? ?? resolution;
    final parent = decision['parent_festival']?.toString() ?? '';
    final parentObservanceDate =
        decision['parent_observance_date']?.toString() ?? '';
    if (parent.isEmpty || parentObservanceDate.isEmpty) {
      return false;
    }
    final parentDate = DateTime.tryParse(parentObservanceDate);
    return parentDate != null &&
        _previousDayHasStrongerParentResolution(parent, parentDate, snapshots);
  }

  Map<String, dynamic> _withFestivalTimingWindow(
      Map<String, dynamic> festival) {
    final decision = festival['rules_applied'] as Map<String, dynamic>? ?? {};
    final startJd = decision['moon_visibility_start_jd'] as double?;
    final endJd = decision['moon_visibility_end_jd'] as double?;

    if (startJd == null || endJd == null || endJd <= startJd) {
      return festival;
    }

    final startIso = OutputFormatter.formatJdIso(jme, startJd);
    final endIso = OutputFormatter.formatJdIso(jme, endJd);
    final startTime = OutputFormatter.formatJdTime(jme, startJd);
    final endTime = OutputFormatter.formatJdTime(jme, endJd);

    final seconds = math.max(0, ((endJd - startJd) * 86400).toInt());
    final minutes = (seconds / 60).round();
    final h = minutes ~/ 60;
    final m = minutes % 60;
    final durationStr = h > 0 ? '${h}h ${m}m' : '${m}m';

    final window = {
      'type': 'moon_visibility',
      'type_name': 'Chandra Darshana',
      'display': '$startTime to $endTime',
      'start': startTime,
      'end': endTime,
      'start_iso': startIso,
      'end_iso': endIso,
      'start_jd': startJd,
      'end_jd': endJd,
      'duration_seconds': seconds,
      'duration_minutes': minutes,
      'duration_min': durationStr,
    };

    return {
      ...festival,
      'visibility_window': window,
      'observance_window': window,
    };
  }

  // Mirror PanchangService::YEARLY_SINGLE_OBSERVANCE_FESTIVALS (PHP).
  static const Set<String> _yearlySingleObservanceFestivals = {
    'Ganga Dussehra',
    'Samaveda Upakarma',
    'Yashoda Jayanti',
    'Shabari Jayanti',
    'Janaki Jayanti',
  };

  // Sibling windows (days before/after an observance) where the other candidate
  // of a once-a-year festival can fall when an Adhika month repeats its tithi.
  static const List<int> _singleObservanceSiblingOffsets = [24, 33];

  /// A partial-range resolve cannot see the other candidate of a once-a-year
  /// festival, so resolve just that festival in the sibling windows and keep
  /// only the yearly winner, matching the full-year calendar.
  List<Map<String, dynamic>> _withoutYearlySingleObservanceLosers(
    List<Map<String, dynamic>> items,
    DateTime startReq,
    DateTime endReq,
    double lat,
    double lon, {
    required bool isVratOnly,
    required String calendarType,
  }) {
    final startStr = startReq.toIso8601String().split('T').first;
    final endStr = endReq.toIso8601String().split('T').first;
    final inRange = items.where((item) {
      final date = item['date'] as String;
      return date.compareTo(startStr) >= 0 && date.compareTo(endStr) <= 0;
    });
    final targets = <Map<String, dynamic>>[];
    for (final item in inRange) {
      final name = (item['original_name'] ?? item['name']) as String;
      if (_yearlySingleObservanceFestivals.contains(name)) {
        targets.add(item);
      }
    }
    if (targets.isEmpty) {
      return items;
    }

    final siblings = <Map<String, dynamic>>[];
    for (final target in targets) {
      final name = (target['original_name'] ?? target['name']) as String;
      final date = DateTime.parse(target['date'] as String);
      final near = _singleObservanceSiblingOffsets.first;
      final far = _singleObservanceSiblingOffsets.last;
      for (final window in [
        (
          date.subtract(Duration(days: far)),
          date.subtract(Duration(days: near))
        ),
        (date.add(Duration(days: near)), date.add(Duration(days: far))),
      ]) {
        final resolved = _resolveYearlyRules(window.$1.year, lat, lon,
            isVratOnly: isVratOnly,
            calendarType: calendarType,
            rangeStart: window.$1,
            rangeEnd: window.$2,
            onlyNames: {name});
        siblings.addAll(
            (resolved['items'] as List).cast<Map<String, dynamic>>().where(
                  (item) =>
                      (item['original_name'] ?? item['name']) == name &&
                      item['date'].toString().substring(0, 4) ==
                          target['date'].toString().substring(0, 4),
                ));
      }
    }
    if (siblings.isEmpty) {
      return items;
    }

    final survivors =
        _consolidateYearlySingleObservanceFestivals([...items, ...siblings])
            .toSet();
    return items.where(survivors.contains).toList();
  }

  List<Map<String, dynamic>> _consolidateYearlySingleObservanceFestivals(
      List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return items;
    }

    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final entry in items) {
      final name = (entry['original_name'] ?? entry['name']) as String;
      if (!_yearlySingleObservanceFestivals.contains(name)) {
        continue;
      }

      final yearStr = entry['date'].toString().substring(0, 4);
      final groupKey = '$name|$yearStr';
      grouped.putIfAbsent(groupKey, () => []).add(entry);
    }

    final remove = <Map<String, dynamic>>{};
    for (final group in grouped.values) {
      if (group.length <= 1) {
        continue;
      }

      Map<String, dynamic>? best;
      for (final candidate in group) {
        final decision = candidate['decision'] as Map<String, dynamic>?;
        final decisionMeta =
            (decision?['decision'] as Map<String, dynamic>?) ?? decision;
        final score = (decisionMeta?['winning_score'] as int?) ?? -1;
        final reason = (decisionMeta?['winning_reason'] as String?) ?? '';
        final date = candidate['date'] as String;

        int reasonRank(String r) {
          switch (r) {
            case 'target_at_karmakala':
              return 2;
            case 'target_during_observance':
              return 1;
            default:
              return 0;
          }
        }

        final rank = reasonRank(reason);

        if (best == null ||
            score > (best['score'] as int) ||
            (score == best['score'] && rank > (best['reason_rank'] as int)) ||
            (score == best['score'] &&
                rank == best['reason_rank'] &&
                date.compareTo(best['date'] as String) < 0)) {
          best = {
            'item': candidate,
            'score': score,
            'reason_rank': rank,
            'date': date,
          };
        }
      }

      if (best == null) {
        continue;
      }

      final bestItem = best['item'] as Map<String, dynamic>;
      for (final candidate in group) {
        if (candidate != bestItem) {
          remove.add(candidate);
        }
      }
    }

    if (remove.isEmpty) {
      return items;
    }

    return items.where((item) => !remove.contains(item)).toList();
  }

  /// Deduplicate festivals on the same date — port of PHP FestivalService::dedupeAliasFestivals.
  /// Uses name_key identity, fasting separation, and canonical preference.
  List<Map<String, dynamic>> _deduplicateByAliasPerDate(
      List<Map<String, dynamic>> items) {
    if (items.isEmpty) return items;

    // Group by date preserving list order for index-based decisions.
    final byDate = <String, List<Map<String, dynamic>>>{};
    for (final item in items) {
      final date = item['date'] as String? ?? '';
      byDate.putIfAbsent(date, () => []).add(item);
    }

    final keep = <Map<String, dynamic>>[];

    for (final dayItems in byDate.values) {
      if (dayItems.length <= 1) {
        keep.addAll(dayItems);
        continue;
      }

      final keysToRemove = <int>{};
      for (var index = 0; index < dayItems.length; index++) {
        final fest = dayItems[index];
        final name = fest['name']?.toString() ?? '';
        final key = fest['name_key']?.toString() ?? name;
        final aliases =
            (fest['aliases'] as List?)?.map((e) => e.toString()).toList() ??
                const <String>[];
        final fasting = fest['fasting'] == true;

        for (var otherIndex = 0; otherIndex < dayItems.length; otherIndex++) {
          if (index == otherIndex) continue;
          final other = dayItems[otherIndex];
          final otherName = other['name']?.toString() ?? '';
          final otherKey = other['name_key']?.toString() ?? otherName;
          final otherAliases =
              (other['aliases'] as List?)?.map((e) => e.toString()).toList() ??
                  const <String>[];
          final otherFasting = other['fasting'] == true;

          // Never collapse festival vs vrat.
          if (fasting != otherFasting) continue;

          // Same canonical identity twice → drop later payload.
          if (key.isNotEmpty && key == otherKey) {
            if (index > otherIndex) keysToRemove.add(index);
            continue;
          }

          final aliasHit = aliases.contains(otherName) ||
              aliases.contains(otherKey) ||
              otherAliases.contains(name) ||
              otherAliases.contains(key);
          if (!aliasHit) continue;

          // Prefer month-named Sankashti over generic family root.
          if (key == 'Sankashti Chaturthi' &&
              otherKey.contains('Sankashti') &&
              otherKey != key) {
            keysToRemove.add(index);
            continue;
          }
          if (otherKey == 'Sankashti Chaturthi' &&
              key.contains('Sankashti') &&
              key != otherKey) {
            keysToRemove.add(otherIndex);
            continue;
          }

          final selfIsCanonical =
              key == name || (key.isNotEmpty && !otherAliases.contains(key));
          final otherIsCanonical = otherKey == otherName ||
              (otherKey.isNotEmpty && !aliases.contains(otherKey));

          if (selfIsCanonical && !otherIsCanonical) {
            keysToRemove.add(otherIndex);
          } else if (!selfIsCanonical && otherIsCanonical) {
            keysToRemove.add(index);
          } else if (aliases.length < otherAliases.length) {
            keysToRemove.add(otherIndex);
          } else if (otherAliases.length < aliases.length) {
            keysToRemove.add(index);
          } else if (index > otherIndex) {
            keysToRemove.add(index);
          }
        }
      }

      var merged = <Map<String, dynamic>>[];
      for (var i = 0; i < dayItems.length; i++) {
        if (!keysToRemove.contains(i)) merged.add(dayItems[i]);
      }

      final hasVinayaka = merged.any((f) =>
          (f['name_key'] ?? f['name'])?.toString() == 'Vinayaka Chaturthi');
      if (hasVinayaka) {
        merged = merged
            .where((f) =>
                (f['name_key'] ?? f['name'])?.toString() !=
                'Vinayaki Chaturthi')
            .toList();
      }
      keep.addAll(merged);
    }

    // Preserve original relative order of surviving items.
    final keepSet = keep.toSet();
    return items.where(keepSet.contains).toList();
  }

  /// Engine-backed resolvers (generic classical + named special decision tables).
  static bool _usesClassicalResolver(Map<String, dynamic> rules) {
    final resolver = rules['resolver']?.toString() ?? '';
    return resolver == 'classical' || resolver == 'phuldolotsava';
  }

  /// EN display labels aligned with panchang-core Localization Festival map.
  static String _localizedFestivalName(String name) {
    const labels = <String, String>{
      'Kachchhi Halari Ashadhi Varsharambh':
          'Kachchhi & Halari Ashadhi New Year',
      'Bhagavat Saptah Prarambh': 'Bhagavat Saptah Begins',
      'Bhagavat Saptah Samapt': 'Bhagavat Saptah Ends',
    };
    return labels[name] ?? name;
  }

  static bool _isAmavasyaNamedObservance(String name) {
    if (name == 'Amavasya' ||
        name == 'Darsha Amavasya' ||
        name == 'Adhika Darsha Amavasya') {
      return true;
    }
    return name.endsWith('Amavasya') ||
        name.endsWith('Amavasai') ||
        name == 'Aadi Amavasya (Karkidaka Vavu)';
  }

  /// Genuine weekday Amavasya names — Monday / Tuesday / Saturday only.
  /// Dart [DateTime.weekday]: Mon=1 … Sun=7 → map to Carbon Sunday=0.
  static Map<String, dynamic>? _amavasyaWeekdayClassifier(
      String observanceDate) {
    final iso = observanceDate.length >= 10
        ? observanceDate.substring(0, 10)
        : observanceDate;
    final dateObj = DateTime.tryParse(iso);
    if (dateObj == null) return null;
    final dayOfWeek = dateObj.weekday % 7; // Sun=0 … Sat=6
    switch (dayOfWeek) {
      case 1:
        return {
          'identity': 'Somavati Amavasya',
          'description':
              'Amavasya falling on Monday (Somavar), dedicated to Shiva and Parvati; auspicious for marital longevity, holy baths and pitru tarpan.',
          'deity': 'Shiva/Parvati',
          'extra_aliases': ['Somvati Amavasya'],
        };
      case 2:
        return {
          'identity': 'Bhaumavati Amavasya',
          'description':
              'Amavasya falling on Tuesday (Mangalvar / Bhauma), associated with Hanuman and Mangal remedies including debt relief.',
          'deity': 'Hanuman/Mangal',
          'extra_aliases': ['Bhauma Amavasya'],
        };
      case 6:
        return {
          'identity': 'Shani Amavasya',
          'description':
              'Amavasya falling on Saturday (Shanivar), dedicated to Lord Shani; preferred for Sade Sati / Dhaiya remedies and Saturn-related discipline.',
          'deity': 'Shani',
          'extra_aliases': ['Shanichari Amavasya'],
        };
      default:
        return null;
    }
  }

  /// Mirrors FestivalRelativeDaySupport::shouldEmitSolarSankrantiToday.
  bool _shouldEmitSolarSankrantiToday(
    Map<String, dynamic> rules,
    Map<String, dynamic> todayDetails,
    Map<String, dynamic>? yesterdayDetails,
  ) {
    final targetRashi = (rules['rashi'] as num?)?.toInt() ?? -1;
    if (targetRashi < 0) return false;

    final afterSunsetRule = rules['after_sunset_next_day_punya_rule'] == true;
    final todayCtx =
        todayDetails['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final todayRashi = todayCtx['sankranti_rashi'];
    final todayMatches = todayRashi is num && todayRashi.toInt() == targetRashi;

    if (!afterSunsetRule) {
      return todayMatches;
    }

    if (todayMatches && _isSankrantiAfterSunset(todayDetails)) {
      return false;
    }

    if (yesterdayDetails != null) {
      final yCtx =
          yesterdayDetails['Resolution_Context'] as Map<String, dynamic>? ??
              const {};
      final yRashi = yCtx['sankranti_rashi'];
      if (yRashi is num &&
          yRashi.toInt() == targetRashi &&
          _isSankrantiAfterSunset(yesterdayDetails)) {
        return true;
      }
    }

    return todayMatches && !_isSankrantiAfterSunset(todayDetails);
  }

  bool _isSankrantiAfterSunset(Map<String, dynamic> details) {
    final ctx =
        details['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final sankrantiJd = (ctx['sankranti_jd'] as num?)?.toDouble();
    final sunsetJd = (ctx['sunset_jd'] as num?)?.toDouble();
    if (sankrantiJd == null || sunsetJd == null) return false;
    return sankrantiJd > sunsetJd + 1e-9;
  }

  /// Mirrors panchang-core config `festivals.default_tradition` (Vaishnava).
  static const String defaultFestivalTradition = 'Vaishnava';

  /// Mirrors panchang-core config `defaults.locale` until AppSettings gains locale.
  static const String _currentLocale = 'en';

  /// Phase tithi 1..15 (handles Krishna absolute 16..30).
  int _phaseTithiNumberFromDetails(Map<String, dynamic> details) {
    final obs =
        details['Ekadashi_Observance'] as Map<String, dynamic>? ?? const {};
    final phase = obs['phase_tithi_number'] as int? ?? 0;
    if (phase >= 1 && phase <= 15) return phase;
    final abs = details['Tithi']?['index'] as int? ?? 0;
    if (abs <= 0) return 0;
    return ((abs - 1) % 15) + 1;
  }

  /// Port of FestivalService::rejectResolvedFestivalForDay.
  bool _rejectResolvedFestivalForDay({
    required Map<String, dynamic> rules,
    required Map<String, dynamic> todayDetails,
    required bool isShiftedVaishnavaEkadashiName,
  }) {
    if (isShiftedVaishnavaEkadashiName) return false;

    final isVaishnavaMode =
        defaultFestivalTradition.toLowerCase() == 'vaishnava';
    final isEkadashiRule = _ruleIncludesTithi(rules, 11) &&
        (rules['fasting'] == true || rules['ekadashi_nirnay_table'] == true);

    // Named Ekadashi must land on the same civil day as ISKCON / Vaishnava fasting.
    // Only enforce when snapshot has an explicit Vaishnava decision (kshaya may leave it empty).
    if (isVaishnavaMode && isEkadashiRule) {
      final vaishnava = (todayDetails['Ekadashi_Observance']
                  as Map<String, dynamic>?)?['ekadashi_vaishnava']
              as Map<String, dynamic>? ??
          const {};
      final fastingDay = vaishnava['fasting_day']?.toString() ?? '';
      if (fastingDay.isNotEmpty && fastingDay != 'Today') {
        return true;
      }
    }

    if ((rules['require_vaishnava_ekadashi_today'] ?? false) == true) {
      final observance =
          todayDetails['Ekadashi_Observance'] as Map<String, dynamic>? ??
              const {};
      final vaishnava =
          observance['ekadashi_vaishnava'] as Map<String, dynamic>? ?? const {};
      if (vaishnava['fasting_day']?.toString() == 'Today') {
        return false;
      }

      final parana = observance['parana'];
      final phaseTithi = _phaseTithiNumberFromDetails(todayDetails);
      return parana == null ||
          (parana is Map && parana.isEmpty) ||
          (parana is List && parana.isEmpty) ||
          phaseTithi != 12;
    }

    return false;
  }

  /// Port of FestivalPayloadPresentation::stripEnglishCompanionFields.
  Map<String, dynamic> _stripEnglishCompanionFields(
      Map<String, dynamic> payload) {
    final out = <String, dynamic>{};
    payload.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        out[key] = _stripEnglishCompanionFields(value);
        return;
      }
      if (value is Map) {
        out[key] =
            _stripEnglishCompanionFields(Map<String, dynamic>.from(value));
        return;
      }
      if (value is List) {
        out[key] = value.map((item) {
          if (item is Map<String, dynamic>) {
            return _stripEnglishCompanionFields(item);
          }
          if (item is Map) {
            return _stripEnglishCompanionFields(
                Map<String, dynamic>.from(item));
          }
          return item;
        }).toList();
        return;
      }
      if (_currentLocale != 'en' && key == 'english_name') {
        return;
      }
      out[key] = value;
    });
    return out;
  }

  /// Govardhan / Annakut / Bali belong to the Deepotsav window after Deepavali.
  /// Reject stray Kartika Pratipada resolutions that lack a same-day or preceding
  /// locked Deepavali civil day (mirrors FestivalRelativeDaySupport.php).
  /// Returns true when the candidate must be rejected.
  bool _rejectDeepotsavGovardhanWithoutPrecedingDiwali({
    required Map<String, dynamic> rules,
    required DateTime date,
    required Map<String, Map<String, dynamic>> snapshots,
    required Map<String, dynamic> Function(DateTime) fetchSnapshot,
  }) {
    if (rules['deepotsav_sequence']?.toString() != 'govardhan_annakut') {
      return false;
    }

    final lookbackDays =
        (rules['deepotsav_preceding_diwali_days'] as num?)?.toInt() ?? 4;

    for (var offset = 0; offset <= lookbackDays; offset++) {
      final priorDate = date.subtract(Duration(days: offset));
      final priorDetails = fetchSnapshot(priorDate);
      final priorTomorrowDetails =
          fetchSnapshot(priorDate.add(const Duration(days: 1)));
      if (priorDetails.isEmpty || priorTomorrowDetails.isEmpty) continue;

      final priorCalendar =
          priorDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
      final priorTomorrowCalendar =
          priorTomorrowDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
              const {};

      for (final entry in FestivalData.festivals.entries) {
        final diwaliRules = entry.value;
        if (diwaliRules['lock_deepavali_civil_day'] != true) continue;
        if (ruleEngine.monthRuleExcluded(diwaliRules, priorCalendar)) continue;

        final monthOk =
            ruleEngine.monthRuleMatches(diwaliRules, priorCalendar) ||
                _canResolveAcrossMonthBoundary(
                  diwaliRules,
                  priorTomorrowCalendar,
                  _usesClassicalResolver(diwaliRules),
                );
        if (!monthOk) continue;

        final resolved = ruleEngine.resolveMajorFestival(
          entry.key,
          diwaliRules,
          priorDate,
          priorDetails,
          priorTomorrowDetails,
          fetchSnapshot,
        );
        final priorKey = priorDate.toIso8601String().split('T').first;
        if (resolved != null &&
            resolved['observance_date']?.toString() == priorKey) {
          return false; // found preceding Diwali — do not reject
        }
      }
    }

    return true; // no preceding Diwali in lookback — reject
  }

  bool _previousDayAlreadyWonSamePradoshInterval({
    required String name,
    required Map<String, dynamic> rules,
    required DateTime date,
    required Map<String, dynamic> todayDetails,
    required Map<String, Map<String, dynamic>> snapshots,
    required Map<String, dynamic> resolved,
  }) {
    final isPradosh = rules['pradosh_truth_table'] == true ||
        ((rules['tithi'] == 13) &&
            (rules['karmakala_type']?.toString() == 'pradosha') &&
            rules['fasting'] == true);
    final preferFirst = rules['prefer_first_karmakala'] == true ||
        (rules['vriddhi_preference']?.toString() == 'first' &&
            rules['prefer_growth_before_score'] == true);
    final isDiwali = rules['diwali_truth_table'] == true ||
        rules['darsha_amavasya_aparahna_table'] == true;
    if (!isPradosh && !preferFirst && !isDiwali) return false;

    final yStr =
        date.subtract(const Duration(days: 1)).toIso8601String().split('T')[0];
    final yesterdayDetails = snapshots[yStr];
    if (yesterdayDetails == null) return false;

    final previousResolved = ruleEngine.resolveMajorFestival(
      name,
      rules,
      date.subtract(const Duration(days: 1)),
      yesterdayDetails,
      todayDetails,
      (lookupDate) =>
          snapshots[lookupDate.toIso8601String().split('T').first] ??
          const <String, dynamic>{},
    );
    if (previousResolved == null ||
        previousResolved['observance_date'] != yStr) {
      return false;
    }

    final currentStart = resolved['target_tithi_start_jd'];
    final currentEnd = resolved['target_tithi_end_jd'];
    final previousStart = previousResolved['target_tithi_start_jd'];
    final previousEnd = previousResolved['target_tithi_end_jd'];
    if (currentStart is! num ||
        currentEnd is! num ||
        previousStart is! num ||
        previousEnd is! num) {
      return false;
    }

    return (currentStart - previousStart).abs() < 1e-7 &&
        (currentEnd - previousEnd).abs() < 1e-7;
  }

  bool _canResolveAcrossMonthBoundary(
    Map<String, dynamic> rules,
    Map<String, dynamic> tomorrowCalendar,
    bool isClassical,
  ) {
    if (!isClassical || tomorrowCalendar.isEmpty) return false;
    final karmakalaType = (rules['karmakala_type'] ?? 'sunrise').toString();
    if (karmakalaType == 'sunrise' || karmakalaType == 'arunodaya') {
      return false;
    }
    if (_isKrishnaAmavasyaRule(rules)) return false;
    return ruleEngine.monthRuleMatches(rules, tomorrowCalendar);
  }

  List<int> _ruleTithiValues(Map<String, dynamic> rules) {
    final rawTithi = rules['tithi'];
    if (rawTithi is List) {
      return rawTithi
          .map((value) =>
              value is num ? value.toInt() : int.tryParse('$value') ?? 0)
          .where((value) => value > 0)
          .toList();
    }
    if (rawTithi == null) {
      return const [];
    }
    final parsed =
        rawTithi is num ? rawTithi.toInt() : int.tryParse('$rawTithi') ?? 0;
    return parsed > 0 ? [parsed] : const [];
  }

  bool _ruleIncludesTithi(Map<String, dynamic> rules, int tithi) =>
      _ruleTithiValues(rules).contains(tithi);

  bool _isKrishnaAmavasyaRule(Map<String, dynamic> rules) {
    final paksha = (rules['paksha'] ?? '').toString().toLowerCase();
    final tithiValues = _ruleTithiValues(rules);
    final tithi = tithiValues.isNotEmpty ? tithiValues.first : null;
    return paksha == 'krishna' && tithi == 15;
  }

  bool _isAmavasyaAtSunrise(Map<String, dynamic> details) {
    final tithi = details['Tithi'] as Map<String, dynamic>? ?? const {};
    final idxValue = tithi['index'] ?? tithi['Number'];
    final idx =
        idxValue is num ? idxValue.toInt() : int.tryParse('$idxValue') ?? 0;
    final paksha =
        (tithi['paksha'] ?? tithi['Paksha'] ?? '').toString().toLowerCase();
    return idx == 30 || (idx == 15 && paksha == 'krishna');
  }

  bool _dayCarriesAmavasya(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    if (_isAmavasyaAtSunrise(todayDetails) ||
        _isAmavasyaAtSunrise(tomorrowDetails)) {
      return true;
    }
    final tomTithi =
        tomorrowDetails['Tithi'] as Map<String, dynamic>? ?? const {};
    final idxValue = tomTithi['index'] ?? tomTithi['Number'];
    final idx =
        idxValue is num ? idxValue.toInt() : int.tryParse('$idxValue') ?? 0;
    final paksha = (tomTithi['paksha'] ?? tomTithi['Paksha'] ?? '')
        .toString()
        .toLowerCase();
    return idx == 1 && paksha == 'shukla';
  }

  bool _namedAmavasyaAttributedMonthMatches(
    Map<String, dynamic> rules,
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    if (!_isKrishnaAmavasyaRule(rules)) return false;
    if (!_dayCarriesAmavasya(todayDetails, tomorrowDetails)) return false;
    final calendar =
        todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    return ruleEngine.monthRuleMatches(rules, calendar);
  }

  bool _matchesAnvadhanRule(
    DateTime date,
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
    Map<String, dynamic>? yesterdayDetails,
    Map<String, Map<String, dynamic>> snapshots,
  ) {
    if (_isAnvadhanLatePurnimaTransitionDay(todayDetails, tomorrowDetails)) {
      return true;
    }

    if (_matchesAnvadhanPurnimaAnchor(date, todayDetails, tomorrowDetails)) {
      final calendar =
          todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
      final isAdhika = calendar['Is_Adhika'] == true;
      final previousDate = date.subtract(const Duration(days: 1));
      final previousAlsoPurnima = yesterdayDetails != null &&
          (_matchesAnvadhanPurnimaAnchor(
                previousDate,
                yesterdayDetails,
                todayDetails,
              ) ||
              _isAnvadhanLatePurnimaTransitionDay(
                yesterdayDetails,
                todayDetails,
              ));
      final afterTomorrow =
          snapshots[_dateKey(date.add(const Duration(days: 2)))];
      final nextAlsoPurnima = afterTomorrow != null &&
          _matchesAnvadhanPurnimaAnchor(
            date.add(const Duration(days: 1)),
            tomorrowDetails,
            afterTomorrow,
          );
      return isAdhika ? !nextAlsoPurnima : !previousAlsoPurnima;
    }

    if (_isAnvadhanDarshaSunriseDay(todayDetails) && yesterdayDetails != null) {
      if (_shouldMoveAnvadhanDarshaToSunriseDay(
        yesterdayDetails,
        todayDetails,
      )) {
        return true;
      }
      if (_shouldPreferAnvadhanDarshaTransitionDay(
        yesterdayDetails,
        todayDetails,
      )) {
        return false;
      }
    }

    if (!_matchesAnvadhanDarshaAnchor(date, todayDetails, tomorrowDetails)) {
      return false;
    }
    if (_shouldMoveAnvadhanDarshaToSunriseDay(todayDetails, tomorrowDetails)) {
      return false;
    }
    if (_shouldPreferAnvadhanDarshaTransitionDay(
        todayDetails, tomorrowDetails)) {
      return true;
    }

    final afterTomorrow =
        snapshots[_dateKey(date.add(const Duration(days: 2)))];
    final nextAlsoDarsha = afterTomorrow != null &&
        _matchesAnvadhanDarshaAnchor(
          date.add(const Duration(days: 1)),
          tomorrowDetails,
          afterTomorrow,
        ) &&
        !_shouldMoveAnvadhanDarshaToSunriseDay(tomorrowDetails, afterTomorrow);
    return !nextAlsoDarsha;
  }

  bool _matchesBrahmaSavarniManvadiRule(Map<String, dynamic> todayDetails) {
    if (_tithiPaksha(todayDetails) != 'Shukla') return false;
    final calendar =
        todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    final samvatsara = calendar['Samvatsara']?.toString() ?? '';
    final month = _normalizeMonthNameLocal(
      calendar['Month_Amanta_En']?.toString() ??
          calendar['Month_Amanta']?.toString() ??
          '',
    );
    if (samvatsara == 'Parabhava') {
      return _tithiPhase(todayDetails) == 7 && month == 'magha';
    }
    return _tithiPhase(todayDetails) == 10 && month == 'pausha';
  }

  bool _matchesWeekdayInLunarMonth(
    DateTime date,
    Map<String, dynamic> rules,
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> Function(DateTime day) snapshotOn,
  ) {
    final weekday = rules['weekday'] as int?;
    if (weekday == null || date.weekday % 7 != weekday) return false;
    final calendar =
        todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    if (!ruleEngine.monthRuleMatches(rules, calendar)) return false;
    if (rules['type'] == 'weekday_in_month') return true;
    final targetNth = rules['nth'] as int?;
    if (targetNth == null) return false;
    var count = 0;
    for (var offset = 0; offset < 45; offset++) {
      final scanDate = date.subtract(Duration(days: offset));
      final snapshot = offset == 0 ? todayDetails : snapshotOn(scanDate);
      final scanCalendar =
          snapshot['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
      if (!ruleEngine.monthRuleMatches(rules, scanCalendar)) break;
      if (scanDate.weekday % 7 == weekday) count++;
    }
    return count == targetNth;
  }

  bool _matchesSheetalaAshtamiRule(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
    Map<String, dynamic>? yesterdayDetails,
    Map<String, dynamic> rules,
  ) {
    final calendar =
        todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    if (!ruleEngine.monthRuleMatches(rules, calendar)) return false;
    if (_isSheetalaSaptamiViddhaDay(todayDetails, tomorrowDetails)) return true;
    if (_tithiPaksha(todayDetails) != 'Krishna' ||
        _tithiPhase(todayDetails) != 8) {
      return false;
    }
    return yesterdayDetails == null ||
        !_isSheetalaSaptamiViddhaDay(yesterdayDetails, todayDetails);
  }

  bool _isSheetalaSaptamiViddhaDay(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    if (_tithiPaksha(todayDetails) != 'Krishna' ||
        _tithiPhase(todayDetails) != 7 ||
        _tithiPaksha(tomorrowDetails) != 'Krishna' ||
        _tithiPhase(tomorrowDetails) != 8) {
      return false;
    }
    final ashtamiStartJd = _tithiEndJd(todayDetails);
    final todayAparahna =
        _karmakalaWindowJdFromDetails(todayDetails, 'aparahna');
    final ctx =
        todayDetails['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final sunsetJd = (ctx['sunset_jd'] as num?)?.toDouble();
    if (ashtamiStartJd == null || todayAparahna == null || sunsetJd == null) {
      return false;
    }
    return ashtamiStartJd > todayAparahna['end_jd']! &&
        ashtamiStartJd < sunsetJd;
  }

  bool _matchesKalashtamiRule(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
    Map<String, dynamic>? yesterdayDetails,
  ) {
    if (_isAdhikaDay(todayDetails)) return false;
    if (_isKalashtamiTransitionDay(todayDetails, tomorrowDetails)) return true;
    if (_tithiPaksha(todayDetails) != 'Krishna' ||
        _tithiPhase(todayDetails) != 8) {
      return false;
    }
    return yesterdayDetails == null ||
        (_tithiPhase(yesterdayDetails) != 8 &&
            !_isKalashtamiTransitionDay(yesterdayDetails, todayDetails));
  }

  bool _isKalashtamiTransitionDay(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    if (_tithiPaksha(todayDetails) != 'Krishna' ||
        _tithiPhase(todayDetails) != 7 ||
        _tithiPaksha(tomorrowDetails) != 'Krishna') {
      return false;
    }
    if (_tithiPhase(tomorrowDetails) == 8) {
      return _isSheetalaSaptamiViddhaDay(todayDetails, tomorrowDetails);
    }
    if (_tithiPhase(tomorrowDetails) != 9) return false;
    final ashtamiStartJd = _tithiEndJd(todayDetails);
    final tomorrowCtx =
        tomorrowDetails['Resolution_Context'] as Map<String, dynamic>? ??
            const {};
    final todayCtx =
        todayDetails['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final navamiStartJd = (tomorrowCtx['tithi_start_jd'] as num?)?.toDouble();
    final nextSunriseJd = (todayCtx['next_sunrise_jd'] as num?)?.toDouble();
    return ashtamiStartJd != null &&
        navamiStartJd != null &&
        nextSunriseJd != null &&
        ashtamiStartJd < nextSunriseJd &&
        navamiStartJd <= nextSunriseJd;
  }

  bool _matchesAttukalPongalRule(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    if (!_sunSignRuleMatches(10, todayDetails)) return false;
    final todayNakshatra =
        (todayDetails['Nakshatra'] as Map<String, dynamic>?)?['name']
                ?.toString() ??
            '';
    if (todayNakshatra == 'Purva Phalguni') {
      if (_tithiPaksha(todayDetails) != 'Krishna') return true;
      return _tithiPhase(todayDetails) != 1;
    }
    final tomorrowNakshatra =
        (tomorrowDetails['Nakshatra'] as Map<String, dynamic>?)?['name']
                ?.toString() ??
            '';
    return _tithiPaksha(todayDetails) == 'Shukla' &&
        _tithiPhase(todayDetails) == 15 &&
        tomorrowNakshatra == 'Purva Phalguni' &&
        _tithiPaksha(tomorrowDetails) == 'Krishna' &&
        _tithiPhase(tomorrowDetails) == 1 &&
        _sunSignRuleMatches(10, tomorrowDetails);
  }

  bool _matchesChapcharKutRule(
    DateTime date,
    Map<String, dynamic> todayDetails,
    Map<String, Map<String, dynamic>> snapshots,
  ) {
    if (date.month != 3 || date.weekday != DateTime.friday) return false;
    var firstFriday = DateTime(date.year, date.month, 1);
    while (firstFriday.weekday != DateTime.friday) {
      firstFriday = firstFriday.add(const Duration(days: 1));
    }
    final firstDetails = _dateKey(date) == _dateKey(firstFriday)
        ? todayDetails
        : snapshots[_dateKey(firstFriday)];
    if (firstDetails == null) return false;
    final firstCalendar =
        firstDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    final firstMonth = _normalizeMonthNameLocal(
      firstCalendar['Month_Amanta_En']?.toString() ??
          firstCalendar['Month_Amanta']?.toString() ??
          '',
    );
    final firstIsPhalguna = firstMonth == 'phalguna';
    if (_dateKey(date) == _dateKey(firstFriday)) return !firstIsPhalguna;
    return _dateKey(date) ==
            _dateKey(firstFriday.add(const Duration(days: 7))) &&
        firstIsPhalguna;
  }

  bool _matchesBhanuSaptamiRule(
    DateTime date,
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    if (date.weekday != DateTime.sunday ||
        _tithiPaksha(todayDetails) != 'Shukla') {
      return false;
    }
    if (_tithiPhase(todayDetails) == 7) return true;
    if (_tithiPhase(todayDetails) != 6 || _tithiPhase(tomorrowDetails) != 7) {
      return false;
    }
    final saptamiStartJd = _tithiEndJd(todayDetails);
    final ctx =
        todayDetails['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final sunsetJd = (ctx['sunset_jd'] as num?)?.toDouble();
    return saptamiStartJd != null &&
        sunsetJd != null &&
        saptamiStartJd < sunsetJd;
  }

  bool _matchesAnvadhanPurnimaAnchor(
    DateTime date,
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    final resolved = ruleEngine.resolveMajorFestival(
      'Anvadhan Purnima Anchor',
      {
        'type': 'tithi',
        'resolver': 'classical',
        'paksha': 'Shukla',
        'tithi': 15,
        'allow_adhika': true,
        'karmakala_type': 'sunrise',
        'strict_karmakala': true,
        'purnima_vrat_18_ghadi_rule': true,
      },
      date,
      todayDetails,
      tomorrowDetails,
    );
    return resolved != null && resolved['observance_date'] == _dateKey(date);
  }

  bool _matchesAnvadhanDarshaAnchor(
    DateTime date,
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    final resolved = ruleEngine.resolveMajorFestival(
      'Anvadhan Darsha Anchor',
      {
        'type': 'tithi',
        'resolver': 'classical',
        'paksha': 'Krishna',
        'tithi': 15,
        'allow_adhika': true,
        'karmakala_type': 'aparahna',
        'darsha_amavasya_aparahna_table': true,
        'vriddhi_preference': 'first',
        'kshaya_preference': 'first',
      },
      date,
      todayDetails,
      tomorrowDetails,
    );
    return resolved != null && resolved['observance_date'] == _dateKey(date);
  }

  bool _isAnvadhanLatePurnimaTransitionDay(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    if (_tithiPaksha(todayDetails) != 'Shukla' ||
        _tithiPhase(todayDetails) != 14 ||
        !_isAnvadhanPurnimaSunriseDay(tomorrowDetails)) {
      return false;
    }
    final purnimaStartJd = _tithiEndJd(todayDetails);
    final purnimaEndJd = _tithiEndJd(tomorrowDetails);
    final ctx =
        todayDetails['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final sunsetJd = (ctx['sunset_jd'] as num?)?.toDouble();
    final calendar =
        todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    if (purnimaStartJd == null || purnimaEndJd == null || sunsetJd == null) {
      return false;
    }
    if (calendar['Is_Adhika'] == true || purnimaStartJd >= sunsetJd) {
      return false;
    }
    return !_intervalCoversFullKarmakala(
      purnimaStartJd,
      purnimaEndJd,
      tomorrowDetails,
      'aparahna',
    );
  }

  bool _isAnvadhanPurnimaSunriseDay(Map<String, dynamic> details) =>
      _tithiPaksha(details) == 'Shukla' && _tithiPhase(details) == 15;

  bool _shouldMoveAnvadhanDarshaToSunriseDay(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    final amavasyaEndJd = _tithiEndJd(tomorrowDetails);
    if (!_isAnvadhanDarshaTransitionPair(todayDetails, tomorrowDetails) ||
        amavasyaEndJd == null) {
      return false;
    }
    final tomorrowMadhyahna = _karmakalaWindowJdFromDetails(
      tomorrowDetails,
      'madhyahna',
    );
    final tomorrowAparahna = _karmakalaWindowJdFromDetails(
      tomorrowDetails,
      'aparahna',
    );
    if (tomorrowMadhyahna == null || tomorrowAparahna == null) return false;
    return amavasyaEndJd >= tomorrowMadhyahna['start_jd']! &&
        amavasyaEndJd < tomorrowAparahna['start_jd']!;
  }

  bool _shouldPreferAnvadhanDarshaTransitionDay(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) {
    final amavasyaStartJd = _tithiEndJd(todayDetails);
    final amavasyaEndJd = _tithiEndJd(tomorrowDetails);
    if (!_isAnvadhanDarshaTransitionPair(todayDetails, tomorrowDetails) ||
        amavasyaStartJd == null ||
        amavasyaEndJd == null) {
      return false;
    }
    final todayAparahna =
        _karmakalaWindowJdFromDetails(todayDetails, 'aparahna');
    final tomorrowAparahna =
        _karmakalaWindowJdFromDetails(tomorrowDetails, 'aparahna');
    if (todayAparahna == null || tomorrowAparahna == null) return false;
    return amavasyaStartJd < todayAparahna['start_jd']! &&
        amavasyaEndJd > tomorrowAparahna['start_jd']!;
  }

  bool _isAnvadhanDarshaTransitionPair(
    Map<String, dynamic> todayDetails,
    Map<String, dynamic> tomorrowDetails,
  ) =>
      _tithiPaksha(todayDetails) == 'Krishna' &&
      _tithiPhase(todayDetails) == 14 &&
      _isAnvadhanDarshaSunriseDay(tomorrowDetails);

  bool _isAnvadhanDarshaSunriseDay(Map<String, dynamic> details) =>
      _tithiPaksha(details) == 'Krishna' && _tithiPhase(details) == 15;

  String _tithiPaksha(Map<String, dynamic> details) =>
      ((details['Tithi'] as Map<String, dynamic>?)?['paksha'] ?? '').toString();

  int _tithiPhase(Map<String, dynamic> details) {
    final tithi = details['Tithi'] as Map<String, dynamic>? ?? const {};
    final value = tithi['phase_index'] ?? tithi['index'];
    final raw = value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    return raw > 0 ? ((raw - 1) % 15) + 1 : 0;
  }

  double? _tithiEndJd(Map<String, dynamic> details) {
    final ctx =
        details['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final tithi = details['Tithi'] as Map<String, dynamic>? ?? const {};
    final value = ctx['tithi_end_jd'] ?? tithi['end_jd'];
    return (value as num?)?.toDouble();
  }

  bool _isAdhikaDay(Map<String, dynamic> details) {
    final calendar =
        details['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    return calendar['Is_Adhika'] == true;
  }

  bool _shannavatiMembershipMatches({
    required Map<String, dynamic> rules,
    required DateTime date,
    required Map<String, dynamic> todayDetails,
    required Map<String, dynamic> tomorrowDetails,
    required Map<String, dynamic>? yesterdayDetails,
    required Map<String, Map<String, dynamic>> snapshots,
    required Map<String, dynamic> Function(DateTime) fetchSnapshot,
  }) {
    final prefix = rules['shannavati_id_prefix']?.toString() ?? '';
    if (prefix == 'shannavati.vyatipata.') {
      return _nityaYogaAparahnaWins(
        17,
        todayDetails,
        yesterdayDetails,
        tomorrowDetails,
      );
    }
    if (prefix == 'shannavati.vaidhriti.') {
      return _nityaYogaAparahnaWins(
        27,
        todayDetails,
        yesterdayDetails,
        tomorrowDetails,
      );
    }

    final id = rules['shannavati_id']?.toString() ?? '';
    final parts = id.split('.');
    if (parts.length != 3) return false;
    final role = parts[1];
    final monthKey = parts[2];
    const months = {
      'bhadrapada': ['Bhadrapada', 'Ashvina'],
      'margashirsha': ['Margashirsha', 'Pausha'],
      'pausha': ['Pausha', 'Magha'],
      'magha': ['Magha', 'Phalguna'],
      'phalguna': ['Phalguna', 'Chaitra'],
    };
    final pair = months[monthKey];
    if (pair == null) return false;
    final anchor = _ashtakaAnchorDate(
      date,
      pair[0],
      pair[1],
      snapshots,
      fetchSnapshot,
    );
    if (anchor == null) return false;
    final anchorKey = _dateKey(anchor);
    if (role == 'purvedyu') {
      return anchorKey == _dateKey(date.add(const Duration(days: 1)));
    }
    if (role == 'ashtaka') return anchorKey == _dateKey(date);
    if (role == 'anvashtaka') {
      return anchorKey == _dateKey(date.subtract(const Duration(days: 1)));
    }
    return false;
  }

  DateTime? _ashtakaAnchorDate(
    DateTime date,
    String monthAmanta,
    String monthPurnimanta,
    Map<String, Map<String, dynamic>> snapshots,
    Map<String, dynamic> Function(DateTime) fetchSnapshot,
  ) {
    final rule = {
      'type': 'tithi',
      'resolver': 'classical',
      'paksha': 'Krishna',
      'tithi': 8,
      'month_amanta': monthAmanta,
      'month_purnimanta': monthPurnimanta,
      'karmakala_type': 'aparahna',
      'strict_karmakala': true,
      'vriddhi_preference': 'first',
      'kshaya_preference': 'merged_host_day',
    };
    for (final shift in const [-1, 0, 1]) {
      final candidate = date.add(Duration(days: shift));
      final today = snapshots[_dateKey(candidate)] ?? fetchSnapshot(candidate);
      final tomorrow =
          snapshots[_dateKey(candidate.add(const Duration(days: 1)))] ??
              fetchSnapshot(candidate.add(const Duration(days: 1)));
      if (!ruleEngine.monthRuleMatches(
        rule,
        today['Hindu_Calendar'] as Map<String, dynamic>? ?? const {},
      )) {
        continue;
      }
      final resolved = ruleEngine.resolveMajorFestival(
        'Ashtaka Shraddha',
        rule,
        candidate,
        today,
        tomorrow,
        fetchSnapshot,
      );
      if (resolved != null &&
          resolved['observance_date']?.toString() == _dateKey(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  bool _nityaYogaAparahnaWins(
    int yogaIndex,
    Map<String, dynamic> today,
    Map<String, dynamic>? yesterday,
    Map<String, dynamic> tomorrow,
  ) {
    final todayAparahna = _aparahnaWindow(today);
    final yesterdayAparahna =
        yesterday == null ? null : _aparahnaWindow(yesterday);
    final tomorrowAparahna = _aparahnaWindow(tomorrow);
    if (todayAparahna == null || tomorrowAparahna == null) return false;
    for (final raw in (today['Yoga_Windows'] as List?) ?? const []) {
      if (raw is! Map) continue;
      if ((raw['index'] as num?)?.toInt() != yogaIndex) continue;
      final start = (raw['start_jd'] as num?)?.toDouble() ?? 0;
      final end = (raw['end_jd'] as num?)?.toDouble() ?? 0;
      if (end <= start) continue;
      final todayOverlap = _overlapSeconds(start, end, todayAparahna);
      if (todayOverlap <= 0) continue;
      final yesterdayOverlap = yesterdayAparahna == null
          ? 0.0
          : _overlapSeconds(start, end, yesterdayAparahna);
      final tomorrowOverlap = _overlapSeconds(start, end, tomorrowAparahna);
      if (yesterdayOverlap >= todayOverlap - 1e-6) continue;
      if (tomorrowOverlap > todayOverlap + 1e-6) continue;
      return true;
    }
    return false;
  }

  Map<String, double>? _aparahnaWindow(Map<String, dynamic> details) {
    final ctx =
        details['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final sunrise = (ctx['sunrise_jd'] as num?)?.toDouble();
    final sunset = (ctx['sunset_jd'] as num?)?.toDouble();
    if (sunrise == null || sunset == null || sunset <= sunrise) return null;
    final muhurta = (sunset - sunrise) / 15.0;
    return {
      'start_jd': sunrise + (9.0 * muhurta),
      'end_jd': sunrise + (12.0 * muhurta),
    };
  }

  double _overlapSeconds(
    double start,
    double end,
    Map<String, double> window,
  ) {
    final overlap =
        math.min(end, window['end_jd']!) - math.max(start, window['start_jd']!);
    return overlap > 0 ? overlap * 86400.0 : 0.0;
  }

  bool _sunSignRuleMatches(int expected, Map<String, dynamic> details) {
    final value = details['Sun_Sign_Index'];
    if (value is int) return value == expected;
    if (value is num) return value.toInt() == expected;
    final sunLon = details['sun_sunrise_lon'];
    if (sunLon is num) {
      var normalized = sunLon.toDouble() % 360.0;
      if (normalized < 0) normalized += 360.0;
      return (normalized ~/ 30.0) == expected;
    }
    return false;
  }

  int _purnimaAffinityScore(
      Map<String, dynamic> details, Map<String, dynamic> rules) {
    final tithi = details['Tithi'] as Map<String, dynamic>? ?? const {};
    final paksha = tithi['paksha']?.toString() ?? '';
    final index = (tithi['index'] as num?)?.toInt() ?? 0;
    final phase = index > 15 ? index - 15 : index;
    if (paksha == 'Shukla' && phase == 15) return 100;
    if (paksha == 'Shukla' &&
        phase == 14 &&
        rules['allow_shukla_chaturdashi_purnima_eve'] == true) {
      return 90;
    }
    if (paksha == 'Krishna' && phase == 1) return 50;
    if (paksha == 'Krishna' && phase == 2) return 40;
    return 10;
  }

  bool _snapshotHasRequiredNakshatraAtSunrise(
      Map<String, dynamic> details, String requiredNakshatra) {
    final nak = details['Nakshatra'] as Map<String, dynamic>? ??
        details['Nakshatra_At_Sunrise'] as Map<String, dynamic>? ??
        const {};
    final name = nak['name']?.toString() ?? '';
    return name.isNotEmpty &&
        name.toLowerCase() == requiredNakshatra.toLowerCase();
  }

  /// Tamil Arudra: one winner per continuous solar Dhanu window.
  bool _shouldSuppressNakshatraForBetterSunSignCandidate({
    required Map<String, dynamic> rules,
    required DateTime date,
    required Map<String, dynamic> todayDetails,
    required Map<String, Map<String, dynamic>> snapshots,
    required Map<String, dynamic> Function(DateTime) fetchSnapshot,
  }) {
    if (rules['prefer_best_purnima_affinity_in_sun_sign'] != true) {
      return false;
    }
    final sunSignRaw = rules['sun_sign'];
    if (sunSignRaw is! num) return false;
    final requiredSunSign = sunSignRaw.toInt();
    if (!_sunSignRuleMatches(requiredSunSign, todayDetails)) return false;
    final requiredNakshatra = rules['nakshatra']?.toString() ?? '';
    if (requiredNakshatra.isEmpty) return false;
    final vriddhiPreference = rules['vriddhi_preference']?.toString() ?? '';
    final candidates = <String, int>{};

    for (final direction in [-1, 1]) {
      final startOffset = direction == -1 ? 0 : 1;
      for (var offset = startOffset; offset <= 40; offset++) {
        final dayOffset = direction == -1 ? -offset : offset;
        final candidateDate = date.add(Duration(days: dayOffset));
        final key = candidateDate.toIso8601String().split('T').first;
        final snapshot = dayOffset == 0
            ? todayDetails
            : (snapshots[key] ?? fetchSnapshot(candidateDate));
        if (snapshot.isEmpty) break;
        if (!_sunSignRuleMatches(requiredSunSign, snapshot)) {
          if (dayOffset == 0) return false;
          break;
        }
        if (!_snapshotHasRequiredNakshatraAtSunrise(
            snapshot, requiredNakshatra)) {
          if (dayOffset == 0) return false;
          continue;
        }
        candidates[key] = _purnimaAffinityScore(snapshot, rules);
      }
    }

    if (candidates.isEmpty) return false;

    final dates = candidates.keys.toList()..sort();
    final collapsed = <String, int>{};
    final run = <String>[];

    void flushRun() {
      if (run.isEmpty) return;
      final pick = vriddhiPreference == 'last' ? run.last : run.first;
      collapsed[pick] = candidates[pick]!;
      run.clear();
    }

    String? prev;
    for (final ymd in dates) {
      if (prev != null) {
        final prevDt = DateTime.parse(prev);
        final nextOfPrev = prevDt
            .add(const Duration(days: 1))
            .toIso8601String()
            .split('T')
            .first;
        if (nextOfPrev != ymd) {
          flushRun();
        }
      }
      run.add(ymd);
      prev = ymd;
    }
    flushRun();

    String? bestDate;
    int? bestScore;
    for (final entry in collapsed.entries) {
      final score = entry.value;
      if (bestScore == null ||
          score > bestScore ||
          (score == bestScore && entry.key.compareTo(bestDate!) > 0)) {
        bestScore = score;
        bestDate = entry.key;
      }
    }

    final dateStr = date.toIso8601String().split('T').first;
    return bestDate != null && bestDate != dateStr;
  }

  String _normalizeMonthNameLocal(String monthName) {
    var normalized = monthName.replaceAll(RegExp(r'\s*\(.*?\)\s*'), '');
    const replacements = {
      'Ā': 'A',
      'ā': 'a',
      'Ī': 'I',
      'ī': 'i',
      'Ū': 'U',
      'ū': 'u',
      'Ṛ': 'Ri',
      'ṛ': 'ri',
      'Ṝ': 'Ri',
      'ṝ': 'ri',
      'Ḷ': 'Li',
      'ḷ': 'li',
      'Ḍ': 'D',
      'ḍ': 'd',
      'Ṭ': 'T',
      'ṭ': 't',
      'Ṅ': 'N',
      'ṅ': 'n',
      'Ñ': 'N',
      'ñ': 'n',
      'Ṇ': 'N',
      'ṇ': 'n',
      'Ś': 'Sh',
      'ś': 'sh',
      'Ṣ': 'Sh',
      'ṣ': 'sh',
      'Ḥ': 'H',
      'ḥ': 'h',
      'ṁ': 'm',
      'ṃ': 'm',
    };
    for (final entry in replacements.entries) {
      normalized = normalized.replaceAll(entry.key, entry.value);
    }
    normalized = normalized.replaceAll(RegExp('[^A-Za-z]'), '').toLowerCase();
    return switch (normalized) {
      'ashwin' => 'ashvina',
      'ashwina' => 'ashvina',
      _ => normalized,
    };
  }

  Map<String, double>? _karmakalaWindowJdFromDetails(
    Map<String, dynamic> details,
    String karmakalaType,
  ) {
    final ctx =
        details['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final sunrise = (ctx['sunrise_jd'] as num?)?.toDouble();
    final sunset = (ctx['sunset_jd'] as num?)?.toDouble();
    if (sunrise == null || sunset == null || sunset <= sunrise) return null;
    final dayDuration = sunset - sunrise;
    if (karmakalaType == 'madhyahna') {
      return {
        'start_jd': sunrise + (dayDuration * 2.0 / 5.0),
        'end_jd': sunrise + (dayDuration * 3.0 / 5.0),
      };
    }
    if (karmakalaType == 'aparahna') {
      return {
        'start_jd': sunrise + (dayDuration * 3.0 / 5.0),
        'end_jd': sunrise + (dayDuration * 4.0 / 5.0),
      };
    }
    return null;
  }

  bool _intervalCoversFullKarmakala(
    double startJd,
    double endJd,
    Map<String, dynamic> details,
    String karmakalaType,
  ) {
    final window = _karmakalaWindowJdFromDetails(details, karmakalaType);
    if (window == null) return false;
    return startJd <= window['start_jd']! && endJd >= window['end_jd']!;
  }

  bool _calendarAyanaMatches(Map<String, dynamic> calendar, String required) {
    final tokens = [
      calendar['Ayana_Key'],
      calendar['Nirayana_Ayana_Key'],
      calendar['Ayana'],
      calendar['Nirayana_Ayana'],
    ].whereType<String>().where((value) => value.isNotEmpty);
    final requiredNorm =
        required.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
    for (final token in tokens) {
      final norm = token.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
      if (norm == requiredNorm || norm.contains(requiredNorm)) return true;
    }
    return false;
  }

  bool _calendarSayanaRituMatches(
    Map<String, dynamic> calendar,
    String required,
  ) {
    final tokens = [
      calendar['Sayana_Ritu_Key'],
      calendar['Sayana_Ritu'],
    ].whereType<String>().where((value) => value.isNotEmpty);
    final requiredNorm =
        required.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
    for (final token in tokens) {
      final norm = token.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
      if (norm == requiredNorm || norm.startsWith(requiredNorm)) return true;
    }
    return false;
  }

  String _clockLabel(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }

  String _dateKey(DateTime date) => date.toIso8601String().split('T').first;

  Map<String, dynamic>? Function(DateTime date) _dayFetcher({
    required Map<String, dynamic> today,
    required DateTime todayDate,
    required double latitude,
    required double longitude,
  }) {
    final cache = <String, Map<String, dynamic>>{
      _dateKey(todayDate): today,
    };
    return (requested) {
      final key = _dateKey(requested);
      final cached = cache[key];
      if (cached != null) return cached;
      final loaded = _getDailySnapshot(
        DateTime(requested.year, requested.month, requested.day),
        latitude,
        longitude,
        lightweight: true,
      );
      cache[key] = loaded;
      return loaded;
    };
  }

  Map<String, Map<String, dynamic>> _expandFestivalRules() {
    final expanded = <String, Map<String, dynamic>>{};

    FestivalData.festivals.forEach((name, rules) {
      final traditions = rules['traditions'];
      if (traditions == null || traditions is! Map) {
        expanded[name] = Map<String, dynamic>.from(rules);
        return;
      }

      final baseRules = Map<String, dynamic>.from(rules);
      baseRules.remove('traditions');

      traditions.forEach((traditionKey, traditionRules) {
        if (traditionRules == null || traditionRules is! Map) {
          return;
        }

        final variantName = traditionRules['variant_name']?.toString() ?? '';
        final variantAliases = <String>[];
        final aliasesRaw = traditionRules['aliases'];
        if (aliasesRaw is List) {
          variantAliases.addAll(aliasesRaw.map((v) => v.toString()));
        }

        final effectiveTraditionRules =
            Map<String, dynamic>.from(traditionRules);
        effectiveTraditionRules.remove('variant_name');
        effectiveTraditionRules.remove('aliases');

        final effectiveRules = Map<String, dynamic>.from(baseRules)
          ..addAll(effectiveTraditionRules);
        if (variantAliases.isNotEmpty) {
          effectiveRules['aliases'] = variantAliases.toSet().toList();
        }

        effectiveRules['merged_tradition_key'] = traditionKey.toString();
        expanded[variantName] = effectiveRules;
      });
    });

    return expanded;
  }
}

/// Background worker for heavy FFI tasks.
PanchangService? _workerService;
String? _workerKernel;

Future<dynamic> _panchangWorker(Map<String, dynamic> request) async {
  final type = request['type'] as String;
  final params = request['params'] as Map<String, dynamic>;
  final jplPath = request['jplPath'] as String?;

  try {
    final jme = JmeEph();

    if (jplPath == null || jplPath.isEmpty) {
      throw StateError('Worker ($type): JPL kernel path is required.');
    }

    // One service per kernel on the engine isolate, so its caches serve
    // every later task.
    var service = _workerService;
    if (service == null || _workerKernel != jplPath) {
      final file = File(jplPath);
      if (!file.existsSync()) {
        throw StateError('Worker ($type): JPL kernel file not found: $jplPath');
      }
      jme.configureEngine('JPL', jplFile: jplPath);
      print('Worker ($type): Initialized JPL Engine with $jplPath');
      service = _workerService = PanchangService(jme);
      _workerKernel = jplPath;
    }

    switch (type) {
      case 'init':
        return true;
      case 'anchorBoundary':
        return service.panchangDayBoundary(
          DateTime.parse(params['date'] as String),
          (params['latitude'] as num).toDouble(),
          (params['longitude'] as num).toDouble(),
        );
      case 'anchor':
        return service
            .panchangAnchorDate(
              DateTime.parse(params['time'] as String),
              (params['latitude'] as num).toDouble(),
              (params['longitude'] as num).toDouble(),
            )
            .toIso8601String();
      case 'today':
        final time = DateTime.parse(params['time'] as String);
        try {
          return service.getTodayPanchang(
            latitude: (params['latitude'] as num).toDouble(),
            longitude: (params['longitude'] as num).toDouble(),
            time: time,
          );
        } on Object catch (e) {
          print('Worker today full payload failed, returning fallback: $e');
          return service.getTodayPanchangFallback(
            latitude: (params['latitude'] as num).toDouble(),
            longitude: (params['longitude'] as num).toDouble(),
            time: time,
            error: e,
          );
        }
      case 'todayCore':
        return service.getTodayPanchangCore(
          latitude: (params['latitude'] as num).toDouble(),
          longitude: (params['longitude'] as num).toDouble(),
          time: DateTime.parse(params['time'] as String),
        );
      case 'todayFallback':
        return service.getTodayPanchangFallback(
          latitude: (params['latitude'] as num).toDouble(),
          longitude: (params['longitude'] as num).toDouble(),
          time: DateTime.parse(params['time'] as String),
          error: params['error'] as String,
        );
      case 'festivals':
        final year = (params['year'] as num).toInt();
        final lat = (params['latitude'] as num).toDouble();
        final lon = (params['longitude'] as num).toDouble();
        final res = service.getYearlyFestivals(
          year,
          lat,
          lon,
          calendarType:
              (params['calendar_type'] ?? params['calendarType'] ?? 'amanta')
                  .toString(),
        );
        final count = (res['items'] as List?)?.length ?? 0;
        print('Worker: found $count festival entries for $year');
        return res;
      case 'vrats':
        final year = (params['year'] as num).toInt();
        final lat = (params['latitude'] as num).toDouble();
        final lon = (params['longitude'] as num).toDouble();
        final res = service.getYearlyVrats(
          year,
          lat,
          lon,
          calendarType:
              (params['calendar_type'] ?? params['calendarType'] ?? 'amanta')
                  .toString(),
        );
        final count = (res['items'] as List?)?.length ?? 0;
        print('Worker: found $count vrat entries for $year');
        return res;
      case 'shraddha':
        return service.getYearlyShraddha(
          (params['year'] as num).toInt(),
          (params['latitude'] as num).toDouble(),
          (params['longitude'] as num).toDouble(),
        );
      case 'detail':
        return service.getDailyPanchang(
          date: DateTime.parse(params['date'] as String),
          latitude: (params['latitude'] as num).toDouble(),
          longitude: (params['longitude'] as num).toDouble(),
        );
      case 'month':
        return service.getMonthCalendar(
          year: (params['year'] as num).toInt(),
          month: (params['month'] as num).toInt(),
          latitude: (params['latitude'] as num).toDouble(),
          longitude: (params['longitude'] as num).toDouble(),
          calendarType:
              (params['calendar_type'] ?? params['calendarType'] ?? 'amanta')
                  .toString(),
        );
      case 'periods':
        return service.getCalendarPeriodWindowsRange(
          fromYear: (params['fromYear'] as num).toInt(),
          fromMonth: (params['fromMonth'] as num).toInt(),
          toYear: (params['toYear'] as num).toInt(),
          toMonth: (params['toMonth'] as num).toInt(),
        );
      case 'eclipses':
        return service.getEclipses(
          startYear: (params['startYear'] as num).toInt(),
          endYear: (params['endYear'] as num).toInt(),
          latitude: (params['latitude'] as num).toDouble(),
          longitude: (params['longitude'] as num).toDouble(),
          timezone: (params['timezone'] as String?) ?? 'Asia/Kolkata',
        );
      default:
        throw Exception('Unknown worker task: $type');
    }
  } catch (e, st) {
    print('CRITICAL Error in PanchangWorker ($type): $e');
    print(st);
    rethrow;
  }
}
