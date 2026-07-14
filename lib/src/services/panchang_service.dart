import 'dart:async';
import 'dart:io';
import 'dart:isolate';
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
import 'package:nirnay_flutter/src/engine/bhadra.dart';
import 'package:nirnay_flutter/src/engine/civil_calendar.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';
import 'package:nirnay_flutter/src/engine/festival_rule_engine.dart';
import 'package:nirnay_flutter/src/engine/muhurta_engine.dart';
import 'package:nirnay_flutter/src/engine/classical_periods.dart';
import 'package:nirnay_flutter/src/engine/festival_data.dart';
import 'package:nirnay_flutter/src/engine/jme_extensions.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';

class PanchangService {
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

  /// Serial execution queue for background tasks to avoid native thread conflicts.
  static Future<void> _taskQueue = Future.value();

  static Future<T> computeTask<T>(
    String taskType,
    Map<String, dynamic> params,
    String? jplKernelPath,
  ) async {
    // Chain tasks to ensure serial execution
    final completer = Completer<T>();
    _taskQueue = _taskQueue.then((_) async {
      try {
        final result = await _executeIsolate(taskType, params, jplKernelPath);
        completer.complete(result as T);
      } catch (e) {
        completer.completeError(e);
      }
    });
    return completer.future;
  }

  static Future<dynamic> _executeIsolate(
    String taskType,
    Map<String, dynamic> params,
    String? jplKernelPath,
  ) {
    final payload = {
      'type': taskType,
      'params': params,
      'jplPath': jplKernelPath,
    };
    return Isolate.run(() => _panchangWorker(payload));
  }

  PanchangService(this.jme)
      : sunService = SunService(jme),
        panchanga = PanchangaEngine(),
        nirnaya = KalaNirnayaEngine(0.0, 0.0),
        eclipseService = EclipseService(jme),
        hinduMonthService = HinduMonthService(SunService(jme)),
        solarWindows = SolarWindowBuilder(SunService(jme)),
        windowBuilder = WindowBuilder(SunService(jme)),
        civilWindows = CivilWindowBuilder(),
        ruleEngine = FestivalRuleEngine(),
        classicalPeriods = ClassicalPeriodsEngine(jme);

  List<Map<String, dynamic>> _filterWindowsToRange(
    List<Map<String, dynamic>> source,
    double rangeStartJd,
    double rangeEndJd,
  ) {
    return source
        .where((window) =>
            (window['start_jd'] as double) < rangeEndJd &&
            (window['end_jd'] as double) > rangeStartJd)
        .toList(growable: false);
  }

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
  }) {
    return windows.map((window) {
      final rawIndex = window['index'] as int;
      final formattedIndex = indexTransform?.call(rawIndex) ?? rawIndex;
      final formatted = <String, dynamic>{
        'name': nameBuilder(rawIndex),
        'alias': aliasBuilder?.call(rawIndex),
        'start_jd': window['start_jd'],
        'end_jd': window['end_jd'],
        'start_iso':
            OutputFormatter.formatJdIso(jme, window['start_jd'] as double),
        'end_iso': OutputFormatter.formatJdIso(jme, window['end_jd'] as double),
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
    final nakshatraPadas =
        (snapshot['Nakshatra_Padas'] as List?)?.cast<Map<String, dynamic>>() ??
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
            monthAmanta: hinduCalendar['Month_Amanta']?.toString(),
            paksha: tithi['paksha']?.toString(),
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
            monthAmanta: hinduCalendar['Month_Amanta']?.toString(),
            paksha: tithi['paksha']?.toString(),
          )
        : null;

    Map<String, dynamic>? parana;
    if (phaseTithi == 11) {
      final dvadashiEndJd = _findTithiWindowEnd(windows, tithiNumber + 1);
      if (dvadashiEndJd != null) {
        parana = _buildEkadashiParanaPayload(
          dvadashiStartJd: tithiEndJd,
          dvadashiEndJd: dvadashiEndJd,
          sunriseJd: nextSunriseJd,
          startsTomorrow: true,
          monthAmanta: hinduCalendar['Month_Amanta']?.toString(),
          paksha: tithi['paksha']?.toString(),
          nakshatraPadas: nakshatraPadas,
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
        nakshatraPadas: nakshatraPadas,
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
    List<String> guidanceKeys = [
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
        normalizedMonth.replaceAll(RegExp(r'[^A-Za-z]'), '').toLowerCase();

    if (phaseTithi == 11 &&
        paksha == 'Shukla' &&
        normalizedMonth == 'kartika') {
      guidanceKeys.add('satsangi_prabodhini_strict_fast_guidance');
    }

    return {
      'profile': 'satsangi_jeevan_ekadashi',
      'guidance_keys': guidanceKeys,
      'guidance': guidanceKeys.map((k) => _nirnayaLabel(k)).toList(),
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

  Map<String, Map<String, String>> _formatTwilights(
      Map<String, Map<String, double>> raw) {
    Map<String, Map<String, String>> formatted = {};
    raw.forEach((key, value) {
      formatted[key] = {
        'dawn': OutputFormatter.formatJdTime(jme, value['dawn'] ?? 0.0),
        'dusk': OutputFormatter.formatJdTime(jme, value['dusk'] ?? 0.0),
      };
    });
    return formatted;
  }

  Map<String, String> _formatSolarTransits(Map<String, double> raw) {
    return {
      'noon': OutputFormatter.formatJdTime(jme, raw['solar_noon'] ?? 0.0),
      'midnight':
          OutputFormatter.formatJdTime(jme, raw['solar_midnight'] ?? 0.0),
    };
  }

  Map<String, dynamic> _buildEkadashiParanaPayload({
    required double dvadashiStartJd,
    required double dvadashiEndJd,
    required double sunriseJd,
    required bool startsTomorrow,
    required List<Map<String, dynamic>> nakshatraPadas,
    String? monthAmanta,
    String? paksha,
    double? paranaDaySunsetJd,
  }) {
    final activeRestrictions =
        nirnaya.activeRestrictedNakshatraPadas(monthAmanta, paksha);
    final hariVasaraEndJd =
        dvadashiStartJd + ((dvadashiEndJd - dvadashiStartJd) / 4.0);
    final restrictedWindows = _collectEkadashiRestrictedWindows(
      nakshatraPadas,
      math.max(sunriseJd, hariVasaraEndJd),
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

  Map<String, dynamic> _localizeViddhaAnalysis(Map<String, dynamic> analysis) {
    return {
      ...analysis,
      'status_label': _nirnayaLabel(analysis['status']?.toString()),
      'tithi_name_label': analysis['tithi_name']?.toString(),
    };
  }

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
  }) {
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

    final riseSet = sunService.getSunriseSunsetJd(startJd, lat, lon);
    final previousRiseSet =
        sunService.getSunriseSunsetJd(startJd - 1.0, lat, lon);
    final nextRiseSet = sunService.getSunriseSunsetJd(startJd + 1.0, lat, lon);
    sunrise = riseSet['sunrise']!;
    sunset = riseSet['sunset']!;
    previousSunrise = previousRiseSet['sunrise']!;
    nextSunrise = nextRiseSet['sunrise']!;

    // Festival/vrat resolution needs Moonset_JD for Chandra Darshana
    // visibility, so lightweight snapshots must still carry moonrise/moonset.
    final Map<String, double?> moonRiseSet =
        sunService.getMoonriseMoonsetJd(startJd, lat, lon);
    final Map<String, double?> previousMoonRiseSet =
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
    final previousSunset = previousRiseSet['sunset']!;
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
    final Map<String, dynamic> hinduMonth =
        hinduMonthService.getTrueHinduMonth(sunrise);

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

    if (lightweight) {
      nakshatraPadaWindows = const [];
      yogaWindows = const [];
      karanaWindows = const [];
    } else {
      nakshatraPadaWindows = _filterWindowsToRange(
        windowBuilder.buildNakshatraPadaWindows(
            sunrise - 0.5, nextSunrise + 0.5),
        sunrise,
        nextSunrise,
      );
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
      final wStart = (w['start_jd'] as double);
      final wEnd = (w['end_jd'] as double);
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

    int? nakshatraPada;
    if (!lightweight) {
      nakshatraPada = panchanga.calculateNakshatraPada(moonLonAtSunrise);
    }

    final currentSign =
        (sunService.getBodyLongitude(startJd, JME_BODY_SUN) / 30).floor();
    final nextSign =
        (sunService.getBodyLongitude(endJd, JME_BODY_SUN) / 30).floor();
    final moonriseDate = moonRiseSet['moonrise'] != null
        ? OutputFormatter.formatJdLocalDate(jme, moonRiseSet['moonrise']!)
        : null;
    final moonsetDate = moonRiseSet['moonset'] != null
        ? OutputFormatter.formatJdLocalDate(jme, moonRiseSet['moonset']!)
        : null;
    final moonsetDayRelation = moonriseDate != null && moonsetDate != null
        ? (moonriseDate == moonsetDate ? 'same_day' : 'next_day')
        : null;

    final samvatMap =
        CivilCalendarService.getSamvat(civilDate.year, civilDate.month);
    final vikramSamvat = samvatMap['Vikram_Samvat'] as int;
    final sakaSamvat = samvatMap['Saka_Samvat'] as int;
    final kaliSamvat = CivilCalendarService.getKaliSamvat(vikramSamvat);
    final gujaratiSamvat = CivilCalendarService.getGujaratiSamvat(
        vikramSamvat, hinduMonth['Amanta_Index']);
    final samvatsara = CivilCalendarService.getSamvatsara(vikramSamvat);
    final samvatsaraNorth =
        CivilCalendarService.getSamvatsaraNorth(vikramSamvat);
    // Existing fields only: nirayana Ayana/Ritu from sidereal sunrise sun.
    final ayana = CivilCalendarService.getAyana(sunLonAtSunrise);
    final ritu = CivilCalendarService.getRitu(sunLonAtSunrise);
    final ayanamsaDeg = jme.bindings.jme_get_ayanamsa(sunrise);
    final sayanaSunLon = AstroMath.normalize(sunLonAtSunrise + ayanamsaDeg);
    final sayanaAyana = CivilCalendarService.getAyana(sayanaSunLon);
    final sayanaRitu = CivilCalendarService.getRitu(sayanaSunLon);

    final snapshot = {
      'Tithi': {
        'index': tithiIndex,
        'name': OutputFormatter.tithiNameEn(tithiIndex),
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
        'pada': nakshatraPada ?? 1,
      },
      'Yoga': {
        'index': yogaIndex + 1,
        'name': OutputFormatter.yogaName(yogaIndex),
      },
      'Karana': {
        'index': karanaIndex,
        'name': OutputFormatter.karanaName(karanaIndex),
      },
      'Sun_Sign': OutputFormatter.signName((sunLonAtSunrise / 30).floor()),
      'Sun_Sign_Index': (sunLonAtSunrise / 30).floor(),
      'Moon_Sign': OutputFormatter.signName((moonLonAtSunrise / 30).floor()),
      'Moon_Sign_Index': (moonLonAtSunrise / 30).floor(),
      'Hindu_Calendar': {
        'Ayana': ayana,
        'Ritu': ritu,
        'Sayana_Ayana': sayanaAyana,
        'Sayana_Ritu': sayanaRitu,
        'Vikram_Samvat': vikramSamvat,
        'Gujarati_Samvat': gujaratiSamvat,
        'Saka_Samvat': sakaSamvat,
        'Kali_Samvat': kaliSamvat,
        'Samvatsara': samvatsara,
        'Samvatsara_North': samvatsaraNorth,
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
          ? []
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
        'sunrise_jd': sunrise,
        'previous_sunrise_jd': previousSunrise,
        'previous_sunset_jd': previousSunset,
        'sunset_jd': sunset,
        'next_sunrise_jd': nextSunrise,
        'next_sunset_jd': nextRiseSet['sunset']!,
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
        'sankranti_rashi':
            currentSign != nextSign ? (currentSign + 1) % 12 : null,
      },
      'Active_Nakshatra_Window': activeNakshatraWindow,
      'Nakshatra_Windows_Raw': nakshatraWindows,
      'Tithi_Windows': _formatNamedWindows(
        tithiWindows,
        (index) => OutputFormatter.tithiNameEn(index),
        indexTransform: (index) => index,
        phaseIndexTransform: (index) => index > 15 ? index - 15 : index,
        aliasBuilder: (index) => OutputFormatter.tithiAlias(index),
      ),
      'Nakshatra_Windows': _formatNamedWindows(
        nakshatraWindows,
        (index) => OutputFormatter.nakshatraName(index),
        indexTransform: (index) => index + 1,
        aliasBuilder: (index) => OutputFormatter.nakshatraAlias(index),
      ),
      'Nakshatra_Padas': _formatNamedWindows(
        nakshatraPadaWindows,
        (index) => OutputFormatter.nakshatraPadaName(index),
      ),
      'Yoga_Windows': _formatNamedWindows(
        yogaWindows,
        (index) => OutputFormatter.yogaName(index),
        indexTransform: (index) => index + 1,
      ),
      'Karana_Windows': _formatNamedWindows(
        karanaWindows,
        (index) => OutputFormatter.karanaName(index),
      ),
    };

    return _decorateSnapshotWithEkadashiObservance(snapshot);
  }

  /// 3. Yearly Festivals (The third API)
  Map<String, dynamic> getYearlyFestivals(int year, double lat, double lon) {
    return _resolveYearlyRules(year, lat, lon, isVratOnly: false);
  }

  /// 4. Yearly Vrats (The fourth API)
  Map<String, dynamic> getYearlyVrats(int year, double lat, double lon) {
    return _resolveYearlyRules(year, lat, lon, isVratOnly: true);
  }

  /// 5. High-Precision Daily Panchang (For Details)
  Map<String, dynamic> getDailyPanchang({
    required DateTime date,
    required double latitude,
    required double longitude,
  }) {
    final snapshot =
        _getDailySnapshot(date, latitude, longitude, lightweight: false);

    final hasExplicitTime = date.hour != 0 ||
        date.minute != 0 ||
        date.second != 0 ||
        date.millisecond != 0 ||
        date.microsecond != 0;

    final liveMomentJd = hasExplicitTime ? _toJd(date) : null;
    final liveSunSign = liveMomentJd != null
        ? OutputFormatter.signName(
            (sunService.getBodyLongitude(liveMomentJd, JME_BODY_SUN) / 30)
                .floor(),
          )
        : snapshot['Sun_Sign'];
    final liveMoonSign = liveMomentJd != null
        ? OutputFormatter.signName(
            (sunService.getBodyLongitude(liveMomentJd, JME_BODY_MOON) / 30)
                .floor(),
          )
        : snapshot['Moon_Sign'];

    // Muhurta Engine Calculations
    final sunriseDt = jme
        .jdToUtcDateTime(snapshot['Resolution_Context']['sunrise_jd'])
        .toLocal();
    final sunsetDt = jme
        .jdToUtcDateTime(snapshot['Resolution_Context']['sunset_jd'])
        .toLocal();
    final nextSunriseDt = jme
        .jdToUtcDateTime(snapshot['Resolution_Context']['next_sunrise_jd'])
        .toLocal();
    final weekday = sunriseDt.weekday % 7; // 0 = Sunday
    final muhurtaEngine = MuhurtaEngine(jme);
    final ayanamsa = jme.bindings
        .jme_get_ayanamsa(snapshot['Resolution_Context']['sunrise_jd']);

    return {
      ...snapshot,
      'Sun_Sign': liveSunSign,
      'Moon_Sign': liveMoonSign,
      'sun_sign': liveSunSign,
      'moon_sign': liveMoonSign,
      'twilight_phases': _formatTwilights(sunService.getTwilightTimesJd(
          snapshot['Resolution_Context']['sunrise_jd'], latitude, longitude)),
      'solar_transits': _formatSolarTransits(sunService.getSolarTransitsJd(
          snapshot['Resolution_Context']['sunrise_jd'], latitude, longitude)),
      'classical_karmakala':
          ClassicalPeriodsEngine(jme).calculateAllSpecialWindows(
        snapshot['Resolution_Context']['previous_sunset_jd'] ?? 0.0,
        snapshot['Resolution_Context']['sunrise_jd'],
        snapshot['Resolution_Context']['sunset_jd'],
        snapshot['Resolution_Context']['next_sunrise_jd'],
        weekday,
        snapshot['Tithi']['index'],
        nakshatraWindows: (snapshot['Nakshatra_Windows_Raw'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            const [],
      ),
      'classical_karmakala_details':
          ClassicalPeriodsEngine(jme).calculateKarmakalaPayload(
        previousSunsetJd:
            snapshot['Resolution_Context']['previous_sunset_jd'] ?? 0.0,
        sunriseJd: snapshot['Resolution_Context']['sunrise_jd'],
        sunsetJd: snapshot['Resolution_Context']['sunset_jd'],
        nextSunriseJd: snapshot['Resolution_Context']['next_sunrise_jd'],
        weekday: weekday,
        tithiIndex: snapshot['Tithi']['index'],
        nakshatraWindows: (snapshot['Nakshatra_Windows_Raw'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            const [],
      ),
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
      'lagna_table': muhurtaEngine.calculateLagnaTable(
          sunriseDt, sunsetDt, nextSunriseDt, ayanamsa, latitude, longitude),
    };
  }

  Map<String, dynamic> _resolveYearlyRules(int year, double lat, double lon,
      {required bool isVratOnly, int? month}) {
    final List<Map<String, dynamic>> items = [];
    final Set<String> seen = {};

    DateTime startReq =
        month != null ? DateTime(year, month, 1) : DateTime(year, 1, 1);
    DateTime endReq =
        month != null ? DateTime(year, month + 1, 0) : DateTime(year, 12, 31);

    // Expand the resolution range by 3 days to resolve boundary-crossing relative day/parent rules
    DateTime startRes = startReq.subtract(const Duration(days: 3));
    DateTime endRes = endReq.add(const Duration(days: 3));

    // 1. Pre-calculate snapshots (Lightweight mode) for expanded range
    final Map<String, Map<String, dynamic>> snapshots = {};
    for (DateTime d = startRes.subtract(const Duration(days: 2));
        d.isBefore(endRes.add(const Duration(days: 2)));
        d = d.add(const Duration(days: 1))) {
      final dateStr = d.toIso8601String().split('T').first;
      final cacheKey =
          '$dateStr|${lat.toStringAsFixed(6)}|${lon.toStringAsFixed(6)}|light';
      snapshots[dateStr] = _snapshotCache.putIfAbsent(
        cacheKey,
        () => _getDailySnapshot(d, lat, lon, lightweight: true),
      );
    }

    // 2. Resolve Major Rules (Festivals/Major Vrats) for expanded range
    _expandFestivalRules().forEach((name, rules) {
      final bool isFastingRule = rules['fasting'] == true;
      final String ruleType = rules['type']?.toString() ?? 'tithi';

      if (!isVratOnly && isFastingRule) return;
      if (isVratOnly && !isFastingRule) return;
      if (isVratOnly && ruleType == 'weekday') return;

      for (DateTime date = startRes;
          date.isBefore(endRes.add(const Duration(days: 1)));
          date = date.add(const Duration(days: 1))) {
        final String dateStr = date.toIso8601String().split('T')[0];
        final String tomorrowStr =
            date.add(const Duration(days: 1)).toIso8601String().split('T')[0];

        final todayDetails = snapshots[dateStr]!;
        final tomorrowDetails = snapshots[tomorrowStr]!;
        final currentAmantaMonth =
            todayDetails['Hindu_Calendar']['Month_Amanta']?.toString();

        // Adhika Maas Filtering
        final String type = ruleType;
        final calendar =
            todayDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
        final bool isAdhika = calendar['Is_Adhika'] == true;
        final bool adhikaAllowed =
            rules['allow_adhika'] == true || rules['allows_adhika'] == true;
        final bool adhikaOnly = rules['adhika_only'] == true;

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
        if (hasMonthRule && !ruleEngine.monthRuleMatches(rules, calendar)) {
          final tomorrowCalendar =
              tomorrowDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
                  const {};
          final karmakalaType =
              (rules['karmakala_type'] ?? 'sunrise').toString();
          final isClassicalForMonth = _usesClassicalResolver(rules);
          final canResolveAcrossMonthBoundary = isClassicalForMonth &&
              karmakalaType != 'sunrise' &&
              karmakalaType != 'arunodaya' &&
              ruleEngine.monthRuleMatches(rules, tomorrowCalendar);
          if (!canResolveAcrossMonthBoundary) {
            continue;
          }
        }

        final bool isClassical = _usesClassicalResolver(rules);
        final bool isNakshatra = rules['nakshatra_only'] == true;

        bool isMatched = false;
        String observanceDateStr = '';
        Map<String, dynamic>? resolved;

        if (isNakshatra) {
          resolved = ruleEngine.resolveNakshatraBasedFestival(
              name, rules, date, todayDetails, tomorrowDetails);
          if (resolved != null) {
            observanceDateStr = resolved['observance_date'] as String;
            isMatched = observanceDateStr == dateStr;
          }
        } else if (isClassical) {
          resolved = ruleEngine.resolveMajorFestival(
              name, rules, date, todayDetails, tomorrowDetails);
          if (resolved != null) {
            observanceDateStr = resolved['observance_date'] as String;
            final decisionMeta =
                (resolved['decision'] as Map<String, dynamic>?) ?? const {};
            isMatched = rules['chandra_darshana_visibility'] == true ||
                decisionMeta['winning_reason_key'] == 'kshaya_next_day' ||
                decisionMeta['winning_reason'] == 'kshaya_next_day' ||
                observanceDateStr == dateStr;

            // Suppress second-day Pradosh when previous civil day already won
            // the same tithi interval (panchang-core previousDayAlreadyWonSamePradoshInterval).
            if (isMatched &&
                observanceDateStr == dateStr &&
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

            // Validate that if target date is different and the rule type is tithi,
            // the target date's Is_Adhika status matches what the rule expects.
            if (isMatched && observanceDateStr != dateStr && type == 'tithi') {
              final targetDetails = snapshots[observanceDateStr];
              if (targetDetails != null) {
                final targetCalendar =
                    targetDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
                        const {};
                final bool targetIsAdhika = targetCalendar['Is_Adhika'] == true;
                if (targetIsAdhika && !adhikaAllowed && !adhikaOnly) {
                  isMatched = false;
                }
                if (!targetIsAdhika && adhikaOnly) {
                  isMatched = false;
                }
              }
            }
          }
        } else {
          // Standard / non-classical rule
          if (ruleEngine.matchesFestivalRules(date, rules, todayDetails)) {
            isMatched = true;
            observanceDateStr = dateStr;
          }
        }

        if (isMatched) {
          if ((rules['require_vaishnava_ekadashi_today'] ?? false) == true) {
            final vaishnava = (todayDetails['Ekadashi_Observance']
                        as Map<String, dynamic>?)?['ekadashi_vaishnava']
                    as Map<String, dynamic>? ??
                const {};
            if (vaishnava['fasting_day'] != 'Today') {
              continue;
            }
          }

          String displayName = name;
          String displayDesc = rules['description'] ?? '';
          String displayDeity = rules['deity'] ?? '';

          // After Pradosh weekday classification, identity key becomes the named weekday form.
          var identityKey = name;
          if (name == 'Pradosh Vrat' && resolved != null) {
            final dateObj = DateTime.parse(resolved['observance_date']);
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
          } else {
            displayName = _localizedFestivalName(name);
          }

          final itemDateStr =
              observanceDateStr.isNotEmpty ? observanceDateStr : dateStr;
          final String uniqueKey = "${identityKey}_$itemDateStr";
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
              'aliases': rules['aliases'],
              'is_major': isClassical || isNakshatra,
              'date': itemDateStr,
              'standard_date': resolved?['standard_date'],
              'observance_note': resolved?['observance_note'],
              'decision': resolved,
              'rules_applied': resolved ?? rules,
              'detail': {
                if (tIdx != null) 'tithi_index': tIdx,
                if (tIdx != null)
                  'tithi_name': OutputFormatter.tithiNameEn(tIdx),
                'Month_Amanta': currentAmantaMonth,
              },
            };
            items.add(_withFestivalTimingWindow(itemObj));
          }
        }
      }
    });

    // Port of panchang-core FestivalService::appendDerivedVaishnavaObservances
    // for non-vrat Adhika/Purushottam month boundary observances.
    if (!isVratOnly) {
      for (DateTime date = startRes;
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
      for (DateTime date = startRes;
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
        if (todayVaishnava['fasting_day'] == 'Today') {
          final uniqueKey = 'ISKCON Ekadashi_$dateStr';
          if (!seen.contains(uniqueKey)) {
            seen.add(uniqueKey);
            items.add({
              'name': 'ISKCON Ekadashi',
              'original_name': 'ISKCON Ekadashi',
              'date': dateStr,
              'description':
                  'Vaishnava / ISKCON Ekadashi fasting day resolved from sunrise and Arunodaya rules',
              'deity': 'Vishnu',
              'aliases': const ['Vaishnava Ekadashi'],
              'fasting': true,
              'is_major': true,
              'observance_note':
                  'Derived from Vaishnava Ekadashi observance rules',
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

        final yesterdayVaishnava = (yesterdayDetails?['Ekadashi_Observance']
                    as Map<String, dynamic>?)?['ekadashi_vaishnava']
                as Map<String, dynamic>? ??
            const {};
        if (yesterdayVaishnava['fasting_day'] == 'Tomorrow_Mahadvadashi') {
          final uniqueKey = 'Mahadwadashi_$dateStr';
          if (!seen.contains(uniqueKey)) {
            seen.add(uniqueKey);
            items.add({
              'name': 'Mahadwadashi',
              'original_name': 'Mahadwadashi',
              'date': dateStr,
              'description':
                  'Mahadwadashi fasting day derived from Vaishnava Ekadashi observance rules when fast shifts to Dwadashi',
              'deity': 'Vishnu',
              'aliases': const ['Vaishnava Mahadwadashi'],
              'fasting': true,
              'is_major': true,
              'observance_note':
                  'Derived from Vaishnava Ekadashi observance rules',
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
      }
    }

    // 4. Post-process: Append relative day-after / day-before festivals
    final List<Map<String, dynamic>> relativeItems = [];
    _expandFestivalRules().forEach((festName, rules) {
      if (rules['type'] == 'day_after') {
        final bool isFastingRule = rules['fasting'] == true;
        if (!isVratOnly && isFastingRule) return;
        if (isVratOnly && !isFastingRule) return;

        final String parentName = rules['parent_festival'] ?? '';
        final int daysAfter = rules['days_after'] ?? 1;
        if (parentName.isEmpty) return;

        final List<Map<String, dynamic>> parentCandidates = [];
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
          if (itemMatchesParent(item)) {
            parentCandidates.add(item);
          }
        }

        // If parent not found, resolve it on the fly
        if (parentCandidates.isEmpty &&
            _expandFestivalRules().containsKey(parentName)) {
          final parentRules = _expandFestivalRules()[parentName]!;
          final String parentRuleType =
              parentRules['type']?.toString() ?? 'tithi';
          final bool isParentClassical = _usesClassicalResolver(parentRules);
          final bool isParentNakshatra = parentRules['nakshatra_only'] == true;

          for (DateTime d = startRes;
              d.isBefore(endRes.add(const Duration(days: 1)));
              d = d.add(const Duration(days: 1))) {
            final String dStr = d.toIso8601String().split('T')[0];
            final String tomStr =
                d.add(const Duration(days: 1)).toIso8601String().split('T')[0];
            if (!snapshots.containsKey(dStr) || !snapshots.containsKey(tomStr))
              continue;

            final todayDet = snapshots[dStr]!;
            final tomorrowDet = snapshots[tomStr]!;
            final calendar =
                todayDet['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};

            final String parentType = parentRuleType;
            final bool pIsAdhika = calendar['Is_Adhika'] == true;
            final bool pAdhikaAllowed = parentRules['allow_adhika'] == true ||
                parentRules['allows_adhika'] == true;
            final bool pAdhikaOnly = parentRules['adhika_only'] == true;

            if (parentType == 'tithi') {
              if (pIsAdhika && !pAdhikaAllowed && !pAdhikaOnly) continue;
              if (!pIsAdhika && pAdhikaOnly) continue;
            }
            if (ruleEngine.monthRuleExcluded(parentRules, calendar)) continue;

            final hasMonthRule = parentRules['month_amanta'] != null ||
                parentRules['month_purnimanta'] != null ||
                parentRules['allowed_months_amanta'] != null ||
                parentRules['allowed_months_purnimanta'] != null;
            if (hasMonthRule &&
                !ruleEngine.monthRuleMatches(parentRules, calendar)) {
              final tomorrowCalendar =
                  tomorrowDet['Hindu_Calendar'] as Map<String, dynamic>? ??
                      const {};
              final karmakalaType =
                  (parentRules['karmakala_type'] ?? 'sunrise').toString();
              final isClassicalForMonth = _usesClassicalResolver(parentRules);
              final canResolveAcrossMonthBoundary = isClassicalForMonth &&
                  karmakalaType != 'sunrise' &&
                  karmakalaType != 'arunodaya' &&
                  ruleEngine.monthRuleMatches(parentRules, tomorrowCalendar);
              if (!canResolveAcrossMonthBoundary) continue;
            }

            Map<String, dynamic>? resolved;
            String observanceDateStr = '';
            bool isMatched = false;

            if (isParentNakshatra) {
              resolved = ruleEngine.resolveNakshatraBasedFestival(
                  parentName, parentRules, d, todayDet, tomorrowDet);
              if (resolved != null) {
                observanceDateStr = resolved['observance_date'] as String;
                isMatched = observanceDateStr == dStr;
              }
            } else if (isParentClassical) {
              resolved = ruleEngine.resolveMajorFestival(
                  parentName, parentRules, d, todayDet, tomorrowDet);
              if (resolved != null) {
                observanceDateStr = resolved['observance_date'] as String;
                final decisionMeta =
                    (resolved['decision'] as Map<String, dynamic>?) ?? const {};
                isMatched = parentRules['chandra_darshana_visibility'] ==
                        true ||
                    decisionMeta['winning_reason_key'] == 'kshaya_next_day' ||
                    decisionMeta['winning_reason'] == 'kshaya_next_day' ||
                    observanceDateStr == dStr;
              }
            } else {
              if (ruleEngine.matchesFestivalRules(d, parentRules, todayDet)) {
                isMatched = true;
                observanceDateStr = dStr;
              }
            }

            if (isMatched) {
              final finalDateStr =
                  observanceDateStr.isNotEmpty ? observanceDateStr : dStr;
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
              (parentItem['standard_date'] ?? parentItem['date']) as String;
          final parentDate = DateTime.parse(parentDateStr);
          // days_after == 0 (e.g. Chandan Yatra Begins) shares the parent civil day.
          final childDate = daysAfter == 0
              ? parentDate
              : parentDate.add(Duration(days: daysAfter));
          final childDateStr = childDate.toIso8601String().split('T').first;

          if (childDate.isBefore(startRes) || childDate.isAfter(endRes)) {
            continue;
          }

          final String note = daysAfter == 0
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
          final uniqueKey = "${festName}_$childDateStr";
          if (!seen.contains(uniqueKey)) {
            relativeItems.add(_withFestivalTimingWindow(itemObj));
            seen.add(uniqueKey);
          }
        }
      }
    });
    items.addAll(relativeItems);

    // Apply consolidation to prevent adjacent double observances and yearly single exceptions
    var consolidated = _consolidateAdjacentFestivalsByWinningScore(items);
    consolidated = _suppressRegularEkadashiOnAdhikaEkadashiDays(consolidated);
    consolidated = _consolidateYearlySingleObservanceFestivals(consolidated);
    // Alias-based deduplication (matches PHP FestivalService post-processing)
    consolidated = _deduplicateByAliasPerDate(consolidated);

    // Filter items to only keep those within the requested range (excluding the padding days)
    final String startReqStr = startReq.toIso8601String().split('T').first;
    final String endReqStr = endReq.toIso8601String().split('T').first;
    consolidated = consolidated.where((item) {
      final String dateStr = item['date'] as String;
      return dateStr.compareTo(startReqStr) >= 0 &&
          dateStr.compareTo(endReqStr) <= 0;
    }).toList();

    consolidated
        .sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

    // Identity counts use name_key (canonical), matching panchang-core OutputGeneratorService.
    final finalNames = consolidated
        .map((item) => (item['name_key'] ??
            item['original_name'] ??
            item['name']) as String)
        .toSet();
    final finalDates =
        consolidated.map((item) => item['date'] as String).toSet();
    final recurringWeekdayVrats =
        isVratOnly ? _buildRecurringWeekdayVrats() : <Map<String, dynamic>>[];

    final uniqueCount = {
      ...finalNames,
      ...recurringWeekdayVrats
          .map((item) => (item['name_key'] ?? item['name']) as String),
    }.length;

    return {
      'items': consolidated,
      if (isVratOnly) 'recurring_weekday_vrats': recurringWeekdayVrats,
      'metadata': {
        'total_festivals': uniqueCount,
        if (isVratOnly) 'total_vrats': uniqueCount,
        if (isVratOnly) 'recurring_weekday_vrats': recurringWeekdayVrats,
        'day_count': finalDates.length,
        'entry_count': consolidated.length,
        'year': year,
      }
    };
  }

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
        'aliases': rules['aliases'] ?? const [],
        'calculation_basis': {
          'type': 'weekday',
          'weekday': {
            'number': weekday,
            'name': _varaNames[weekday % 7],
            'english_name': _varaNames[weekday % 7],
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
      'aliases': const [],
      'is_major': true,
      'date': dateStr,
      'standard_date': dateStr,
      'observance_note': null,
      'decision': decision,
      'rules_applied': decision,
      'detail': const {},
    });
  }

  /// 1. Today's Complete Details (The first API)
  Map<String, dynamic> getTodayPanchang({
    required double latitude,
    required double longitude,
    required DateTime time,
    double elevation = 0.0,
  }) {
    final snapshot = _getDailySnapshot(time, latitude, longitude);

    // Resolve festivals and vrats for today
    final festivalData = _resolveYearlyRules(time.year, latitude, longitude,
        isVratOnly: false, month: time.month);
    final vratData = _resolveYearlyRules(time.year, latitude, longitude,
        isVratOnly: true, month: time.month);

    final isoDate = time.toIso8601String().split('T').first;
    final festivals = (festivalData['items'] as List)
        .cast<Map<String, dynamic>>()
        .where((f) => f['date'] == isoDate)
        .toList();
    final vrats = (vratData['items'] as List)
        .cast<Map<String, dynamic>>()
        .where((v) => v['date'] == isoDate)
        .toList();

    final eclipses = getEclipses(
      startYear: time.year,
      endYear: time.year,
      latitude: latitude,
      longitude: longitude,
      fromYear: time.year,
      fromMonth: time.month,
      toYear: time.year,
      toMonth: time.month,
    );

    bool isEclipse = false;
    for (final entry in eclipses.entries) {
      if (_ddMmYyyyToIso(entry.key) == isoDate) {
        isEclipse = true;
        break;
      }
    }

    final tithiIdx = snapshot['Tithi']['index'];
    final hinduCalendarBase =
        snapshot['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    final paksha = snapshot['Tithi']['paksha'] as String? ?? 'Shukla';
    final tithiDayNumber = tithiIdx > 15 ? tithiIdx - 15 : tithiIdx;

    return {
      'title': 'Today\'s Panchang',
      'metadata': {
        'time': time.toIso8601String(),
        'lat': latitude,
        'lon': longitude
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
      'twilight_phases': _formatTwilights(sunService.getTwilightTimesJd(
          snapshot['Resolution_Context']['sunrise_jd'], latitude, longitude)),
      'solar_transits': _formatSolarTransits(sunService.getSolarTransitsJd(
          snapshot['Resolution_Context']['sunrise_jd'], latitude, longitude)),
      'classical_karmakala':
          ClassicalPeriodsEngine(jme).calculateAllSpecialWindows(
        snapshot['Resolution_Context']['previous_sunset_jd'] ?? 0.0,
        snapshot['Resolution_Context']['sunrise_jd'],
        snapshot['Resolution_Context']['sunset_jd'],
        snapshot['Resolution_Context']['next_sunrise_jd'],
        time.weekday % 7,
        snapshot['Tithi']['index'],
        nakshatraWindows: (snapshot['Nakshatra_Windows_Raw'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            const [],
      ),
      'classical_karmakala_details':
          ClassicalPeriodsEngine(jme).calculateKarmakalaPayload(
        previousSunsetJd:
            snapshot['Resolution_Context']['previous_sunset_jd'] ?? 0.0,
        sunriseJd: snapshot['Resolution_Context']['sunrise_jd'],
        sunsetJd: snapshot['Resolution_Context']['sunset_jd'],
        nextSunriseJd: snapshot['Resolution_Context']['next_sunrise_jd'],
        weekday: time.weekday % 7,
        tithiIndex: snapshot['Tithi']['index'],
        nakshatraWindows: (snapshot['Nakshatra_Windows_Raw'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            const [],
      ),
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
  }) {
    Map<String, dynamic> monthData = {};
    int daysInMonth = DateTime(year, month + 1, 0).day;
    String monthKey =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

    // OPTIMIZATION: Instead of re-calculating the full year, just resolve rules
    // for this specific month range.
    final festivalData = _resolveYearlyRules(year, latitude, longitude,
        isVratOnly: false, month: month);
    final vratData = _resolveYearlyRules(year, latitude, longitude,
        isVratOnly: true, month: month);

    final List<Map<String, dynamic>> festivals =
        (festivalData['items'] as List).cast<Map<String, dynamic>>();
    final List<Map<String, dynamic>> vrats =
        (vratData['items'] as List).cast<Map<String, dynamic>>();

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
        ...entry.value,
      });
    }

    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d, 6, 0); // Sunrise proxy
      String dayKey =
          '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      monthData[dayKey] = _buildDailyCalendarPayload(
        date,
        latitude,
        longitude,
        festivals: festivalsByDate[dayKey] ?? const [],
        vrats: vratsByDate[dayKey] ?? const [],
        eclipses: eclipsesByDate[dayKey] ?? const [],
      );
    }

    return {monthKey: monthData};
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
      List<Map<String, dynamic>> windows) {
    return windows.map((w) {
      final res = <String, dynamic>{
        'name': w['name'],
        'start_iso': w.containsKey('start_jd')
            ? OutputFormatter.formatJdIso(jme, w['start_jd'])
            : w['start_iso'],
        'end_iso': w.containsKey('end_jd')
            ? OutputFormatter.formatJdIso(jme, w['end_jd'])
            : w['end_iso'],
      };
      if (w.containsKey('index')) {
        res['index'] = w['index'];
      }
      return res;
    }).toList();
  }

  /// Helper API: Get Calendar Period Windows Range
  Map<String, dynamic> getCalendarPeriodWindowsRange({
    required int fromYear,
    required int fromMonth,
    required int toYear,
    required int toMonth,
  }) {
    DateTime start = DateTime(fromYear, fromMonth, 1);
    DateTime end = DateTime(toYear, toMonth + 1, 0); // end of month
    double startJd = _toJd(start);
    double endJd = _toJd(end.add(const Duration(days: 1)));

    Map<String, dynamic> base = {
      'ayana_windows':
          _formatWindows(solarWindows.buildAyanaWindows(startJd, endJd)),
      'ritu_windows':
          _formatWindows(solarWindows.buildRituWindows(startJd, endJd)),
      'amanta_month_windows': _formatWindows(hinduMonthService
          .buildLunarMonthPeriodWindows(startJd, endJd, 0.0, 'Month_Amanta')),
      'purnimanta_month_windows': _formatWindows(
          hinduMonthService.buildLunarMonthPeriodWindows(
              startJd, endJd, 180.0, 'Month_Purnimanta')),
    };

    var civils = civilWindows.getAllCivilWindows(
        start, end.add(const Duration(days: 1)));
    civils.forEach((key, val) {
      base[key] = _formatWindows(val as List<Map<String, dynamic>>);
    });

    return base;
  }

  /// 5. Eclipses (The fifth API)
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
    final solarEvents = eclipseService.findSolarEclipses(
      startYear,
      endYear,
      latitude: latitude,
      longitude: longitude,
      timezone: timezone,
    );
    final lunarEvents = eclipseService.findLunarEclipses(
      startYear,
      endYear,
      latitude: latitude,
      longitude: longitude,
      timezone: timezone,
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

      final eventDateIso = event['date_iso'] as String?;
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
      final ritualBoundary =
          event['ritual_boundary'] as Map<String, dynamic>? ?? const {};
      final postEclipseRitual =
          event['post_eclipse_ritual'] as Map<String, dynamic>? ?? const {};

      result[event['date'] as String] = {
        'type': event['type'],
        'durations': _formatDuration(durationSeconds),
        'visibility_window': {
          'start': window['start'],
          'end': window['end'],
        },
        'sutak': {
          'applicable': sutak['applicable'],
          'start': sutak['start'],
          'end': sutak['end'],
          'relaxed_start': sutak['relaxed_start'],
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
          'visible_start': ritualBoundary['visible_start'],
          'visible_end': ritualBoundary['visible_end'],
          'sunrise': ritualBoundary['sunrise'],
          'sunset': ritualBoundary['sunset'],
          'rule': ritualBoundary['rule'],
        },
        'post_eclipse_ritual': {
          'applicable': postEclipseRitual['applicable'],
          'snana_required': postEclipseRitual['snana_required'],
          'fresh_food_after_eclipse':
              postEclipseRitual['fresh_food_after_eclipse'],
          'starts_after': postEclipseRitual['starts_after'],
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

  double _toJd(DateTime t) => jme.bindings.jme_julian_day(
      t.toUtc().year,
      t.toUtc().month,
      t.toUtc().day,
      t.toUtc().hour + t.toUtc().minute / 60.0 + t.toUtc().second / 3600.0,
      JME_CALENDAR_GREGORIAN);
  double _toJdStartOfDay(DateTime t) {
    DateTime localStart = DateTime(t.year, t.month, t.day);
    return _toJd(localStart);
  }

  List<Map<String, dynamic>> _consolidateAdjacentFestivalsByWinningScore(
      List<Map<String, dynamic>> items) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final entry in items) {
      final name = (entry["original_name"] ?? entry["name"]) as String;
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

          if (score < 0) {
            continue;
          }

          if (best == null ||
              _isStrongerFestivalDecision(
                  score, reason, reasonKey, date, vriddhiPreference, best)) {
            best = {
              'item': candidate,
              'score': score,
              'reason': reason,
              'reason_key': reasonKey,
              'date': date,
              'vriddhi_preference': vriddhiPreference,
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

  bool _isStrongerFestivalDecision(int score, String reason, String reasonKey,
      String date, String vriddhiPreference, Map<String, dynamic> best) {
    final bestScore = best['score'] as int;
    final bestReason = best['reason'] as String;
    final bestReasonKey = best['reason_key'] as String;
    final bestDate = best['date'] as String;
    final bestVriddhiPreference = best['vriddhi_preference'] as String;

    bool isChandraDarshanaReason(String r) => r.startsWith('chandra_darshana_');
    if (isChandraDarshanaReason(reasonKey) &&
        isChandraDarshanaReason(bestReasonKey)) {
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

  List<Map<String, dynamic>> _consolidateYearlySingleObservanceFestivals(
      List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return items;
    }

    const yearlySingleObservanceFestivals = {
      'Ganga Dussehra',
      'Samaveda Upakarma',
    };

    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final entry in items) {
      final name = (entry["original_name"] ?? entry["name"]) as String;
      if (!yearlySingleObservanceFestivals.contains(name)) {
        continue;
      }

      final yearStr = entry['date'].toString().substring(0, 4);
      final groupKey = "$name|$yearStr";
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

  /// Deduplicate festivals on the same date when they are mutual aliases.
  /// Matches PHP FestivalService post-processing (lines 5637-5667).
  /// Rule: if festival A's aliases list contains festival B's name, remove B.
  /// For mutual aliases, keep the one with fewer aliases (more specific).
  List<Map<String, dynamic>> _deduplicateByAliasPerDate(
      List<Map<String, dynamic>> items) {
    if (items.isEmpty) return items;

    // Group by date
    final byDate = <String, List<Map<String, dynamic>>>{};
    for (final item in items) {
      final date = item['date'] as String? ?? '';
      byDate.putIfAbsent(date, () => []).add(item);
    }

    final remove = <Map<String, dynamic>>{};

    for (final dayItems in byDate.values) {
      if (dayItems.length <= 1) continue;

      for (final fest in dayItems) {
        final name = fest['name'] as String? ?? '';
        final festRule = _expandFestivalRules()[name];
        final aliases = (festRule?['aliases'] as List?)?.cast<String>() ?? [];

        for (final other in dayItems) {
          final otherName = other['name'] as String? ?? '';
          if (name == otherName) continue;

          // If this festival's aliases include the other festival's name
          if (aliases.contains(otherName)) {
            final otherRule = _expandFestivalRules()[otherName];
            final otherAliases =
                (otherRule?['aliases'] as List?)?.cast<String>() ?? [];

            if (otherAliases.contains(name)) {
              // Mutual aliases: keep the one with fewer aliases (more specific)
              if (aliases.length < otherAliases.length) {
                remove.add(other); // remove the less specific one
              }
              // If same count or other has fewer, it will be handled in its own iteration
            } else {
              // One-directional: other is an alias of this; remove other
              remove.add(other);
            }
          }
        }
      }
    }

    if (remove.isEmpty) return items;
    return items.where((item) => !remove.contains(item)).toList();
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
    if (!isPradosh) return false;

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

  Map<String, Map<String, dynamic>> _expandFestivalRules() {
    final Map<String, Map<String, dynamic>> expanded = {};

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
Future<dynamic> _panchangWorker(Map<String, dynamic> request) async {
  final String type = request['type'];
  final Map<String, dynamic> params = request['params'];
  final String? jplPath = request['jplPath'];

  try {
    final jme = JmeEph();
    bool engineReady = false;

    if (jplPath != null && jplPath.isNotEmpty) {
      try {
        final file = File(jplPath);
        if (await file.exists()) {
          jme.configureEngine('JPL', jplFile: jplPath);
          engineReady = true;
          print('Worker ($type): Initialized JPL Engine with $jplPath');
        } else {
          print(
              'Worker ($type): JPL Kernel file not found at $jplPath, falling back to MOSHIER');
        }
      } catch (e) {
        print(
            'Worker ($type): Failed to initialize JPL Engine: $e. Falling back to MOSHIER');
      }
    }

    if (!engineReady) {
      jme.configureEngine('MOSHIER');
      print('Worker ($type): Initialized MOSHIER Engine');
    }

    final service = PanchangService(jme);

    switch (type) {
      case 'today':
        return service.getTodayPanchang(
          latitude: params['latitude'],
          longitude: params['longitude'],
          time: DateTime.parse(params['time']),
        );
      case 'festivals':
        final res = service.getYearlyFestivals(
          params['year'],
          params['latitude'],
          params['longitude'],
        );
        print(
            'Worker: found ${res['items'].length} festival entries for ${params['year']}');
        return res;
      case 'vrats':
        final res = service.getYearlyVrats(
          params['year'],
          params['latitude'],
          params['longitude'],
        );
        print(
            'Worker: found ${res['items'].length} vrat entries for ${params['year']}');
        return res;
      case 'detail':
        return service.getDailyPanchang(
          date: DateTime.parse(params['date']),
          latitude: params['latitude'],
          longitude: params['longitude'],
        );
      case 'month':
        return service.getMonthCalendar(
          year: params['year'],
          month: params['month'],
          latitude: params['latitude'],
          longitude: params['longitude'],
        );
      case 'eclipses':
        return service.getEclipses(
          startYear: params['startYear'],
          endYear: params['endYear'],
          latitude: params['latitude'],
          longitude: params['longitude'],
          timezone: params['timezone'],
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
