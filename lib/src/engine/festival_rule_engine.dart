import 'dart:math' as math;

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/engine/kala_nirnaya.dart';
import 'package:nirnay_flutter/src/engine/transit_engine.dart';

class FestivalRuleEngine {
  static const double rakshaBandhanUdayaPurnimaThresholdMuhurtas = 3.0;

  // Govardhan/Annakut "Sthula Chandra Darshana" threshold: if Kartika Shukla Pratipada
  // persists at least 9 muhurtas past sunrise the day is treated as free of Sthula
  // Chandra Darshana; otherwise the observance shifts to the previous (Amavasya-viddha) day.
  static const double govardhanSthulaChandraDarshanaMuhurtas = 9.0;
  static const double chandraDarshanaSsGrossSeparationDegrees = 12.0;
  static const Set<int> chandraDarshanaSourceAttestedCandidateTithis = {1, 2};
  static const int chandraDarshanaMaxPostAmavasyaEvenings = 8;

  // Nag Panchami (Shravana Krishna Panchami) is paraviddha: the reference keeps the Panchami
  // pierced by the Shashthi that spans at least 6 local dinamana-ghadis past sunrise.
  static const double nagPanchamiShashthiVedhaGhadi = 6.0;

  // Durgashtami / Bhavani Pragatya is paraviddha (navami-viddha): Ashtami spanning at least
  // 3 muhurtas past sunrise, otherwise Saptami-viddha previous day.
  static const double durgashtamiParaviddhaMuhurtas = 3.0;

  // Akshaya Tritiya purvahna: when Tritiya pervades purvahna on both days, second day only
  // if Tritiya spans at least 3 muhurtas past sunrise.
  static const double akshayaTritiyaPurvahnaMuhurtas = 3.0;

  // Anant Chaturdashi post-sunrise paraviddha: Chaturdashi spanning at least 2 muhurtas.
  static const double anantChaturdashiParaviddhaMuhurtas = 2.0;

  // Navaratri Pratipada starts when Pratipada lasts at least one dinamana-muhurta after sunrise.
  static const double navratriPratipadaMinMuhurtas = 1.0;

  // Durva Ashtami purvaviddha: Ashtami begins at least three dinamana-muhurtas before sunset.
  static const double durvaAshtamiPurvaviddhaMuhurtas = 3.0;

  // Vratni Purnima uses local daytime ghadis derived from dinamana.
  static const double purnimaVratChaturdashiThresholdGhadis = 18.0;

  static const Map<String, int> nakshatraNumbers = {
    'Ashwini': 1,
    'Bharani': 2,
    'Krittika': 3,
    'Rohini': 4,
    'Mrigashira': 5,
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
    'Shatabhisha': 24,
    'Purva Bhadrapada': 25,
    'Uttara Bhadrapada': 26,
    'Revati': 27,
  };

  final JmeEph? jme;

  FestivalRuleEngine({this.jme});

  Map<String, dynamic>? resolveMajorFestival(
      String festivalName,
      Map<String, dynamic> rule,
      DateTime date,
      Map<String, dynamic> today,
      Map<String, dynamic> tomorrow,
      [Map<String, dynamic> Function(DateTime)? fetchHistoricalSnapshot]) {
    var ctxToday = today['Resolution_Context'] as Map<String, dynamic>? ?? {};
    var ctxTomorrow =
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

    String currentPaksha = today['Tithi']?['paksha']?.toString() ?? 'Shukla';
    var rulePaksha = _resolveRulePaksha(rule,
        today['Hindu_Calendar'] as Map<String, dynamic>? ?? {}, currentPaksha);

    String paksha;
    if (rulePaksha == 'Both') {
      paksha = currentPaksha;
    } else if (rulePaksha is List) {
      paksha = rulePaksha.contains(currentPaksha)
          ? currentPaksha
          : (rulePaksha.isNotEmpty ? rulePaksha[0] : 'Shukla');
    } else {
      paksha = rulePaksha.toString();
    }

    int configuredTithi = rule['tithi'] ?? 0;
    var ruleTithiOptions = (rule['tithi_options'] as List?)
            ?.map((v) => int.tryParse(v.toString()) ?? 0)
            .where((v) => v > 0)
            .toList() ??
        const <int>[];

    List<int> requiredTithis = [];
    if (configuredTithi > 0) {
      requiredTithis.add(configuredTithi);
    }
    for (var t in ruleTithiOptions) {
      if (t > 0 && !requiredTithis.contains(t)) {
        requiredTithis.add(t);
      }
    }

    if (requiredTithis.isEmpty) {
      return null;
    }

    int requiredTithi =
        configuredTithi > 0 ? configuredTithi : requiredTithis[0];
    int todayAbs = ctxToday['tithi_index_abs'] ?? 0;
    int tomorrowAbs = ctxTomorrow['tithi_index_abs'] ?? 0;

    var targetIntervals = _deriveTargetIntervals(
        requiredTithis, paksha, todayAbs, tomorrowAbs, ctxToday, ctxTomorrow);
    if (targetIntervals.isEmpty) return null;
    final preferHigherTithi = rule['prefer_higher_tithi_option'] == true;
    if (preferHigherTithi) {
      targetIntervals.sort((a, b) =>
          ((b['tithi'] as int?) ?? 0).compareTo((a['tithi'] as int?) ?? 0));
    }

    String karmakalaType =
        _normalizeKarmakalaType(rule['karmakala_type'] ?? 'sunrise');
    String vriddhiPreference = rule['vriddhi_preference'] ??
        (karmakalaType == 'sunrise' ? 'first' : 'last');
    String kshayaPreference = rule['kshaya_preference'] ?? 'first';
    bool strictKarmakala =
        rule['strict_karmakala'] ?? (karmakalaType != 'sunrise');
    bool preferFirstKarmakala = rule['prefer_first_karmakala'] ?? false;
    bool preferGrowthBeforeScore = rule['prefer_growth_before_score'] ?? false;
    bool preferNakshatra = rule['prefer_nakshatra'] ?? false;
    int? requiredWeekday = rule['weekday'];

    Map<String, dynamic>? bestResolution;

    bool tithiAtSunriseToday = false;
    bool tithiAtSunriseTomorrow = false;
    bool vriddhi = false;
    bool kshaya = false;

    for (var intervalSpec in targetIntervals) {
      var targetInterval = intervalSpec['interval'] as Map<String, dynamic>;
      int candidateRequiredTithi = intervalSpec['tithi'] as int;

      bool tithiAtSunriseTodayLocal =
          _isTargetAtPoint(ctxToday['sunrise_jd'] ?? 0.0, targetInterval);
      bool tithiAtSunriseTomorrowLocal =
          _isTargetAtPoint(ctxTomorrow['sunrise_jd'] ?? 0.0, targetInterval);
      bool vriddhiLocal =
          tithiAtSunriseTodayLocal && tithiAtSunriseTomorrowLocal;
      bool kshayaLocal =
          !tithiAtSunriseTodayLocal && !tithiAtSunriseTomorrowLocal;

      List<Map<String, dynamic>> candidates = [
        _buildCandidate(date, today, targetInterval, karmakalaType, 0, rule),
        _buildCandidate(date.add(const Duration(days: 1)), tomorrow,
            targetInterval, karmakalaType, 1, rule),
      ];

      final specialWinner = _resolveSpecialFestivalCandidate(
          date, rule, candidates, today, targetInterval);
      final exclusiveTruthTable = _usesExclusiveTruthTable(rule);
      if (specialWinner == null && exclusiveTruthTable) {
        continue;
      }
      final bool forceEkadashiKshayaNextDay =
          kshayaLocal && kshayaPreference == 'last';

      Map<String, dynamic>? winner;

      if (specialWinner != null) {
        winner = specialWinner;
      } else if (forceEkadashiKshayaNextDay) {
        winner = Map<String, dynamic>.from(candidates[1]);
        winner['reason'] = 'kshaya_next_day';
        winner['score'] =
            (winner['score'] as int > 1100) ? winner['score'] : 1100;
      } else {
        var eligible = candidates
            .where((c) => c['target_during_observance'] == true)
            .toList();
        if (eligible.isEmpty) {
          continue;
        }

        var filtered = eligible;
        if (strictKarmakala) {
          var atKarmakala =
              filtered.where((c) => c['target_at_karmakala'] == true).toList();
          if (atKarmakala.isEmpty && rule['require_karmakala_match'] == true) {
            continue;
          }
          if (atKarmakala.isNotEmpty) {
            filtered = atKarmakala;
          }
        }

        if (rule['forbid_previous_tithi_at'] is String &&
            rule['forbid_previous_tithi_at'].isNotEmpty) {
          var withoutForbidden = filtered
              .where((c) => c['prev_tithi_at_forbidden_karmakala'] == false)
              .toList();
          if (withoutForbidden.isNotEmpty) {
            filtered = withoutForbidden;
          }
        }

        if (rule['require_previous_tithi_at'] is String &&
            rule['require_previous_tithi_at'].isNotEmpty) {
          var withRequiredCarry = filtered
              .where((c) => c['prev_tithi_at_required_point'] == true)
              .toList();
          if (withRequiredCarry.isEmpty) {
            continue;
          }
          filtered = withRequiredCarry;
        }

        var matchingWeekday =
            filtered.where((c) => c['weekday_matches'] == true).toList();
        if (matchingWeekday.isNotEmpty) {
          filtered = matchingWeekday;
        } else if (requiredWeekday != null) {
          continue;
        }

        if (preferNakshatra) {
          var matchingNakshatra =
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

      var resolution = {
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

    Map<String, dynamic> winner =
        bestResolution['winner'] as Map<String, dynamic>;
    requiredTithi = bestResolution['required_tithi'] as int;
    tithiAtSunriseToday = bestResolution['tithi_at_sunrise_today'] as bool;
    tithiAtSunriseTomorrow =
        bestResolution['tithi_at_sunrise_tomorrow'] as bool;
    vriddhi = bestResolution['vriddhi'] as bool;
    kshaya = bestResolution['kshaya'] as bool;
    final resolvedTargetInterval =
        bestResolution['target_interval'] as Map<String, dynamic>? ?? const {};

    String standardDate = winner['date'];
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
            'a Kshaya tithi (skips sunrise). Observance shifts to '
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
        'winning_reason': winner['reason'],
        'winning_reason_key': winner['reason'],
        'winning_score': winner['score'],
        'vriddhi_preference': vriddhiPreference,
        'prefer_first_karmakala': preferFirstKarmakala,
        'target_at_karmakala': winner['target_at_karmakala'],
        'winning_window_overlap_seconds':
            winner['target_window_overlap_seconds'],
        'winning_window_coverage_ratio': winner['target_window_coverage_ratio'],
        'bhadra_decision': winner['bhadra_decision'],
        'rule_rejection_reason': winner['rule_rejection_reason'],
      }
    };
  }

  Map<String, dynamic>? resolveNakshatraBasedFestival(
    String festivalName,
    Map<String, dynamic> rule,
    DateTime date,
    Map<String, dynamic> today,
    Map<String, dynamic> tomorrow,
  ) {
    return _resolveNakshatraFestival(festivalName, rule, date, today, tomorrow);
  }

  dynamic _resolveRulePaksha(
      Map<String, dynamic> rule, Map<String, dynamic> calendar,
      [String fallbackPaksha = 'Shukla']) {
    final String calendarType =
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

    todayMatch = todayMatch || todayWindowSeconds > 0.0;
    tomorrowMatch = tomorrowMatch || tomorrowWindowSeconds > 0.0;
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
      if (rule['sun_sign'] is int) rule['sun_sign'] as int,
      ...((rule['allowed_sun_signs'] as List?)?.whereType<int>() ?? const []),
    ];
    if (allowedSunSigns.isNotEmpty) {
      final todaySunSign = today['Sun_Sign_Index'] as int?;
      final tomorrowSunSign = tomorrow['Sun_Sign_Index'] as int?;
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

    if (observeStartCivilDay) {
      if (todayMatch && todayStartMatch) {
        return _buildNakshatraResult(
          festivalName,
          rule,
          date,
          karmakalaType,
          requiredNakshatra,
          'nakshatra_start_civil_day',
          0.0,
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
          0.0,
        );
      }
      return null;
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
          0.0,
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
          0.0,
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
          0.0,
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
          0.0,
        );
      }
    }

    final requiresPurnima = rule['requires_purnima'] == true;
    if (requiresPurnima) {
      final todayTithi = today['Tithi'] as Map<String, dynamic>? ?? {};
      final tomorrowTithi = tomorrow['Tithi'] as Map<String, dynamic>? ?? {};
      final isPurnimaToday = todayTithi['paksha'] == 'Shukla' &&
          (todayTithi['index'] as int? ?? 0) == 15;
      final isPurnimaTomorrow = tomorrowTithi['paksha'] == 'Shukla' &&
          (tomorrowTithi['index'] as int? ?? 0) == 15;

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
  ) {
    return {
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
  }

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
      return _hasSunriseNakshatra(details, requiredNakshatra)
          ? festivalDay
          : null;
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
    var ctxTemp = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    var ctx = Map<String, dynamic>.from(ctxTemp);
    // Prefer numeric JD sources only; string clock times (e.g. "09:32:00 PM") are not JDs.
    final dynamic moonriseRaw = details['Moonrise_JD'] ??
        details['moonrise_jd'] ??
        ctx['moonrise_jd'] ??
        ctx['Moonrise_JD'] ??
        (details['Panchanga'] is Map
            ? (details['Panchanga'] as Map)['Moonrise_JD']
            : null);
    final double? moonriseJd = _extractJd(moonriseRaw);
    final bool karmakalaAvailable =
        karmakalaType != 'moonrise' || moonriseJd != null;
    if (moonriseJd != null) {
      ctx['moonrise_jd'] = moonriseJd;
    }
    final double karmakalaJd =
        karmakalaAvailable ? _karmakalaJd(karmakalaType, ctx) : -1.0;
    final karmakalaWindow = karmakalaAvailable
        ? _karmakalaWindowJd(karmakalaType, ctx)
        : <String, double>{'start_jd': -1.0, 'end_jd': -1.0};
    double sunriseJd = ctx['sunrise_jd'] ?? 0.0;
    double nextSunriseJd = ctx['next_sunrise_jd'] ?? 0.0;
    double prevTithiEndJd = ctx['prev_tithi_end_jd'] ?? 0.0;
    String nakshatraName = details['Nakshatra']?['name'] ?? '';
    String requiredNakshatra = rule['nakshatra'] ?? '';
    int? requiredWeekday = rule['weekday'];

    double targetWindowOverlapSeconds =
        _intervalOverlapSeconds(targetInterval, karmakalaWindow);
    bool targetAtSunrise = _isTargetAtPoint(sunriseJd, targetInterval);
    bool targetAtKarmakalaPoint = rule['require_sunrise_vyapini'] == true
        ? targetAtSunrise
        : (karmakalaAvailable && _isTargetAtPoint(karmakalaJd, targetInterval));

    bool targetAtKarmakala = targetAtKarmakalaPoint ||
        (karmakalaAvailable &&
            targetWindowOverlapSeconds > 0.0 &&
            rule['require_sunrise_vyapini'] != true);
    bool targetDuringObservance = karmakalaAvailable &&
        targetInterval['start_jd'] < nextSunriseJd &&
        targetInterval['end_jd'] > sunriseJd;

    var forbiddenPrevTithiAt = rule['forbid_previous_tithi_at'];
    double? forbiddenPrevTithiJd =
        (forbiddenPrevTithiAt is String && forbiddenPrevTithiAt.isNotEmpty)
            ? _karmakalaJd(forbiddenPrevTithiAt, ctx)
            : null;
    bool prevTithiAtForbiddenPoint =
        forbiddenPrevTithiJd != null && prevTithiEndJd > forbiddenPrevTithiJd;

    var requiredPrevTithiAt = rule['require_previous_tithi_at'];
    double? requiredPrevTithiJd =
        (requiredPrevTithiAt is String && requiredPrevTithiAt.isNotEmpty)
            ? _karmakalaJd(requiredPrevTithiAt, ctx)
            : null;
    bool prevTithiAtRequiredPoint =
        requiredPrevTithiJd != null && prevTithiEndJd > requiredPrevTithiJd;

    int score = 0;
    String reason = 'target_during_observance';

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
      0.0,
      ((karmakalaWindow['end_jd'] as num).toDouble() -
              (karmakalaWindow['start_jd'] as num).toDouble()) *
          86400.0,
    );
    final targetWindowCoverageRatio = karmakalaWindowDurationSeconds > 0.0
        ? math.min(
            1.0, targetWindowOverlapSeconds / karmakalaWindowDurationSeconds)
        : 0.0;
    if (rule['prefer_full_karmakala_coverage'] == true &&
        targetWindowCoverageRatio >= 0.999) {
      score += 300;
      reason = 'target_covers_full_karmakala';
    }

    final bhadraDecision = _bhadraDecision(details, karmakalaWindow, rule);
    print(
        "Bhadra decision on ${date.toString().substring(0, 10)}: $bhadraDecision");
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
    print(
        "Rule Rejection on ${date.toString().substring(0, 10)}: $ruleRejectionReason"); //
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
      'day_muhurta_seconds': ((ctx['sunset_jd'] ?? 0.0) > sunriseJd
              ? (ctx['sunset_jd'] ?? 0.0) - sunriseJd
              : 0.5) /
          15.0 *
          86400.0,
      'dinamana_seconds': ((ctx['sunset_jd'] ?? 0.0) > sunriseJd
              ? (ctx['sunset_jd'] ?? 0.0) - sunriseJd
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
    if (preferGrowthBeforeScore) {
      int growthDecision = _compareGrowthPreference(
          left, right, vriddhi, kshaya, vriddhiPreference, kshayaPreference);
      if (growthDecision != 0) {
        return growthDecision;
      }
    }

    if (preferFirstKarmakala &&
        left['target_at_karmakala'] &&
        right['target_at_karmakala']) {
      return left['day_offset'].compareTo(right['day_offset']);
    }

    if (left['score'] != right['score']) {
      return right['score'].compareTo(left['score']);
    }

    if (vriddhi) {
      return vriddhiPreference == 'last'
          ? right['day_offset'].compareTo(left['day_offset'])
          : left['day_offset'].compareTo(right['day_offset']);
    }

    if (kshaya) {
      return _compareKshayaPreference(left, right, kshayaPreference);
    }

    if (left['target_at_karmakala'] != right['target_at_karmakala']) {
      return right['target_at_karmakala'] ? 1 : -1;
    }

    if (left['target_at_sunrise'] != right['target_at_sunrise']) {
      return right['target_at_sunrise'] ? 1 : -1;
    }

    return left['day_offset'].compareTo(right['day_offset']);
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

      final leftOverlap = (left['target_window_overlap_seconds'] as num?)
              ?.toDouble() ??
          (left['winning_window_overlap_seconds'] as num?)?.toDouble() ??
          0.0;
      final rightOverlap = (right['target_window_overlap_seconds'] as num?)
              ?.toDouble() ??
          (right['winning_window_overlap_seconds'] as num?)?.toDouble() ??
          0.0;
      if (leftOverlap != rightOverlap) {
        return rightOverlap.compareTo(leftOverlap);
      }

      // Stable fallback: earlier civil day of the host pair.
      return left['day_offset'].compareTo(right['day_offset']);
    }

    if (preference == 'last') {
      return right['day_offset'].compareTo(left['day_offset']);
    }

    return left['day_offset'].compareTo(right['day_offset']);
  }

  int _compareGrowthPreference(
      Map<String, dynamic> left,
      Map<String, dynamic> right,
      bool vriddhi,
      bool kshaya,
      String vriddhiPreference,
      String kshayaPreference) {
    if (vriddhi) {
      return vriddhiPreference == 'last'
          ? right['day_offset'].compareTo(left['day_offset'])
          : left['day_offset'].compareTo(right['day_offset']);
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

    int todayPlusOne = (todayAbs % 30) + 1;
    if (todayPlusOne == targetAbs) {
      double targetEnd = ctxTomorrow['prev_tithi_end_jd'] ??
          ctxTomorrow['tithi_start_jd'] ??
          ctxTomorrow['tithi_end_jd'];
      return {'start_jd': ctxToday['tithi_end_jd'], 'end_jd': targetEnd};
    }
    return null;
  }

  bool _isTargetAtPoint(double jd, Map<String, dynamic> targetInterval) {
    return targetInterval['start_jd'] <= jd && targetInterval['end_jd'] > jd;
  }

  double _karmakalaJd(String type, Map<String, dynamic> ctx) {
    var window = _karmakalaWindowJd(type, ctx);
    return (window['start_jd'] + window['end_jd']) / 2.0;
  }

  Map<String, dynamic> _karmakalaWindowJd(
      String type, Map<String, dynamic> ctx) {
    final normalizedType = _normalizeKarmakalaType(type);
    double sunrise = ctx['sunrise_jd'] ?? 0.0;
    double sunset = ctx['sunset_jd'] ?? 0.0;
    double nextSunrise = ctx['next_sunrise_jd'] ?? 0.0;
    var moonrise =
        ctx['moonrise_jd'] ?? ctx['Moonrise_JD'] ?? ctx['Moonrise'] ?? null;
    double dayDuration = sunset - sunrise;
    double nightDuration = nextSunrise - sunset;
    double dayMuhurta = dayDuration / 15.0;
    double nightMuhurta = nightDuration / 15.0;

    double nightGhati = nightDuration / 30.0;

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
        return {
          'start_jd': sunset - 1.0 * nightGhati,
          'end_jd': sunset + 2.0 * nightGhati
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
          final double mr = (moonrise as num).toDouble();
          return {'start_jd': mr, 'end_jd': mr};
        }
        throw StateError(
            "Moonrise karmakala requested but moonrise_jd is unavailable in festival context.");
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
    double start = math.max(targetInterval['start_jd'], window['start_jd']);
    double end = math.min(targetInterval['end_jd'], window['end_jd']);
    return math.max(0.0, (end - start) * 86400.0);
  }

  double _nakshatraWindowOverlapSeconds(
    Map<String, dynamic> details,
    String requiredNakshatra,
    String karmakalaType,
  ) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    if (ctx.isEmpty) {
      return 0.0;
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
    if (rule['ekadashi_nirnay_table'] == true ||
        rule['require_vaishnava_ekadashi_today'] == true) {
      return _resolveEkadashiNirnayTruthTable(candidates, targetInterval);
    }
    if (rule['purnima_vrat_18_ghadi_rule'] == true) {
      return _resolvePurnimaVratTruthTable(candidates);
    }
    if (rule['pradosh_truth_table'] == true || _isPradoshRule(rule)) {
      return _resolvePradoshTruthTable(candidates);
    }
    if (rule['sankashti_truth_table'] == true || _isSankashtiRule(rule)) {
      return _resolveSankashtiTruthTable(candidates);
    }
    if (rule['vinayaki_chaturthi_truth_table'] == true) {
      return _resolveVinayakiChaturthiTruthTable(candidates);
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
      if (rule[flag] == true ||
          (flag == 'tithi_boundary_rule' && rule[flag] != null)) {
        return true;
      }
    }
    return _isEkadashiNirnayRule(rule) ||
        _isPradoshRule(rule) ||
        _isSankashtiRule(rule);
  }

  bool _isEkadashiNirnayRule(Map<String, dynamic> rule) {
    return (rule['tithi'] as int? ?? 0) == 11 &&
        (rule['ekadashi_nirnay_table'] == true ||
            rule['require_vaishnava_ekadashi_today'] == true);
  }

  bool _isPradoshRule(Map<String, dynamic> rule) {
    return (rule['tithi'] as int? ?? 0) == 13 &&
        _normalizeKarmakalaType((rule['karmakala_type'] ?? '').toString()) ==
            'pradosha' &&
        rule['fasting'] == true;
  }

  bool _isSankashtiRule(Map<String, dynamic> rule) {
    return (rule['tithi'] as int? ?? 0) == 4 &&
        (rule['paksha']?.toString() ?? '') == 'Krishna' &&
        _normalizeKarmakalaType((rule['karmakala_type'] ?? '').toString()) ==
            'moonrise' &&
        (rule['description']?.toString() ?? '')
            .toLowerCase()
            .contains('sankashti');
  }

  bool _isPhuldolotsavaRule(Map<String, dynamic> rule) {
    return (rule['resolver']?.toString() ?? '') == 'phuldolotsava' ||
        (rule['family']?.toString() ?? '') == 'phuldolotsava' ||
        (rule['dual_day_rule']?.toString() ?? '') ==
            'if_purnima_and_pratipada_both_have_sunrise_uttara_phalguni_choose_purnima';
  }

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
        (rule['nakshatra']?.toString() ?? 'Uttara Phalguni');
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
      final details = spec['details'] as Map<String, dynamic>;
      final role = _phuldolotsavaCandidateRole(details, rule);
      if (role == null) {
        continue;
      }

      final hasSunriseNak = _hasSunriseNakshatra(details, requiredNakshatra);
      // Keep the day as a fallback candidate even when nakshatra misses.

      final entry = {
        'date': (spec['date'] as DateTime).toIso8601String().split('T')[0],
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
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e)) ??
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
    if (day1['nakshatra_matches'] == true &&
        day2['nakshatra_matches'] != true) {
      return _markSpecialWinner(day1, 'janmashtami_shuddha_rohini_day1');
    }
    if (day1['nakshatra_matches'] != true &&
        day2['nakshatra_matches'] == true) {
      return _markSpecialWinner(day2, 'janmashtami_shuddha_rohini_day2');
    }
    if (day1['nakshatra_matches'] == true) {
      return _markSpecialWinner(
          day2, 'janmashtami_rohini_both_days_choose_day2');
    }
    if (day1['target_at_karmakala'] == true &&
        day2['target_at_karmakala'] != true) {
      return _markSpecialWinner(day1, 'janmashtami_nishitha_only_day1');
    }
    if (day2['target_during_observance'] == true) {
      return _markSpecialWinner(
        day2,
        day2['target_at_karmakala'] == true
            ? 'janmashtami_nishitha_day2_or_both'
            : 'janmashtami_no_rohini_default_day2',
      );
    }
    return day1['target_during_observance'] == true
        ? _markSpecialWinner(day1, 'janmashtami_no_rohini_fallback_day1')
        : null;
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
    final day1Full = (day1['target_window_coverage_ratio'] as double) >= 0.999;
    final day2Full = (day2['target_window_coverage_ratio'] as double) >= 0.999;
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
    // SJ 4.58 / Bhuj Mandir: sayahna-vyapini + ≥9 muhurtas; else Amavasya-viddha prev day.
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
    final sunsetJd = (day['sunset_jd'] as num?)?.toDouble() ?? 0.0;
    final targetStartJd =
        (targetInterval['start_jd'] as num?)?.toDouble() ?? 0.0;
    final targetEndJd = (targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0;
    final dayMuhurtaSeconds =
        (day['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0;
    final thresholdSeconds =
        govardhanSthulaChandraDarshanaMuhurtas * dayMuhurtaSeconds;
    final postSunriseSeconds =
        math.max(0.0, (targetEndJd - sunriseJd) * 86400.0);

    final sayahnaVyapini =
        sunsetJd > 0.0 && targetStartJd < sunsetJd && targetEndJd > sunsetJd;
    if (!sayahnaVyapini) {
      return {
        'safe': false,
        'reason':
            'govardhan_pratipada_not_sayahna_or_dwitiya_evening_use_amavasya_viddha_prev_day',
      };
    }

    if (thresholdSeconds <= 0.0 || postSunriseSeconds < thresholdSeconds) {
      return {
        'safe': false,
        'reason':
            'govardhan_below_9_muhurta_sthula_chandra_darshana_amavasya_viddha_prev_day',
      };
    }

    return {
      'safe': true,
      'reason':
          'govardhan_pratipada_9_muhurta_sayahna_no_sthula_chandra_darshana_same_day',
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
      final panchamiSpanDay2 = math.max(0.0, endJd - day2Sunrise);
      if (panchamiSpanDay2 >= day2SixGhadiJd) {
        return day2['target_during_observance'] == true
            ? _markSpecialWinner(
                day2, 'nag_panchami_shashthi_viddha_6_ghadi_day2')
            : null;
      }

      final chaturthiSpanDay1 = math.max(0.0, startJd - day1Sunrise);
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
      final panchamiSpanDay1 = math.max(0.0, endJd - day1Sunrise);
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
          math.max(0.0, (endJd - day2Sunrise) * 86400.0);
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
          math.max(0.0, (endJd - day1Sunrise) * 86400.0);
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
            math.max(0.0, (endJd - day2Sunrise) * 86400.0);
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
      final spanDay2Seconds = math.max(0.0, (endJd - day2Sunrise) * 86400.0);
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
      final spanDay1Seconds = math.max(0.0, (endJd - day1Sunrise) * 86400.0);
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
      final spanDay2Seconds = math.max(0.0, (endJd - day2Sunrise) * 86400.0);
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
      final spanDay1Seconds = math.max(0.0, (endJd - day1Sunrise) * 86400.0);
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
          math.max(0.0, (day1Sunset - startJd) * 86400.0);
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
    final double? boundaryJd = switch (boundaryRule) {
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

  /// Gregorian civil date at 00:00 as Julian Day (algorithmic, timezone-agnostic).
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
    return (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        d +
        b -
        1524.5;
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
    if (day1AtSunrise &&
        day2AtSunrise &&
        day1['target_during_observance'] == true) {
      return _markSpecialWinner(day1, 'darsha_amavasya_vriddhi_first_day');
    }

    final day1Overlap =
        (day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
    final day2Overlap =
        (day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0;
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

  Map<String, dynamic>? _resolveEkadashiNirnayTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

    final kalaEngine = KalaNirnayaEngine(0.0, 0.0);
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

  Map<String, dynamic>? _resolveSankashtiTruthTable(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.length < 2) return null;
    final day1 = candidates[0];
    final day2 = candidates[1];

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
    if (day1['target_during_observance'] != true &&
        day2['target_during_observance'] == true) {
      return _markSankashtiWinner(
          day2, 'sankashti_neither_moonrise_vyapini_choose_day2');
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
    final contaminationJd = math.max(0.0, targetStart - sunriseJd);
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
  ) {
    return {
      ...candidate,
      'reason': reason,
      'score': math.max((candidate['score'] as int?) ?? 0, 20000),
    };
  }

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
    return (targetInterval['start_jd'] as double) > pointJd;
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
    final requiredSunSign = rule['sun_sign'];
    if (requiredSunSign is int) {
      final sunSign = details['Sun_Sign_Index'];
      if (sunSign is! num || sunSign.toInt() != requiredSunSign) {
        return 'rejected_by_sun_sign_constraint';
      }
    }

    final requiredSayanaRitu = rule['require_sayana_ritu']?.toString() ?? '';
    if (requiredSayanaRitu.isNotEmpty) {
      final calendar =
          details['Hindu_Calendar'] as Map<String, dynamic>? ?? const {};
      final ritu = switch (calendar['Sayana_Ritu_Key']?.toString() ??
          calendar['Sayana_Ritu']?.toString() ??
          '') {
        'Vasanta (Spring)' => 'Vasanta',
        'Spring' => 'Vasanta',
        'Vasant' => 'Vasanta',
        'Grishma (Summer)' => 'Grishma',
        'Summer' => 'Grishma',
        'Varsha (Monsoon)' => 'Varsha',
        'Monsoon' => 'Varsha',
        'Sharad (Autumn)' => 'Sharad',
        'Autumn' => 'Sharad',
        'Hemanta (Pre-winter)' => 'Hemanta',
        'Pre-winter' => 'Hemanta',
        'Hemant' => 'Hemanta',
        'Shishira (Winter)' => 'Shishira',
        'Winter' => 'Shishira',
        'Shishir' => 'Shishira',
        final value => value,
      };
      if (ritu != requiredSayanaRitu) {
        if (requiredSayanaRitu == 'Vasanta' &&
            ritu == 'Shishira' &&
            _normalizeMonthName(calendar['Month_Purnimanta_En']?.toString() ??
                    calendar['Month_Purnimanta']?.toString() ??
                    '') ==
                'chaitra' &&
            monthRuleMatches(rule, calendar)) {
          return null;
        }
        return 'rejected_by_sayana_ritu_constraint';
      }
    }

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

  String _localizedKarmakala(String karmakalaType) {
    switch (karmakalaType) {
      case 'sunrise':
        return 'sunrise';
      case 'sunset':
        return 'sunset';
      case 'pradosha':
        return 'pradosha';
      case 'nishitha':
        return 'nishitha';
      case 'afternoon':
      case 'aparahna':
        return 'afternoon';
      case 'midday':
      case 'madhyahna':
        return 'noon';
      default:
        return karmakalaType;
    }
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

    bool puchhaOverlap = false;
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
          .map((e) => int.parse(e))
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
    final String type = rules['type']?.toString() ?? 'tithi';

    if (type == 'day_after') {
      return false;
    }

    if (type == 'tithi') {
      final calendar =
          panchangDetails['Hindu_Calendar'] as Map<String, dynamic>? ??
              const {};
      final bool isAdhika = calendar['Is_Adhika'] == true;
      final bool adhikaOnly = rules['adhika_only'] == true;
      final bool allowsAdhika =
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
      final List<int> ruleTithis =
          tithiVal is List ? List<int>.from(tithiVal) : [tithiVal as int];
      final tithiNum = panchangDetails['Tithi']?['index'] as int? ?? 0;

      bool matchedTithi = false;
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

    final int dayOfWeek = date.weekday % 7;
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

      final int nth = rules['nth'] as int;
      final int currentNth = (date.day / 7.0).ceil();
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
    final String amanta = _normalizeMonthName(
        calendar['Month_Amanta_En']?.toString() ??
            calendar['Month_Amanta']?.toString() ??
            '');
    final String dynamicPurnimanta = _getDynamicPurnimantaName(rules, calendar);
    final String purnimanta = _normalizeMonthName(dynamicPurnimanta);

    final String ruleAmanta = rules['month_amanta'] != null
        ? _normalizeMonthName(rules['month_amanta'].toString())
        : '';
    final String rulePurnimanta = rules['month_purnimanta'] != null
        ? _normalizeMonthName(rules['month_purnimanta'].toString())
        : '';

    final String calendarType =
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
    final String basePurnimanta = calendar['Month_Purnimanta_En']?.toString() ??
        calendar['Month_Purnimanta']?.toString() ??
        '';

    final resolvedPaksha = _resolveRulePaksha(rules, calendar, '');
    if (resolvedPaksha != '' && calendar['Amanta_Index'] != null) {
      final pakshaVal = resolvedPaksha;
      final List<String> rulePakshas = pakshaVal is List
          ? List<String>.from(pakshaVal)
          : [pakshaVal.toString()];
      if (rulePakshas.length == 1) {
        final String rulePaksha = rulePakshas[0];
        final int amantaIdx = calendar['Amanta_Index'] as int;
        final int purnimantaIdx =
            (rulePaksha == 'Shukla') ? amantaIdx : (amantaIdx + 1) % 12;

        final List<String> amantaNames = [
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

        String purnimantaDynamic = amantaNames[purnimantaIdx];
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
    final String amanta = _normalizeMonthName(
        calendar['Month_Amanta_En']?.toString() ??
            calendar['Month_Amanta']?.toString() ??
            '');
    final String dynamicPurnimanta = _getDynamicPurnimantaName(rules, calendar);
    final String purnimanta = _normalizeMonthName(dynamicPurnimanta);

    final String calendarType =
        (calendar['Calendar_Type']?.toString() ?? 'amanta').toLowerCase();

    final List<String> excludedAmanta =
        (rules['excluded_months_amanta'] as List? ?? [])
            .map((m) => _normalizeMonthName(m.toString()))
            .toList();
    final List<String> excludedPurnimanta =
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
    for (int i = chandraDarshanaMaxPostAmavasyaEvenings; i >= 0; i--) {
      final d = date.subtract(Duration(days: i));
      final details = d == date ? today : fetchHistoricalSnapshot(d);
      final ctx =
          details['Resolution_Context'] as Map<String, dynamic>? ?? const {};
      if (ctx.isEmpty) continue;

      final absTithi = (ctx['tithi_index_abs'] as num?)?.toInt() ?? 0;
      if (absTithi == 30) {
        final endJd = (ctx['tithi_end_jd'] as num?)?.toDouble() ?? 0.0;
        if (endJd > 0.0 && endJd <= todaySunset + 1e-9) {
          seasons[endJd.toStringAsFixed(5)] = {
            'amavasya_end_jd': endJd,
            'anchor_date': d.toIso8601String().split('T').first,
          };
        }
      }

      if (absTithi == 1) {
        final endJd = (ctx['tithi_start_jd'] as num?)?.toDouble() ?? 0.0;
        final sunriseJd = (ctx['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
        if (endJd > 0.0 && endJd <= todaySunset + 1e-9) {
          final anchor = sunriseJd > 0.0 && endJd < sunriseJd
              ? d.subtract(const Duration(days: 1))
              : d;
          seasons[endJd.toStringAsFixed(5)] = {
            'amavasya_end_jd': endJd,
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
    for (int i = 0; i < chandraDarshanaMaxPostAmavasyaEvenings; i++) {
      final date = anchor.add(Duration(days: i));
      if (date.isAfter(currentDate)) return null;

      final details = fetchHistoricalSnapshot(date);
      final ctx =
          details['Resolution_Context'] as Map<String, dynamic>? ?? const {};
      final sunset = (ctx['sunset_jd'] as num?)?.toDouble() ?? 0.0;
      if (sunset + 1e-9 < (season['amavasya_end_jd'] as num).toDouble()) {
        continue;
      }

      final absTithi = (ctx['tithi_index_abs'] as num?)?.toInt() ?? 0;
      if (!chandraDarshanaSourceAttestedCandidateTithis.contains(absTithi)) {
        continue;
      }

      final candidate = _evaluateChandraDarshanaEvening(date, details);
      if (candidate == null) continue;

      if (candidate['operational_candidate'] == true) {
        return candidate;
      }
    }
    return null;
  }

  Map<String, dynamic>? _evaluateChandraDarshanaEvening(
      DateTime date, Map<String, dynamic> details) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final sunriseJd = (ctx['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final sunsetJd = (ctx['sunset_jd'] as num?)?.toDouble() ?? 0.0;
    final nextSunriseJd = (ctx['next_sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final absTithi = (ctx['tithi_index_abs'] as num?)?.toInt() ?? 0;
    if (!chandraDarshanaSourceAttestedCandidateTithis.contains(absTithi)) {
      return null;
    }

    final moonriseJd =
        _extractJd(details['Moonrise_JD'] ?? details['Moonrise']) ??
            _extractJd(ctx['moonrise_jd']);
    final moonsetJd = _extractJd(details['Moonset_JD'] ?? details['Moonset']) ??
        _extractJd(ctx['moonset_jd']);

    if (sunriseJd <= 0.0 ||
        sunsetJd <= sunriseJd ||
        nextSunriseJd <= sunsetJd) {
      return null;
    }

    final hasWindow = moonriseJd != null &&
        moonsetJd != null &&
        moonriseJd < sunsetJd &&
        sunsetJd < moonsetJd;
    final visibilityWindow =
        hasWindow ? {'start_jd': sunsetJd, 'end_jd': moonsetJd} : null;

    final directedSeparation = _normalizeDegrees(
        (ctx['moon_sun_elongation_at_sunset_degrees'] as num?)?.toDouble() ??
            0.0);
    final waxingHalf = directedSeparation > 0.0 && directedSeparation < 180.0;
    final twelveBhagaProxyPassed = waxingHalf &&
        directedSeparation >= chandraDarshanaSsGrossSeparationDegrees;
    final proxy = _computeChandraDarshanaTithiProxy(details);
    final classification = _classifyChandraDarshanaEvening({
      'has_post_sunset_horizon_window': hasWindow,
      'twelve_bhaga_proxy_passed': twelveBhagaProxyPassed,
      'tithi_proxy_aparahna_3': proxy['aparahna_3'] == true,
      'tithi_proxy_applicable': proxy['applicable'] == true,
    });
    final operationalCandidate = hasWindow && twelveBhagaProxyPassed;

    final nightMuhurtaSeconds = ((nextSunriseJd - sunsetJd) * 86400.0) / 15.0;
    final pradoshaEnd = sunsetJd + (3.0 * nightMuhurtaSeconds) / 86400.0;
    final visibilityDuringPradosha =
        hasWindow && math.min(moonsetJd, pradoshaEnd) > sunsetJd;

    var targetTithi = (ctx['tithi_index_abs'] as num?)?.toInt() ?? 0;
    if (targetTithi != 1 && targetTithi != 2) {
      targetTithi = proxy['applicable'] == true ? 1 : 2;
    }

    final targetInterval =
        _deriveSnapshotTithiInterval(targetTithi, 'Shukla', details, null) ??
            {
              'start_jd':
                  (ctx['tithi_start_jd'] as num?)?.toDouble() ?? sunsetJd,
              'end_jd': (ctx['tithi_end_jd'] as num?)?.toDouble() ?? sunsetJd,
            };

    final moonVisibilitySeconds = visibilityWindow == null
        ? 0.0
        : math.max(
            0.0,
            ((visibilityWindow['end_jd'] as num).toDouble() -
                    (visibilityWindow['start_jd'] as num).toDouble()) *
                86400.0);
    final overlapSeconds = visibilityWindow == null
        ? 0.0
        : _intervalOverlapSeconds(targetInterval, visibilityWindow);
    final targetAtSunrise = _isTargetAtPoint(sunriseJd, targetInterval);
    final targetDaylightOverlapSeconds = sunsetJd > sunriseJd
        ? _intervalOverlapSeconds(
            targetInterval, {'start_jd': sunriseJd, 'end_jd': sunsetJd})
        : 0.0;
    final reason = _chandraDarshanaReasonForClassification(classification);

    return {
      'date': date.toIso8601String().split('T').first,
      'day_offset': 0,
      'required_tithi': targetTithi,
      'target_interval': targetInterval,
      'visibility_window':
          visibilityWindow ?? {'start_jd': sunsetJd, 'end_jd': sunsetJd},
      'target_at_sunrise': targetAtSunrise,
      'target_at_karmakala': overlapSeconds > 0.0,
      'target_window_overlap_seconds': overlapSeconds,
      'target_daylight_overlap_seconds': targetDaylightOverlapSeconds,
      'moon_visibility_seconds': moonVisibilitySeconds,
      'classification': classification,
      'operational_candidate': operationalCandidate,
      'reason': reason,
      'visibility_assessment': {
        'model': 'source_sensitive_monthly_chandra_darshana_first_crescent',
        'operational_candidate': operationalCandidate,
        'geometrically_supported_by_engine_proxy': operationalCandidate,
        'actual_observation': 'UNKNOWN',
        'classification': classification,
        'summary_classification': classification,
        'strict_source_only_result': 'MONTHLY_DATE_TEXTUALLY_UNDETERMINED',
        'strict_source_only_reason_key':
            'no_explicit_monthly_scriptural_date_command_in_seven_sources',
        'date_selection_basis': 'application_definition_first_visible_crescent',
        'date_selection_is_explicit_monthly_scriptural_rule': false,
        'source_attested_tithi_scope': 'SHUKLA_PRATIPADA_DVITIYA_TRANSITION',
        'operational_candidate_scope':
            'SHUKLA_PRATIPADA_AND_SHUKLA_DVITIYA_ONLY',
        'search_beyond_dvitiya': false,
        'astronomical_basis':
            'modern_ecliptic_longitude_proxy_for_surya_siddhanta_12_bhaga_indication',
        'astronomical_computation_basis':
            'directed_moon_minus_sun_ecliptic_longitude_separation_at_local_sunset_checked_against_12_degree_proxy_threshold',
        'application_evaluation_epoch': 'local_sunset',
        'evaluation_epoch_is_explicitly_commanded_by_surya_siddhanta_10_1':
            false,
        'modern_proxy_for_surya_siddhanta_12_bhaga_rule': true,
        'modern_proxy_for_surya_siddhanta_12_bhaga_indication': true,
        'claims_full_surya_siddhanta_chapter_10_recomputation': false,
        'claims_modern_great_circle_elongation': false,
        'tithi_corroboration_basis': 'nibandha_tithi_visibility_indication',
        'tithi_indication_original_context':
            'darsa_anvadhana_and_govardhana_adjudication',
        'tithi_indication_monthly_use': 'application_level_analogy',
        'pradosha_basis': 'satsangijivan_childhood_samskara_analogy_only',
        'pradosha_muhurta_basis': 'dynamic_ratrimana_muhurta',
        'modern_directed_moon_sun_longitude_separation_at_local_sunset_degrees':
            directedSeparation,
        'modern_longitude_separation_normalization':
            'zero_to_360_directed_moon_minus_sun',
        'visibility_proxy_requires_waxing_half': true,
        'visibility_proxy_waxing_half_passed': waxingHalf,
        'surya_siddhanta_oblique_ascensional_interval': null,
        'surya_siddhanta_oblique_ascensional_interval_unit': null,
        'surya_siddhanta_oblique_ascensional_interval_computed': false,
        'proxy_threshold_degrees': chandraDarshanaSsGrossSeparationDegrees,
        'moonset_lag_seconds': moonVisibilitySeconds,
        'moonset_lag_minutes': moonVisibilitySeconds / 60.0,
        'illumination_percent':
            (ctx['moon_illumination_at_sunset_percent'] as num?)?.toDouble() ??
                0.0,
        'horizon': {
          'status': hasWindow
              ? 'POST_SUNSET_HORIZON_WINDOW'
              : 'NO_POST_SUNSET_HORIZON_WINDOW',
          'method': 'rise_set_window_proxy',
          'requires_moonrise_before_sunset': true,
          'requires_moonset_after_sunset': true,
          'note':
              'Rise/set proxy; not an apparent upper-limb altitude and next-set search.',
        },
        'surya_siddhanta_visibility': {
          'status': twelveBhagaProxyPassed
              ? 'TWELVE_BHAGA_PROXY_PASSED'
              : 'TWELVE_BHAGA_PROXY_NOT_PASSED',
          'method': 'modern_directed_ecliptic_longitude_separation_proxy',
          'threshold_degrees': chandraDarshanaSsGrossSeparationDegrees,
          'requires_waxing_half': true,
          'waxing_half_passed': waxingHalf,
          'claims_exact_siddhantic_recomputation': false,
          'claims_modern_great_circle_elongation': false,
        },
        'nibandha_tithi_indication': {
          'status': proxy['aparahna_3'] == true
              ? 'FULL_APARAHNA_INDICATION_PRESENT'
              : 'FULL_APARAHNA_INDICATION_NOT_ESTABLISHED',
          'applicable': proxy['applicable'],
          'original_context': 'darsa_anvadhana_and_govardhana_adjudication',
          'monthly_use': 'application_level_analogy',
        },
        'stronger_six_muhurta_indication': {
          'status': proxy['to_sunset_6'] == true
              ? 'SIX_MUHURTA_INTERVAL_COVERED'
              : 'SIX_MUHURTA_INTERVAL_NOT_COVERED',
          'requires_dvitiya_start_at_or_before_aparahna_start': true,
          'requires_dvitiya_end_at_or_after_sunset': true,
        },
        'pradosha': {
          'status': visibilityDuringPradosha
              ? 'PRADOSHA_OVERLAP_PRESENT'
              : 'NO_PRADOSHA_OVERLAP',
          'basis': 'satsangijivan_childhood_samskara_analogy_only',
          'muhurta_basis': 'dynamic_ratrimana_muhurta',
          'used_as_rejection_rule': false,
        },
        'monthly_observance': {
          'strict_source_only_status': 'MONTHLY_DATE_TEXTUALLY_UNDETERMINED',
          'application_status': operationalCandidate
              ? 'APPLICATION_FIRST_CRESCENT_CANDIDATE'
              : 'NOT_SELECTED_BY_APPLICATION_MODEL',
          'date_selection_basis':
              'application_definition_first_visible_crescent',
          'date_selection_is_explicit_monthly_scriptural_rule': false,
          'source_attested_tithi_scope': 'SHUKLA_PRATIPADA_DVITIYA_TRANSITION',
          'operational_candidate_scope':
              'SHUKLA_PRATIPADA_AND_SHUKLA_DVITIYA_ONLY',
          'search_beyond_dvitiya': false,
        },
        'has_post_sunset_horizon_window': hasWindow,
        'tithi_proxy_applicable': proxy['applicable'],
        'dvitiya_covers_full_aparahna_3_muhurtas': proxy['aparahna_3'],
        'dvitiya_covers_aparahna_through_sunset_6_muhurtas':
            proxy['to_sunset_6'],
        'pratipada_post_sunrise_muhurtas':
            proxy['pratipada_post_sunrise_muhurtas'],
        'dvitiya_start_jd': proxy['dvitiya_start_jd'],
        'dvitiya_end_jd': proxy['dvitiya_end_jd'],
        'visibility_during_pradosha': visibilityDuringPradosha,
        'forbidden_modern_thresholds_applied': false,
        'reason': reason,
        'basis': 'application_definition_first_visible_crescent',
      },
    };
  }

  String _classifyChandraDarshanaEvening(Map<String, bool> flags) {
    if (flags['has_post_sunset_horizon_window'] == true &&
        flags['twelve_bhaga_proxy_passed'] == true &&
        flags['tithi_proxy_applicable'] == true &&
        flags['tithi_proxy_aparahna_3'] == true) {
      return 'APPLICATION_CRESCENT_CANDIDATE_WITH_NIBANDHA_INDICATION';
    }
    if (flags['has_post_sunset_horizon_window'] == true &&
        flags['twelve_bhaga_proxy_passed'] == true) {
      return 'APPLICATION_CRESCENT_CANDIDATE';
    }
    if (flags['tithi_proxy_applicable'] == true &&
        flags['tithi_proxy_aparahna_3'] == true) {
      return 'NIBANDHA_TITHI_INDICATION_ASTRONOMICAL_PROXY_DIVERGENCE';
    }
    if (flags['has_post_sunset_horizon_window'] != true) {
      return 'NO_POST_SUNSET_HORIZON_WINDOW';
    }
    return 'TWELVE_BHAGA_PROXY_NOT_PASSED';
  }

  Map<String, dynamic> _computeChandraDarshanaTithiProxy(
      Map<String, dynamic> details) {
    final ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    final absTithi = (ctx['tithi_index_abs'] as num?)?.toInt() ?? 0;
    final sunriseJd = (ctx['sunrise_jd'] as num?)?.toDouble() ?? 0.0;
    final sunsetJd = (ctx['sunset_jd'] as num?)?.toDouble() ?? 0.0;
    final dayMuhurtaSeconds =
        sunsetJd > sunriseJd ? ((sunsetJd - sunriseJd) * 86400.0) / 15.0 : 0.0;

    Map<String, dynamic> emptyProxy() => {
          'applicable': false,
          'aparahna_3': false,
          'to_sunset_6': false,
          'pratipada_post_sunrise_muhurtas': null,
          'dvitiya_start_jd': null,
          'dvitiya_end_jd': null,
        };

    if (dayMuhurtaSeconds <= 0.0 || absTithi != 1 || jme == null) {
      return emptyProxy();
    }

    final aparahnaStart = sunriseJd + (9.0 * dayMuhurtaSeconds) / 86400.0;
    final aparahnaEnd = sunriseJd + (12.0 * dayMuhurtaSeconds) / 86400.0;
    final pratipadaEnd = (ctx['tithi_end_jd'] as num?)?.toDouble() ?? 0.0;
    if (pratipadaEnd <= 0.0) return emptyProxy();

    final dvitiyaStart = pratipadaEnd;
    final eph = jme!;
    final dvitiyaEnd = TransitEngine.findAngleCrossing(
      dvitiyaStart + 1e-5,
      24.0,
      1,
      (jd) => TransitEngine.getMoonSunAngle(eph, jd),
    );
    if (dvitiyaEnd <= dvitiyaStart) {
      return {
        'applicable': true,
        'aparahna_3': false,
        'to_sunset_6': false,
        'pratipada_post_sunrise_muhurtas': null,
        'dvitiya_start_jd': dvitiyaStart,
        'dvitiya_end_jd': null,
      };
    }

    return {
      'applicable': true,
      'aparahna_3': dvitiyaStart <= aparahnaStart + 1e-9 &&
          dvitiyaEnd >= aparahnaEnd - 1e-9,
      'to_sunset_6':
          dvitiyaStart <= aparahnaStart + 1e-9 && dvitiyaEnd >= sunsetJd - 1e-9,
      'pratipada_post_sunrise_muhurtas':
          math.max(0.0, (pratipadaEnd - sunriseJd) * 86400.0) /
              dayMuhurtaSeconds,
      'dvitiya_start_jd': dvitiyaStart,
      'dvitiya_end_jd': dvitiyaEnd,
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
    final dayOffset = winner['day_offset'] as int;

    return {
      'festival_name': festivalName,
      'required_tithi': winner['required_tithi'],
      'paksha': 'Shukla',
      'karmakala_type': rule['karmakala_type'] ?? 'moonrise',
      'tithi_at_karmakala_today': dayOffset == 0 && overlapSeconds > 0.0,
      'tithi_at_karmakala_tomorrow': dayOffset == 1 && overlapSeconds > 0.0,
      'tithi_coverage_seconds_today': dayOffset == 0 ? overlapSeconds : 0.0,
      'tithi_coverage_seconds_tomorrow': dayOffset == 1 ? overlapSeconds : 0.0,
      'tithi_at_sunrise_today':
          dayOffset == 0 && winner['target_at_sunrise'] == true,
      'tithi_at_sunrise_tomorrow':
          dayOffset == 1 && winner['target_at_sunrise'] == true,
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
            ? math.min(1.0, overlapSeconds / moonVisibilitySeconds)
            : 0.0,
        'target_tithi_daylight_overlap_seconds': daylightOverlapSeconds,
        'moon_visibility_start_jd': visibilityWindow['start_jd'],
        'moon_visibility_end_jd': visibilityWindow['end_jd'],
        'moon_visibility_seconds': moonVisibilitySeconds,
        'visibility_assessment': winner['visibility_assessment'] ?? {},
        'bhadra_decision': {
          'applicable': false,
          'rejected': false,
          'preferred': false,
          'reason': null,
        },
        'rule_rejection_reason': null,
      },
    };
  }

  String _chandraDarshanaReasonForClassification(String classification) {
    switch (classification) {
      case 'APPLICATION_CRESCENT_CANDIDATE_WITH_NIBANDHA_INDICATION':
        return 'chandra_darshana_application_crescent_candidate_with_nibandha_indication';
      case 'APPLICATION_CRESCENT_CANDIDATE':
        return 'chandra_darshana_application_crescent_candidate';
      case 'NIBANDHA_TITHI_INDICATION_ASTRONOMICAL_PROXY_DIVERGENCE':
        return 'chandra_darshana_nibandha_tithi_indication_astronomical_proxy_divergence';
      case 'NO_POST_SUNSET_HORIZON_WINDOW':
        return 'chandra_darshana_no_post_sunset_horizon_window';
      default:
        return 'chandra_darshana_twelve_bhaga_proxy_not_passed';
    }
  }

  double _normalizeDegrees(double degrees) {
    var d = degrees % 360.0;
    if (d < 0.0) d += 360.0;
    return d;
  }

  Map<String, dynamic>? _deriveSnapshotTithiInterval(
      int targetTithi,
      String paksha,
      Map<String, dynamic> details,
      Map<String, dynamic>? nextDetails) {
    int targetAbs = paksha == 'Krishna' ? 15 + targetTithi : targetTithi;
    var ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    if (ctx.isEmpty) return null;

    int currentAbs = (ctx['tithi_index_abs'] as num?)?.toInt() ?? 0;
    if (currentAbs == targetAbs) {
      return {
        'start_jd': ctx['tithi_start_jd'],
        'end_jd': ctx['tithi_end_jd'],
      };
    }

    int nextAbs = (currentAbs % 30) + 1;
    if (nextAbs != targetAbs) return null;

    double startJd = (ctx['tithi_end_jd'] as num?)?.toDouble() ?? 0.0;
    if (startJd <= 0.0) return null;

    var nextCtx =
        nextDetails?['Resolution_Context'] as Map<String, dynamic>? ?? {};
    double endJd = (nextCtx.isNotEmpty &&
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
    final ctxToday = today['Resolution_Context'] as Map<String, dynamic>? ?? {};
    if (ctxToday['sankranti_rashi'] == rule['rashi']) {
      return {
        'festival_name': festivalName,
        'observance_date': date.toIso8601String().split('T')[0],
        'type': 'solar_sankranti'
      };
    }
    return null;
  }

  Map<String, dynamic>? _resolveRakshaBandhanTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> targetInterval,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];
    final nextSunriseJd = ((day2['sunrise_jd'] as num?)?.toDouble() ?? 0.0);
    final dayMuhurtaSeconds =
        ((day2['day_muhurta_seconds'] as num?)?.toDouble() ?? 0.0);
    final thresholdSeconds =
        rakshaBandhanUdayaPurnimaThresholdMuhurtas * dayMuhurtaSeconds;
    final targetEndJd = ((targetInterval['end_jd'] as num?)?.toDouble() ?? 0.0);
    final postSunrisePurnimaSeconds =
        _isTargetAtPoint(nextSunriseJd, targetInterval)
            ? math.max(0.0, (targetEndJd - nextSunriseJd) * 86400.0)
            : 0.0;
    final useUdayaPurnima =
        thresholdSeconds > 0.0 && postSunrisePurnimaSeconds >= thresholdSeconds;
    final Map<String, dynamic> winner = useUdayaPurnima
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
      'dinamana_seconds':
          ((day2['dinamana_seconds'] as num?)?.toDouble() ?? 0.0),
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
    List<Map<String, dynamic>> intervals = [];
    for (var tithi in requiredTithis) {
      int targetAbs = paksha == 'Krishna' && tithi <= 15 ? 15 + tithi : tithi;
      var interval = _deriveTargetInterval(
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
    int leftScore = left['score'] ?? 0;
    int rightScore = right['score'] ?? 0;
    if (leftScore != rightScore) {
      return rightScore - leftScore; // higher score wins
    }
    int leftTithi = left['required_tithi'] ?? 0;
    int rightTithi = right['required_tithi'] ?? 0;
    if (leftTithi != rightTithi) {
      if (preferHigherTithi) {
        return rightTithi - leftTithi;
      }
      return leftTithi - rightTithi; // lower tithi wins
    }
    int leftOffset = left['winner']['day_offset'] ?? 0;
    int rightOffset = right['winner']['day_offset'] ?? 0;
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
