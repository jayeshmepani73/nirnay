import 'dart:math' as math;

class FestivalRuleEngine {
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

  Map<String, dynamic>? resolveMajorFestival(
    String festivalName,
    Map<String, dynamic> rule,
    DateTime date,
    Map<String, dynamic> today,
    Map<String, dynamic> tomorrow,
  ) {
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
          festivalName, rule, date, today, tomorrow);
    }

    if (rule['nakshatra_only'] == true) {
      return _resolveNakshatraFestival(
          festivalName, rule, date, today, tomorrow);
    }

    _assertValidFestivalRule(festivalName, rule);
    if (!_isExecutableResolverProfile(rule)) {
      return null;
    }

    String currentPaksha = today['Tithi']?['paksha']?.toString() ?? 'Shukla';
    var rulePaksha = _resolveRulePaksha(
        rule,
        today['Hindu_Calendar'] as Map<String, dynamic>? ?? {},
        currentPaksha);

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

    int requiredTithi = configuredTithi > 0 ? configuredTithi : requiredTithis[0];
    int todayAbs = ctxToday['tithi_index_abs'] ?? 0;
    int tomorrowAbs = ctxTomorrow['tithi_index_abs'] ?? 0;

    var targetIntervals = _deriveTargetIntervals(
        requiredTithis, paksha, todayAbs, tomorrowAbs, ctxToday, ctxTomorrow);
    if (targetIntervals.isEmpty) return null;

    String karmakalaType = _normalizeKarmakalaType(rule['karmakala_type'] ?? 'sunrise');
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
      bool vriddhiLocal = tithiAtSunriseTodayLocal && tithiAtSunriseTomorrowLocal;
      bool kshayaLocal = !tithiAtSunriseTodayLocal && !tithiAtSunriseTomorrowLocal;

      List<Map<String, dynamic>> candidates = [
        _buildCandidate(date, today, targetInterval, karmakalaType, 0, rule),
        _buildCandidate(date.add(const Duration(days: 1)), tomorrow,
            targetInterval, karmakalaType, 1, rule),
      ];

      final specialWinner = _resolveSpecialFestivalCandidate(
          rule, candidates, today, targetInterval);
      final exclusiveTruthTable = _usesExclusiveTruthTable(rule);
      if (specialWinner == null && exclusiveTruthTable) {
        continue;
      }
      final bool forceEkadashiKshayaNextDay = kshayaLocal && kshayaPreference == 'last';

      Map<String, dynamic>? winner;

      if (specialWinner != null) {
        winner = specialWinner;
      } else if (forceEkadashiKshayaNextDay) {
        winner = Map<String, dynamic>.from(candidates[1]);
        winner['reason'] = 'kshaya_next_day';
        winner['score'] = (winner['score'] as int > 1100) ? winner['score'] : 1100;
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

      if (bestResolution == null || _compareResolvedFestivalOutcome(resolution, bestResolution) < 0) {
        bestResolution = resolution;
      }
    }

    if (bestResolution == null) {
      return null;
    }

    Map<String, dynamic> winner = bestResolution['winner'] as Map<String, dynamic>;
    var candidates = bestResolution['candidates'] as List<Map<String, dynamic>>;
    var targetInterval = bestResolution['target_interval'] as Map<String, dynamic>;
    requiredTithi = bestResolution['required_tithi'] as int;
    tithiAtSunriseToday = bestResolution['tithi_at_sunrise_today'] as bool;
    tithiAtSunriseTomorrow = bestResolution['tithi_at_sunrise_tomorrow'] as bool;
    vriddhi = bestResolution['vriddhi'] as bool;
    kshaya = bestResolution['kshaya'] as bool;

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
      'decision': {
        'strict_karmakala': strictKarmakala,
        'winning_reason': winner['reason'],
        'winning_score': winner['score'],
        'vriddhi_preference': vriddhiPreference,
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

  Map<String, dynamic> _buildCandidate(
      DateTime date,
      Map<String, dynamic> details,
      Map<String, dynamic> targetInterval,
      String karmakalaType,
      int dayOffset,
      Map<String, dynamic> rule) {
    var ctxTemp = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    var ctx = Map<String, dynamic>.from(ctxTemp);
    var moonriseJd = details['moonrise_jd'] ?? details['Moonrise_JD'] ?? details['Moonrise'] ?? ctx['moonrise_jd'] ?? ctx['Moonrise_JD'] ?? ctx['Moonrise'] ?? null;
    if (moonriseJd != null) {
      ctx['moonrise_jd'] = moonriseJd;
    }
    double karmakalaJd = _karmakalaJd(karmakalaType, ctx);
    var karmakalaWindow = _karmakalaWindowJd(karmakalaType, ctx);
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
        : _isTargetAtPoint(karmakalaJd, targetInterval);

    bool targetAtKarmakala = targetAtKarmakalaPoint ||
        (targetWindowOverlapSeconds > 0.0 &&
            rule['require_sunrise_vyapini'] != true);
    bool targetDuringObservance = targetInterval['start_jd'] < nextSunriseJd &&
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

    if (left['score'] != right['score']) {
      return right['score'].compareTo(left['score']);
    }

    if (preferFirstKarmakala &&
        left['target_at_karmakala'] &&
        right['target_at_karmakala']) {
      return left['day_offset'].compareTo(right['day_offset']);
    }

    if (vriddhi) {
      return vriddhiPreference == 'last'
          ? right['day_offset'].compareTo(left['day_offset'])
          : left['day_offset'].compareTo(right['day_offset']);
    }

    if (kshaya) {
      return kshayaPreference == 'last'
          ? right['day_offset'].compareTo(left['day_offset'])
          : left['day_offset'].compareTo(right['day_offset']);
    }

    if (left['target_at_karmakala'] != right['target_at_karmakala']) {
      return right['target_at_karmakala'] ? 1 : -1;
    }

    if (left['target_at_sunrise'] != right['target_at_sunrise']) {
      return right['target_at_sunrise'] ? 1 : -1;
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
      return kshayaPreference == 'last'
          ? right['day_offset'].compareTo(left['day_offset'])
          : left['day_offset'].compareTo(right['day_offset']);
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
    var moonrise = ctx['moonrise_jd'] ?? ctx['Moonrise_JD'] ?? ctx['Moonrise'] ?? null;
    double dayDuration = sunset - sunrise;
    double nightDuration = nextSunrise - sunset;
    double dayMuhurta = dayDuration / 15.0;
    double nightMuhurta = nightDuration / 15.0;

    double fixedGhati = 1.0 / 60.0;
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
        throw StateError("Moonrise karmakala requested but moonrise_jd is unavailable in festival context.");
      case 'pradosha':
        return {'start_jd': sunset, 'end_jd': sunset + (6.0 * fixedGhati)};
      default:
        throw StateError("Unknown karmakala_type '$normalizedType' in festival resolver.");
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
    Map<String, dynamic> rule,
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> today,
    Map<String, dynamic> targetInterval,
  ) {
    if (rule['holika_lunar_eclipse_exception'] == true) {
      return _resolveHolikaLunarEclipseException(candidates, today);
    }
    if (rule['janmashtami_truth_table'] == true) {
      return _resolveJanmashtamiTruthTable(candidates, today, targetInterval);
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
    if (rule['panchami_viddha_allowed'] == true) {
      return _resolveSkandaSashtiTruthTable(candidates);
    }
    if (rule['ashtami_viddha_rejection'] == true) {
      return _resolveRamNavamiTruthTable(candidates, today, targetInterval);
    }
    if (rule['raksha_bandhan_truth_table'] == true) {
      return _resolveRakshaBandhanTruthTable(candidates, targetInterval);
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
      'vijayadashami_truth_table',
      'govatsa_truth_table',
      'mahashivaratri_truth_table',
      'diwali_truth_table',
      'panchami_viddha_allowed',
      'ashtami_viddha_rejection',
      'raksha_bandhan_truth_table',
      'trayodashi_viddha_rejection',
      'previous_tithi_viddha_rejection',
    ]) {
      if (rule[flag] == true) {
        return true;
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

    if (kshayaPreference == 'first') {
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

  Map<String, dynamic>? _resolveRamNavamiTruthTable(
    List<Map<String, dynamic>> candidates,
    Map<String, dynamic> today,
    Map<String, dynamic> targetInterval,
  ) {
    final day1 = candidates[0];
    final day2 = candidates[1];

    final day1Vyapti =
        ((day1['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
            0.0;
    final day2Vyapti =
        ((day2['target_window_overlap_seconds'] as num?)?.toDouble() ?? 0.0) >
            0.0;

    if (day1Vyapti && day2Vyapti) {
      if (_previousTithiActiveAtPoint(today, targetInterval, 'sunrise')) {
        return _markSpecialWinner(
            day2, 'ram_navami_vriddhi_ashtami_viddha_reject_day1');
      }
      return _markSpecialWinner(day1, 'ram_navami_vriddhi_choose_day1');
    }

    if (!day1Vyapti && !day2Vyapti) {
      return _markSpecialWinner(day1, 'ram_navami_kshaya_choose_combined_day');
    }

    return day1Vyapti
        ? _markSpecialWinner(day1, 'ram_navami_shuddha_day1')
        : _markSpecialWinner(day2, 'ram_navami_shuddha_day2');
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
    return nakshatraNumbers[name];
  }

  String _normalizeMonthName(String monthName) {
    return monthName
        .replaceAll(' (Intercalary)', '')
        .replaceAll(' (Decayed)', '')
        .replaceAll(' (Adhika)', '')
        .trim()
        .toLowerCase();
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
      final paksha =
          panchangDetails['Tithi']?['paksha']?.toString() ?? 'Shukla';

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

    if ((rules['month_amanta'] != null || rules['month_purnimanta'] != null) &&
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

    if (calendarType == 'purnimanta') {
      if (rulePurnimanta.isNotEmpty) {
        return rulePurnimanta == purnimanta;
      }
      if (ruleAmanta.isNotEmpty) {
        return ruleAmanta == amanta;
      }
      return true;
    }

    if (ruleAmanta.isNotEmpty) {
      return ruleAmanta == amanta;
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
      Map<String, dynamic> tomorrow) {
    var todayCandidate =
        _buildChandraDarshanaCandidate(date, today, tomorrow, 0, rule);
    if (todayCandidate != null) {
      return _buildChandraDarshanaResult(festivalName, rule, todayCandidate);
    }

    var tomorrowCandidate = _buildChandraDarshanaCandidate(
        date.add(const Duration(days: 1)), tomorrow, null, 1, rule);
    if (tomorrowCandidate != null) {
      return _buildChandraDarshanaResult(festivalName, rule, tomorrowCandidate);
    }

    return null;
  }

  Map<String, dynamic>? _buildChandraDarshanaCandidate(
      DateTime date,
      Map<String, dynamic> details,
      Map<String, dynamic>? nextDetails,
      int dayOffset,
      Map<String, dynamic> rule) {
    var visibilityWindow = _chandraDarshanaVisibilityWindow(details);
    if (visibilityWindow == null) return null;

    double moonVisibilitySeconds = math.max(
        0.0,
        ((visibilityWindow['end_jd'] as double) -
                (visibilityWindow['start_jd'] as double)) *
            86400.0);
    var visibilityAssessment =
        _assessChandraDarshanaVisibility(details, moonVisibilitySeconds, rule);
    if (visibilityAssessment['visible'] != true) return null;

    for (int targetTithi in [1, 2]) {
      var targetInterval = _deriveSnapshotTithiInterval(
          targetTithi, 'Shukla', details, nextDetails);
      if (targetInterval == null) continue;

      double overlapSeconds =
          _intervalOverlapSeconds(targetInterval, visibilityWindow);
      var ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
      double sunriseJd = ctx['sunrise_jd'] ?? 0.0;
      double sunsetJd = ctx['sunset_jd'] ?? 0.0;
      bool targetAtSunrise =
          sunriseJd > 0.0 && _isTargetAtPoint(sunriseJd, targetInterval);
      double targetDaylightOverlapSeconds =
          (sunriseJd > 0.0 && sunsetJd > sunriseJd)
              ? _intervalOverlapSeconds(
                  targetInterval, {'start_jd': sunriseJd, 'end_jd': sunsetJd})
              : 0.0;

      if (overlapSeconds <= 0.0 && targetDaylightOverlapSeconds <= 0.0) {
        continue;
      }

      return {
        'date': date.toIso8601String().split('T')[0],
        'day_offset': dayOffset,
        'required_tithi': targetTithi,
        'target_interval': targetInterval,
        'visibility_window': visibilityWindow,
        'target_at_sunrise': targetAtSunrise,
        'target_at_karmakala': overlapSeconds > 0.0,
        'target_window_overlap_seconds': overlapSeconds,
        'target_daylight_overlap_seconds': targetDaylightOverlapSeconds,
        'moon_visibility_seconds': moonVisibilitySeconds,
        'visibility_assessment': visibilityAssessment,
        'reason': targetTithi == 1
            ? 'chandra_darshana_pratipada_visible_after_sunset'
            : 'chandra_darshana_dwitiya_visible_after_sunset',
      };
    }
    return null;
  }

  Map<String, dynamic> _buildChandraDarshanaResult(String festivalName,
      Map<String, dynamic> rule, Map<String, dynamic> winner) {
    return {
      'festival_name': festivalName,
      'observance_date': winner['date'],
      'required_tithi': winner['required_tithi'],
      'decision': winner,
    };
  }

  Map<String, dynamic>? _chandraDarshanaVisibilityWindow(
      Map<String, dynamic> details) {
    var ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    double sunsetJd = ctx['sunset_jd'] ?? 0.0;
    double nextSunriseJd = ctx['next_sunrise_jd'] ?? 0.0;

    double? moonsetJd;
    if (details['Moonset_JD'] != null) {
      moonsetJd = (details['Moonset_JD'] as num).toDouble();
    } else if (details['moonset_jd'] != null) {
      moonsetJd = (details['moonset_jd'] as num).toDouble();
    }

    if (sunsetJd <= 0.0 ||
        nextSunriseJd <= sunsetJd ||
        moonsetJd == null ||
        moonsetJd <= sunsetJd) {
      return null;
    }

    double endJd = math.min(moonsetJd, nextSunriseJd);
    if (endJd <= sunsetJd) {
      return null;
    }

    return {
      'start_jd': sunsetJd,
      'end_jd': endJd,
    };
  }

  Map<String, dynamic> _assessChandraDarshanaVisibility(
      Map<String, dynamic> details,
      double moonVisibilitySeconds,
      Map<String, dynamic> rule) {
    var ctx = details['Resolution_Context'] as Map<String, dynamic>? ?? {};
    double elongation =
        (ctx['moon_sun_elongation_at_sunset_degrees'] as num?)?.toDouble() ??
            0.0;
    double illuminationPercent =
        (ctx['moon_illumination_at_sunset_percent'] as num?)?.toDouble() ?? 0.0;
    double lagMinutes = moonVisibilitySeconds / 60.0;

    double minLagMinutes =
        (rule['chandra_darshana_visibility_min_lag_minutes'] as num?)
                ?.toDouble() ??
            38.0;
    double minElongationDegrees =
        (rule['chandra_darshana_visibility_min_elongation_degrees'] as num?)
                ?.toDouble() ??
            9.0;
    double hardElongationFloorDegrees =
        (rule['chandra_darshana_visibility_hard_elongation_floor_degrees']
                    as num?)
                ?.toDouble() ??
            7.0;
    double minIlluminationPercent =
        (rule['chandra_darshana_visibility_min_illumination_percent'] as num?)
                ?.toDouble() ??
            0.8;

    bool passesHardElongationFloor = elongation >= hardElongationFloorDegrees;
    bool passesLag = lagMinutes >= minLagMinutes;
    bool passesElongation = elongation >= minElongationDegrees;
    bool passesIllumination = illuminationPercent >= minIlluminationPercent;
    bool visible = passesHardElongationFloor &&
        passesLag &&
        (passesElongation || passesIllumination);

    return {
      'model': 'simplified_modern_crescent_visibility',
      'visible': visible,
      'lag_minutes': lagMinutes,
      'elongation_degrees': elongation,
      'illumination_percent': illuminationPercent,
      'min_lag_minutes': minLagMinutes,
      'min_elongation_degrees': minElongationDegrees,
      'passes_hard_elongation_floor': passesHardElongationFloor,
      'passes_lag': passesLag,
      'passes_elongation': passesElongation,
      'passes_illumination': passesIllumination,
    };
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
    final thresholdSeconds = 3.0 * dayMuhurtaSeconds;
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
      'minimum_post_sunrise_purnima_muhurtas': 3.0,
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

  int _compareResolvedFestivalOutcome(Map<String, dynamic> left, Map<String, dynamic> right) {
    int leftScore = left['score'] ?? 0;
    int rightScore = right['score'] ?? 0;
    if (leftScore != rightScore) {
      return rightScore - leftScore; // higher score wins
    }
    int leftTithi = left['required_tithi'] ?? 0;
    int rightTithi = right['required_tithi'] ?? 0;
    if (leftTithi != rightTithi) {
      return leftTithi - rightTithi; // lower tithi wins
    }
    int leftOffset = left['winner']['day_offset'] ?? 0;
    int rightOffset = right['winner']['day_offset'] ?? 0;
    return leftOffset - rightOffset; // earlier day_offset wins
  }

  void _assertValidFestivalRule(String name, Map<String, dynamic> rule) {
    final kala = _normalizeKarmakalaType(rule['karmakala_type']?.toString() ?? 'sunrise');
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
      'vijaya_kaal',
    ];
    if (!supported.contains(kala)) {
      throw ArgumentError("Unknown karmakala_type '$kala' for $name");
    }
    for (final field in ['vriddhi_preference', 'kshaya_preference']) {
      if (rule.containsKey(field) && !['first', 'last'].contains(rule[field])) {
        throw ArgumentError("Invalid $field for $name");
      }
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
