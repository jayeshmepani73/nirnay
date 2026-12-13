import 'dart:math' as math;

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/chandra_yallop.dart';
import 'package:nirnay_flutter/src/engine/kala_nirnaya.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';

class FestivalRuleEngine {
  FestivalRuleEngine({this.jme});
  static const double rakshaBandhanUdayaPurnimaThresholdMuhurtas = 3;

  // Dharma Sindhu / SJ 4.58 Govardhan thresholds (mirrors FestivalRuleConstants.php).
  // Below 9 dinamana-muhurtas after sunrise → Amavasya-viddha previous day.
  // ≥10 muhurtas → full later-Pratipada rites day.
  static const double govardhanPreviousViddhaFallbackBelowMuhurtas = 9;
  static const double govardhanLaterPratipadaFullRitesMuhurtas = 10;
  // Legacy alias kept for any external references.
  static const double govardhanSthulaChandraDarshanaMuhurtas = 9;
  // Chandra Darshana hybrid (mirrors FestivalRuleChandraDarshana.php production).
  static const int chandraDarshanaMaxPostAmavasyaEvenings = 6;
  static const double chandraDarshanaSs101EclipticMinDeg = 12;
  static const double chandraDarshanaDharmaSindhuAparahnaMinMuhurtas = 3;
  static const double chandraDarshanaDharmaSindhuPradoshaMinMuhurtas = 6;
  static const String chandraDarshanaYallopMinCategory = 'B';
  static const bool chandraDarshanaApplyDanjonGuard = true;

  // Nag Panchami (Shravana Krishna Panchami) is paraviddha: the reference keeps the Panchami
  // pierced by the Shashthi that spans at least 6 local dinamana-ghadis past sunrise.
  static const double nagPanchamiShashthiVedhaGhadi = 6;

  // Durgashtami / Bhavani Pragatya is paraviddha (navami-viddha): Ashtami spanning at least
  // 3 muhurtas past sunrise, otherwise Saptami-viddha previous day.
  static const double durgashtamiParaviddhaMuhurtas = 3;

  // Akshaya Tritiya purvahna: when Tritiya pervades purvahna on both days, second day only
  // if Tritiya spans at least 3 muhurtas past sunrise.
  static const double akshayaTritiyaPurvahnaMuhurtas = 3;

  // Anant Chaturdashi post-sunrise paraviddha: Chaturdashi spanning at least 2 muhurtas.
  static const double anantChaturdashiParaviddhaMuhurtas = 2;

  // Navaratri Pratipada starts when Pratipada lasts at least one dinamana-muhurta after sunrise.
  static const double navratriPratipadaMinMuhurtas = 1;

  // Durva Ashtami purvaviddha: Ashtami begins at least three dinamana-muhurtas before sunset.
  static const double durvaAshtamiPurvaviddhaMuhurtas = 3;

  // Vratni Purnima uses local daytime ghadis derived from dinamana.
  static const double purnimaVratChaturdashiThresholdGhadis = 18;

  static const Map<String, int> nakshatraNumbers = {
    'Ashwini': 1,
    'Bharani': 2,
    'Krittika': 3,
    'Rohini': 4,
    'Mrigashira': 5,
    'Mrigashirsha': 5,
    'Ardra': 6,
    'Punarvasu': 7,
    'Pushya': 8,
    'Ashlesha': 9,
    'Magha': 10,
    'Purva Phalguni': 11,
    'Uttara Phalguni': 12,
    'Hasta': 13,
    'Chitra': 14,
    'Swati': 15,
    'Vishakha': 16,
    'Anuradha': 17,
    'Jyeshtha': 18,
    'Mula': 19,
    'Purva Ashadha': 20,
    'Uttara Ashadha': 21,
    'Shravana': 22,
    'Dhanishta': 23,
    'Dhanishtha': 23,
    'Shatabhisha': 24,
    'Purva Bhadrapada': 25,
    'Uttara Bhadrapada': 26,
    'Revati': 27,
  };

  final JmeEph? jme;

  Map<String, dynamic>? resolveMajorFestival(
      String festivalName,
      Map<String, dynamic> ruleInput,
      DateTime date,
      Map<String, dynamic> today,
      Map<String, dynamic> tomorrow,
      [Map<String, dynamic> Function(DateTime)? fetchHistoricalSnapshot]) {
    var rule = Map<String, dynamic>.from(ruleInput);
    final ctxToday = today['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final ctxTomorrow =
        tomorrow['Resolution_Context'] as Map<String, dynamic>? ?? {};

    if (ctxToday.isEmpty || ctxTomorrow.isEmpty) return null;

    // 1. Fixed Date Support
    if (rule['type'] == 'fixed_date') {
      if (date.month == rule['month'] && date.day == rule['day']) {
        return {
          'festival_name': festivalName,
          'observance_date': date.toIso8601String().split('T')[0],
          'type': 'fixed_date'
        };
      }
      return null;
    }

    // 2. Solar Sankranti Support
    if (rule['type'] == 'solar_sankranti') {
      return _resolveSolarSankranti(festivalName, rule, date, today, tomorrow);
    }

    // Named Ashwina Amavasya under purnimanta is the prior (Mahalaya) Amavasya and must
    // use sunrise attribution. Deepavali/Chopda/Lakshmi always keep amanta Ashwina aparahna
    // civil-day logic under both calendars.
    final calendarTypeEarly =
        (today['Hindu_Calendar']?['Calendar_Type']?.toString() ?? 'amanta')
            .toLowerCase();
    if (calendarTypeEarly == 'purnimanta' &&
        rule['darsha_amavasya_aparahna_table'] == true &&
        !_isDeepavaliCivilDayLocked(festivalName, rule) &&
        _normalizeMonthName(
                (rule['month_purnimanta'] ?? rule['month_amanta'] ?? '')
                    .toString()) ==
            'ashvina') {
      rule = {
        ...rule,
        'darsha_amavasya_aparahna_table': false,
        'karmakala_type': 'sunrise',
        'require_sunrise_vyapini': true,
        'strict_karmakala': true,
      };
    }

    // 3. Chandra Darshana Visibility Support
    if (rule['chandra_darshana_visibility'] == true) {
      return _resolveChandraDarshanaFestival(
          festivalName, rule, date, today, tomorrow, fetchHistoricalSnapshot);
    }

    if (rule['nakshatra_only'] == true) {
      return _resolveNakshatraFestival(
          festivalName, rule, date, today, tomorrow);
    }

    // Satsangi Jeevan 4.60 Phuldolotsava: sunrise Uttara Phalguni across Purnima/Pratipada.
    if (_isPhuldolotsavaRule(rule)) {
      return _resolvePhuldolotsavaFestival(
          festivalName, rule, date, today, tomorrow);
    }

    _assertValidFestivalRule(festivalName, rule);
    if (!_isExecutableResolverProfile(rule)) {
      return null;
    }

    final currentPaksha = today['Tithi']?['paksha']?.toString() ?? 'Shukla';
    final rulePaksha = _resolveRulePaksha(rule,
        today['Hindu_Calendar'] as Map<String, dynamic>? ?? {}, currentPaksha);

    String paksha;
    if (rulePaksha == 'Both') {
      paksha = currentPaksha;
    } else if (rulePaksha is List) {
      final options = rulePaksha.map((e) => e.toString()).toList();
      paksha = options.contains(currentPaksha)
          ? currentPaksha
          : (options.isNotEmpty ? options[0] : 'Shukla');
    } else {
      paksha = rulePaksha.toString();
    }

    final configuredTithi = (rule['tithi'] as int?) ?? 0;
    final ruleTithiOptions = (rule['tithi_options'] as List?)
            ?.map((v) => int.tryParse(v.toString()) ?? 0)
            .where((v) => v > 0)
            .toList() ??
        const <int>[];

    final requiredTithis = <int>[];
    if (configuredTithi > 0) {
      requiredTithis.add(configuredTithi);
    }
    for (final t in ruleTithiOptions) {
      if (t > 0 && !requiredTithis.contains(t)) {
        requiredTithis.add(t);
      }
    }

    if (requiredTithis.isEmpty) {
      return null;
    }

    var requiredTithi =
        configuredTithi > 0 ? configuredTithi : requiredTithis[0];
    final todayAbs = (ctxToday['tithi_index_abs'] as int?) ?? 0;
    final tomorrowAbs = (ctxTomorrow['tithi_index_abs'] as int?) ?? 0;

    final targetIntervals = _deriveTargetIntervals(
        requiredTithis, paksha, todayAbs, tomorrowAbs, ctxToday, ctxTomorrow);
    if (targetIntervals.isEmpty) return null;
    final preferHigherTithi = rule['prefer_higher_tithi_option'] == true;
    if (preferHigherTithi) {
      targetIntervals.sort((a, b) =>
          ((b['tithi'] as int?) ?? 0).compareTo((a['tithi'] as int?) ?? 0));
    }

    final karmakalaType = _normalizeKarmakalaType(
        (rule['karmakala_type'] as String?) ?? 'sunrise');
    final vriddhiPreference = (rule['vriddhi_preference'] as String?) ??
        (karmakalaType == 'sunrise' ? 'first' : 'last');
    final kshayaPreference = (rule['kshaya_preference'] as String?) ?? 'first';
    final strictKarmakala =
        (rule['strict_karmakala'] as bool?) ?? (karmakalaType != 'sunrise');
    final preferFirstKarmakala =
        (rule['prefer_first_karmakala'] as bool?) ?? false;
    final preferGrowthBeforeScore =
        (rule['prefer_growth_before_score'] as bool?) ?? false;
    final preferNakshatra = (rule['prefer_nakshatra'] as bool?) ?? false;
    final requiredWeekday = rule['weekday'] as int?;

    Map<String, dynamic>? bestResolution;

    var tithiAtSunriseToday = false;
    var tithiAtSunriseTomorrow = false;
    var vriddhi = false;
    var kshaya = false;

    for (final intervalSpec in targetIntervals) {
      final targetInterval = intervalSpec['interval'] as Map<String, dynamic>;
      final candidateRequiredTithi = intervalSpec['tithi'] as int;

      final tithiAtSunriseTodayLocal = _isTargetAtPoint(
          ((ctxToday['sunrise_jd'] as num?) ?? 0.0).toDouble(), targetInterval);
      final tithiAtSunriseTomorrowLocal = _isTargetAtPoint(
          ((ctxTomorrow['sunrise_jd'] as num?) ?? 0.0).toDouble(),
          targetInterval);
      final vriddhiLocal =
          tithiAtSunriseTodayLocal && tithiAtSunriseTomorrowLocal;
      final kshayaLocal =
          !tithiAtSunriseTodayLocal && !tithiAtSunriseTomorrowLocal;

      final candidates = <Map<String, dynamic>>[
        _buildCandidate(date, today, targetInterval, karmakalaType, 0, rule),
        _buildCandidate(date.add(const Duration(days: 1)), tomorrow,
            targetInterval, karmakalaType, 1, rule),
      ];

      final specialWinner = _resolveSpecialFestivalCandidate(
          date, rule, candidates, today, targetInterval);
      final exclusiveTruthTable = _usesExclusiveTruthTable(rule);
      final forceEkadashiKshayaNextDay =
          kshayaLocal && kshayaPreference == 'last';
      // A null exclusive table still yields tomorrow when kshaya preference
      // is last. panchang-core does not discard that override.
      if (specialWinner == null &&
          exclusiveTruthTable &&
          !forceEkadashiKshayaNextDay) {
        continue;
      }

      Map<String, dynamic>? winner;

      if (specialWinner != null) {
        winner = specialWinner;
      } else if (forceEkadashiKshayaNextDay) {
        winner = Map<String, dynamic>.from(candidates[1]);
        winner['reason'] = 'kshaya_next_day';
        winner['score'] =
            (winner['score'] as int > 1100) ? winner['score'] : 1100;
      } else {
        final eligible = candidates
            .where((c) => c['target_during_observance'] == true)
            .toList();
        if (eligible.isEmpty) {
          continue;
        }

        var filtered = eligible;
        if (strictKarmakala) {
          final atKarmakala =
              filtered.where((c) => c['target_at_karmakala'] == true).toList();
          if (atKarmakala.isEmpty && rule['require_karmakala_match'] == true) {
            continue;
          }
          if (atKarmakala.isNotEmpty) {
            filtered = atKarmakala;
          }
        }

        final forbidPrevious = rule['forbid_previous_tithi_at'];
        if (forbidPrevious is String && forbidPrevious.isNotEmpty) {
          final withoutForbidden = filtered
              .where((c) => c['prev_tithi_at_forbidden_karmakala'] == false)
              .toList();
          if (withoutForbidden.isNotEmpty) {
            filtered = withoutForbidden;
          }
        }

        final requirePrevious = rule['require_previous_tithi_at'];
        if (requirePrevious is String && requirePrevious.isNotEmpty) {
          final withRequiredCarry = filtered
              .where((c) => c['prev_tithi_at_required_point'] == true)
              .toList();
          if (withRequiredCarry.isEmpty) {
            continue;
          }
          filtered = withRequiredCarry;
        }

        final matchingWeekday =
            filtered.where((c) => c['weekday_matches'] == true).toList();
        if (matchingWeekday.isNotEmpty) {
          filtered = matchingWeekday;
        } else if (requiredWeekday != null) {
          continue;
        }

        if (preferNakshatra) {
          final matchingNakshatra =
              filtered.where((c) => c['nakshatra_matches'] == true).toList();
          if (matchingNakshatra.isNotEmpty) {
            filtered = matchingNakshatra;
          }
        }

        filtered = filtered.where((c) => c['rule_rejected'] == false).toList();
        if (filtered.isEmpty) {
          continue;
        }

        filtered.sort((a, b) => _compareCandidates(
            a,
            b,
            vriddhiLocal,
            kshayaLocal,
            vriddhiPreference,
            kshayaPreference,
            preferFirstKarmakala,
            preferGrowthBeforeScore));
        winner = filtered[0];
      }

      final resolution = {
        'winner': winner,
        'candidates': candidates,
        'target_interval': targetInterval,
        'required_tithi': candidateRequiredTithi,
        'tithi_at_sunrise_today': tithiAtSunriseTodayLocal,
        'tithi_at_sunrise_tomorrow': tithiAtSunriseTomorrowLocal,
        'vriddhi': vriddhiLocal,
        'kshaya': kshayaLocal,
        'score': winner['score'] as int,
      };

      if (preferHigherTithi) {
        bestResolution = resolution;
        break;
      }

      if (bestResolution == null ||
          _compareResolvedFestivalOutcome(
                  resolution, bestResolution, preferHigherTithi) <
              0) {
        bestResolution = resolution;
      }
    }

    if (bestResolution == null) {
      return null;
    }

    final winner = bestResolution['winner'] as Map<String, dynamic>;
    requiredTithi = bestResolution['required_tithi'] as int;
    tithiAtSunriseToday = bestResolution['tithi_at_sunrise_today'] as bool;
    tithiAtSunriseTomorrow =
        bestResolution['tithi_at_sunrise_tomorrow'] as bool;
    vriddhi = bestResolution['vriddhi'] as bool;
    kshaya = bestResolution['kshaya'] as bool;
    final resolvedTargetInterval =
        bestResolution['target_interval'] as Map<String, dynamic>? ?? const {};

    var standardDate = winner['date'] as String;
    if (winner['day_offset'] == 0 &&
        !tithiAtSunriseToday &&
        tithiAtSunriseTomorrow) {
      standardDate =
          date.add(const Duration(days: 1)).toIso8601String().split('T')[0];
    }

    final todayStr = date.toIso8601String().split('T')[0];
    final tomorrowStr =
        date.add(const Duration(days: 1)).toIso8601String().split('T')[0];
    String? observanceNote;
    final localizedPaksha = _localizedPaksha(paksha);
    final localizedKarmakala = _localizedKarmakala(karmakalaType);

    if (winner['day_offset'] == 0 &&
        !tithiAtSunriseToday &&
        tithiAtSunriseTomorrow) {
      observanceNote =
          'Exception: Standard $localizedPaksha tithi $requiredTithi falls on '
          '$tomorrowStr at sunrise, but due to tradition/ritual requiring '
          '$localizedKarmakala presence, it is celebrated on $todayStr.';
    } else if (winner['day_offset'] == 1 &&
        tithiAtSunriseToday &&
        !tithiAtSunriseTomorrow) {
      standardDate = todayStr;
      observanceNote =
          'Exception: Standard $localizedPaksha tithi $requiredTithi falls on '
          '$todayStr at sunrise, but due to tradition/ritual requiring '
          '$localizedKarmakala presence, observance shifts to $tomorrowStr.';
    } else if (kshaya) {
      standardDate = todayStr;
      if (winner['date'] != standardDate) {
        observanceNote = 'Exception: $localizedPaksha tithi $requiredTithi is '
            'Kshaya (no sunrise). Observance shifts to '
            "${winner['date']} due to $localizedKarmakala rules.";
      }
    } else if (vriddhi) {
      standardDate = todayStr;
      if (winner['date'] != standardDate) {
        observanceNote = 'Exception: $localizedPaksha tithi $requiredTithi is '
            'a Vriddhi tithi (spans two sunrises). Observance shifts to '
            "${winner['date']} due to $localizedKarmakala rules.";
      }
    }

    return {
      'festival_name': festivalName,
      'required_tithi': requiredTithi,
      'paksha': paksha,
      'karmakala_type': karmakalaType,
      'standard_date': standardDate,
      'observance_date': winner['date'],
      'observance_note': observanceNote,
      'target_tithi_start_jd': resolvedTargetInterval['start_jd'],
      'target_tithi_end_jd': resolvedTargetInterval['end_jd'],
      'decision': {
        'strict_karmakala': strictKarmakala,
        'require_karmakala_match': rule['require_karmakala_match'],
        'winning_reason': winner['reason'],
        'winning_reason_key': winner['reason'],
        'winning_score': winner['score'],
        'vriddhi_preference': vriddhiPreference,
        'kshaya_preference': kshayaPreference,
        'prefer_first_karmakala': preferFirstKarmakala,
        'prefer_growth_before_score': preferGrowthBeforeScore,
        'preferred_nakshatra': rule['nakshatra'],
        'target_at_karmakala': winner['target_at_karmakala'],
        'winning_window_overlap_seconds':
            winner['target_window_overlap_seconds'],
        'winning_window_coverage_ratio': winner['target_window_coverage_ratio'],
        'bhadra_decision': winner['bhadra_decision'],
        'rule_rejection_reason': winner['rule_rejection_reason'],
        'raksha_bandhan_selection': winner['raksha_bandhan_selection'],
        'ekadashi_selection': winner['ekadashi_selection'],
        'sankashti_selection': winner['sankashti_selection'],
      }
    };
  }

  Map<String, dynamic>? resolveNakshatraBasedFestival(
    String festivalName,
    Map<String, dynamic> rule,
    DateTime date,
    Map<String, dynamic> today,
    Map<String, dynamic> tomorrow,
  ) =>
      _resolveNakshatraFestival(festivalName, rule, date, today, tomorrow);

  dynamic _resolveRulePaksha(
      Map<String, dynamic> rule, Map<String, dynamic> calendar,
      [String fallbackPaksha = 'Shukla']) {
    final calendarType =
        (calendar['Calendar_Type']?.toString() ?? 'amanta').toLowerCase();
    if (calendarType == 'purnimanta' && rule.containsKey('paksha_purnimanta')) {
      return rule['paksha_purnimanta'];
    }
    if (calendarType != 'purnimanta' && rule.containsKey('paksha_amanta')) {
      return rule['paksha_amanta'];
    }
    return rule['paksha'] ?? fallbackPaksha;
  }

  Map<String, dynamic>? _resolveNakshatraFestival(
    String festivalName,
    Map<String, dynamic> rule,
    DateTime date,
    Map<String, dynamic> today,
    Map<String, dynamic> tomorrow,
  ) {
    final ctxToday = today['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final ctxTomorrow =
        tomorrow['Resolution_Context'] as Map<String, dynamic>? ?? {};
    if (ctxToday.isEmpty || ctxTomorrow.isEmpty) {
      return null;
    }

    final requiredNakshatra = rule['nakshatra']?.toString() ?? '';
    if (requiredNakshatra.isEmpty) {
      return null;
    }

    final requiredNakshatraNumber = _resolveNakshatraNumber(requiredNakshatra);
    final karmakalaType = rule['karmakala_type']?.toString() ?? 'sunrise';
    final todayNakshatraNumber = _resolveSnapshotNakshatraNumber(
        today['Nakshatra'] as Map<String, dynamic>? ?? {});
    final tomorrowNakshatraNumber = _resolveSnapshotNakshatraNumber(
      tomorrow['Nakshatra'] as Map<String, dynamic>? ?? {},
    );
    final todayWindowSeconds =
        _nakshatraWindowOverlapSeconds(today, requiredNakshatra, karmakalaType);
    final tomorrowWindowSeconds = _nakshatraWindowOverlapSeconds(
      tomorrow,
      requiredNakshatra,
      karmakalaType,
    );
    final observeEntryCivilDate =
        rule['observe_nakshatra_entry_civil_date'] == true;
    final observeStartCivilDay =
        rule['observe_nakshatra_start_civil_day'] == true;
    final observeKshayaEntryDay =
        rule['observe_kshaya_nakshatra_entry_day'] == true;
    final todayStartMatch = observeStartCivilDay &&
        _nakshatraStartInFestivalDayJd(today, requiredNakshatra) != null;
    final tomorrowStartMatch = observeStartCivilDay &&
        _nakshatraStartInFestivalDayJd(tomorrow, requiredNakshatra) != null;
    final todayEntryMatch = observeEntryCivilDate &&
        _nakshatraStartInFestivalDayJd(today, requiredNakshatra) != null;
    final tomorrowEntryMatch = observeEntryCivilDate &&
        _nakshatraStartInFestivalDayJd(tomorrow, requiredNakshatra) != null;
    final todayKshayaMatch = observeKshayaEntryDay &&
        _nakshatraIsKshayaInFestivalDay(today, requiredNakshatra);
    final tomorrowKshayaMatch = observeKshayaEntryDay &&
        _nakshatraIsKshayaInFestivalDay(tomorrow, requiredNakshatra);

    bool todayMatch;
    bool tomorrowMatch;
    if (requiredNakshatraNumber != null &&
        todayNakshatraNumber != null &&
        tomorrowNakshatraNumber != null) {
      todayMatch = todayNakshatraNumber == requiredNakshatraNumber;
      tomorrowMatch = tomorrowNakshatraNumber == requiredNakshatraNumber;
    } else {
      final todayNakshatra = today['Nakshatra']?['name']?.toString() ?? '';
      final tomorrowNakshatra =
          tomorrow['Nakshatra']?['name']?.toString() ?? '';
      todayMatch =
          requiredNakshatra.toLowerCase() == todayNakshatra.toLowerCase();
      tomorrowMatch =
          requiredNakshatra.toLowerCase() == tomorrowNakshatra.toLowerCase();
    }

    final requireNakshatraWindow = rule['require_nakshatra_window'] == true;
    if (requireNakshatraWindow) {
      todayMatch = todayWindowSeconds > 0.0;
      tomorrowMatch = tomorrowWindowSeconds > 0.0;
    } else {
      todayMatch = todayMatch || todayWindowSeconds > 0.0;
      tomorrowMatch = tomorrowMatch || tomorrowWindowSeconds > 0.0;
    }
    todayMatch =
        todayMatch || todayStartMatch || todayEntryMatch || todayKshayaMatch;
    tomorrowMatch = tomorrowMatch ||
        tomorrowStartMatch ||
        tomorrowEntryMatch ||
        tomorrowKshayaMatch;

    if (!todayMatch && !tomorrowMatch) {
      return null;
    }

    final allowedMonths = (rule['allowed_months_amanta'] as List?)
            ?.map((month) => _normalizeMonthName(month.toString()))
            .toList(growable: false) ??
        const [];
    if (allowedMonths.isNotEmpty) {
      final todayMonth = _normalizeMonthName(
        today['Hindu_Calendar']?['Month_Amanta_En']?.toString() ??
            today['Hindu_Calendar']?['Month_Amanta']?.toString() ??
            '',
      );
      final tomorrowMonth = _normalizeMonthName(
        tomorrow['Hindu_Calendar']?['Month_Amanta_En']?.toString() ??
            tomorrow['Hindu_Calendar']?['Month_Amanta']?.toString() ??
            '',
      );
      if (todayMatch && !allowedMonths.contains(todayMonth)) {
        todayMatch = false;
      }
      if (tomorrowMatch && !allowedMonths.contains(tomorrowMonth)) {
        tomorrowMatch = false;
      }
      if (!todayMatch && !tomorrowMatch) {
        return null;
      }
    }

    final allowedSunSigns = <int>[
      if (rule['sun_sign'] is num) (rule['sun_sign'] as num).toInt(),
      ...(rule['allowed_sun_signs'] as List?)
              ?.whereType<num>()
              .map((s) => s.toInt()) ??
          const [],
    ];
    if (allowedSunSigns.isNotEmpty) {
      int? sunSignIndex(Map<String, dynamic> snap) {
        final raw = snap['Sun_Sign_Index'];
        if (raw is num) return raw.toInt();
        final lon = snap['sun_sunrise_lon'];
        if (lon is num) {
          var n = lon.toDouble() % 360.0;
          if (n < 0) n += 360.0;
          return n ~/ 30.0;
        }
        return null;
      }

      final todaySunSign = sunSignIndex(today);
      final tomorrowSunSign = sunSignIndex(tomorrow);
      if (todayMatch &&
          (todaySunSign == null || !allowedSunSigns.contains(todaySunSign))) {
        todayMatch = false;
      }
      if (tomorrowMatch &&
          (tomorrowSunSign == null ||
              !allowedSunSigns.contains(tomorrowSunSign))) {
        tomorrowMatch = false;
      }
      if (!todayMatch && !tomorrowMatch) {
        return null;
      }
    }

    if (observeEntryCivilDate) {
      final todayEntryDate =
          _nakshatraEntryCivilDate(today, requiredNakshatra, date, rule);
      if (todayMatch && todayEntryDate != null) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          todayEntryDate,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_entry_civil_date',
          0,
        );
      }
      final tomorrowEntryDate = _nakshatraEntryCivilDate(
        tomorrow,
        requiredNakshatra,
        date.add(const Duration(days: 1)),
        rule,
      );
      if (tomorrowMatch && tomorrowEntryDate != null) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          tomorrowEntryDate,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_entry_civil_date',
          0,
        );
      }
      return null;
    }

    if (observeKshayaEntryDay) {
      if (todayKshayaMatch) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          date,
          karmakalaType,
          requiredNakshatra,
          'kshaya_nakshatra_entry_day',
          0,
        );
      }
      if (tomorrowKshayaMatch) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          date.add(const Duration(days: 1)),
          karmakalaType,
          requiredNakshatra,
          'kshaya_nakshatra_entry_day',
          0,
        );
      }
    }

    if (observeStartCivilDay) {
      if (todayMatch && todayStartMatch) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          date,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_start_civil_day',
          0,
        );
      }
      if (tomorrowMatch && tomorrowStartMatch) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          date.add(const Duration(days: 1)),
          karmakalaType,
          requiredNakshatra,
          'nakshatra_start_civil_day',
          0,
        );
      }
      return null;
    }

    final requiredPakshas = _requiredPakshasForNakshatraRule(rule);
    if (requiredPakshas.isNotEmpty) {
      final todayPaksha = today['Tithi']?['paksha']?.toString() ?? '';
      final tomorrowPaksha = tomorrow['Tithi']?['paksha']?.toString() ?? '';
      if (todayMatch && !requiredPakshas.contains(todayPaksha)) {
        todayMatch = false;
      }
      if (tomorrowMatch && !requiredPakshas.contains(tomorrowPaksha)) {
        tomorrowMatch = false;
      }
      if (!todayMatch && !tomorrowMatch) {
        return null;
      }
    }

    var requiresPurnima = rule['requires_purnima'] == true;
    final purnimaRequiredMonths =
        (rule['purnima_required_months_amanta'] as List? ?? const [])
            .map((m) => _normalizeMonthName(m.toString()))
            .where((m) => m.isNotEmpty)
            .toList();
    final calendar =
        today['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    final amantaMonth = _normalizeMonthName(
        (calendar['Month_Amanta_En'] ?? calendar['Month_Amanta'] ?? '')
            .toString());
    if (purnimaRequiredMonths.isNotEmpty &&
        amantaMonth.isNotEmpty &&
        purnimaRequiredMonths.contains(amantaMonth)) {
      requiresPurnima = true;
    }
    if (requiresPurnima) {
      final todayTithi = today['Tithi'] as Map<String, dynamic>? ?? {};
      final tomorrowTithi = tomorrow['Tithi'] as Map<String, dynamic>? ?? {};
      final allowPurnimaEve =
          rule['allow_shukla_chaturdashi_purnima_eve'] == true;
      final todayIdx = (todayTithi['index'] as num?)?.toInt() ?? 0;
      final tomorrowIdx = (tomorrowTithi['index'] as num?)?.toInt() ?? 0;
      final isPurnimaToday =
          (todayTithi['paksha'] == 'Shukla' && todayIdx == 15) ||
              (allowPurnimaEve &&
                  todayTithi['paksha'] == 'Shukla' &&
                  todayIdx == 14);
      final isPurnimaTomorrow =
          (tomorrowTithi['paksha'] == 'Shukla' && tomorrowIdx == 15) ||
              (allowPurnimaEve &&
                  tomorrowTithi['paksha'] == 'Shukla' &&
                  tomorrowIdx == 14);

      if (todayMatch && isPurnimaToday) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          date,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_and_purnima_match',
          todayWindowSeconds,
        );
      }
      if (tomorrowMatch && isPurnimaTomorrow) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          date.add(const Duration(days: 1)),
          karmakalaType,
          requiredNakshatra,
          'nakshatra_and_purnima_match',
          tomorrowWindowSeconds,
        );
      }
      return null;
    }

    // Vriddhi (two sunrises): prefer last day when rule asks for it (Arudra Darshan).
    final vriddhiPreference = rule['vriddhi_preference']?.toString() ?? '';
    if (todayMatch && tomorrowMatch && vriddhiPreference == 'last') {
      todayMatch = false;
    }

    if (todayMatch) {
      return _buildNakshatraResult(
        festivalName,
        rule,
        date,
        karmakalaType,
        requiredNakshatra,
        todayWindowSeconds > 0.0
            ? 'nakshatra_overlaps_karmakala_window'
            : 'nakshatra_match',
        todayWindowSeconds,
      );
    }

    return _buildNakshatraResult(
      festivalName,
      rule,
      date.add(const Duration(days: 1)),
      karmakalaType,
      requiredNakshatra,
      tomorrowWindowSeconds > 0.0
          ? 'nakshatra_overlaps_karmakala_window'
          : 'nakshatra_match',
      tomorrowWindowSeconds,
    );
  }

  Map<String, dynamic> _buildNakshatraResult(
    String festivalName,
    Map<String, dynamic> rule,
    DateTime observanceDate,
    String karmakalaType,
    String nakshatraName,
    String reason,
    double overlapSeconds,
  ) =>
      {
        'festival_name': festivalName,
        'required_nakshatra': nakshatraName,
        'karmakala_type': karmakalaType,
        'standard_date': observanceDate.toIso8601String().split('T')[0],
        'observance_date': observanceDate.toIso8601String().split('T')[0],
        'observance_note': null,
        'decision': {
          'nakshatra_based': true,
          'nakshatra_name': nakshatraName,
          'winning_reason': reason,
          'winning_nakshatra_window_overlap_seconds': overlapSeconds,
        },
      };

  DateTime? _nakshatraEntryCivilDate(
    Map<String, dynamic> details,
    String requiredNakshatra,
    DateTime festivalDay,
    Map<String, dynamic> rule,
  ) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final sunrise = (ctx['sunrise_jd'] as num?)?.toDouble();
    final sunset = (ctx['sunset_jd'] as num?)?.toDouble();
    if (sunrise == null || sunset == null) return null;
    final start = _nakshatraStartInFestivalDayJd(details, requiredNakshatra);
    if (start == null) {
      return null;
    }
    final minBeforeSunsetMuhurtas =
        (rule['nakshatra_entry_min_before_sunset_muhurtas'] as num?)
                ?.toDouble() ??
            0.0;
    final dayMuhurtaJd = (sunset - sunrise) / 15.0;
    final sameDayCutoff =
        sunset - (dayMuhurtaJd * math.max(0.0, minBeforeSunsetMuhurtas));
    return start < sameDayCutoff - 1e-9
        ? festivalDay
        : festivalDay.add(const Duration(days: 1));
  }

  bool _nakshatraIsKshayaInFestivalDay(
    Map<String, dynamic> details,
    String requiredNakshatra,
  ) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final sunrise = (ctx['sunrise_jd'] as num?)?.toDouble();
    final nextSunrise = (ctx['next_sunrise_jd'] as num?)?.toDouble();
    if (sunrise == null || nextSunrise == null) return false;
    final requiredNumber = _resolveNakshatraNumber(requiredNakshatra);
    for (final raw in (details['Nakshatra_Windows'] as List?) ?? const []) {
      if (raw is! Map) continue;
      final interval = Map<String, dynamic>.from(raw);
      final name = (interval['name'] ?? interval['nakshatra'] ?? '').toString();
      final intervalNumber = _resolveNakshatraNumber(name);
      if (!_nakshatraLabelMatches(
        name,
        intervalNumber,
        requiredNakshatra,
        requiredNumber,
      )) {
        continue;
      }
      final start = _extractJd(
        interval['start_jd'] ?? (interval['start'] as Map?)?['jd'],
      );
      final end = _extractJd(
        interval['end_jd'] ?? (interval['end'] as Map?)?['jd'],
      );
      if (start != null &&
          end != null &&
          start >= sunrise - 1e-9 &&
          end < nextSunrise - 1e-9) {
        return true;
      }
    }
    return false;
  }

  double? _nakshatraStartInFestivalDayJd(
    Map<String, dynamic> details,
    String requiredNakshatra,
  ) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final sunrise = (ctx['sunrise_jd'] as num?)?.toDouble();
    final nextSunrise = (ctx['next_sunrise_jd'] as num?)?.toDouble();
    if (sunrise == null || nextSunrise == null) return null;
    final requiredNumber = _resolveNakshatraNumber(requiredNakshatra);
    for (final raw in (details['Nakshatra_Windows'] as List?) ?? const []) {
      if (raw is! Map) continue;
      final interval = Map<String, dynamic>.from(raw);
      final name = (interval['name'] ?? interval['nakshatra'] ?? '').toString();
      final intervalNumber = _resolveNakshatraNumber(name);
      if (!_nakshatraLabelMatches(
        name,
        intervalNumber,
        requiredNakshatra,
        requiredNumber,
      )) {
        continue;
      }
      final start = _extractJd(
        interval['start_jd'] ?? (interval['start'] as Map?)?['jd'],
      );
      if (start != null &&
          start >= sunrise - 1e-9 &&
          start < nextSunrise - 1e-9) {
        return start;
      }
    }
    return null;
  }

  bool _nakshatraLabelMatches(
    String name,
    int? actualNumber,
    String requiredNakshatra,
    int? requiredNumber,
  ) {
    if (name.isEmpty) return false;
    if (requiredNumber != null && actualNumber != null) {
      return requiredNumber == actualNumber;
    }
    return name.toLowerCase() == requiredNakshatra.toLowerCase();
  }

  Map<String, dynamic> _buildCandidate(
      DateTime date,
      Map<String, dynamic> details,
      Map<String, dynamic> targetInterval,
      String karmakalaType,
      int dayOffset,
      Map<String, dynamic> rule) {
    final ctxTemp =
        details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final ctx = Map<String, dynamic>.from(ctxTemp);
    // Prefer numeric JD sources only; string clock times (e.g. "09:32:00 PM") are not JDs.
    final dynamic moonriseRaw = details['Moonrise_JD'] ??
        details['moonrise_jd'] ??
        ctx['moonrise_jd'] ??
        ctx['Moonrise_JD'] ??
        (details['Panchanga'] is Map
            ? (details['Panchanga'] as Map)['Moonrise_JD']
            : null);
    final moonriseJd = _extractJd(moonriseRaw);
    final karmakalaAvailable =
        karmakalaType != 'moonrise' || moonriseJd != null;
    if (moonriseJd != null) {
      ctx['moonrise_jd'] = moonriseJd;
    }
    final karmakalaJd =
        karmakalaAvailable ? _karmakalaJd(karmakalaType, ctx) : -1.0;
    final karmakalaWindow = karmakalaAvailable
        ? _karmakalaWindowJd(karmakalaType, ctx)
        : <String, double>{'start_jd': -1.0, 'end_jd': -1.0};
    final sunriseJd = ((ctx['sunrise_jd'] as num?) ?? 0.0).toDouble();
    final nextSunriseJd = ((ctx['next_sunrise_jd'] as num?) ?? 0.0).toDouble();
    final prevTithiEndJd =
        ((ctx['prev_tithi_end_jd'] as num?) ?? 0.0).toDouble();
    final nakshatraName = (details['Nakshatra']?['name'] as String?) ?? '';
    final requiredNakshatra = (rule['nakshatra'] as String?) ?? '';
    final requiredWeekday = rule['weekday'] as int?;

    final targetWindowOverlapSeconds =
        _intervalOverlapSeconds(targetInterval, karmakalaWindow);
    final targetAtSunrise = _isTargetAtPoint(sunriseJd, targetInterval);
    final targetAtKarmakalaPoint = rule['require_sunrise_vyapini'] == true
        ? targetAtSunrise
        : (karmakalaAvailable && _isTargetAtPoint(karmakalaJd, targetInterval));

    final targetAtKarmakala = targetAtKarmakalaPoint ||
        (karmakalaAvailable &&
            targetWindowOverlapSeconds > 0.0 &&
            rule['require_sunrise_vyapini'] != true);
    final targetDuringObservance = karmakalaAvailable &&
        (targetInterval['start_jd'] as num).toDouble() < nextSunriseJd &&
        (targetInterval['end_jd'] as num).toDouble() > sunriseJd;

    final forbiddenPrevTithiAt = rule['forbid_previous_tithi_at'];
    final forbiddenPrevTithiJd =
        (forbiddenPrevTithiAt is String && forbiddenPrevTithiAt.isNotEmpty)
            ? _karmakalaJd(forbiddenPrevTithiAt, ctx)
            : null;
    final prevTithiAtForbiddenPoint =
        forbiddenPrevTithiJd != null && prevTithiEndJd > forbiddenPrevTithiJd;

    final requiredPrevTithiAt = rule['require_previous_tithi_at'];
    final requiredPrevTithiJd =
        (requiredPrevTithiAt is String && requiredPrevTithiAt.isNotEmpty)
            ? _karmakalaJd(requiredPrevTithiAt, ctx)
            : null;
    final prevTithiAtRequiredPoint =
        requiredPrevTithiJd != null && prevTithiEndJd > requiredPrevTithiJd;

    var score = 0;
    var reason = 'target_during_observance';

    if (targetAtKarmakala) {
      score += 1000;
      reason = 'target_at_karmakala';
      score += math
          .min<num>(240, (targetWindowOverlapSeconds / 60.0).floor())
          .toInt();
    } else if (targetAtSunrise) {
      score += 700;
      reason = 'target_at_sunrise';
    } else if (targetDuringObservance) {
      score += 300;
    }

    if (rule['prefer_growth_before_score'] == true) {
      if (rule['vriddhi_preference'] == 'last') {
        score += dayOffset * 500;
      } else if (rule['vriddhi_preference'] == 'first') {
        score -= dayOffset * 500;
      }
    }

    final karmakalaWindowDurationSeconds = math.max<double>(
      0,
      ((karmakalaWindow['end_jd'] as num).toDouble() -
              (karmakalaWindow['start_jd'] as num).toDouble()) *
          86400.0,
    );
    final targetWindowCoverageRatio = karmakalaWindowDurationSeconds > 0.0
        ? math.min(
            1, targetWindowOverlapSeconds / karmakalaWindowDurationSeconds)
        : 0.0;
    if (rule['prefer_full_karmakala_coverage'] == true &&
        targetWindowCoverageRatio >= 0.999) {
      score += 300;
      reason = 'target_covers_full_karmakala';
    }

    final bhadraDecision = _bhadraDecision(details, karmakalaWindow, rule);
    if (bhadraDecision['rejected'] == true) {
      score -= 10000;
    } else if (bhadraDecision['preferred'] == true) {
      score += 180;
      reason = 'bhadra_puchha_or_clear_pradosha';
    }

    if (requiredWeekday != null && requiredWeekday == date.weekday % 7) {
      score += 150;
    }
    final preferWeekdays = (rule['prefer_weekdays'] as List?)
            ?.whereType<int>()
            .toList(growable: false) ??
        const <int>[];
    final preferredWeekdayMatches =
        preferWeekdays.isNotEmpty && preferWeekdays.contains(date.weekday % 7);
    if (preferredWeekdayMatches) {
      score += 100;
    }
    if (requiredNakshatra.isNotEmpty &&
        requiredNakshatra.toLowerCase() == nakshatraName.toLowerCase()) {
      score += 125;
    }

    final ruleRejectionReason = _ruleRejectionReason(date, details, rule) ??
        (bhadraDecision['rejected'] == true ? bhadraDecision['reason'] : null);
    if (ruleRejectionReason != null) {
      score -= 10000;
    }
    if (prevTithiEndJd > karmakalaJd) {
      score -= 50;
    }

    return {
      'date': date.toIso8601String().split('T')[0],
      'day_offset': dayOffset,
      'target_at_karmakala': targetAtKarmakala,
      'target_at_sunrise': targetAtSunrise,
      'target_during_observance': targetDuringObservance,
      'weekday_matches':
          requiredWeekday == null || requiredWeekday == date.weekday % 7,
      'preferred_weekday_matches': preferredWeekdayMatches,
      'nakshatra_matches': requiredNakshatra.isNotEmpty &&
          requiredNakshatra.toLowerCase() == nakshatraName.toLowerCase(),
      'prev_tithi_at_karmakala': prevTithiEndJd > karmakalaJd,
      'prev_tithi_at_sunrise': prevTithiEndJd > sunriseJd,
      'prev_tithi_at_forbidden_karmakala': prevTithiAtForbiddenPoint,
      'prev_tithi_at_required_point': prevTithiAtRequiredPoint,
      'target_window_start_jd': karmakalaWindow['start_jd'],
      'target_window_end_jd': karmakalaWindow['end_jd'],
      'target_interval_start_jd': targetInterval['start_jd'],
      'target_interval_end_jd': targetInterval['end_jd'],
      'target_window_overlap_seconds': targetWindowOverlapSeconds,
      'target_window_duration_seconds': karmakalaWindowDurationSeconds,
      'target_window_coverage_ratio': targetWindowCoverageRatio,
      'bhadra_decision': bhadraDecision,
      'rule_rejected': ruleRejectionReason != null,
      'rule_rejection_reason': ruleRejectionReason,
      'sunrise_jd': sunriseJd,
      'sunset_jd': ctx['sunset_jd'] ?? 0.0,
      'next_sunrise_jd': nextSunriseJd,
      'previous_sunset_jd':
          (ctx['previous_sunset_jd'] as num?)?.toDouble() ?? 0.0,
      'previous_sunrise_jd': (ctx['previous_sunrise_jd'] as num?)?.toDouble() ??
          (sunriseJd - math.max(0.0, nextSunriseJd - sunriseJd)),
      'day_muhurta_seconds':
          ((((ctx['sunset_jd'] as num?) ?? 0.0).toDouble() > sunriseJd)
                  ? ((ctx['sunset_jd'] as num?) ?? 0.0).toDouble() - sunriseJd
                  : 0.5) /
              15.0 *
              86400.0,
      'dinamana_seconds':
          ((((ctx['sunset_jd'] as num?) ?? 0.0).toDouble() > sunriseJd)
                  ? ((ctx['sunset_jd'] as num?) ?? 0.0).toDouble() - sunriseJd
                  : 0.5) *
              86400.0,
      'score': score,
      'reason': reason,
    };
  }

  int _compareCandidates(
      Map<String, dynamic> left,
      Map<String, dynamic> right,
      bool vriddhi,
      bool kshaya,
      String vriddhiPreference,
      String kshayaPreference,
      bool preferFirstKarmakala,
      bool preferGrowthBeforeScore) {
    final leftDay = (left['day_offset'] as num).toInt();
    final rightDay = (right['day_offset'] as num).toInt();
    final leftScore = (left['score'] as num).toInt();
    final rightScore = (right['score'] as num).toInt();
    final leftKarma = (left['target_at_karmakala'] as bool?) ?? false;
    final rightKarma = (right['target_at_karmakala'] as bool?) ?? false;
    final leftSun = (left['target_at_sunrise'] as bool?) ?? false;
    final rightSun = (right['target_at_sunrise'] as bool?) ?? false;
    if (preferGrowthBeforeScore) {
      final growthDecision = _compareGrowthPreference(
          left, right, vriddhi, kshaya, vriddhiPreference, kshayaPreference);
      if (growthDecision != 0) {
        return growthDecision;
      }
    }

    if (preferFirstKarmakala && leftKarma && rightKarma) {
      return leftDay.compareTo(rightDay);
    }

    if (leftScore != rightScore) {
      return rightScore.compareTo(leftScore);
    }

    if (vriddhi) {
      return vriddhiPreference == 'last'
          ? rightDay.compareTo(leftDay)
          : leftDay.compareTo(rightDay);
    }

    if (kshaya) {
      return _compareKshayaPreference(left, right, kshayaPreference);
    }

    if (leftKarma != rightKarma) {
      return rightKarma ? 1 : -1;
    }

    if (leftSun != rightSun) {
      return rightSun ? 1 : -1;
    }

    return leftDay.compareTo(rightDay);
  }

  /// Kshaya tithi touches neither sunrise. Prefer:
  /// - merged_host_day / merged_day / host_day: civil day hosting the skipped tithi interval
  /// - last: later candidate day
  /// - first (default): earlier candidate day
  int _compareKshayaPreference(
    Map<String, dynamic> left,
    Map<String, dynamic> right,
    String kshayaPreference,
  ) {
    final preference = kshayaPreference.trim().toLowerCase();
    final leftDay = (left['day_offset'] as num).toInt();
    final rightDay = (right['day_offset'] as num).toInt();

    if (preference == 'merged_host_day' ||
        preference == 'merged_day' ||
        preference == 'host_day' ||
        preference == 'merged') {
      final leftHost = left['target_during_observance'] == true;
      final rightHost = right['target_during_observance'] == true;
      if (leftHost != rightHost) {
        // Prefer the day that hosts the skipped tithi interval.
        return (rightHost ? 1 : 0).compareTo(leftHost ? 1 : 0);
      }

      final leftOverlap =
          (left['target_window_overlap_seconds'] as num?)?.toDouble() ??
              (left['winning_window_overlap_seconds'] as num?)?.toDouble() ??
              0.0;
      final rightOverlap =
          (right['target_window_overlap_seconds'] as num?)?.toDouble() ??
              (right['winning_window_overlap_seconds'] as num?)?.toDouble() ??
              0.0;
      if (leftOverlap != rightOverlap) {
        return rightOverlap.compareTo(leftOverlap);
      }

      // Stable fallback: earlier civil day of the host pair.
      return leftDay.compareTo(rightDay);
    }

    if (preference == 'last') {
      return rightDay.compareTo(leftDay);
    }

    return leftDay.compareTo(rightDay);
  }

  int _compareGrowthPreference(
      Map<String, dynamic> left,
      Map<String, dynamic> right,
      bool vriddhi,
      bool kshaya,
      String vriddhiPreference,
      String kshayaPreference) {
    final leftDay = (left['day_offset'] as num).toInt();
    final rightDay = (right['day_offset'] as num).toInt();
    if (vriddhi) {
      return vriddhiPreference == 'last'
          ? rightDay.compareTo(leftDay)
          : leftDay.compareTo(rightDay);
    }
    if (kshaya) {
      return _compareKshayaPreference(left, right, kshayaPreference);
    }
    return 0;
  }

  Map<String, dynamic>? _deriveTargetInterval(
      int targetAbs,
      int todayAbs,
      int tomorrowAbs,
      Map<String, dynamic> ctxToday,
      Map<String, dynamic> ctxTomorrow) {
    if (todayAbs == targetAbs) {
      return {
        'start_jd': ctxToday['tithi_start_jd'],
        'end_jd': ctxToday['tithi_end_jd']
      };
    }
    if (tomorrowAbs == targetAbs) {
      return {
        'start_jd': ctxTomorrow['tithi_start_jd'],
        'end_jd': ctxTomorrow['tithi_end_jd']
      };
    }

    // When both sunrises carry the same tithi the next tithi starts after
    // tomorrow's sunrise and belongs to the following day pair.
    if (todayAbs == tomorrowAbs) return null;

    final todayPlusOne = (todayAbs % 30) + 1;
    if (todayPlusOne == targetAbs) {
      final targetStart = (ctxToday['tithi_end_jd'] as num?)?.toDouble();
      if (targetStart == null) return null;
      final targetEnd = _firstBoundaryAfter(targetStart, [
        ctxTomorrow['prev_tithi_end_jd'],
        ctxTomorrow['tithi_start_jd'],
        ctxTomorrow['tithi_end_jd'],
      ]);
      if (targetEnd == null) return null;
      return {'start_jd': targetStart, 'end_jd': targetEnd};
    }
    return null;
  }

  /// Earliest numeric boundary strictly after [startJd].
  double? _firstBoundaryAfter(double startJd, List<dynamic> boundaries) {
    double? earliest;
    for (final boundary in boundaries) {
      if (boundary is! num) continue;
      final boundaryJd = boundary.toDouble();
      if (boundaryJd <= startJd) continue;
      if (earliest == null || boundaryJd < earliest) {
        earliest = boundaryJd;
      }
    }
    return earliest;
  }

  bool _isTargetAtPoint(double jd, Map<String, dynamic> targetInterval) =>
      (targetInterval['start_jd'] as num).toDouble() <= jd &&
      (targetInterval['end_jd'] as num).toDouble() > jd;

  double _karmakalaJd(String type, Map<String, dynamic> ctx) {
    final window = _karmakalaWindowJd(type, ctx);
    return ((window['start_jd'] as num).toDouble() +
            (window['end_jd'] as num).toDouble()) /
        2.0;
  }

  Map<String, dynamic> _karmakalaWindowJd(
      String type, Map<String, dynamic> ctx) {
    final normalizedType = _normalizeKarmakalaType(type);
    final sunrise = ((ctx['sunrise_jd'] as num?) ?? 0.0).toDouble();
    final sunset = ((ctx['sunset_jd'] as num?) ?? 0.0).toDouble();
    final nextSunrise = ((ctx['next_sunrise_jd'] as num?) ?? 0.0).toDouble();
    final moonrise =
        ctx['moonrise_jd'] ?? ctx['Moonrise_JD'] ?? ctx['Moonrise'];
    final dayDuration = sunset - sunrise;
    final nightDuration = nextSunrise - sunset;
    final dayMuhurta = dayDuration / 15.0;
    final nightMuhurta = nightDuration / 15.0;

    final nightGhati = nightDuration / 30.0;

    switch (normalizedType) {
      case 'sunrise':
        return {'start_jd': sunrise, 'end_jd': sunrise};
      case 'arunodaya':
        return {'start_jd': sunrise - (4.0 * nightGhati), 'end_jd': sunrise};
      case 'purvahna':
        return {'start_jd': sunrise, 'end_jd': sunrise + dayDuration / 2.0};
      case 'pratah_kal':
        return {'start_jd': sunrise, 'end_jd': sunrise + dayDuration / 5.0};
      case 'pratah_first_third':
        return {'start_jd': sunrise, 'end_jd': sunrise + dayDuration / 15.0};
      case 'sangava':
        return {
          'start_jd': sunrise + (dayDuration / 5.0),
          'end_jd': sunrise + (dayDuration * 2.0 / 5.0)
        };
      case 'madhyahna':
        return {
          'start_jd': sunrise + (dayDuration * 2.0 / 5.0),
          'end_jd': sunrise + (dayDuration * 3.0 / 5.0)
        };
      case 'daytime':
        return {'start_jd': sunrise, 'end_jd': sunset};
      case 'abhijit':
        return {
          'start_jd': sunrise + (7.0 * dayMuhurta),
          'end_jd': sunrise + (8.0 * dayMuhurta),
        };
      case 'aparahna':
        return {
          'start_jd': sunrise + (dayDuration * 3.0 / 5.0),
          'end_jd': sunrise + (dayDuration * 4.0 / 5.0)
        };
      case 'vijaya_kaal':
        return {
          'start_jd': sunrise + (10.0 * dayMuhurta),
          'end_jd': sunrise + (11.0 * dayMuhurta)
        };
      case 'sayankala':
        return {
          'start_jd': sunrise + (dayDuration * 4.0 / 5.0),
          'end_jd': sunset
        };
      case 'sunset':
        // Fixed 24-minute ghatika, same as panchang-core sayam sandhya:
        // 1 ghatika before sunset through 2 ghatikas after sunset.
        const fixedGhatiDays = 24.0 / 1440.0;
        return {
          'start_jd': sunset - fixedGhatiDays,
          'end_jd': sunset + (2.0 * fixedGhatiDays),
        };
      case 'prathama_ratri':
        return {'start_jd': sunset, 'end_jd': sunset + nightDuration / 2.0};
      case 'nishitha':
        return {
          'start_jd': sunset + (nightDuration / 2.0) - nightMuhurta / 2.0,
          'end_jd': sunset + (nightDuration / 2.0) + nightMuhurta / 2.0
        };
      case 'moonrise':
        if (moonrise != null) {
          final mr = (moonrise as num).toDouble();
          return {'start_jd': mr, 'end_jd': mr};
        }
        throw StateError(
            'Moonrise karmakala requested but moonrise_jd is unavailable in festival context.');
      case 'pradosha':
        return {'start_jd': sunset, 'end_jd': sunset + (3.0 * nightMuhurta)};
      case 'tithi_boundary':
        return {'start_jd': sunrise, 'end_jd': nextSunrise};
      default:
        throw StateError(
            "Unknown karmakala_type '$normalizedType' in festival resolver.");
    }
  }

  String _normalizeKarmakalaType(String type) {
    switch (type) {
      case 'nishita':
      case 'midnight':
        return 'nishitha';
      case 'sayahna':
        return 'sayankala';
      case 'pratah':
        return 'pratah_kal';
      default:
        return type;
    }
  }

  double _intervalOverlapSeconds(
      Map<String, dynamic> targetInterval, Map<String, dynamic> window) {
    final start = math.max((targetInterval['start_jd'] as num).toDouble(),
        (window['start_jd'] as num).toDouble());
    final end = math.min((targetInterval['end_jd'] as num).toDouble(),
        (window['end_jd'] as num).toDouble());
    return math.max(0, (end - start) * 86400.0).toDouble();
  }

  double _nakshatraWindowOverlapSeconds(
    Map<String, dynamic> details,
    String requiredNakshatra,
    String karmakalaType,
  ) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    if (ctx.isEmpty) {
      return 0;
    }

    final karmakalaWindow = _karmakalaWindowJd(karmakalaType, ctx);
    var maxOverlap = 0.0;
    for (final interval in (details['Nakshatra_Windows'] as List?)
            ?.cast<Map<String, dynamic>>() ??
        const <Map<String, dynamic>>[]) {
      final name = interval['name']?.toString() ?? '';
      if (name.isEmpty ||
          name.toLowerCase() != requiredNakshatra.toLowerCase()) {
        continue;
      }
      final startJd = (interval['start_jd'] as num?)?.toDouble();
      final endJd = (interval['end_jd'] as num?)?.toDouble();
      if (startJd == null || endJd == null || endJd <= startJd) {
        continue;
      }

      maxOverlap = math.max(
        maxOverlap,
        _intervalOverlapSeconds(
          {'start_jd': startJd, 'end_jd': endJd},
          karmakalaWindow,
        ),
      );
    }
    return maxOverlap;
  }

  Map<String, dynamic>? _resolveSpecialFestivalCandidate(
    DateTime date,
    Map<String, dynamic> rule,
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> today,
    Map<String, dynamic> targetInterval,
  ) {
    if (rule['tithi_boundary_rule'] != null) {
      return _resolveTithiBoundaryTruthTable(
          date, rule, candidates, targetInterval);
    }
    if (rule['holika_lunar_eclipse_exception'] == true) {
      return _resolveHolikaLunarEclipseException(candidates, today);
    }
    if (rule['janmashtami_truth_table'] == true) {
      return _resolveJanmashtamiTruthTable(candidates, today, targetInterval);
    }
    if (rule['masik_janmashtami_truth_table'] == true) {
      return _resolveMasikJanmashtamiTruthTable(candidates);
    }
    if (rule['vijayadashami_truth_table'] == true) {
      return _resolveVijayadashamiTruthTable(candidates);
    }
    if (rule['govatsa_truth_table'] == true) {
      return _resolveGovatsaTruthTable(candidates);
    }
    if (rule['mahashivaratri_truth_table'] == true) {
      return _resolveMahashivaratriTruthTable(candidates);
    }
    if (rule['diwali_truth_table'] == true) {
      return _resolveDiwaliTruthTable(candidates);
    }
    // PHP also routes any fasting tithi-11 through Vaishnava ekadashi nirnay.
    final ruleTithi = rule['tithi'];
    final isEkadashiRule = ruleTithi is int &&
        ruleTithi == 11 &&
        (rule['fasting'] == true ||
            rule['ekadashi_nirnay_table'] == true ||
            rule['require_vaishnava_ekadashi_today'] == true);
    // Vaishnava default_tradition: never let madhyahna entry prefer override
    // Vaishnava Ekadashi nirnay (named must match ISKCON fasting day).
    const isVaishnavaMode =
        true; // mirrors PanchangService.defaultFestivalTradition
    if (rule['prefer_tithi_entry_before_madhyahna'] == true &&
        !(isVaishnavaMode && isEkadashiRule)) {
      final winner = _resolveTithiEntryBeforeMadhyahna(candidates);
      if (winner != null) return winner;
    }
    if (rule['ekadashi_nirnay_table'] == true ||
        rule['require_vaishnava_ekadashi_today'] == true ||
        isEkadashiRule) {
      return _resolveEkadashiNirnayTruthTable(candidates, targetInterval);
    }
    if (rule['purnima_vrat_18_ghadi_rule'] == true) {
      return _resolvePurnimaVratTruthTable(candidates);
    }
    if (rule['pradosh_truth_table'] == true || _isPradoshRule(rule)) {
      return _resolvePradoshTruthTable(candidates);
    }
    if (rule['sankashti_truth_table'] == true || _isSankashtiRule(rule)) {
      return _resolveSankashtiTruthTable(candidates, rule);
    }
    if (rule['vinayaki_chaturthi_truth_table'] == true) {
      return _resolveVinayakiChaturthiTruthTable(candidates);
    }
    if (rule['narasimha_jayanti_truth_table'] == true) {
      return _resolveNarasimhaJayantiTruthTable(candidates);
    }
    if (rule['raksha_bandhan_truth_table'] == true) {
      return _resolveRakshaBandhanTruthTable(candidates, targetInterval);
    }
    if (rule['govardhan_annakut_truth_table'] == true) {
      return _resolveGovardhanAnnakutTruthTable(candidates, targetInterval);
    }
    if (rule['nag_panchami_paraviddha_table'] == true) {
      return _resolveNagPanchamiTruthTable(candidates, targetInterval);
    }
    if (rule['durgashtami_paraviddha_table'] == true) {
      return _resolveDurgashtamiTruthTable(candidates, targetInterval);
    }
    if (rule['akshaya_tritiya_purvahna_table'] == true) {
      return _resolveAkshayaTritiyaTruthTable(candidates, targetInterval);
    }
    if (rule['anant_chaturdashi_paraviddha_table'] == true) {
      return _resolveAnantChaturdashiTruthTable(candidates, targetInterval);
    }
    if (rule['navratri_pratipada_table'] == true) {
      return _resolveNavratriPratipadaTruthTable(candidates, targetInterval);
    }
    if (rule['durva_ashtami_purvaviddha_table'] == true) {
      return _resolveDurvaAshtamiTruthTable(candidates, targetInterval);
    }
    if (rule['lalita_panchami_aparahna_table'] == true) {
      return _resolveFirstFallbackKarmakalaTruthTable(
          candidates, 'lalita_panchami_aparahna');
    }
    if (rule['akshaya_navami_purvahna_table'] == true) {
      return _resolveFirstFallbackKarmakalaTruthTable(
          candidates, 'akshaya_navami_purvahna');
    }
    if (rule['naraka_chaturdashi_abhyanga_table'] == true) {
      return _resolveNarakaChaturdashiAbhyangaTruthTable(candidates);
    }
    if (rule['darsha_amavasya_aparahna_table'] == true) {
      return _resolveDarshaAmavasyaTruthTable(candidates);
    }
    if (rule['gauri_tritiya_parayuta_table'] == true) {
      return _resolveGauriTritiyaTruthTable(candidates);
    }
    if (rule['madhyahna_purvatithi_vedha_rejection'] == true) {
      final resolutionPolicy =
          rule['resolution_policy'] as Map<String, dynamic>? ?? const {};
      return _resolveMadhyahnaPurvaTithiVedhaTable(
        candidates,
        (rule['vriddhi_preference'] ?? 'first').toString(),
        resolutionPolicy['both_days_prefer_navami_yuta'] == true,
      );
    }
    if (rule['panchami_viddha_allowed'] == true) {
      return _resolveSkandaSashtiTruthTable(candidates);
    }
    if (rule['ashtami_viddha_rejection'] == true) {
      return _resolveRamNavamiTruthTable(candidates, today, targetInterval);
    }
    if (rule['trayodashi_viddha_rejection'] == true ||
        rule['previous_tithi_viddha_rejection'] == true) {
      return _resolveGenericViddhaRejectionTable(
        candidates,
        rule['kshaya_accept_previous_tithi_vedha'] == true,
        (rule['vriddhi_preference'] ?? 'last').toString(),
        (rule['kshaya_preference'] ?? 'first').toString(),
      );
    }
    return null;
  }

  bool _usesExclusiveTruthTable(Map<String, dynamic> rule) {
    for (final flag in const [
      'janmashtami_truth_table',
      'masik_janmashtami_truth_table',
      'vijayadashami_truth_table',
      'govatsa_truth_table',
      'mahashivaratri_truth_table',
      'diwali_truth_table',
      'ekadashi_nirnay_table',
      'purnima_vrat_18_ghadi_rule',
      'pradosh_truth_table',
      'sankashti_truth_table',
      'vinayaki_chaturthi_truth_table',
      'narasimha_jayanti_truth_table',
      'raksha_bandhan_truth_table',
      'govardhan_annakut_truth_table',
      'nag_panchami_paraviddha_table',
      'durgashtami_paraviddha_table',
      'akshaya_tritiya_purvahna_table',
      'anant_chaturdashi_paraviddha_table',
      'navratri_pratipada_table',
      'durva_ashtami_purvaviddha_table',
      'lalita_panchami_aparahna_table',
      'akshaya_navami_purvahna_table',
      'naraka_chaturdashi_abhyanga_table',
      'darsha_amavasya_aparahna_table',
      'gauri_tritiya_parayuta_table',
      'madhyahna_purvatithi_vedha_rejection',
      'panchami_viddha_allowed',
      'ashtami_viddha_rejection',
      'trayodashi_viddha_rejection',
      'previous_tithi_viddha_rejection',
      'tithi_boundary_rule',
    ]) {
      if (rule[flag] == true) {
        return true;
      }
    }
    return _isEkadashiNirnayRule(rule) ||
        _isPradoshRule(rule) ||
        _isSankashtiRule(rule);
  }

  bool _isEkadashiNirnayRule(Map<String, dynamic> rule) =>
      (rule['tithi'] as int? ?? 0) == 11 &&
      (rule['ekadashi_nirnay_table'] == true ||
          rule['require_vaishnava_ekadashi_today'] == true);

  bool _isPradoshRule(Map<String, dynamic> rule) =>
      (rule['tithi'] as int? ?? 0) == 13 &&
      _normalizeKarmakalaType((rule['karmakala_type'] ?? '').toString()) ==
          'pradosha' &&
      rule['fasting'] == true;

  bool _isSankashtiRule(Map<String, dynamic> rule) =>
      (rule['tithi'] as int? ?? 0) == 4 &&
      (rule['paksha']?.toString() ?? '') == 'Krishna' &&
      _normalizeKarmakalaType((rule['karmakala_type'] ?? '').toString()) ==
          'moonrise' &&
      (rule['description']?.toString() ?? '')
          .toLowerCase()
          .contains('sankashti');

  bool _isPhuldolotsavaRule(Map<String, dynamic> rule) =>
      (rule['resolver']?.toString() ?? '') == 'phuldolotsava' ||
      (rule['family']?.toString() ?? '') == 'phuldolotsava' ||
      (rule['dual_day_rule']?.toString() ?? '') ==
          'if_purnima_and_pratipada_both_have_sunrise_uttara_phalguni_choose_purnima';

  /// Satsangi Jeevan 4.60 Phuldolotsava:
  /// - Phalguna boundary around Shukla Purnima → Krishna Pratipada
  /// - mandatory Uttara Phalguni at sunrise on the selected civil day
  /// - if both Purnima and Pratipada have sunrise Uttara Phalguni, choose Purnima
  /// - if only one candidate has it, choose that day
  /// - if neither has it, fall back to the main Pratipada candidate (Padwa)
  Map<String, dynamic>? _resolvePhuldolotsavaFestival(
    String festivalName,
    Map<String, dynamic> rule,
    DateTime date,
    Map<String, dynamic> today,
    Map<String, dynamic> tomorrow,
  ) {
    final requiredNakshatra =
        rule['nakshatra']?.toString() ?? 'Uttara Phalguni';
    final karmakalaType = _normalizeKarmakalaType(
        (rule['karmakala_type'] ?? 'sunrise').toString());
    final requireSunriseNakshatra = rule['require_sunrise_nakshatra'] ?? true;

    final daySpecs = [
      {'details': today, 'date': date, 'offset': 0},
      {
        'details': tomorrow,
        'date': date.add(const Duration(days: 1)),
        'offset': 1,
      },
    ];

    Map<String, dynamic>? purnimaDay;
    Map<String, dynamic>? pratipadaDay;

    for (final spec in daySpecs) {
      final details = spec['details']! as Map<String, dynamic>;
      final role = _phuldolotsavaCandidateRole(details, rule);
      if (role == null) {
        continue;
      }

      final hasSunriseNak = _hasSunriseNakshatra(details, requiredNakshatra);
      // Keep the day as a fallback candidate even when nakshatra misses.

      final entry = {
        'date': (spec['date']! as DateTime).toIso8601String().split('T')[0],
        'day_offset': spec['offset'],
        'role': role,
        'has_sunrise_nakshatra': hasSunriseNak,
        'paksha': role == 'purnima' ? 'Shukla' : 'Krishna',
        'tithi': role == 'purnima' ? 15 : 1,
      };

      if (role == 'purnima') {
        purnimaDay = entry;
      } else {
        pratipadaDay = entry;
      }
    }

    if (purnimaDay == null && pratipadaDay == null) {
      return null;
    }

    Map<String, dynamic>? winner;
    String? reason;

    final purnimaMatch =
        purnimaDay != null && purnimaDay['has_sunrise_nakshatra'] == true;
    final pratipadaMatch =
        pratipadaDay != null && pratipadaDay['has_sunrise_nakshatra'] == true;

    if (purnimaMatch && pratipadaMatch) {
      winner = purnimaDay;
      reason = 'phuldolotsava_both_have_sunrise_uttara_phalguni_choose_purnima';
    } else if (purnimaMatch) {
      winner = purnimaDay;
      reason = 'phuldolotsava_purnima_sunrise_uttara_phalguni';
    } else if (pratipadaMatch) {
      winner = pratipadaDay;
      reason = 'phuldolotsava_pratipada_sunrise_uttara_phalguni';
    } else if (pratipadaDay != null) {
      winner = pratipadaDay;
      reason =
          'phuldolotsava_fallback_pratipada_without_sunrise_uttara_phalguni';
    } else {
      // Only Purnima is in the today/tomorrow window without sunrise Uttara Phalguni.
      return null;
    }

    final calendarType =
        (today['Hindu_Calendar']?['Calendar_Type']?.toString() ?? 'amanta')
            .toLowerCase();

    return {
      'festival_name': festivalName,
      'required_tithi': winner['tithi'],
      'paksha': winner['paksha'],
      'calendar_type': calendarType,
      'karmakala_type': karmakalaType,
      'tithi_at_karmakala_today': purnimaMatch ||
          (pratipadaDay != null &&
              pratipadaDay['day_offset'] == 0 &&
              pratipadaMatch),
      'tithi_at_karmakala_tomorrow': (purnimaDay != null &&
              purnimaDay['day_offset'] == 1 &&
              purnimaMatch) ||
          (pratipadaDay != null &&
              pratipadaDay['day_offset'] == 1 &&
              pratipadaMatch),
      'tithi_coverage_seconds_today': 0.0,
      'tithi_coverage_seconds_tomorrow': 0.0,
      'tithi_at_sunrise_today':
          _phuldolotsavaCandidateRole(today, rule) != null,
      'tithi_at_sunrise_tomorrow':
          _phuldolotsavaCandidateRole(tomorrow, rule) != null,
      'is_tithi_vriddhi': false,
      'is_tithi_kshaya': false,
      'target_tithi_start_jd': null,
      'target_tithi_end_jd': null,
      'standard_date': winner['date'],
      'observance_date': winner['date'],
      'observance_note': null,
      'decision': {
        'strict_karmakala': rule['strict_karmakala'] ?? true,
        'require_sunrise_nakshatra': requireSunriseNakshatra,
        'preferred_nakshatra': requiredNakshatra,
        'dual_day_rule': rule['dual_day_rule'] ??
            'if_purnima_and_pratipada_both_have_sunrise_uttara_phalguni_choose_purnima',
        'purnima_has_sunrise_nakshatra': purnimaMatch,
        'pratipada_has_sunrise_nakshatra': pratipadaMatch,
        'winning_role': winner['role'],
        'winning_reason': reason,
        'winning_score': purnimaMatch || pratipadaMatch ? 1100 : 700,
      },
    };
  }

  /// Returns 'pratipada', 'purnima', or null.
  String? _phuldolotsavaCandidateRole(
    Map<String, dynamic> details,
    Map<String, dynamic> rule,
  ) {
    if (!_phuldolotsavaMonthAllowed(details, rule)) {
      return null;
    }

    final tithi = details['Tithi'] as Map<String, dynamic>? ?? const {};
    var paksha = tithi['paksha']?.toString() ?? '';
    var index = (tithi['index'] as num?)?.toInt() ?? 0;
    if (index > 15) {
      index -= 15;
    }

    final sunriseTithi =
        details['Tithi_At_Sunrise'] as Map<String, dynamic>? ?? const {};
    if (sunriseTithi.isNotEmpty) {
      paksha = sunriseTithi['paksha']?.toString() ?? paksha;
      index = (sunriseTithi['index'] as num?)?.toInt() ?? index;
      if (index > 15) {
        index -= 15;
      }
    }

    if (paksha == 'Shukla' && index == 15) {
      return 'purnima';
    }
    if (paksha == 'Krishna' && index == 1) {
      return 'pratipada';
    }
    return null;
  }

  bool _phuldolotsavaMonthAllowed(
    Map<String, dynamic> details,
    Map<String, dynamic> rule,
  ) {
    final calendar =
        details['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
    final amanta = _normalizeMonthName(
        calendar['Month_Amanta_En']?.toString() ??
            calendar['Month_Amanta']?.toString() ??
            '');
    final purnimanta = _normalizeMonthName(
        calendar['Month_Purnimanta_En']?.toString() ??
            calendar['Month_Purnimanta']?.toString() ??
            '');
    final calendarType =
        (calendar['Calendar_Type']?.toString() ?? 'amanta').toLowerCase();

    final allowedAmanta = (rule['allowed_months_amanta'] as List? ??
            (rule['month_amanta'] != null ? [rule['month_amanta']] : const []))
        .map((m) => _normalizeMonthName(m.toString()))
        .where((m) => m.isNotEmpty)
        .toList();
    final allowedPurnimanta = (rule['allowed_months_purnimanta'] as List? ??
            (rule['month_purnimanta'] != null
                ? [rule['month_purnimanta']]
                : const []))
        .map((m) => _normalizeMonthName(m.toString()))
        .where((m) => m.isNotEmpty)
        .toList();

    if ((rule['family']?.toString() ?? '') == 'phuldolotsava' &&
        allowedAmanta.isNotEmpty) {
      return amanta.isNotEmpty && allowedAmanta.contains(amanta);
    }

    if (calendarType == 'purnimanta' && rule['force_amanta_month'] != true) {
      if (allowedPurnimanta.isNotEmpty) {
        return purnimanta.isNotEmpty && allowedPurnimanta.contains(purnimanta);
      }
      if (allowedAmanta.isNotEmpty) {
        return amanta.isNotEmpty && allowedAmanta.contains(amanta);
      }
      return true;
    }

    if (allowedAmanta.isNotEmpty) {
      return amanta.isNotEmpty && allowedAmanta.contains(amanta);
    }
    if (allowedPurnimanta.isNotEmpty) {
      return purnimanta.isNotEmpty && allowedPurnimanta.contains(purnimanta);
    }
    return true;
  }

  bool _hasSunriseNakshatra(
    Map<String, dynamic> details,
    String requiredNakshatra,
  ) {
    final requiredNumber = _resolveNakshatraNumber(requiredNakshatra);

    final sunriseNak =
        details['Nakshatra_At_Sunrise'] as Map<String, dynamic>? ?? const {};
    if (sunriseNak.isNotEmpty) {
      final sunriseNumber = _resolveSnapshotNakshatraNumber(sunriseNak);
      if (requiredNumber != null && sunriseNumber != null) {
        return requiredNumber == sunriseNumber;
      }
      final sunriseName = sunriseNak['name']?.toString() ?? '';
      if (sunriseName.isNotEmpty) {
        return requiredNakshatra.toLowerCase() == sunriseName.toLowerCase() ||
            (requiredNumber != null &&
                _resolveNakshatraNumber(sunriseName) == requiredNumber);
      }
    }

    final dayNak = details['Nakshatra'] as Map<String, dynamic>? ?? const {};
    final dayNumber = _resolveSnapshotNakshatraNumber(dayNak);
    if (requiredNumber != null && dayNumber != null) {
      return requiredNumber == dayNumber;
    }
    final dayName = dayNak['name']?.toString() ?? '';
    if (dayName.isNotEmpty) {
      return requiredNakshatra.toLowerCase() == dayName.toLowerCase() ||
          (requiredNumber != null &&
              _resolveNakshatraNumber(dayName) == requiredNumber);
    }

    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final sunriseJd = (ctx['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    if (sunriseJd > 0.0) {
      for (final interval in (details['Nakshatra_Windows'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(Map<String, dynamic>.from) ??
          const <Map<String, dynamic>>[]) {
        final name = interval['name']?.toString() ??
            interval['nakshatra']?.toString() ??
            '';
        final intervalNumber = _resolveNakshatraNumber(name);
        final matches = requiredNumber != null && intervalNumber != null
            ? requiredNumber == intervalNumber
            : name.toLowerCase() == requiredNakshatra.toLowerCase();
        if (!matches) {
          continue;
        }
        final start = _extractJd(interval['start_jd'] ??
            (interval['start'] is Map ? interval['start']['jd'] : null));
        final end = _extractJd(interval['end_jd'] ??
            (interval['end'] is Map ? interval['end']['jd'] : null));
        if (start != null &&
            end != null &&
            sunriseJd >= start &&
            sunriseJd < end) {
          return true;
        }
      }
    }

    return false;
  }

  Map<String, dynamic>? _resolveHolikaLunarEclipseException(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> today,
  ) {
    if (!_lunarEclipseOnDay(today)) {
      return null;
    }
    if (candidates[1]['target_at_karmakala'] == true &&
        candidates[1]['rule_rejected'] != true) {
      return _markSpecialWinner(
        candidates[1],
        'holika_lunar_eclipse_shift_to_second_pradosha',
      );
    }
    if (candidates[0]['target_during_observance'] == true &&
        candidates[0]['rule_rejected'] != true) {
      return _markSpecialWinner(
        candidates[0],
        'holika_lunar_eclipse_perform_on_first_night',
      );
    }
    return null;
  }

  /// Mirror FestivalRuleTruthTables::resolveJanmashtamiTruthTable (PHP).
  Map<String, dynamic>? _resolveJanmashtamiTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> today,
    Map<String, dynamic> targetInterval,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];
    final jayantiDay1 = day1['target_at_karmakala'] == true &&
        day1['nakshatra_matches'] == true &&
        day1['preferred_weekday_matches'] == true;
    final jayantiDay2 = day2['target_at_karmakala'] == true &&
        day2['nakshatra_matches'] == true &&
        day2['preferred_weekday_matches'] == true;

    if (jayantiDay1) {
      return _markSpecialWinner(day1, 'janmashtami_jayanti_yoga_day1');
    }
    if (jayantiDay2) {
      return _markSpecialWinner(day2, 'janmashtami_jayanti_yoga_day2');
    }
    if (_previousTithiActiveAtPoint(today, targetInterval, 'sunset')) {
      return _markSpecialWinner(day2, 'janmashtami_saptami_viddha_choose_day2');
    }
    // Pure Rohini on day2 only when day2 still has Ashtami during observance/karmakala.
    if (day1['nakshatra_matches'] != true &&
        day2['nakshatra_matches'] == true &&
        (day2['target_during_observance'] == true ||
            day2['target_at_karmakala'] == true)) {
      return _markSpecialWinner(day2, 'janmashtami_shuddha_rohini_day2');
    }
    // Rohini on day1: prefer day2 only if day2 still has target.
    if (day1['nakshatra_matches'] == true &&
        (day2['target_during_observance'] == true ||
            day2['target_at_karmakala'] == true)) {
      return _markSpecialWinner(
          day2, 'janmashtami_rohini_both_days_choose_day2');
    }
    if (day1['target_at_karmakala'] == true &&
        day2['target_at_karmakala'] != true) {
      return _markSpecialWinner(day1, 'janmashtami_nishitha_only_day1');
    }
    // Sunrise shuddha Ashtami day1 (no nishitha Rohini yoga).
    if (day1['target_during_observance'] == true) {
      return _markSpecialWinner(
          day1, 'janmashtami_shuddha_sunrise_ashtami_day1');
    }
    if (day2['target_during_observance'] == true) {
      return _markSpecialWinner(
        day2,
        day2['target_at_karmakala'] == true
            ? 'janmashtami_nishitha_day2_or_both'
            : 'janmashtami_no_rohini_default_day2',
      );
    }
    return null;
  }

  Map<String, dynamic>? _resolveSkandaSashtiTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1StartsBeforeSunset =
        (day1['target_interval_start_jd'] as double) <
            (day1['sunset_jd'] as double);
    final day1IsPanchamiAtSunriseDay = day1['target_at_sunrise'] != true;

    if (day1['target_during_observance'] == true &&
        day1['target_at_karmakala'] == true &&
        day1['rule_rejected'] != true &&
        day1IsPanchamiAtSunriseDay &&
        day1StartsBeforeSunset) {
      return _markSpecialWinner(
          day1, 'skanda_sashti_panchami_viddha_evening_match');
    }
    if (day2['target_at_sunrise'] == true &&
        day2['target_during_observance'] == true &&
        day2['rule_rejected'] != true) {
      return _markSpecialWinner(day2, 'skanda_sashti_shuddha_sunrise_match');
    }
    if (day2['target_at_karmakala'] == true && day2['rule_rejected'] != true) {
      return _markSpecialWinner(day2, 'skanda_sashti_evening_day2_match');
    }
    return day1['target_during_observance'] == true &&
            day1['rule_rejected'] != true
        ? _markSpecialWinner(day1, 'skanda_sashti_fallback_day1')
        : null;
  }

  Map<String, dynamic> _resolveGenericViddhaRejectionTable(
    List<Map<String, dynamic>> candidates,
    bool kshayaAcceptViddha,
    String vriddhiPreference,
    String kshayaPreference,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1Vyapti = (day1['target_window_overlap_seconds'] as num) > 0;
    final day2Vyapti = (day2['target_window_overlap_seconds'] as num) > 0;

    final day1Viddha = day1['prev_tithi_at_sunrise'] == true;
    final day2Viddha = day2['prev_tithi_at_sunrise'] == true;

    if (day1Vyapti && !day1Viddha) {
      return _markSpecialWinner(day1, 'generic_shuddha_day1');
    }

    if (day2Vyapti && !day2Viddha) {
      return _markSpecialWinner(day2, 'generic_shuddha_day2');
    }

    if (day1Vyapti && day2Vyapti) {
      if (vriddhiPreference == 'first') {
        return _markSpecialWinner(day1, 'generic_vriddhi_viddha_first');
      }
      return _markSpecialWinner(day2, 'generic_vriddhi_viddha_last');
    }

    if (day1Vyapti) {
      if (kshayaAcceptViddha) {
        return _markSpecialWinner(day1, 'generic_accept_viddha_day1');
      }
    } else if (day2Vyapti && kshayaAcceptViddha) {
      return _markSpecialWinner(day2, 'generic_accept_viddha_day2');
    }

    final preference = kshayaPreference.trim().toLowerCase();
    if (preference == 'merged_host_day' ||
        preference == 'merged_day' ||
        preference == 'host_day' ||
        preference == 'merged') {
      final day1Host = day1['target_during_observance'] == true;
      final day2Host = day2['target_during_observance'] == true;
      if (day1Host && !day2Host) {
        return _markSpecialWinner(day1, 'generic_kshaya_merged_host_day1');
      }
      if (day2Host && !day1Host) {
        return _markSpecialWinner(day2, 'generic_kshaya_merged_host_day2');
      }
      return _markSpecialWinner(
          day1, 'generic_kshaya_merged_host_fallback_day1');
    }

    if (preference == 'first') {
      return _markSpecialWinner(day1, 'generic_kshaya_fallback_first');
    }

    return _markSpecialWinner(day2, 'generic_kshaya_fallback_last');
  }

  Map<String, dynamic>? _resolveVijayadashamiTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];
    if (day1['target_at_karmakala'] == true &&
        day2['target_at_karmakala'] != true) {
      return _markSpecialWinner(day1, 'vijayadashami_vijaya_kaal_only_day1');
    }
    if (day1['target_at_karmakala'] != true &&
        day2['target_at_karmakala'] == true) {
      return _markSpecialWinner(day2, 'vijayadashami_vijaya_kaal_only_day2');
    }
    if (day1['target_at_karmakala'] == true) {
      if (day1['nakshatra_matches'] == true) {
        return _markSpecialWinner(
            day1, 'vijayadashami_both_vijaya_kaal_shravana_day1');
      }
      if (day2['nakshatra_matches'] == true) {
        return _markSpecialWinner(
            day2, 'vijayadashami_both_vijaya_kaal_shravana_day2');
      }
      return _markSpecialWinner(
          day1, 'vijayadashami_both_vijaya_kaal_table_day1');
    }
    if (day1['target_during_observance'] == true &&
        (day1['target_interval_end_jd'] as double) <=
            (day1['target_window_start_jd'] as double)) {
      return null;
    }
    if (day1['target_during_observance'] == true &&
        day1['nakshatra_matches'] == true) {
      return _markSpecialWinner(day1, 'vijayadashami_kshaya_shravana_day1');
    }
    if (day2['target_during_observance'] == true &&
        day2['nakshatra_matches'] == true) {
      return _markSpecialWinner(day2, 'vijayadashami_kshaya_shravana_day2');
    }
    if (day2['target_during_observance'] == true) {
      return _markSpecialWinner(day2, 'vijayadashami_kshaya_default_day2');
    }
    return day1['target_during_observance'] == true
        ? _markSpecialWinner(day1, 'vijayadashami_kshaya_fallback_day1')
        : null;
  }

  Map<String, dynamic>? _resolveGovatsaTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];
    if (day1['target_at_karmakala'] == true &&
        day2['target_at_karmakala'] != true) {
      return _markSpecialWinner(day1, 'govatsa_pradosha_only_day1');
    }
    if (day1['target_at_karmakala'] != true &&
        day2['target_at_karmakala'] == true) {
      return _markSpecialWinner(day2, 'govatsa_pradosha_only_day2');
    }
    if (day1['target_at_karmakala'] == true) {
      return _markSpecialWinner(day2, 'govatsa_equal_pradosha_choose_day2');
    }
    return null;
  }

  Map<String, dynamic>? _resolveMahashivaratriTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];
    final day1Full =
        ((day1['target_window_coverage_ratio'] as num?)?.toDouble() ?? 0) >=
            0.999;
    final day2Full =
        ((day2['target_window_coverage_ratio'] as num?)?.toDouble() ?? 0) >=
            0.999;
    if (day1Full && !day2Full) {
      return _markSpecialWinner(
          day1, 'mahashivaratri_day1_full_over_day2_partial');
    }
    if (!day1Full && day2Full) {
      return _markSpecialWinner(
          day2, 'mahashivaratri_day2_full_over_day1_partial');
    }
    if (day1Full) {
      return _markSpecialWinner(
          day2, 'mahashivaratri_both_full_nishitha_choose_day2');
    }

    final day1Overlap =
        (day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    final day2Overlap =
        (day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;

    if (day1Overlap > day2Overlap && day1Overlap > 0.0) {
      return _markSpecialWinner(day1, 'mahashivaratri_day1_longer_overlap');
    }
    if (day2Overlap > day1Overlap && day2Overlap > 0.0) {
      return _markSpecialWinner(day2, 'mahashivaratri_day2_longer_overlap');
    }

    if (day1['target_at_karmakala'] == true &&
        day2['target_at_karmakala'] != true) {
      return _markSpecialWinner(day1, 'mahashivaratri_nishitha_only_day1');
    }
    if (day1['target_at_karmakala'] != true &&
        day2['target_at_karmakala'] == true) {
      return _markSpecialWinner(day2, 'mahashivaratri_nishitha_only_day2');
    }
    return null;
  }

  Map<String, dynamic>? _resolveDiwaliTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];

    final d1Vyapti = day1['target_at_karmakala'] == true;
    final d2Vyapti = day2['target_at_karmakala'] == true;

    if (d1Vyapti && !d2Vyapti) {
      return _markSpecialWinner(day1, 'diwali_d1_only_pradosha');
    }
    if (!d1Vyapti && d2Vyapti) {
      return _markSpecialWinner(day2, 'diwali_d2_only_pradosha');
    }
    if (d1Vyapti) {
      return _markSpecialWinner(day2, 'diwali_both_pradosha_d2');
    }
    return _markSpecialWinner(day1, 'diwali_both_avyapti_d1');
  }

  /// Satsangi Jeevan 4.60 (śl. 24–27) Rama Navami:
  /// - take Ashtami-vedha-free madhyahna-vyapini Navami;
  /// - if madhyahna-vyapini on both days, or not clearly on either day, take the later (para) Navami;
  /// - Ashtami-viddha Navami is rejected even if Punarvasu is present;
  /// - on kshaya of the pure Navami, the purva-yuk / Ashtami-joined day is accepted.
  Map<String, dynamic> _resolveRamNavamiTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> today,
    Map<String, dynamic> targetInterval,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1Vyapti =
        ((day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
                0.0 ||
            day1['target_at_karmakala'] == true;
    final day2Vyapti =
        ((day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
                0.0 ||
            day2['target_at_karmakala'] == true;
    final day1Viddha = day1['prev_tithi_at_sunrise'] == true ||
        _previousTithiActiveAtPoint(today, targetInterval, 'sunrise');
    final day2Viddha = day2['prev_tithi_at_sunrise'] == true;
    final day1During = day1['target_during_observance'] == true;
    final day2During = day2['target_during_observance'] == true;

    final day1ShuddhaVyapti = day1Vyapti && !day1Viddha && day1During;
    final day2ShuddhaVyapti = day2Vyapti && !day2Viddha && day2During;

    if (day1ShuddhaVyapti && day2ShuddhaVyapti) {
      return _markSpecialWinner(
          day2, 'ram_navami_both_madhyahna_choose_para_day2');
    }
    if (day1ShuddhaVyapti) {
      return _markSpecialWinner(day1, 'ram_navami_shuddha_madhyahna_day1');
    }
    if (day2ShuddhaVyapti) {
      return _markSpecialWinner(day2, 'ram_navami_shuddha_madhyahna_day2');
    }
    if (day1Viddha && !day2Viddha && day2During) {
      return _markSpecialWinner(
          day2, 'ram_navami_ashtami_viddha_reject_choose_para_day2');
    }
    if (!day1Vyapti && !day2Vyapti) {
      if (!day2Viddha && day2During) {
        return _markSpecialWinner(
            day2, 'ram_navami_neither_madhyahna_choose_para_day2');
      }
      if (day1During) {
        return _markSpecialWinner(
            day1, 'ram_navami_kshaya_accept_purva_yuk_day1');
      }
    }
    if (day1Vyapti && day1During && !day2Vyapti) {
      return _markSpecialWinner(
        day1,
        day1Viddha
            ? 'ram_navami_kshaya_accept_ashtami_viddha_day1'
            : 'ram_navami_shuddha_madhyahna_day1',
      );
    }
    if (day2Vyapti && day2During) {
      return _markSpecialWinner(
        day2,
        day2Viddha
            ? 'ram_navami_accept_day2_with_vedha'
            : 'ram_navami_shuddha_madhyahna_day2',
      );
    }
    if (day2During) {
      return _markSpecialWinner(day2, 'ram_navami_fallback_para_day2');
    }
    return _markSpecialWinner(day1, 'ram_navami_fallback_purva_day1');
  }

  Map<String, dynamic>? _resolveMasikJanmashtamiTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];

    if (day1['target_at_karmakala'] == true &&
        day2['target_at_karmakala'] != true) {
      return _markSpecialWinner(day1, 'masik_janmashtami_nishitha_only_day1');
    }
    if (day1['target_at_karmakala'] != true &&
        day2['target_at_karmakala'] == true) {
      return _markSpecialWinner(day2, 'masik_janmashtami_nishitha_only_day2');
    }
    if (day1['target_at_karmakala'] == true) {
      return _markSpecialWinner(
          day1, 'masik_janmashtami_both_nishitha_choose_day1');
    }
    if (day1['target_during_observance'] == true) {
      final winner = _markSpecialWinner(
          day1, 'masik_janmashtami_no_nishitha_fallback_day1');
      winner['score'] = math.min((winner['score'] as int?) ?? 0, 19000);
      return winner;
    }
    if (day2['target_during_observance'] == true) {
      final winner = _markSpecialWinner(
          day2, 'masik_janmashtami_no_nishitha_fallback_day2');
      winner['score'] = math.min((winner['score'] as int?) ?? 0, 19000);
      return winner;
    }
    return null;
  }

  Map<String, dynamic>? _resolveGovardhanAnnakutTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    // SJ 4.58 + Dharma Sindhu (mirrors FestivalRuleTruthTables.php).
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day2Sunrise = (day2['sunrise_jd'] as num?)?.toDouble() ?? 0.0;

    if (_isTargetAtPoint(day2Sunrise, targetInterval)) {
      final safe = _isGovardhanSafeUdayaPratipadaDay(day2, targetInterval);
      if (safe['safe'] == true) {
        return day2['target_during_observance'] == true
            ? _markSpecialWinner(day2, safe['reason'] as String)
            : null;
      }
      return day1['target_during_observance'] == true
          ? _markSpecialWinner(day1, safe['reason'] as String)
          : null;
    }

    if (day1['target_at_sunrise'] == true) {
      final safe = _isGovardhanSafeUdayaPratipadaDay(day1, targetInterval);
      if (safe['safe'] == true && day1['target_during_observance'] == true) {
        return _markSpecialWinner(day1, safe['reason'] as String);
      }
      return null;
    }

    if (day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1,
          'govardhan_kshaya_pratipada_sthula_chandra_darshana_amavasya_viddha_day');
    }
    return null;
  }

  Map<String, dynamic> _isGovardhanSafeUdayaPratipadaDay(
    Map<String, dynamic> day,
    Map<String, dynamic> targetInterval,
  ) {
    final sunriseJd = (day['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final targetEndJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final dayMuhurtaSeconds =
        (day['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0;
    final fallbackThresholdSeconds =
        govardhanPreviousViddhaFallbackBelowMuhurtas * dayMuhurtaSeconds;
    final fullRitesThresholdSeconds =
        govardhanLaterPratipadaFullRitesMuhurtas * dayMuhurtaSeconds;
    final postSunriseSeconds = math.max(0, (targetEndJd - sunriseJd) * 86400.0);

    // SJ 4.58: sayahna-vyapini = overlap with local sayankala window
    // (not a requirement that the tithi still be running at the sunset instant).
    final sayahnaVyapini =
        ((day['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
            0.0;
    if (!sayahnaVyapini) {
      return {
        'safe': false,
        'reason':
            'govardhan_pratipada_not_sayahna_use_amavasya_viddha_prev_day',
      };
    }

    if (fallbackThresholdSeconds <= 0.0 ||
        postSunriseSeconds < fallbackThresholdSeconds) {
      return {
        'safe': false,
        'reason':
            'govardhan_pratipada_below_9_muhurta_use_amavasya_viddha_prev_day',
      };
    }

    if (fullRitesThresholdSeconds > 0.0 &&
        postSunriseSeconds >= fullRitesThresholdSeconds) {
      return {
        'safe': true,
        'reason': 'govardhan_pratipada_10_muhurta_sayahna_later_day',
      };
    }

    return {
      'safe': true,
      'reason': 'govardhan_pratipada_9_plus_muhurta_sayahna_later_day',
    };
  }

  Map<String, dynamic>? _resolveNagPanchamiTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final startJd = (targetInterval['start_jd'] as num?)?.toDouble() ?? 0.0;
    final endJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final day1Sunrise = (day1['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day2Sunrise = (day2['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day1SixGhadiJd =
        _dynamicDayGhadiThresholdJd(day1, nagPanchamiShashthiVedhaGhadi);
    final day2SixGhadiJd =
        _dynamicDayGhadiThresholdJd(day2, nagPanchamiShashthiVedhaGhadi);
    final day1AtSunrise = day1['target_at_sunrise'] == true;
    final day2AtSunrise = day2['target_at_sunrise'] == true;

    if (day1AtSunrise && day2AtSunrise) {
      return day1['target_during_observance'] == true
          ? _markSpecialWinner(day1, 'nag_panchami_vriddhi_first_day')
          : null;
    }

    if (day2AtSunrise) {
      final panchamiSpanDay2 = math.max(0, endJd - day2Sunrise);
      if (panchamiSpanDay2 >= day2SixGhadiJd) {
        return day2['target_during_observance'] == true
            ? _markSpecialWinner(
                day2, 'nag_panchami_shashthi_viddha_6_ghadi_day2')
            : null;
      }

      final chaturthiSpanDay1 = math.max(0, startJd - day1Sunrise);
      if (chaturthiSpanDay1 <= day1SixGhadiJd) {
        if (day1['target_during_observance'] == true) {
          return _markSpecialWinner(
              day1, 'nag_panchami_chaturthi_vedha_under_6_ghadi_day1');
        }
        return day2['target_during_observance'] == true
            ? _markSpecialWinner(day2, 'nag_panchami_short_pair_fallback_day2')
            : null;
      }
      return day2['target_during_observance'] == true
          ? _markSpecialWinner(
              day2, 'nag_panchami_chaturthi_vedha_over_6_ghadi_day2')
          : null;
    }

    if (day1AtSunrise) {
      final panchamiSpanDay1 = math.max(0, endJd - day1Sunrise);
      if (panchamiSpanDay1 >= day1SixGhadiJd &&
          day1['target_during_observance'] == true) {
        return _markSpecialWinner(
            day1, 'nag_panchami_shashthi_viddha_6_ghadi_day1');
      }
      return null;
    }

    if (day1['target_during_observance'] == true) {
      return _markSpecialWinner(
          day1, 'nag_panchami_kshaya_chaturthi_viddha_day1');
    }
    return null;
  }

  double _dynamicDayGhadiThresholdJd(
      Map<String, dynamic> candidate, double ghadis) {
    final dayMuhurtaSeconds =
        (candidate['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0;
    if (dayMuhurtaSeconds > 0.0) {
      return (ghadis * (dayMuhurtaSeconds / 2.0)) / 86400.0;
    }
    return ghadis / 60.0;
  }

  Map<String, dynamic>? _resolveDurgashtamiTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final endJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final day1Sunrise = (day1['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day2Sunrise = (day2['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day1AtSunrise = day1['target_at_sunrise'] == true;
    final day2AtSunrise = day2['target_at_sunrise'] == true;

    if (day1AtSunrise && day2AtSunrise) {
      return day1['target_during_observance'] == true
          ? _markSpecialWinner(day1, 'durgashtami_vriddhi_first_day')
          : null;
    }

    if (day2AtSunrise) {
      final thresholdSeconds = durgashtamiParaviddhaMuhurtas *
          ((day2['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
      final ashtamiSpanDay2Seconds =
          math.max(0, (endJd - day2Sunrise) * 86400.0);
      if (thresholdSeconds > 0.0 &&
          ashtamiSpanDay2Seconds >= thresholdSeconds) {
        return day2['target_during_observance'] == true
            ? _markSpecialWinner(
                day2, 'durgashtami_navami_viddha_3_muhurta_day2')
            : null;
      }
      if (day1['target_during_observance'] == true) {
        return _markSpecialWinner(
            day1, 'durgashtami_below_3_muhurta_saptami_viddha_day1');
      }
      return day2['target_during_observance'] == true
          ? _markSpecialWinner(day2, 'durgashtami_short_pair_fallback_day2')
          : null;
    }

    if (day1AtSunrise) {
      final thresholdSeconds = durgashtamiParaviddhaMuhurtas *
          ((day1['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
      final ashtamiSpanDay1Seconds =
          math.max(0, (endJd - day1Sunrise) * 86400.0);
      if (thresholdSeconds > 0.0 &&
          ashtamiSpanDay1Seconds >= thresholdSeconds &&
          day1['target_during_observance'] == true) {
        return _markSpecialWinner(
            day1, 'durgashtami_navami_viddha_3_muhurta_day1');
      }
      return null;
    }

    if (day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'durgashtami_kshaya_saptami_yuta_day1');
    }
    return null;
  }

  Map<String, dynamic>? _resolveAkshayaTritiyaTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final endJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final day2Sunrise = (day2['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day1AtSunrise = day1['target_at_sunrise'] == true;
    final day2AtSunrise = day2['target_at_sunrise'] == true;

    if (day1AtSunrise && day2AtSunrise) {
      return day1['target_during_observance'] == true
          ? _markSpecialWinner(day1, 'akshaya_tritiya_vriddhi_first_day')
          : null;
    }

    if (day2AtSunrise) {
      final day1PurvahnaVyapti =
          ((day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
              0.0;
      if (day1PurvahnaVyapti) {
        final thresholdSeconds = akshayaTritiyaPurvahnaMuhurtas *
            ((day2['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
        final tritiyaSpanDay2Seconds =
            math.max(0, (endJd - day2Sunrise) * 86400.0);
        if (thresholdSeconds > 0.0 &&
            tritiyaSpanDay2Seconds >= thresholdSeconds) {
          return day2['target_during_observance'] == true
              ? _markSpecialWinner(
                  day2, 'akshaya_tritiya_both_purvahna_day2_3_muhurta')
              : null;
        }
        return day1['target_during_observance'] == true
            ? _markSpecialWinner(day1,
                'akshaya_tritiya_both_purvahna_below_3_muhurta_purva_day1')
            : null;
      }
      return day2['target_during_observance'] == true
          ? _markSpecialWinner(day2, 'akshaya_tritiya_purvahna_vyapini_day2')
          : null;
    }

    if (day1AtSunrise) {
      return null;
    }

    return day1['target_during_observance'] == true
        ? _markSpecialWinner(day1, 'akshaya_tritiya_kshaya_first_day')
        : null;
  }

  Map<String, dynamic>? _resolveAnantChaturdashiTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final endJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final day1Sunrise = (day1['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day2Sunrise = (day2['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day1AtSunrise = day1['target_at_sunrise'] == true;
    final day2AtSunrise = day2['target_at_sunrise'] == true;

    if (day1AtSunrise && day2AtSunrise) {
      return day1['target_during_observance'] == true
          ? _markSpecialWinner(day1, 'anant_chaturdashi_vriddhi_first_day')
          : null;
    }

    if (day2AtSunrise) {
      final thresholdSeconds = anantChaturdashiParaviddhaMuhurtas *
          ((day2['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
      final spanDay2Seconds = math.max(0, (endJd - day2Sunrise) * 86400.0);
      if (thresholdSeconds > 0.0 && spanDay2Seconds >= thresholdSeconds) {
        return day2['target_during_observance'] == true
            ? _markSpecialWinner(day2, 'anant_chaturdashi_2_muhurta_day2')
            : null;
      }
      if (day1['target_during_observance'] == true) {
        return _markSpecialWinner(
            day1, 'anant_chaturdashi_below_2_muhurta_prev_day1');
      }
      return day2['target_during_observance'] == true
          ? _markSpecialWinner(
              day2, 'anant_chaturdashi_short_pair_fallback_day2')
          : null;
    }

    if (day1AtSunrise) {
      final thresholdSeconds = anantChaturdashiParaviddhaMuhurtas *
          ((day1['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
      final spanDay1Seconds = math.max(0, (endJd - day1Sunrise) * 86400.0);
      if (thresholdSeconds > 0.0 &&
          spanDay1Seconds >= thresholdSeconds &&
          day1['target_during_observance'] == true) {
        return _markSpecialWinner(day1, 'anant_chaturdashi_2_muhurta_day1');
      }
      return null;
    }

    return day1['target_during_observance'] == true
        ? _markSpecialWinner(day1, 'anant_chaturdashi_kshaya_day1')
        : null;
  }

  Map<String, dynamic>? _resolveNavratriPratipadaTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final endJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final day1Sunrise = (day1['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day2Sunrise = (day2['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final day1AtSunrise = day1['target_at_sunrise'] == true;
    final day2AtSunrise = day2['target_at_sunrise'] == true;

    if (day1AtSunrise && day2AtSunrise) {
      return day1['target_during_observance'] == true
          ? _markSpecialWinner(day1, 'navratri_pratipada_vriddhi_first_day')
          : null;
    }

    if (day2AtSunrise) {
      final thresholdSeconds = navratriPratipadaMinMuhurtas *
          ((day2['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
      final spanDay2Seconds = math.max(0, (endJd - day2Sunrise) * 86400.0);
      if (thresholdSeconds > 0.0 && spanDay2Seconds >= thresholdSeconds) {
        return day2['target_during_observance'] == true
            ? _markSpecialWinner(day2, 'navratri_pratipada_one_muhurta_day2')
            : null;
      }
      return day1['target_during_observance'] == true
          ? _markSpecialWinner(
              day1, 'navratri_pratipada_below_one_muhurta_amavasya_viddha_day1')
          : null;
    }

    if (day1AtSunrise) {
      final thresholdSeconds = navratriPratipadaMinMuhurtas *
          ((day1['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
      final spanDay1Seconds = math.max(0, (endJd - day1Sunrise) * 86400.0);
      if (thresholdSeconds > 0.0 &&
          spanDay1Seconds >= thresholdSeconds &&
          day1['target_during_observance'] == true) {
        return _markSpecialWinner(day1, 'navratri_pratipada_one_muhurta_day1');
      }
      return null;
    }

    return day1['target_during_observance'] == true
        ? _markSpecialWinner(
            day1, 'navratri_pratipada_kshaya_amavasya_viddha_day1')
        : null;
  }

  Map<String, dynamic>? _resolveDurvaAshtamiTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final startJd = (targetInterval['start_jd'] as num?)?.toDouble() ?? 0.0;
    final day1Sunset = (day1['sunset_jd'] as num?)?.toDouble() ?? 0.0;
    final day1AtSunrise = day1['target_at_sunrise'] == true;
    final day2AtSunrise = day2['target_at_sunrise'] == true;

    if (day1AtSunrise && day2AtSunrise) {
      return day1['target_during_observance'] == true
          ? _markSpecialWinner(day1, 'durva_ashtami_vriddhi_first_day')
          : null;
    }

    if (day2AtSunrise) {
      final thresholdSeconds = durvaAshtamiPurvaviddhaMuhurtas *
          ((day1['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
      final leadBeforeSunsetSeconds =
          math.max(0, (day1Sunset - startJd) * 86400.0);
      if (thresholdSeconds > 0.0 &&
          leadBeforeSunsetSeconds >= thresholdSeconds &&
          day1['target_during_observance'] == true) {
        return _markSpecialWinner(
            day1, 'durva_ashtami_purvaviddha_three_muhurta_before_sunset_day1');
      }
      return day2['target_during_observance'] == true
          ? _markSpecialWinner(
              day2, 'durva_ashtami_day2_when_no_three_muhurta_purvaviddha')
          : null;
    }

    if (day1AtSunrise && day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'durva_ashtami_first_sunrise_day');
    }

    return day1['target_during_observance'] == true
        ? _markSpecialWinner(day1, 'durva_ashtami_kshaya_first_day')
        : null;
  }

  Map<String, dynamic>? _resolveFirstFallbackKarmakalaTruthTable(
    List<Map<String, dynamic>> candidates,
    String reasonPrefix,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1Overlap =
        (day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    final day2Overlap =
        (day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;

    if (day1Overlap > 0.0 &&
        day2Overlap <= 0.0 &&
        day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, '${reasonPrefix}_only_first_karmakala');
    }
    if (day2Overlap > 0.0 &&
        day1Overlap <= 0.0 &&
        day2['target_during_observance'] == true) {
      return _markSpecialWinner(day2, '${reasonPrefix}_only_second_karmakala');
    }
    return day1['target_during_observance'] == true
        ? _markSpecialWinner(day1, '${reasonPrefix}_both_or_neither_keep_first')
        : null;
  }

  Map<String, dynamic>? _resolveNarakaChaturdashiAbhyangaTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1AtMoonrise = day1['target_at_karmakala'] == true;
    final day2AtMoonrise = day2['target_at_karmakala'] == true;

    if (day1AtMoonrise && !day2AtMoonrise) {
      return _markSpecialWinner(
          day1, 'naraka_chaturdashi_abhyanga_chandrodaya_day1');
    }
    if (!day1AtMoonrise && day2AtMoonrise) {
      return _markSpecialWinner(
          day2, 'naraka_chaturdashi_abhyanga_chandrodaya_day2');
    }
    if (day1AtMoonrise) {
      return _markSpecialWinner(
          day1, 'naraka_chaturdashi_abhyanga_both_chandrodaya_keep_first');
    }
    if (day1['target_at_sunrise'] == true) {
      return _markSpecialWinner(
          day1, 'naraka_chaturdashi_abhyanga_ushah_sunrise_fallback_day1');
    }
    if (day2['target_at_sunrise'] == true) {
      return _markSpecialWinner(
          day2, 'naraka_chaturdashi_abhyanga_ushah_sunrise_fallback_day2');
    }
    if (day1['target_during_observance'] == true) {
      return _markSpecialWinner(
          day1, 'naraka_chaturdashi_abhyanga_observance_fallback_day1');
    }
    return day2['target_during_observance'] == true
        ? _markSpecialWinner(
            day2, 'naraka_chaturdashi_abhyanga_observance_fallback_day2')
        : null;
  }

  Map<String, dynamic>? _resolveTithiBoundaryTruthTable(
    DateTime date,
    Map<String, dynamic> rule,
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    final boundaryRule = rule['tithi_boundary_rule']?.toString() ?? '';
    final boundaryJd = switch (boundaryRule) {
      'start' => (targetInterval['start_jd'] as num?)?.toDouble(),
      'end' => (targetInterval['end_jd'] as num?)?.toDouble(),
      _ => null,
    };
    if (boundaryJd == null) {
      return null;
    }

    final dayStartJd = _civilDateToJd(date);
    final dayEndJd = _civilDateToJd(date.add(const Duration(days: 1)));
    if (boundaryJd >= dayStartJd &&
        boundaryJd < dayEndJd &&
        candidates.isNotEmpty) {
      return _markSpecialWinner(
          candidates[0], 'tithi_boundary_${boundaryRule}_same_civil_day');
    }

    final tomorrowEndJd = _civilDateToJd(date.add(const Duration(days: 2)));
    if (boundaryJd >= dayEndJd &&
        boundaryJd < tomorrowEndJd &&
        candidates.length > 1) {
      return _markSpecialWinner(
          candidates[1], 'tithi_boundary_${boundaryRule}_next_civil_day');
    }
    return null;
  }

  /// Gregorian civil date at local midnight, Asia/Kolkata.
  ///
  /// panchang-core buckets tithi-boundary rules with the location timezone.
  /// The reference location is IST (UTC+5:30), 5.5 hours before 00:00 UT.
  double _civilDateToJd(DateTime date) {
    var y = date.year;
    var m = date.month;
    final d = date.day;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    final utMidnight = (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        d +
        b -
        1524.5;
    return utMidnight - (5.5 / 24.0);
  }

  List<String> _requiredPakshasForNakshatraRule(Map<String, dynamic> rule) {
    final pakshas = <String>[];
    void add(dynamic raw) {
      if (raw == null) return;
      final values = raw is List ? raw : [raw];
      for (final value in values) {
        final text = value.toString();
        if (text.isEmpty || text == 'Both') continue;
        if (!pakshas.contains(text)) pakshas.add(text);
      }
    }

    add(rule['paksha']);
    add(rule['paksha_amanta']);
    add(rule['paksha_purnimanta']);
    add(rule['allowed_pakshas']);
    return pakshas;
  }

  Map<String, dynamic>? _resolveGauriTritiyaTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.isEmpty) return null;
    final day1 = candidates[0];
    final day2 = candidates.length > 1 ? candidates[1] : null;

    if (day2 != null &&
        day2['target_during_observance'] == true &&
        day2['rule_rejected'] != true) {
      return _markSpecialWinner(
          day2, 'gauri_tritiya_parayuta_chaturthi_yukta_day2');
    }
    if (day1['target_during_observance'] == true &&
        day1['rule_rejected'] != true) {
      return _markSpecialWinner(
          day1, 'gauri_tritiya_kshaya_dvitiya_yukta_day1');
    }
    return null;
  }

  Map<String, dynamic>? _resolveDarshaAmavasyaTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1AtSunrise = day1['target_at_sunrise'] == true;
    final day2AtSunrise = day2['target_at_sunrise'] == true;
    final day1Overlap =
        (day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    final day2Overlap =
        (day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;

    // Prefer prior day when Amavasya covers that day's aparahna and next
    // sunrise is Amavasya (PHP: darsha_amavasya_day_before_sunrise_aparahna).
    if (day2AtSunrise &&
        !day1AtSunrise &&
        day1Overlap > 0.0 &&
        day1['target_during_observance'] == true) {
      return _markSpecialWinner(
          day1, 'darsha_amavasya_day_before_sunrise_aparahna');
    }

    if (day1AtSunrise &&
        day2AtSunrise &&
        day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'darsha_amavasya_vriddhi_first_day');
    }

    if (day1Overlap > 0.0 && day2Overlap > 0.0) {
      if ((day1Overlap - day2Overlap).abs() < 1.0) {
        return day2['target_during_observance'] == true
            ? _markSpecialWinner(
                day2, 'darsha_amavasya_equal_aparahna_second_day')
            : null;
      }
      final winner = day1Overlap > day2Overlap ? day1 : day2;
      return winner['target_during_observance'] == true
          ? _markSpecialWinner(
              winner, 'darsha_amavasya_longer_aparahna_overlap')
          : null;
    }
    if (day1Overlap > 0.0 && day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'darsha_amavasya_only_first_aparahna');
    }
    if (day2Overlap > 0.0 && day2['target_during_observance'] == true) {
      return _markSpecialWinner(day2, 'darsha_amavasya_only_second_aparahna');
    }
    if (!day1AtSunrise &&
        !day2AtSunrise &&
        day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'darsha_amavasya_kshaya_first_day');
    }
    return day2['target_during_observance'] == true
        ? _markSpecialWinner(day2, 'darsha_amavasya_no_aparahna_second_day')
        : null;
  }

  /// Mirror FestivalRuleTruthTables::resolveTithiEntryBeforeMadhyahna (PHP).
  Map<String, dynamic>? _resolveTithiEntryBeforeMadhyahna(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.isEmpty) return null;
    final day1 = candidates[0];
    final start = (day1['target_interval_start_jd'] as num?)?.toDouble() ?? 0.0;
    final sunrise = (day1['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final sunset = (day1['sunset_jd'] as num?)?.toDouble() ?? 0.0;
    if (start <= 0.0 || sunrise <= 0.0 || sunset <= sunrise) {
      return null;
    }
    final madhyahna = sunrise + ((sunset - sunrise) / 2.0);
    if (start > sunrise + 1e-9 &&
        start < madhyahna - 1e-9 &&
        day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'target_tithi_entry_before_madhyahna');
    }
    return null;
  }

  Map<String, dynamic>? _resolveEkadashiNirnayTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final kalaEngine = KalaNirnayaEngine(0, 0);
    final startJd = (targetInterval['start_jd'] as num?)?.toDouble() ?? 0.0;
    final endJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final ekadashiDecision = kalaEngine.determineEkadashi(
      startJd,
      endJd,
      startJd,
      endJd,
      (day1['sunrise_jd'] as num?)?.toDouble() ?? 0.0,
      (day2['sunrise_jd'] as num?)?.toDouble() ??
          (day1['next_sunrise_jd'] as num?)?.toDouble() ??
          0.0,
      tradition: 'Vaishnava',
      previousSunriseJd:
          (day1['previous_sunrise_jd'] as num?)?.toDouble() ?? 0.0,
      sunsetJd: (day1['sunset_jd'] as num?)?.toDouble() ?? 0.0,
    );

    final fastingDay = ekadashiDecision['fasting_day']?.toString() ?? '';
    final caseKey =
        ekadashiDecision['case_key']?.toString() ?? 'ekadashi_nirnay';
    if (fastingDay.startsWith('Tomorrow')) {
      final winner = _markSpecialWinner(day2, 'ekadashi_$caseKey');
      winner['ekadashi_selection'] = ekadashiDecision;
      return winner;
    }
    if (fastingDay == 'Today' && day1['target_during_observance'] == true) {
      final winner = _markSpecialWinner(day1, 'ekadashi_$caseKey');
      winner['ekadashi_selection'] = ekadashiDecision;
      return winner;
    }
    return null;
  }

  Map<String, dynamic>? _resolvePradoshTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1Overlap =
        (day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    final day2Overlap =
        (day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    final day1Coverage =
        (day1['target_window_coverage_ratio'] as num?)?.toDouble() ?? 0.0;

    if (day1Overlap > 0.0 && day2Overlap > 0.0) {
      if (day1Coverage >= 0.999 && day1['target_during_observance'] == true) {
        return _markSpecialWinner(
            day1, 'pradosh_first_day_full_pradosha_coverage');
      }
      return day2['target_during_observance'] == true
          ? _markSpecialWinner(day2, 'pradosh_both_partial_choose_day2')
          : null;
    }
    if (day1Overlap > 0.0 && day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'pradosh_only_day1_pradosha_vyapini');
    }
    if (day2Overlap > 0.0 && day2['target_during_observance'] == true) {
      return _markSpecialWinner(day2, 'pradosh_only_day2_pradosha_vyapini');
    }
    return null;
  }

  /// Mirror FestivalRuleTruthTables::resolveSankashtiTruthTable (PHP).
  Map<String, dynamic>? _resolveSankashtiTruthTable(
    List<Map<String, dynamic>> candidates, [
    Map<String, dynamic>? rule,
  ]) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];
    final ruleMap = rule ?? const <String, dynamic>{};

    final day1Moonrise = day1['target_at_karmakala'] == true;
    final day2Moonrise = day2['target_at_karmakala'] == true;
    if (day1Moonrise &&
        day2Moonrise &&
        day1['target_during_observance'] == true) {
      return _markSankashtiWinner(
          day1, 'sankashti_both_moonrise_vyapini_tritiya_yuta_day1');
    }
    if (day1Moonrise && day1['target_during_observance'] == true) {
      return _markSankashtiWinner(day1, 'sankashti_only_day1_moonrise_vyapini');
    }
    if (day2Moonrise && day2['target_during_observance'] == true) {
      return _markSankashtiWinner(day2, 'sankashti_only_day2_moonrise_vyapini');
    }
    // Non-strict: fall back when moonrise vyapini is absent (PHP).
    if (ruleMap['strict_karmakala'] != true) {
      if (day1['target_during_observance'] != true &&
          day2['target_during_observance'] == true) {
        return _markSankashtiWinner(
            day2, 'sankashti_neither_moonrise_vyapini_choose_day2');
      }
      if (!day1Moonrise && !day2Moonrise && day1['target_at_sunrise'] == true) {
        return _markSankashtiWinner(
            day1, 'sankashti_no_moonrise_vyapini_sunrise_chaturthi_day1');
      }
      if (!day1Moonrise && !day2Moonrise && day2['target_at_sunrise'] == true) {
        return _markSankashtiWinner(
            day2, 'sankashti_no_moonrise_vyapini_sunrise_chaturthi_day2');
      }
    }
    return null;
  }

  Map<String, dynamic> _markSankashtiWinner(
    Map<String, dynamic> candidate,
    String reason,
  ) {
    final winner = _markSpecialWinner(candidate, reason);
    final dateStr = winner['date']?.toString() ?? '';
    final isAngarak = dateStr.isNotEmpty &&
        DateTime.tryParse(dateStr)?.weekday == DateTime.tuesday;
    winner['sankashti_selection'] = {
      'is_angarak_sankashti': isAngarak,
      'special_name': isAngarak ? 'Angarak Sankashti Chaturthi' : null,
      if (isAngarak) 'special_name_key': 'Angarak Sankashti Chaturthi',
    };
    return winner;
  }

  Map<String, dynamic>? _resolveVinayakiChaturthiTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1Full =
        ((day1['target_window_coverage_ratio'] as num?)?.toDouble() ?? 0.0) >=
            0.999;
    final day2Full =
        ((day2['target_window_coverage_ratio'] as num?)?.toDouble() ?? 0.0) >=
            0.999;
    if (day1Full && day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'vinayaki_full_madhyahna_day1');
    }
    if (day2Full && day2['target_during_observance'] == true) {
      return _markSpecialWinner(day2, 'vinayaki_full_madhyahna_day2');
    }

    final day1Overlap =
        (day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    final day2Overlap =
        (day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    if (day1Overlap > 0.0 && day2Overlap > 0.0) {
      final winner = day1Overlap >= day2Overlap ? day1 : day2;
      return _markSpecialWinner(
        winner,
        identical(winner, day1) || winner == day1
            ? 'vinayaki_longer_or_equal_madhyahna_day1'
            : 'vinayaki_longer_madhyahna_day2',
      );
    }
    if (day1Overlap > 0.0 && day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'vinayaki_only_day1_madhyahna');
    }
    if (day2Overlap > 0.0 && day2['target_during_observance'] == true) {
      return _markSpecialWinner(day2, 'vinayaki_only_day2_madhyahna');
    }

    if (day2['target_at_sunrise'] == true) {
      return _markSpecialWinner(
          day2, 'vinayaki_neither_madhyahna_sunrise_day2');
    }
    if (day1['target_at_sunrise'] == true) {
      return _markSpecialWinner(
          day1, 'vinayaki_neither_madhyahna_sunrise_day1');
    }

    return day1['target_during_observance'] == true
        ? _markSpecialWinner(day1, 'vinayaki_fallback_day1')
        : (day2['target_during_observance'] == true
            ? _markSpecialWinner(day2, 'vinayaki_fallback_day2')
            : null);
  }

  Map<String, dynamic>? _resolveMadhyahnaPurvaTithiVedhaTable(
    List<Map<String, dynamic>> candidates, [
    String vriddhiPreference = 'first',
    bool bothDaysPreferNavamiYuta = false,
  ]) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1Vyapti =
        ((day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
            0.0;
    final day2Vyapti =
        ((day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
            0.0;
    final day1Viddha = day1['prev_tithi_at_sunrise'] == true;
    final day2Viddha = day2['prev_tithi_at_sunrise'] == true;
    final day1AtSunrise = day1['target_at_sunrise'] == true;
    final day2AtSunrise = day2['target_at_sunrise'] == true;
    final day1ShuddhaVyapti =
        day1Vyapti && !day1Viddha && day1['target_during_observance'] == true;
    final day2ShuddhaVyapti =
        day2Vyapti && !day2Viddha && day2['target_during_observance'] == true;
    final preferLast = vriddhiPreference == 'last';

    if (day1ShuddhaVyapti && day2ShuddhaVyapti) {
      if (bothDaysPreferNavamiYuta) {
        return _markSpecialWinner(day2, 'madhyahna_shuddha_navami_yuta_day2');
      }
      return preferLast
          ? _markSpecialWinner(day2, 'madhyahna_shuddha_para_vedha_free_day2')
          : _markSpecialWinner(day1, 'madhyahna_shuddha_purva_vedha_free_day1');
    }

    final day1Present = day1['target_during_observance'] == true;
    final day2Present = day2['target_during_observance'] == true;
    if (bothDaysPreferNavamiYuta && day1Present && day2Present) {
      if (day1ShuddhaVyapti && !day2ShuddhaVyapti) {
        return _markSpecialWinner(
            day1, 'madhyahna_shuddha_purva_vedha_free_day1');
      }
      return _markSpecialWinner(day2, 'madhyahna_shuddha_navami_yuta_day2');
    }

    if (bothDaysPreferNavamiYuta &&
        day1AtSunrise &&
        !day2AtSunrise &&
        day1ShuddhaVyapti &&
        !day1Viddha) {
      return _markSpecialWinner(day1, 'madhyahna_shuddha_navami_yuta_day2');
    }

    if (preferLast) {
      if (day2ShuddhaVyapti) {
        return _markSpecialWinner(
            day2, 'madhyahna_shuddha_para_vedha_free_day2');
      }
      if (day1ShuddhaVyapti) {
        return _markSpecialWinner(
            day1, 'madhyahna_shuddha_purva_vedha_free_day1');
      }
    } else {
      if (day1ShuddhaVyapti) {
        return _markSpecialWinner(
            day1, 'madhyahna_shuddha_purva_vedha_free_day1');
      }
      if (day2ShuddhaVyapti) {
        return _markSpecialWinner(
            day2, 'madhyahna_shuddha_para_vedha_free_day2');
      }
    }

    if (preferLast) {
      if (day2AtSunrise &&
          !day2Viddha &&
          day2['target_during_observance'] == true) {
        return _markSpecialWinner(day2, 'madhyahna_shuddha_para_yuta_day2');
      }
      if (day1AtSunrise &&
          !day1Viddha &&
          day1['target_during_observance'] == true) {
        return _markSpecialWinner(day1, 'madhyahna_shuddha_purva_yuta_day1');
      }
    } else {
      if (day2AtSunrise &&
          !day2Viddha &&
          day2['target_during_observance'] == true) {
        return _markSpecialWinner(day2, 'madhyahna_shuddha_para_yuta_day2');
      }
      if (day1AtSunrise &&
          !day1Viddha &&
          day1['target_during_observance'] == true) {
        return _markSpecialWinner(day1, 'madhyahna_shuddha_purva_yuta_day1');
      }
    }

    return day1['target_during_observance'] == true
        ? _markSpecialWinner(day1, 'madhyahna_kshaya_accept_prev_vedha_day1')
        : null;
  }

  Map<String, dynamic>? _resolvePurnimaVratTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.isEmpty) return null;
    final day1 = candidates[0];
    final day2 = candidates.length > 1 ? candidates[1] : null;

    if (day1['target_during_observance'] != true) {
      return day2 != null &&
              day2['target_during_observance'] == true &&
              day2['rule_rejected'] != true
          ? _markSpecialWinner(day2, 'purnima_vrat_only_day2_available')
          : null;
    }

    final sunriseJd = (day1['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final targetStart =
        (day1['target_interval_start_jd'] as num?)?.toDouble() ?? sunriseJd;
    final contaminationJd = math.max(0, targetStart - sunriseJd);
    final thresholdJd = _dynamicDayGhadiThresholdJd(
        day1, purnimaVratChaturdashiThresholdGhadis);

    if (contaminationJd < thresholdJd) {
      return _markSpecialWinner(
          day1, 'purnima_vrat_chaturdashi_below_18_ghadi_keep_day1');
    }
    if (day2 != null &&
        day2['target_during_observance'] == true &&
        day2['rule_rejected'] != true) {
      return _markSpecialWinner(
          day2, 'purnima_vrat_chaturdashi_at_or_above_18_ghadi_shift_day2');
    }
    return _markSpecialWinner(day1, 'purnima_vrat_no_day2_fallback_day1');
  }

  Map<String, dynamic> _markSpecialWinner(
    Map<String, dynamic> candidate,
    String reason,
  ) =>
      {
        ...candidate,
        'reason': reason,
        'score': math.max((candidate['score'] as int?) ?? 0, 20000),
      };

  bool _previousTithiActiveAtPoint(
    Map<String, dynamic> details,
    Map<String, dynamic> targetInterval,
    String pointType,
  ) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    if (ctx.isEmpty) {
      return false;
    }
    final pointJd = _karmakalaPointJd(pointType, ctx);
    return ((targetInterval['start_jd'] as num?)?.toDouble() ?? 0) > pointJd;
  }

  double _karmakalaPointJd(String type, Map<String, dynamic> ctx) {
    switch (type) {
      case 'sunrise':
        return (ctx['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
      case 'sunset':
        return (ctx['sunset_jd'] as num?)?.toDouble() ?? 0.0;
      default:
        return _karmakalaJd(type, ctx);
    }
  }

  String? _ruleRejectionReason(
    DateTime date,
    Map<String, dynamic> details,
    Map<String, dynamic> rule,
  ) {
    final rejectWeekdayNakshatra =
        rule['reject_weekday_nakshatra'] as Map<String, dynamic>?;
    if (rejectWeekdayNakshatra != null) {
      final weekday = rejectWeekdayNakshatra['weekday'];
      final nakshatra = rejectWeekdayNakshatra['nakshatra']?.toString() ?? '';
      final currentNakshatra = details['Nakshatra']?['name']?.toString() ?? '';
      if (weekday is int &&
          weekday == date.weekday % 7 &&
          nakshatra.isNotEmpty &&
          nakshatra.toLowerCase() == currentNakshatra.toLowerCase()) {
        return 'rejected_by_weekday_nakshatra_exception';
      }
    }

    final chandradarshanMode =
        rule['chandradarshan_nishedh_mode']?.toString() ?? 'strict';
    if (rule['chandradarshan_nishedh'] == true &&
        chandradarshanMode == 'strict' &&
        _moonVisibleAfterSunset(details)) {
      return 'rejected_by_chandradarshan_nishedh';
    }

    return null;
  }

  String _localizedPaksha(String paksha) {
    switch (paksha) {
      case 'Shukla':
        return 'Bright Half (waxing)';
      case 'Krishna':
        return 'Dark Half (waning)';
      default:
        return paksha;
    }
  }

  // English karmakala labels from panchang-core's String localization table.
  static const Map<String, String> _karmakalaLabels = {
    'abhijit': 'Abhijit',
    'aparahna': 'Afternoon',
    'afternoon': 'Afternoon',
    'arunodaya': 'Arunodaya',
    'chandra_darshana_visibility': 'sunset to moonset visibility',
    'madhyahna': 'Noon',
    'moonrise': 'Moonrise',
    'nishitha': 'Nishitha',
    'pradosha': 'Pradosha',
    'prathama_ratri': 'first half of night',
    'pratah_first_third': 'first third of Pratah Kal',
    'pratah_kal': 'Pratah Kal',
    'purvahna': 'Purvahna',
    'sangava': 'Sangava',
    'sayankala': 'Sayankala',
    'sunrise': 'Sunrise',
    'sunset': 'Sunset',
    'tithi_boundary': 'tithi boundary',
    'vijaya_kaal': 'Vijaya Kaal',
  };

  String _localizedKarmakala(String karmakalaType) {
    final normalized = _normalizeKarmakalaType(karmakalaType);
    return _karmakalaLabels[normalized] ?? normalized;
  }

  Map<String, dynamic> _bhadraDecision(
    Map<String, dynamic> details,
    Map<String, dynamic> karmakalaWindow,
    Map<String, dynamic> rule,
  ) {
    if (rule['avoid_bhadra_mukha'] != true) {
      return {
        'applicable': false,
        'rejected': false,
        'preferred': false,
        'reason': null,
      };
    }

    final bhadraPeriods = (details['Bhadra'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        const [];
    if (bhadraPeriods.isEmpty) {
      return {
        'applicable': true,
        'rejected': false,
        'preferred': true,
        'reason': 'no_bhadra_in_window',
      };
    }

    var puchhaOverlap = false;
    for (final period in bhadraPeriods) {
      final parts = period['parts'] as Map<String, dynamic>? ?? {};
      for (final blockedPart in ['mukha', 'madhya']) {
        final part = parts[blockedPart] as Map<String, dynamic>? ?? {};
        if (_bhadraPartOverlapsWindow(part, period, karmakalaWindow)) {
          return {
            'applicable': true,
            'rejected': true,
            'preferred': false,
            'reason': 'rejected_by_bhadra_$blockedPart',
          };
        }
      }

      final puchha = parts['puchha'] as Map<String, dynamic>? ?? {};
      if (_bhadraPartOverlapsWindow(puchha, period, karmakalaWindow)) {
        puchhaOverlap = true;
      }
    }

    return {
      'applicable': true,
      'rejected': false,
      'preferred': puchhaOverlap,
      'reason': puchhaOverlap
          ? 'preferred_bhadra_puchha'
          : 'bhadra_clear_for_karmakala',
    };
  }

  bool _bhadraPartOverlapsWindow(Map<String, dynamic> part,
      Map<String, dynamic> period, Map<String, dynamic> karmakalaWindow) {
    final periodStart = (period['start_jd'] as num?)?.toDouble() ?? 0.0;
    final partStart = _extractBhadraPartBoundary(
        part['start_jd'] ?? part['start_time'], periodStart);
    final partEnd = _extractBhadraPartBoundary(
        part['end_jd'] ?? part['end_time'], periodStart);
    if (partStart == null || partEnd == null || partEnd <= partStart) {
      return false;
    }

    final kStart = (karmakalaWindow['start_jd'] as num?)?.toDouble() ?? 0.0;
    final kEnd = (karmakalaWindow['end_jd'] as num?)?.toDouble() ?? 0.0;
    return math.min(partEnd, kEnd) > math.max(partStart, kStart);
  }

  double? _extractBhadraPartBoundary(
      dynamic jdOrRelativeTime, double periodStartJd) {
    if (jdOrRelativeTime is num) {
      return jdOrRelativeTime.toDouble();
    }
    if (jdOrRelativeTime is String &&
        RegExp(r'^-?\d{2}:\d{2}:\d{2}$').hasMatch(jdOrRelativeTime)) {
      final sign = jdOrRelativeTime.startsWith('-') ? -1.0 : 1.0;
      final parts = jdOrRelativeTime
          .replaceAll('-', '')
          .split(':')
          .map(int.parse)
          .toList();
      return periodStartJd +
          (sign * ((parts[0] * 3600) + (parts[1] * 60) + parts[2]) / 86400.0);
    }
    return null;
  }

  bool _moonVisibleAfterSunset(Map<String, dynamic> details) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final sunsetJd = (ctx['sunset_jd'] as num?)?.toDouble() ?? 0.0;
    final nextSunriseJd = (ctx['next_sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    if (sunsetJd <= 0.0 || nextSunriseJd <= sunsetJd) {
      return false;
    }

    final moonriseJd =
        _extractJd(details['moonrise_jd'] ?? details['Moonrise_JD']);
    final moonsetJd =
        _extractJd(details['moonset_jd'] ?? details['Moonset_JD']);
    if (moonriseJd == null) {
      return false;
    }

    return moonriseJd < nextSunriseJd &&
        (moonsetJd == null || moonsetJd > sunsetJd);
  }

  bool _lunarEclipseOnDay(Map<String, dynamic> details) {
    if (details['Lunar_Eclipse'] == true || details['lunar_eclipse'] == true) {
      return true;
    }

    for (final key in const ['Eclipse', 'Eclipses', 'eclipse', 'eclipses']) {
      final events =
          (details[key] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final event in events) {
        final type = (event['type']?.toString() ??
                event['grahan_type']?.toString() ??
                event['eclipse_type']?.toString() ??
                '')
            .toLowerCase();
        final visible = event['visible'] == true ||
            event['meets_ritual_minimum'] == true ||
            event['sutak'] == true ||
            event['sutak'] is Map<String, dynamic>;
        if (type.contains('lunar') && visible) {
          return true;
        }
      }
    }
    return false;
  }

  double? _extractJd(Object? value) {
    if (value is Map<String, dynamic>) {
      value = value['jd'];
    }
    if (value is num) {
      return value.toDouble();
    }
    return null;
  }

  int? _resolveSnapshotNakshatraNumber(Map<String, dynamic> nakshatra) {
    final index = nakshatra['index'];
    if (index is int) {
      return index;
    }
    final name = nakshatra['name']?.toString();
    if (name == null || name.isEmpty) {
      return null;
    }
    return _resolveNakshatraNumber(name);
  }

  int? _resolveNakshatraNumber(String name) {
    final direct = nakshatraNumbers[name];
    if (direct != null) return direct;
    final lower = name.toLowerCase();
    for (final entry in nakshatraNumbers.entries) {
      if (entry.key.toLowerCase() == lower) {
        return entry.value;
      }
    }
    return null;
  }

  String _normalizeMonthName(String monthName) {
    final normalized = monthName
        .replaceAll(' (Intercalary)', '')
        .replaceAll(' (Decayed)', '')
        .replaceAll(' (Adhika)', '')
        .trim()
        .toLowerCase();
    if (normalized == 'ashwin' || normalized == 'ashwina') {
      return 'ashvina';
    }
    return normalized;
  }

  bool matchesFestivalRules(
    DateTime date,
    Map<String, dynamic> rules,
    Map<String, dynamic> panchangDetails,
  ) {
    final type = rules['type']?.toString() ?? 'tithi';

    if (type == 'day_after') {
      return false;
    }

    if (type == 'tithi') {
      final calendar =
          panchangDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
              const {};
      final isAdhika = calendar['Is_Adhika'] == true;
      final adhikaOnly = rules['adhika_only'] == true;
      final allowsAdhika =
          rules['allows_adhika'] == true || rules['allow_adhika'] == true;

      if (isAdhika && !adhikaOnly && !allowsAdhika) {
        return false;
      }

      if (!isAdhika && adhikaOnly) {
        return false;
      }
    }

    if (rules['tithi'] != null) {
      final tithiVal = rules['tithi'];
      final ruleTithis =
          tithiVal is List ? List<int>.from(tithiVal) : [tithiVal as int];
      final tithiNum = panchangDetails['Tithi']?['index'] as int? ?? 0;

      var matchedTithi = false;
      for (final rTithi in ruleTithis) {
        if (tithiNum == rTithi) {
          matchedTithi = true;
          break;
        }

        final rulePaksha = _resolveRulePaksha(
            rules,
            panchangDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? {},
            'Shukla');
        if (rulePaksha == 'Both' && tithiNum == (rTithi + 15)) {
          matchedTithi = true;
          break;
        }
      }

      if (!matchedTithi) {
        return false;
      }
    }

    if (rules['paksha'] != null ||
        rules['paksha_amanta'] != null ||
        rules['paksha_purnimanta'] != null) {
      final rulePaksha = _resolveRulePaksha(
          rules,
          panchangDetails['Hindu_Calendar'] as Map<String, dynamic>? ?? {},
          'Shukla');
      final List<String> rulePakshas;
      if (rulePaksha == 'Both') {
        rulePakshas = ['Shukla', 'Krishna'];
      } else if (rulePaksha is List) {
        rulePakshas = List<String>.from(rulePaksha);
      } else {
        rulePakshas = [rulePaksha.toString()];
      }
      final paksha =
          panchangDetails['Tithi']?['paksha']?.toString() ?? 'Shukla';
      if (!rulePakshas.contains(paksha)) {
        return false;
      }
    }

    final dayOfWeek = date.weekday % 7;
    if (rules['weekday'] != null && dayOfWeek != rules['weekday']) {
      return false;
    }

    if ((rules['month_amanta'] != null ||
            rules['month_purnimanta'] != null ||
            rules['allowed_months_amanta'] != null ||
            rules['allowed_months_purnimanta'] != null) &&
        !monthRuleMatches(
            rules,
            panchangDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
                const {})) {
      return false;
    }

    if (['fixed_date', 'solar'].contains(rules['type']?.toString()) &&
        rules['month'] != null &&
        rules['day'] != null &&
        (rules['month'] as int != date.month ||
            rules['day'] as int != date.day)) {
      return false;
    }

    if (rules['type'] == 'solar_sankranti' && rules['rashi'] != null) {
      final sankrantiRashi =
          panchangDetails['Resolution_Context']?['sankranti_rashi'];
      if (sankrantiRashi == null || (rules['rashi'] as int) != sankrantiRashi) {
        return false;
      }
    }

    if (rules['nakshatra'] != null &&
        panchangDetails['Nakshatra']?['name'] != rules['nakshatra']) {
      return false;
    }

    if (rules['type'] == 'weekday_in_month' && rules['weekday'] != null) {
      final calendar =
          panchangDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
              const {};
      if (!monthRuleMatches(rules, calendar)) {
        return false;
      }
    }

    if (rules['type'] == 'nth_weekday_in_month' &&
        rules['weekday'] != null &&
        rules['nth'] != null) {
      if (dayOfWeek != rules['weekday']) {
        return false;
      }

      final nth = rules['nth'] as int;
      final currentNth = (date.day / 7.0).ceil();
      if (currentNth != nth) {
        return false;
      }

      final calendar =
          panchangDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
              const {};
      if (!monthRuleMatches(rules, calendar)) {
        return false;
      }
    }

    return true;
  }

  bool monthRuleMatches(
      Map<String, dynamic> rules, Map<String, dynamic> calendar) {
    final amanta = _normalizeMonthName(
        calendar['Month_Amanta_En']?.toString() ??
            calendar['Month_Amanta']?.toString() ??
            '');
    final dynamicPurnimanta = _getDynamicPurnimantaName(rules, calendar);
    final purnimanta = _normalizeMonthName(dynamicPurnimanta);

    final ruleAmanta = rules['month_amanta'] != null
        ? _normalizeMonthName(rules['month_amanta'].toString())
        : '';
    final rulePurnimanta = rules['month_purnimanta'] != null
        ? _normalizeMonthName(rules['month_purnimanta'].toString())
        : '';

    final calendarType =
        (calendar['Calendar_Type']?.toString() ?? 'amanta').toLowerCase();

    final allowedAmanta = (rules['allowed_months_amanta'] as List? ?? const [])
        .map((m) => _normalizeMonthName(m.toString()))
        .where((m) => m.isNotEmpty)
        .toList();
    final allowedPurnimanta =
        (rules['allowed_months_purnimanta'] as List? ?? const [])
            .map((m) => _normalizeMonthName(m.toString()))
            .where((m) => m.isNotEmpty)
            .toList();

    if ((rules['family']?.toString() ?? '') == 'phuldolotsava' &&
        allowedAmanta.isNotEmpty) {
      return amanta.isNotEmpty && allowedAmanta.contains(amanta);
    }

    if (calendarType == 'purnimanta' && rules['force_amanta_month'] != true) {
      if (allowedPurnimanta.isNotEmpty) {
        return purnimanta.isNotEmpty && allowedPurnimanta.contains(purnimanta);
      }
      if (rulePurnimanta.isNotEmpty) {
        return rulePurnimanta == purnimanta;
      }
      if (allowedAmanta.isNotEmpty) {
        return amanta.isNotEmpty && allowedAmanta.contains(amanta);
      }
      if (ruleAmanta.isNotEmpty) {
        return ruleAmanta == amanta;
      }
      return true;
    }

    // Default: amanta
    if (allowedAmanta.isNotEmpty) {
      return amanta.isNotEmpty && allowedAmanta.contains(amanta);
    }
    if (ruleAmanta.isNotEmpty) {
      return ruleAmanta == amanta;
    }
    if (allowedPurnimanta.isNotEmpty) {
      return purnimanta.isNotEmpty && allowedPurnimanta.contains(purnimanta);
    }
    if (rulePurnimanta.isNotEmpty) {
      return rulePurnimanta == purnimanta;
    }
    return true;
  }

  String _getDynamicPurnimantaName(
      Map<String, dynamic> rules, Map<String, dynamic> calendar) {
    final basePurnimanta = calendar['Month_Purnimanta_En']?.toString() ??
        calendar['Month_Purnimanta']?.toString() ??
        '';

    final resolvedPaksha = _resolveRulePaksha(rules, calendar, '');
    if (resolvedPaksha != '' && calendar['Amanta_Index'] != null) {
      final pakshaVal = resolvedPaksha;
      final rulePakshas = pakshaVal is List
          ? List<String>.from(pakshaVal)
          : [pakshaVal.toString()];
      if (rulePakshas.length == 1) {
        final rulePaksha = rulePakshas[0];
        final amantaIdx = calendar['Amanta_Index'] as int;
        final purnimantaIdx =
            (rulePaksha == 'Shukla') ? amantaIdx : (amantaIdx + 1) % 12;

        final amantaNames = <String>[
          'Chaitra',
          'Vaishakha',
          'Jyeshtha',
          'Ashadha',
          'Shravana',
          'Bhadrapada',
          'Ashvina',
          'Kartika',
          'Margashirsha',
          'Pausha',
          'Magha',
          'Phalguna'
        ];

        var purnimantaDynamic = amantaNames[purnimantaIdx];
        if (calendar['Is_Adhika'] == true && rulePaksha == 'Shukla') {
          purnimantaDynamic += ' (Adhika)';
        }
        return purnimantaDynamic;
      }
    }
    return basePurnimanta;
  }

  bool monthRuleExcluded(
      Map<String, dynamic> rules, Map<String, dynamic> calendar) {
    final amanta = _normalizeMonthName(
        calendar['Month_Amanta_En']?.toString() ??
            calendar['Month_Amanta']?.toString() ??
            '');
    final dynamicPurnimanta = _getDynamicPurnimantaName(rules, calendar);
    final purnimanta = _normalizeMonthName(dynamicPurnimanta);

    final calendarType =
        (calendar['Calendar_Type']?.toString() ?? 'amanta').toLowerCase();

    final excludedAmanta = (rules['excluded_months_amanta'] as List? ?? [])
        .map((m) => _normalizeMonthName(m.toString()))
        .toList();
    final excludedPurnimanta =
        (rules['excluded_months_purnimanta'] as List? ?? [])
            .map((m) => _normalizeMonthName(m.toString()))
            .toList();

    if (calendarType == 'purnimanta' && excludedPurnimanta.isNotEmpty) {
      return excludedPurnimanta.contains(purnimanta);
    }

    if (excludedAmanta.isNotEmpty) {
      return excludedAmanta.contains(amanta);
    }

    return excludedPurnimanta.isNotEmpty &&
        excludedPurnimanta.contains(purnimanta);
  }

  Map<String, dynamic>? _resolveChandraDarshanaFestival(
      String festivalName,
      Map<String, dynamic> rule,
      DateTime date,
      Map<String, dynamic> today,
      Map<String, dynamic> tomorrow,
      Map<String, dynamic> Function(DateTime)? fetchHistoricalSnapshot) {
    if (jme == null || fetchHistoricalSnapshot == null) return null;

    final season =
        _chandraDarshanaSeasonForDate(date, today, fetchHistoricalSnapshot);
    if (season == null) return null;

    final selected = _selectOperationalChandraDarshanaCandidate(
        season, date, fetchHistoricalSnapshot);
    if (selected == null ||
        selected['date']?.toString() !=
            date.toIso8601String().split('T').first) {
      return null;
    }

    return _buildChandraDarshanaResult(festivalName, rule, selected);
  }

  Map<String, dynamic>? _chandraDarshanaSeasonForDate(
      DateTime date,
      Map<String, dynamic> today,
      Map<String, dynamic> Function(DateTime) fetchHistoricalSnapshot) {
    final todayCtx =
        today['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final todaySunset = (todayCtx['sunset_jd'] as num?)?.toDouble() ?? 0.0;
    if (todaySunset <= 0.0) return null;

    final seasons = <String, Map<String, dynamic>>{};
    for (var i = chandraDarshanaMaxPostAmavasyaEvenings; i >= 0; i--) {
      final d = date.subtract(Duration(days: i));
      final details =
          _sameCivilDay(d, date) ? today : fetchHistoricalSnapshot(d);
      final day = _chandraDarshanaDayBundle(d, details);
      if (day == null) continue;

      final absTithi = day['tithi_index_abs'] as int;
      if (absTithi == 30) {
        final endJd = day['tithi_end_jd'] as double;
        if (endJd > 0.0 && endJd <= todaySunset + 1e-9) {
          seasons[endJd.toStringAsFixed(5)] = {
            'amavasya_end_jd': endJd,
            'anchor_date': d.toIso8601String().split('T').first,
          };
        }
      }

      if (absTithi == 1) {
        final startJd = day['tithi_start_jd'] as double;
        final sunriseJd = day['sunrise_jd'] as double;
        if (startJd > 0.0 && startJd <= todaySunset + 1e-9) {
          final anchor = sunriseJd > 0.0 && startJd < sunriseJd
              ? d.subtract(const Duration(days: 1))
              : d;
          seasons[startJd.toStringAsFixed(5)] = {
            'amavasya_end_jd': startJd,
            'anchor_date': anchor.toIso8601String().split('T').first,
          };
        }
      }
    }

    if (seasons.isEmpty) return null;
    final keys = seasons.keys.toList()..sort();
    return seasons[keys.last];
  }

  Map<String, dynamic>? _selectOperationalChandraDarshanaCandidate(
      Map<String, dynamic> season,
      DateTime currentDate,
      Map<String, dynamic> Function(DateTime) fetchHistoricalSnapshot) {
    final anchor = DateTime.parse(season['anchor_date'].toString());
    for (var i = 0; i < chandraDarshanaMaxPostAmavasyaEvenings; i++) {
      final date = anchor.add(Duration(days: i));
      if (_civilDayAfter(date, currentDate)) return null;

      final details = fetchHistoricalSnapshot(date);
      final day = _chandraDarshanaDayBundle(date, details);
      if (day == null) continue;

      final prevDate = date.subtract(const Duration(days: 1));
      final nextDate = date.add(const Duration(days: 1));
      final nextNextDate = date.add(const Duration(days: 2));
      final prevDay = _chandraDarshanaDayBundle(
          prevDate, fetchHistoricalSnapshot(prevDate));
      final nextDay = _chandraDarshanaDayBundle(
          nextDate, fetchHistoricalSnapshot(nextDate));
      final nextNextDay = _chandraDarshanaDayBundle(
          nextNextDate, fetchHistoricalSnapshot(nextNextDate));
      if (prevDay == null || nextDay == null || nextNextDay == null) continue;

      final candidate = _evaluateChandraDarshanaEvening(
        date,
        day,
        prevDay,
        nextDay,
        nextNextDay,
        (season['amavasya_end_jd'] as num).toDouble(),
        details,
      );
      if (candidate['operational_candidate'] == true) {
        return candidate;
      }
    }
    return null;
  }

  Map<String, dynamic>? _chandraDarshanaDayBundle(
      DateTime date, Map<String, dynamic> details) {
    final ctx =
        details['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    if (ctx.isEmpty) return null;

    final observer = details['Observer'] as Map<String, dynamic>? ?? const {};
    return {
      'date': date.toIso8601String().split('T').first,
      'details': details,
      'tithi_index_abs': (ctx['tithi_index_abs'] as num?)?.toInt() ?? 0,
      'tithi_start_jd': (ctx['tithi_start_jd'] as num?)?.toDouble() ?? 0.0,
      'tithi_end_jd': (ctx['tithi_end_jd'] as num?)?.toDouble() ?? 0.0,
      'sunrise_jd': (ctx['sunrise_jd'] as num?)?.toDouble() ?? 0.0,
      'sunset_jd': (ctx['sunset_jd'] as num?)?.toDouble() ?? 0.0,
      'next_sunrise_jd': (ctx['next_sunrise_jd'] as num?)?.toDouble() ?? 0.0,
      'moonrise_jd': _extractJd(details['Moonrise_JD'] ?? details['Moonrise']),
      'moonset_jd': _extractJd(details['Moonset_JD'] ?? details['Moonset']),
      'snapshot_elong_deg': _normalizeDegrees(
          (ctx['moon_sun_elongation_at_sunset_degrees'] as num?)?.toDouble() ??
              0.0),
      'illumination_percent':
          (ctx['moon_illumination_at_sunset_percent'] as num?)?.toDouble() ??
              0.0,
      'observer_latitude': (ctx['observer_latitude'] as num?)?.toDouble() ??
          (observer['latitude'] as num?)?.toDouble() ??
          0.0,
      'observer_longitude': (ctx['observer_longitude'] as num?)?.toDouble() ??
          (observer['longitude'] as num?)?.toDouble() ??
          0.0,
      'observer_elevation_m':
          (ctx['observer_elevation_m'] as num?)?.toDouble() ??
              (observer['elevation_m'] as num?)?.toDouble() ??
              (observer['elevation'] as num?)?.toDouble() ??
              0.0,
    };
  }

  Map<String, dynamic> _evaluateChandraDarshanaEvening(
    DateTime date,
    Map<String, dynamic> day,
    Map<String, dynamic> prevDay,
    Map<String, dynamic> nextDay,
    Map<String, dynamic> nextNextDay,
    double amavasyaEndJd,
    Map<String, dynamic> details,
  ) {
    final sunrise = day['sunrise_jd'] as double;
    final sunset = day['sunset_jd'] as double;
    final nextSunrise = day['next_sunrise_jd'] as double;
    final moonset = day['moonset_jd'];

    if (sunrise <= 0.0 || sunset <= sunrise || nextSunrise <= sunset) {
      return _chandraDarshanaRejectedCandidate(
          date,
          day,
          'REJECTED_MALFORMED_CANDIDATE',
          'Required sunrise/sunset context is malformed.',
          null);
    }

    if (sunset <= amavasyaEndJd) {
      return _chandraDarshanaRejectedCandidate(
          date,
          day,
          'REJECTED_BEFORE_CONJUNCTION',
          'Sunset occurred before Amavasya end.',
          null);
    }

    if (moonset == null || !(moonset as num).toDouble().isFinite) {
      return _chandraDarshanaRejectedCandidate(date, day,
          'REJECTED_MOONSET_UNAVAILABLE', 'Moonset JD unavailable.', null);
    }

    final moonsetF = moonset.toDouble();
    final lagDays = moonsetF - sunset;
    if (lagDays <= 0.0) {
      return _chandraDarshanaRejectedCandidate(
          date,
          day,
          'REJECTED_NO_POSITIVE_LAG',
          'Moon sets before or simultaneously with sunset.',
          null);
    }

    final yallop = _chandraDarshanaYallopMetrics(
      details,
      sunset,
      moonsetF,
      day['observer_latitude'] as double,
      day['observer_longitude'] as double,
      day['observer_elevation_m'] as double,
    );
    if (yallop['ok'] != true) {
      return _chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_MODERN_YALLOP_COMPUTE_FAILED',
        (yallop['status'] ?? 'Yallop calculation failed').toString(),
        yallop,
      );
    }

    final rawQ = yallop['q'];
    if (rawQ is! num || !rawQ.toDouble().isFinite) {
      return _chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_MODERN_YALLOP_NO_Q',
        'Modern Yallop calculation did not return a finite q value.',
        yallop,
      );
    }

    final q = rawQ.toDouble();
    final belowDanjon = yallop['danjon_guard_condition_met'] == true;
    final rejectDanjon = chandraDarshanaApplyDanjonGuard && belowDanjon;
    final passesModernYallop = chandraYallopPasses(
            q, chandraDarshanaYallopMinCategory, rejectDanjon) &&
        yallop['is_waxing'] == true;

    final sunsetWaxing = _chandraDarshanaDirectedWaxingAtSunset(sunset);
    if (sunsetWaxing['ok'] != true) {
      return _chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_SS10_1_ECLIPTIC_COMPUTE_FAILED',
        'Unable to compute directed Moon-minus-Sun ecliptic separation at local sunset.',
        yallop,
      );
    }

    final waxingSepDeg =
        (sunsetWaxing['directed_sep_deg'] as num?)?.toDouble() ?? 0.0;
    final ss10Passed = sunsetWaxing['is_waxing'] == true &&
        waxingSepDeg >= chandraDarshanaSs101EclipticMinDeg;

    final classicalGates =
        _evaluateChandraDarshanaClassicalHybridGates(day, nextDay, nextNextDay);
    final ds3AparahnaPassed =
        classicalGates['dharma_sindhu']['ds_3_muhurta_aparahna_passed'] == true;
    final ds6PradoshaPassed =
        classicalGates['dharma_sindhu']['ds_6_muhurta_pradosha_passed'] == true;
    final isKsayaPratipada =
        classicalGates['nirnayamrita']['is_ksaya_pratipada'] == true;
    final tithiAtSunrise = day['tithi_index_abs'] as int;

    final metrics = <String, dynamic>{
      'date': day['date'],
      'tithi_index_abs': tithiAtSunrise,
      'modern_yallop': yallop,
      'ss10_1': {
        'waxing_ecliptic_separation_deg':
            double.parse(waxingSepDeg.toStringAsFixed(4)),
        'threshold_deg': chandraDarshanaSs101EclipticMinDeg,
        'passed': ss10Passed,
        'is_waxing_at_sunset': sunsetWaxing['is_waxing'] == true,
        'sun_ecliptic_longitude_deg':
            (sunsetWaxing['sun_lon_deg'] as num?)?.toDouble() ?? 0.0,
        'moon_ecliptic_longitude_deg':
            (sunsetWaxing['moon_lon_deg'] as num?)?.toDouble() ?? 0.0,
        'calculation_time_jd': sunset,
        'calculation_basis':
            'directed_moon_minus_sun_ecliptic_longitude_at_local_sunset',
      },
      'dharma_sindhu': classicalGates['dharma_sindhu'],
      'nirnayamrita': classicalGates['nirnayamrita'],
      ...yallop,
    };

    if (!passesModernYallop) {
      return _chandraDarshanaRejectedCandidate(
        date,
        day,
        rejectDanjon
            ? 'REJECTED_DANJON_GUARD'
            : 'REJECTED_MODERN_YALLOP_Q_BELOW_THRESHOLD',
        'Modern Yallop q=${q.toStringAsFixed(4)} (cat ${yallop['q_category'] ?? '?'}) failed threshold or Danjon guard.',
        metrics,
      );
    }

    if (!ss10Passed) {
      return _chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_SS10_1_BELOW_12_DEG',
        'SS 10.1 failed: Waxing ecliptic separation ${waxingSepDeg.toStringAsFixed(2)} deg < 12.0 deg floor.',
        metrics,
      );
    }

    if (isKsayaPratipada) {
      return _chandraDarshanaRejectedCandidate(
        date,
        day,
        'DEFERRED_NIRNAYAMRITA_KSAYA_PRATIPADA',
        'Nirnayamrita mandate: Kshaya Pratipada detected on Day 1; observation deferred to Day 2.',
        metrics,
      );
    }

    if (tithiAtSunrise != 1 && tithiAtSunrise != 2) {
      return _chandraDarshanaRejectedCandidate(
        date,
        day,
        'REJECTED_OUTSIDE_PRATIPADA_DVITIYA_FIELD',
        'Candidate sunrise tithi $tithiAtSunrise is outside the permitted Shukla Pratipada/Dvitiya observance field.',
        metrics,
      );
    }

    final pratipadaEarlyExceptionPassed =
        ds3AparahnaPassed || ds6PradoshaPassed;
    if (tithiAtSunrise == 1 && !pratipadaEarlyExceptionPassed) {
      return _chandraDarshanaRejectedCandidate(
        date,
        day,
        'DEFERRED_PRATIPADA_EARLY_EXCEPTION_NOT_MET',
        'Pratipada early Chandra Darshana exception not met; continue to the Dvitiya civil-day default path.',
        metrics,
      );
    }

    final statusCode = tithiAtSunrise == 1
        ? 'SUCCESS_PRATIPADA_EARLY_EXCEPTION'
        : (pratipadaEarlyExceptionPassed
            ? 'SUCCESS_DVITIYA_DEFAULT_WITH_DHARMA_SINDHU_CORROBORATION'
            : 'SUCCESS_DVITIYA_DEFAULT_MODERN_SS10_ONLY');

    return _chandraDarshanaAcceptedCandidate(
      date,
      day,
      statusCode,
      'Hybrid Engine Success: Modern Yallop q=${q.toStringAsFixed(4)} (cat ${yallop['q_category'] ?? '?'}) + SS 10.1 (${waxingSepDeg.toStringAsFixed(2)} deg >= 12 deg). Tithi at sunrise=$tithiAtSunrise. Pratipada early-exception/Dvitiya corroboration: Aparahna=${ds3AparahnaPassed ? 'YES' : 'NO'}, Pradosha=${ds6PradoshaPassed ? 'YES' : 'NO'}.',
      metrics,
    );
  }

  Map<String, dynamic> _chandraDarshanaYallopMetrics(
    Map<String, dynamic> details,
    double sunsetJd,
    double moonsetJd,
    double lat,
    double lon,
    double elevationM,
  ) {
    final ctx =
        details['Resolution_Context'] as Map<String, dynamic>? ?? const {};
    final cached = ctx['chandra_yallop'];
    if (cached is Map<String, dynamic>) return cached;

    final eph = jme;
    if (eph == null) {
      return {'ok': false, 'status': 'JME_UNAVAILABLE'};
    }
    return chandraYallopEvaluateEvening(
        eph, sunsetJd, moonsetJd, lat, lon, elevationM);
  }

  Map<String, dynamic> _chandraDarshanaDirectedWaxingAtSunset(double sunsetJd) {
    final eph = jme;
    if (eph == null) {
      return {
        'directed_sep_deg': 0.0,
        'is_waxing': false,
        'sun_lon_deg': 0.0,
        'moon_lon_deg': 0.0,
        'ok': false,
      };
    }
    return chandraYallopDirectedWaxing(eph, sunsetJd);
  }

  Map<String, double> _chandraDarshanaDvitiyaInterval(
    Map<String, dynamic> day,
    Map<String, dynamic> nextDay,
    Map<String, dynamic> nextNextDay,
  ) {
    final absTithi = day['tithi_index_abs'] as int;

    if (absTithi == 2) {
      return {
        'start_jd': day['tithi_start_jd'] as double,
        'end_jd': day['tithi_end_jd'] as double,
      };
    }

    if (absTithi == 1) {
      final dvitiyaStartJd = day['tithi_end_jd'] as double;
      final nextAbs = nextDay['tithi_index_abs'] as int;
      if (nextAbs == 2) {
        return {
          'start_jd': dvitiyaStartJd,
          'end_jd': nextDay['tithi_end_jd'] as double,
        };
      }
      if (nextAbs == 1 && (nextNextDay['tithi_index_abs'] as int) == 2) {
        return {
          'start_jd': nextDay['tithi_end_jd'] as double,
          'end_jd': nextNextDay['tithi_end_jd'] as double,
        };
      }
      return {'start_jd': 0.0, 'end_jd': 0.0};
    }

    if (absTithi == 30) {
      final nextAbs = nextDay['tithi_index_abs'] as int;
      if (nextAbs == 2) {
        return {
          'start_jd': nextDay['tithi_start_jd'] as double,
          'end_jd': nextDay['tithi_end_jd'] as double,
        };
      }
      if (nextAbs == 1 && (nextNextDay['tithi_index_abs'] as int) == 2) {
        return {
          'start_jd': nextDay['tithi_end_jd'] as double,
          'end_jd': nextNextDay['tithi_end_jd'] as double,
        };
      }
    }

    return {'start_jd': 0.0, 'end_jd': 0.0};
  }

  Map<String, dynamic> _evaluateChandraDarshanaClassicalHybridGates(
    Map<String, dynamic> day,
    Map<String, dynamic> nextDay,
    Map<String, dynamic> nextNextDay,
  ) {
    final sunrise = day['sunrise_jd'] as double;
    final sunset = day['sunset_jd'] as double;
    final nextSunrise = day['next_sunrise_jd'] as double;

    final daylightDuration = sunset - sunrise;
    final dayMuhurta = daylightDuration > 0.0 ? daylightDuration / 15.0 : 0.0;
    final nightDuration = nextSunrise - sunset;
    final nightMuhurta = nightDuration > 0.0 ? nightDuration / 15.0 : 0.0;

    final aparahnaStart = sunrise + (9.0 * dayMuhurta);
    final aparahnaEnd = sunrise + (12.0 * dayMuhurta);

    final dvitiya = _chandraDarshanaDvitiyaInterval(day, nextDay, nextNextDay);
    final dvitiyaStartJd = dvitiya['start_jd']!;
    final dvitiyaEndJd = dvitiya['end_jd']!;

    var aparahnaOverlapJd = 0.0;
    if (dvitiyaStartJd > 0.0 && dvitiyaEndJd > dvitiyaStartJd) {
      aparahnaOverlapJd = math.max(
          0,
          math.min(aparahnaEnd, dvitiyaEndJd) -
              math.max(aparahnaStart, dvitiyaStartJd));
    }
    final aparahnaMuhurtas =
        dayMuhurta > 0.0 ? aparahnaOverlapJd / dayMuhurta : 0.0;
    final ds3MuhurtaAparahnaPassed = aparahnaMuhurtas >=
        chandraDarshanaDharmaSindhuAparahnaMinMuhurtas - 1e-6;

    final pradoshaStart = sunset;
    final pradoshaEnd = sunset + (6.0 * nightMuhurta);
    var pradoshaOverlapJd = 0.0;
    if (dvitiyaStartJd > 0.0 && dvitiyaEndJd > dvitiyaStartJd) {
      pradoshaOverlapJd = math.max(
          0,
          math.min(pradoshaEnd, dvitiyaEndJd) -
              math.max(pradoshaStart, dvitiyaStartJd));
    }
    final pradoshaMuhurtas =
        nightMuhurta > 0.0 ? pradoshaOverlapJd / nightMuhurta : 0.0;
    final ds6MuhurtaPradoshaPassed = pradoshaMuhurtas >=
        chandraDarshanaDharmaSindhuPradoshaMinMuhurtas - 1e-6;

    // Operational detector (PHP production): Amavasya→Dvitiya sunrise pattern.
    final absTithi = day['tithi_index_abs'] as int;
    final nextAbsTithi = nextDay['tithi_index_abs'] as int;
    final amavasyaEnd = day['tithi_end_jd'] as double;
    final isKsayaPratipada = absTithi == 30 &&
        nextAbsTithi == 2 &&
        amavasyaEnd > sunrise &&
        amavasyaEnd < nextSunrise;

    return {
      'dharma_sindhu': {
        'dvitiya_start_jd': dvitiyaStartJd,
        'dvitiya_end_jd': dvitiyaEndJd,
        'dvitiya_interval_available':
            dvitiyaStartJd > 0.0 && dvitiyaEndJd > dvitiyaStartJd,
        'aparahna_start_jd': aparahnaStart,
        'aparahna_end_jd': aparahnaEnd,
        'aparahna_dvitiya_muhurtas':
            double.parse(aparahnaMuhurtas.toStringAsFixed(4)),
        'ds_3_muhurta_aparahna_passed': ds3MuhurtaAparahnaPassed,
        'pradosha_start_jd': pradoshaStart,
        'pradosha_end_jd': pradoshaEnd,
        'pradosha_dvitiya_muhurtas':
            double.parse(pradoshaMuhurtas.toStringAsFixed(4)),
        'ds_6_muhurta_pradosha_passed': ds6MuhurtaPradoshaPassed,
      },
      'nirnayamrita': {
        'is_ksaya_pratipada': isKsayaPratipada,
        'day1_sunrise_tithi_abs': absTithi,
        'day2_sunrise_tithi_abs': nextAbsTithi,
        'day2_deferral_enforced': isKsayaPratipada,
      },
    };
  }

  Map<String, dynamic> _chandraDarshanaRejectedCandidate(
    DateTime date,
    Map<String, dynamic> day,
    String statusCode,
    String reason,
    Map<String, dynamic>? metrics,
  ) =>
      _chandraDarshanaCandidate(date, day, false, statusCode, reason, metrics);

  Map<String, dynamic> _chandraDarshanaAcceptedCandidate(
    DateTime date,
    Map<String, dynamic> day,
    String statusCode,
    String reason,
    Map<String, dynamic> metrics,
  ) =>
      _chandraDarshanaCandidate(date, day, true, statusCode, reason, metrics);

  Map<String, dynamic> _chandraDarshanaCandidate(
    DateTime date,
    Map<String, dynamic> day,
    bool accepted,
    String statusCode,
    String reason,
    Map<String, dynamic>? metrics,
  ) {
    final sunrise = day['sunrise_jd'] as double;
    final sunset = day['sunset_jd'] as double;
    final moonset = day['moonset_jd'] is num
        ? (day['moonset_jd'] as num).toDouble()
        : sunset;
    final metricsArray = metrics ?? const <String, dynamic>{};
    final dharmaSindhu = metricsArray['dharma_sindhu'] is Map
        ? Map<String, dynamic>.from(metricsArray['dharma_sindhu'] as Map)
        : const <String, dynamic>{};
    final dvitiyaStartJd =
        (dharmaSindhu['dvitiya_start_jd'] as num?)?.toDouble() ?? 0.0;
    final dvitiyaEndJd =
        (dharmaSindhu['dvitiya_end_jd'] as num?)?.toDouble() ?? 0.0;
    final hasExactDvitiyaInterval =
        dvitiyaStartJd > 0.0 && dvitiyaEndJd > dvitiyaStartJd;
    final targetTithi =
        accepted && hasExactDvitiyaInterval ? 2 : day['tithi_index_abs'] as int;
    final targetInterval = accepted && hasExactDvitiyaInterval
        ? {'start_jd': dvitiyaStartJd, 'end_jd': dvitiyaEndJd}
        : {
            'start_jd': day['tithi_start_jd'],
            'end_jd': day['tithi_end_jd'],
          };
    final visibilityWindow = {
      'start_jd': sunset,
      'end_jd': math.max(sunset, moonset),
    };
    final moonVisibilitySeconds = math.max(
        0,
        ((visibilityWindow['end_jd']!) - (visibilityWindow['start_jd']!)) *
            86400.0);
    final targetWindowOverlapSeconds =
        _intervalOverlapSeconds(targetInterval, visibilityWindow);
    final daylightOverlapSeconds = _intervalOverlapSeconds(
        targetInterval, {'start_jd': sunrise, 'end_jd': sunset});
    final reasonKey = _chandraDarshanaReasonForStatus(statusCode);

    return {
      'date': date.toIso8601String().split('T').first,
      'day_offset': 0,
      'required_tithi': targetTithi,
      'target_interval': targetInterval,
      'visibility_window': visibilityWindow,
      'target_at_sunrise': _isTargetAtPoint(sunrise, targetInterval),
      'target_at_karmakala': targetWindowOverlapSeconds > 0.0,
      'target_window_overlap_seconds': targetWindowOverlapSeconds,
      'target_daylight_overlap_seconds': daylightOverlapSeconds,
      'moon_visibility_seconds': moonVisibilitySeconds,
      'classification': statusCode,
      'operational_candidate': accepted,
      'reason': reasonKey,
      'visibility_assessment': {
        'model': 'chandra_darshana_hybrid_engine',
        'description': 'chandra_darshana_hybrid_engine_description',
        'operational_candidate': accepted,
        'actual_observation': 'UNKNOWN',
        'classification': statusCode,
        'summary_classification': statusCode,
        'status_code': statusCode,
        'reason': reasonKey,
        'reason_detail': reason,
        'selection_mode': accepted ? 'HYBRID_MODERN_PLUS_CLASSICAL' : null,
        'strict_source_only_result': 'MONTHLY_DATE_TEXTUALLY_UNDETERMINED',
        'date_selection_basis': 'hybrid_scripture_modern_first_crescent',
        'date_selection_is_explicit_monthly_scriptural_rule': false,
        'gates_included': {
          'modern_layer': 'chandra_darshana_gate_modern_yallop_tn69',
          'danjon_guard': chandraDarshanaApplyDanjonGuard,
          'ss10_1': 'chandra_darshana_gate_ss10_1',
          'dharma_sindhu_aparahna':
              'chandra_darshana_gate_dharma_sindhu_aparahna',
          'dharma_sindhu_pradosha':
              'chandra_darshana_gate_dharma_sindhu_pradosha',
          'nirnayamrita': 'chandra_darshana_gate_nirnayamrita_kshaya',
        },
        'metrics': metricsArray,
        'modern_yallop': metricsArray['modern_yallop'] is Map
            ? metricsArray['modern_yallop']
            : metricsArray,
        'ss10_1': metricsArray['ss10_1'],
        'dharma_sindhu': metricsArray['dharma_sindhu'],
        'nirnayamrita': metricsArray['nirnayamrita'],
        'moonset_lag_seconds': moonVisibilitySeconds,
        'moonset_lag_minutes': moonVisibilitySeconds / 60.0,
        'illumination_percent': day['illumination_percent'],
        'observer': {
          'latitude': day['observer_latitude'],
          'longitude': day['observer_longitude'],
          'elevation_m': day['observer_elevation_m'],
        },
      },
    };
  }

  Map<String, dynamic> _buildChandraDarshanaResult(String festivalName,
      Map<String, dynamic> rule, Map<String, dynamic> winner) {
    final targetInterval =
        Map<String, dynamic>.from(winner['target_interval'] as Map);
    final visibilityWindow =
        Map<String, dynamic>.from(winner['visibility_window'] as Map);
    final overlapSeconds =
        (winner['target_window_overlap_seconds'] as num).toDouble();
    final daylightOverlapSeconds =
        (winner['target_daylight_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    final moonVisibilitySeconds =
        (winner['moon_visibility_seconds'] as num).toDouble();

    return {
      'festival_name': festivalName,
      'required_tithi': winner['required_tithi'],
      'paksha': 'Shukla',
      'karmakala_type': rule['karmakala_type'] ?? 'chandra_darshana_visibility',
      'tithi_at_karmakala_today': overlapSeconds > 0.0,
      'tithi_at_karmakala_tomorrow': false,
      'tithi_coverage_seconds_today': overlapSeconds,
      'tithi_coverage_seconds_tomorrow': 0.0,
      'tithi_at_sunrise_today': winner['target_at_sunrise'] == true,
      'tithi_at_sunrise_tomorrow': false,
      'is_tithi_vriddhi': false,
      'is_tithi_kshaya': false,
      'target_tithi_start_jd': targetInterval['start_jd'],
      'target_tithi_end_jd': targetInterval['end_jd'],
      'standard_date': winner['date'],
      'observance_date': winner['date'],
      'observance_note': null,
      'decision': {
        'strict_karmakala': true,
        'require_karmakala_match': true,
        'vriddhi_preference': null,
        'kshaya_preference': null,
        'preferred_nakshatra': null,
        'winning_reason': winner['reason'],
        'winning_score':
            1500 + math.min(240, (moonVisibilitySeconds / 60.0).floor()),
        'winning_window_overlap_seconds': overlapSeconds,
        'winning_window_coverage_ratio': moonVisibilitySeconds > 0.0
            ? math.min(1, overlapSeconds / moonVisibilitySeconds)
            : 0.0,
        'target_tithi_daylight_overlap_seconds': daylightOverlapSeconds,
        'moon_visibility_start_jd': visibilityWindow['start_jd'],
        'moon_visibility_end_jd': visibilityWindow['end_jd'],
        'moon_visibility_seconds': moonVisibilitySeconds,
        'visibility_assessment':
            winner['visibility_assessment'] ?? const <String, dynamic>{},
        'bhadra_decision': <String, dynamic>{
          'applicable': false,
          'rejected': false,
          'preferred': false,
          'reason': null,
        },
        'rule_rejection_reason': null,
      },
    };
  }

  String _chandraDarshanaReasonForStatus(String statusCode) {
    switch (statusCode) {
      case 'SUCCESS_PRATIPADA_EARLY_EXCEPTION':
        return 'chandra_darshana_success_pratipada_early_exception';
      case 'SUCCESS_DVITIYA_DEFAULT_WITH_DHARMA_SINDHU_CORROBORATION':
        return 'chandra_darshana_success_dvitiya_with_dharma_sindhu_corroboration';
      case 'SUCCESS_DVITIYA_DEFAULT_MODERN_SS10_ONLY':
        return 'chandra_darshana_success_dvitiya_modern_ss10_only';
      case 'SUCCESS_HYBRID_RESOLVED_MODERN_SS10_ONLY':
        return 'chandra_darshana_success_hybrid_modern_ss10_only';
      default:
        return 'chandra_darshana_hybrid_candidate_rejected';
    }
  }

  bool _sameCivilDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _civilDayAfter(DateTime a, DateTime b) {
    final aa = DateTime(a.year, a.month, a.day);
    final bb = DateTime(b.year, b.month, b.day);
    return aa.isAfter(bb);
  }

  bool _isDeepavaliCivilDayLocked(
      String festivalName, Map<String, dynamic> rule) {
    if (rule['lock_deepavali_civil_day'] == true) return true;
    const lockedNames = {
      'Chopda Pujan',
      'Lakshmi Puja (Deepavali)',
      'Lakshmi Puja',
      'Diwali',
      'Deepavali',
    };
    if (lockedNames.contains(festivalName)) return true;
    for (final alias in (rule['aliases'] as List?) ?? const []) {
      if (lockedNames.contains(alias.toString())) return true;
    }
    return false;
  }

  Map<String, dynamic>? _resolveNarasimhaJayantiTruthTable(
      List<Map<String, dynamic>> candidates) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1Vyapti =
        ((day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
                0.0 ||
            day1['target_at_karmakala'] == true;
    final day2Vyapti =
        ((day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
                0.0 ||
            day2['target_at_karmakala'] == true;
    final day1Sunrise = day1['target_at_sunrise'] == true;
    final day2Sunrise = day2['target_at_sunrise'] == true;
    final isKshaya = !day1Sunrise && !day2Sunrise;

    if (isKshaya) {
      if (day1Vyapti) {
        return _markSpecialWinner(
            day1, 'narasimha_kshaya_accept_pradosha_day1');
      }
      if (day2Vyapti) {
        return _markSpecialWinner(
            day2, 'narasimha_kshaya_accept_pradosha_day2');
      }
      return _markSpecialWinner(day1, 'narasimha_kshaya_fallback_day1');
    }

    if (day2Vyapti && day2Sunrise) {
      return _markSpecialWinner(day2, 'narasimha_sunrise_chaturdashi_day2');
    }
    if (day1Vyapti && day1Sunrise) {
      return _markSpecialWinner(day1, 'narasimha_sunrise_chaturdashi_day1');
    }
    if (day1Vyapti && !day2Vyapti) {
      return _markSpecialWinner(day1, 'narasimha_pradosha_only_day1');
    }
    if (day2Vyapti && !day1Vyapti) {
      return _markSpecialWinner(day2, 'narasimha_pradosha_only_day2');
    }
    if (day2Sunrise) {
      return _markSpecialWinner(day2, 'narasimha_sunrise_fallback_day2');
    }
    if (day1Sunrise) {
      final targetStartJd =
          (day1['target_interval_start_jd'] as num?)?.toDouble() ?? 0.0;
      final day1SunriseJd = (day1['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
      if (targetStartJd > 0.0 && targetStartJd < (day1SunriseJd - 0.25)) {
        return null;
      }
      return _markSpecialWinner(day1, 'narasimha_sunrise_fallback_day1');
    }
    return _markSpecialWinner(day2, 'narasimha_fallback_day2');
  }

  double _normalizeDegrees(double degrees) {
    var d = degrees % 360.0;
    if (d < 0.0) d += 360.0;
    return d;
  }

  // Kept for upcoming snapshot-interval work; not wired into resolution yet.
  // ignore: unused_element
  Map<String, dynamic>? _deriveSnapshotTithiInterval(
      int targetTithi,
      String paksha,
      Map<String, dynamic> details,
      Map<String, dynamic>? nextDetails) {
    final targetAbs = paksha == 'Krishna' ? 15 + targetTithi : targetTithi;
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    if (ctx.isEmpty) return null;

    final currentAbs = (ctx['tithi_index_abs'] as num?)?.toInt() ?? 0;
    if (currentAbs == targetAbs) {
      return {
        'start_jd': ctx['tithi_start_jd'],
        'end_jd': ctx['tithi_end_jd'],
      };
    }

    final nextAbs = (currentAbs % 30) + 1;
    if (nextAbs != targetAbs) return null;

    final startJd = (ctx['tithi_end_jd'] as num?)?.toDouble() ?? 0.0;
    if (startJd <= 0.0) return null;

    final nextCtx =
        nextDetails?['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final endJd = (nextCtx.isNotEmpty &&
            (nextCtx['tithi_index_abs'] as num?)?.toInt() == targetAbs)
        ? (nextCtx['tithi_end_jd'] as num?)?.toDouble() ?? 0.0
        : (ctx['next_sunrise_jd'] as num?)?.toDouble() ?? 0.0;

    if (endJd <= startJd) return null;

    return {
      'start_jd': startJd,
      'end_jd': endJd,
    };
  }

  Map<String, dynamic>? _resolveSolarSankranti(
    String festivalName,
    Map<String, dynamic> rule,
    DateTime date,
    Map<String, dynamic> today,
    Map<String, dynamic> tomorrow,
  ) {
    // Prefer service-level _shouldEmitSolarSankrantiToday which also inspects
    // yesterday for after_sunset_next_day_punya_rule. This path is a fallback.
    final ctxToday = today['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final target = rule['rashi'];
    final afterSunset = rule['after_sunset_next_day_punya_rule'] == true;
    final todayMatches = ctxToday['sankranti_rashi'] == target;
    if (!afterSunset) {
      if (!todayMatches) return null;
    } else {
      final sankrantiJd = (ctxToday['sankranti_jd'] as num?)?.toDouble();
      final sunsetJd = (ctxToday['sunset_jd'] as num?)?.toDouble();
      final afterSs = sankrantiJd != null &&
          sunsetJd != null &&
          sankrantiJd > sunsetJd + 1e-9;
      if (todayMatches && afterSs) return null;
      if (!todayMatches) return null;
      if (afterSs) return null;
    }
    return {
      'festival_name': festivalName,
      'observance_date': date.toIso8601String().split('T')[0],
      'type': 'solar_sankranti'
    };
  }

  Map<String, dynamic>? _resolveRakshaBandhanTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];
    final nextSunriseJd = (day2['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final dayMuhurtaSeconds =
        (day2['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0;
    final thresholdSeconds =
        rakshaBandhanUdayaPurnimaThresholdMuhurtas * dayMuhurtaSeconds;
    final targetEndJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final postSunrisePurnimaSeconds =
        _isTargetAtPoint(nextSunriseJd, targetInterval)
            ? math.max(0, (targetEndJd - nextSunriseJd) * 86400.0)
            : 0.0;
    final useUdayaPurnima =
        thresholdSeconds > 0.0 && postSunrisePurnimaSeconds >= thresholdSeconds;
    final winner = useUdayaPurnima
        ? Map<String, dynamic>.from(day2)
        : Map<String, dynamic>.from(day1);
    if (winner['target_during_observance'] != true) {
      return null;
    }

    winner['reason'] = useUdayaPurnima
        ? 'raksha_bandhan_udaya_purnima_3_muhurta'
        : 'raksha_bandhan_previous_day_fallback';
    winner['score'] = math.max((winner['score'] as int?) ?? 0, 20000);
    winner['raksha_bandhan_selection'] = {
      'selection_rule':
          useUdayaPurnima ? 'UDAYA_PURNIMA_3_MUHURTA' : 'PREVIOUS_DAY_FALLBACK',
      'previous_day_fallback_selected': !useUdayaPurnima,
      'post_sunrise_purnima_seconds': postSunrisePurnimaSeconds,
      'post_sunrise_purnima_minutes': postSunrisePurnimaSeconds / 60.0,
      'minimum_post_sunrise_purnima_muhurtas':
          rakshaBandhanUdayaPurnimaThresholdMuhurtas,
      'minimum_post_sunrise_purnima_seconds': thresholdSeconds,
      'minimum_post_sunrise_purnima_minutes': thresholdSeconds / 60.0,
      'day_muhurta_seconds': dayMuhurtaSeconds,
      'day_muhurta_minutes': dayMuhurtaSeconds / 60.0,
      'dinamana_seconds': (day2['dinamana_seconds'] as num?)?.toDouble() ?? 0.0,
      'basis': 'dynamic_dinamana_day_muhurta',
      'tradition_profiles': ['STRICT_CURRENT_TITHI', 'ASSIGNED_FESTIVAL_DAY'],
      'instant_restrictions': [
        'eclipse_restriction_if_enabled',
        'bhadra_prohibited'
      ],
    };

    return winner;
  }

  List<Map<String, dynamic>> _deriveTargetIntervals(
      List<int> requiredTithis,
      String paksha,
      int todayAbs,
      int tomorrowAbs,
      Map<String, dynamic> ctxToday,
      Map<String, dynamic> ctxTomorrow) {
    final intervals = <Map<String, dynamic>>[];
    for (final tithi in requiredTithis) {
      final targetAbs = paksha == 'Krishna' && tithi <= 15 ? 15 + tithi : tithi;
      final interval = _deriveTargetInterval(
          targetAbs, todayAbs, tomorrowAbs, ctxToday, ctxTomorrow);
      if (interval != null) {
        intervals.add({
          'tithi': tithi,
          'interval': interval,
        });
      }
    }
    return intervals;
  }

  int _compareResolvedFestivalOutcome(
      Map<String, dynamic> left, Map<String, dynamic> right,
      [bool preferHigherTithi = false]) {
    final leftScore = (left['score'] as int?) ?? 0;
    final rightScore = (right['score'] as int?) ?? 0;
    if (leftScore != rightScore) {
      return rightScore - leftScore; // higher score wins
    }
    final leftTithi = (left['required_tithi'] as int?) ?? 0;
    final rightTithi = (right['required_tithi'] as int?) ?? 0;
    if (leftTithi != rightTithi) {
      if (preferHigherTithi) {
        return rightTithi - leftTithi;
      }
      return leftTithi - rightTithi; // lower tithi wins
    }
    final leftOffset = (left['winner']?['day_offset'] as int?) ?? 0;
    final rightOffset = (right['winner']?['day_offset'] as int?) ?? 0;
    return leftOffset - rightOffset; // earlier day_offset wins
  }

  void _assertValidFestivalRule(String name, Map<String, dynamic> rule) {
    final kala = _normalizeKarmakalaType(
        rule['karmakala_type']?.toString() ?? 'sunrise');
    const supported = [
      'abhijit',
      'aparahna',
      'arunodaya',
      'chandra_darshana_visibility',
      'daytime',
      'madhyahna',
      'moonrise',
      'nishitha',
      'pradosha',
      'prathama_ratri',
      'pratah_first_third',
      'pratah_kal',
      'purvahna',
      'sangava',
      'sayankala',
      'sunrise',
      'sunset',
      'tithi_boundary',
      'vijaya_kaal',
    ];
    if (!supported.contains(kala)) {
      throw ArgumentError("Unknown karmakala_type '$kala' for $name");
    }
    if (rule.containsKey('vriddhi_preference') &&
        !['first', 'last'].contains(rule['vriddhi_preference'])) {
      throw ArgumentError('Invalid vriddhi_preference for $name');
    }

    // kshaya: first | last | merged_host_day (host civil day of the skipped tithi interval)
    const allowedKshaya = [
      'first',
      'last',
      'merged_host_day',
      'merged_day',
      'host_day',
      'merged',
    ];
    if (rule.containsKey('kshaya_preference') &&
        !allowedKshaya.contains(rule['kshaya_preference'])) {
      throw ArgumentError('Invalid kshaya_preference for $name');
    }
  }

  bool _isExecutableResolverProfile(Map<String, dynamic> rule) {
    final comp = rule['resolver_compatibility']?.toString() ?? 'full';
    if (comp == '' || comp == 'full') {
      return true;
    }
    return rule['allow_partial_resolver_execution'] == true;
  }
}
