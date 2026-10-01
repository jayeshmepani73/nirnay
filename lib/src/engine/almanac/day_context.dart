import 'dart:math' as math;

/// Sunrise-versus-now limbs, moon phase, day measures, nakshatra lord,
/// Kunda, Mahadiksha, tithi observance, and non-Ekadashi parana families.
///
/// Numeric rules follow `PanchangService` and `PanchangaEngine` in panchang-core.
class DayContextEngine {
  static const nakshatraLords = [
    'Ketu',
    'Venus',
    'Sun',
    'Moon',
    'Mars',
    'Rahu',
    'Jupiter',
    'Saturn',
    'Mercury',
    'Ketu',
    'Venus',
    'Sun',
    'Moon',
    'Mars',
    'Rahu',
    'Jupiter',
    'Saturn',
    'Mercury',
    'Ketu',
    'Venus',
    'Sun',
    'Moon',
    'Mars',
    'Rahu',
    'Jupiter',
    'Saturn',
    'Mercury',
  ];

  static const _signNames = [
    'Mesha',
    'Vrishabha',
    'Mithuna',
    'Karka',
    'Simha',
    'Kanya',
    'Tula',
    'Vrischika',
    'Dhanu',
    'Makara',
    'Kumbha',
    'Meena',
  ];

  static const _tithiNames = [
    'Pratipada',
    'Dwitiya',
    'Tritiya',
    'Chaturthi',
    'Panchami',
    'Shashthi',
    'Saptami',
    'Ashtami',
    'Navami',
    'Dashami',
    'Ekadashi',
    'Dwadashi',
    'Trayodashi',
    'Chaturdashi',
    'Purnima',
  ];

  static String nakshatraLord(int zeroBasedIndex) =>
      nakshatraLords[zeroBasedIndex % 27];

  static double fractionRemaining(double sunLon, double moonLon) {
    final angle = _norm(moonLon - sunLon);
    return 1.0 - ((angle % 12.0) / 12.0);
  }

  static Map<String, dynamic> moonPhase(double sunLon, double moonLon) {
    const synodic = 29.530588861;
    final phaseAngle = _norm(moonLon - sunLon);
    final illumination = (1.0 - math.cos(phaseAngle * math.pi / 180.0)) / 2.0;
    var key = 'new_moon';
    var visibility = 'invisible_except_eclipse';
    var band = '0%';
    if (phaseAngle >= 22.5 && phaseAngle < 67.5) {
      key = 'waxing_crescent';
      visibility = 'late_morning_to_post_dusk';
      band = '1%-49%';
    } else if (phaseAngle >= 67.5 && phaseAngle < 112.5) {
      key = 'first_quarter';
      visibility = 'afternoon_and_early_night';
      band = '50%';
    } else if (phaseAngle >= 112.5 && phaseAngle < 157.5) {
      key = 'waxing_gibbous';
      visibility = 'late_afternoon_and_most_of_night';
      band = '51%-99%';
    } else if (phaseAngle >= 157.5 && phaseAngle < 202.5) {
      key = 'full_moon';
      visibility = 'sunset_to_sunrise';
      band = '100%';
    } else if (phaseAngle >= 202.5 && phaseAngle < 247.5) {
      key = 'waning_gibbous';
      visibility = 'most_of_night_and_early_morning';
      band = '99%-51%';
    } else if (phaseAngle >= 247.5 && phaseAngle < 292.5) {
      key = 'last_quarter';
      visibility = 'late_night_and_morning';
      band = '50%';
    } else if (phaseAngle >= 292.5 && phaseAngle < 337.5) {
      key = 'waning_crescent';
      visibility = 'pre_dawn_to_early_afternoon';
      band = '49%-1%';
    }
    return {
      'key': key,
      'name': _phaseName(key),
      'visibility_key': visibility,
      'visibility': _visibilityName(visibility),
      'illumination_band': band,
      'illumination_fraction': illumination,
      'illumination_percent': illumination * 100.0,
      'phase_angle_degrees': phaseAngle,
      'synodic_age_days': (phaseAngle / 360.0) * synodic,
    };
  }

  /// Ghati:pala:vipala from sunrise to [moment]. 1 ghati = 24 min, 1 pala = 24 s.
  /// Elapsed time from sunrise in ghati, pala, and vipala.
  /// 1 ghati = 24 minutes, 1 pala = 24 seconds, 1 vipala = 0.4 seconds.
  static Map<String, int> ishtkaalParts(DateTime sunrise, DateTime moment) {
    var anchor = sunrise;
    if (moment.isBefore(sunrise)) {
      anchor = sunrise.subtract(const Duration(days: 1));
    }
    final sec = moment.difference(anchor).inMilliseconds.abs() / 1000.0;
    final gh = sec ~/ 1440;
    final pala = (sec % 1440) ~/ 24;
    final vipala = ((sec % 1440) % 24) / 0.4;
    return {
      'ghati': gh,
      'pala': pala,
      'vipala': vipala.floor(),
    };
  }

  static String ishtkaal(DateTime sunrise, DateTime moment) {
    final parts = ishtkaalParts(sunrise, moment);
    return '${parts['ghati'].toString().padLeft(2, '0')}:'
        '${parts['pala'].toString().padLeft(2, '0')}:'
        '${parts['vipala'].toString().padLeft(2, '0')}';
  }

  static Map<String, dynamic> durationPayload(double seconds) {
    final minutes = seconds / 60.0;
    final ghati = (minutes / 24.0).floor();
    final remaining = minutes - (ghati * 24.0);
    final pala = remaining * (60.0 / 24.0);
    return {
      'seconds': seconds,
      'minutes': minutes,
      'hours': seconds / 3600.0,
      'ghati': ghati,
      'pala': pala,
      'display':
          '${(seconds / 3600).floor()}h ${((seconds % 3600) / 60).floor()}m · $ghati ghati ${pala.toStringAsFixed(1)} pala',
    };
  }

  static Map<String, dynamic> dayNightMeasures({
    required DateTime sunrise,
    required DateTime sunset,
    required DateTime nextSunrise,
  }) {
    final day = sunset.difference(sunrise).inMicroseconds / 1000000.0;
    final night = nextSunrise.difference(sunset).inMicroseconds / 1000000.0;
    return {
      'dinamana': durationPayload(day),
      'ratrimana': durationPayload(night),
    };
  }

  /// (ascendant longitude × 81) mod 360, then nakshatra of that point.
  static Map<String, dynamic> kundaLagna(double ascLon) {
    var kunda = (ascLon * 81.0) % 360.0;
    if (kunda < 0) kunda += 360.0;
    final index = (kunda / (360.0 / 27.0)).floor() % 27;
    final start = index * (360.0 / 27.0);
    final pada = (((kunda - start) / (360.0 / 108.0)).floor() % 4) + 1;
    return {
      'kunda_longitude': kunda,
      'nakshatra_index': index + 1,
      'nakshatra': _nakshatraName(index),
      'pada': pada,
      'lord': nakshatraLord(index),
      'formula': '(Asc * 81) % 360',
    };
  }

  static Map<String, dynamic> mahadiksha({
    required bool adhikaMasa,
    required bool varshaRitu,
    required bool guruAsta,
    required bool shukraAsta,
    required bool eclipseException,
  }) {
    const prohibitions = [
      'guru_asta',
      'shukra_asta',
      'adhika_masa',
      'varsha_ritu',
    ];
    final context = {
      'guru_asta': guruAsta,
      'shukra_asta': shukraAsta,
      'adhika_masa': adhikaMasa,
      'varsha_ritu': varshaRitu,
      'eclipse_exception_for_eclipse_related_diksha': eclipseException,
    };
    var blocking = [
      for (final key in prohibitions)
        if (context[key] ?? false) key,
    ];
    if (eclipseException) {
      blocking = blocking
          .where((key) => key != 'guru_asta' && key != 'shukra_asta')
          .toList();
    }
    const labels = {
      'guru_asta': 'Jupiter combust',
      'shukra_asta': 'Venus combust',
      'adhika_masa': 'Adhika Masa',
      'varsha_ritu': 'Varsha Ritu',
      'eclipse_exception_for_eclipse_related_diksha':
          'Eclipse-related diksha exception',
    };
    return {
      'type': 'ritual_guidance',
      'calendar_event': false,
      'guidance_key': 'mahadiksha',
      'guidance_name': 'Mahadiksha',
      'eligible': blocking.isEmpty,
      'blocking_conditions': blocking,
      'blocking_condition_names': [
        for (final key in blocking) labels[key] ?? key,
      ],
      'prohibitions': [
        for (final key in prohibitions)
          {
            'key': key,
            'name': labels[key] ?? key,
            'active': blocking.contains(key),
          },
      ],
      'exceptions': [
        {
          'key': 'eclipse_exception_for_eclipse_related_diksha',
          'name': labels['eclipse_exception_for_eclipse_related_diksha'],
          'applied': eclipseException,
        },
      ],
      'exception_applied': eclipseException,
      'context': context,
      'notes': [
        'Initiation guidance. It is not a festival or vrat date.',
        'Guru Asta and Shukra Asta use the classical combustion orbs (Jupiter 11°, Venus 10°). An eclipse-related diksha drops those two blockers.',
      ],
    };
  }

  static bool combust(double sunLon, double bodyLon, double orb) {
    var delta = (bodyLon - sunLon).abs() % 360.0;
    if (delta > 180) delta = 360 - delta;
    return delta <= orb;
  }

  /// Structural sunrise tithi state from `KalaNirnayaEngine.determineViddhaTithi`.
  static Map<String, dynamic> tithiObservance({
    required int tithiNumber,
    required double tithiStartJd,
    required double tithiEndJd,
    required double sunriseJd,
    required double nextSunriseJd,
    required double prevTithiEndJd,
  }) {
    final atToday = tithiStartJd <= sunriseJd && tithiEndJd > sunriseJd;
    final atTomorrow =
        tithiStartJd <= nextSunriseJd && tithiEndJd > nextSunriseJd;
    final pierced = prevTithiEndJd > sunriseJd;
    String status;
    double observanceJd;
    if (atToday && !pierced) {
      status = 'Shuddha';
      observanceJd = sunriseJd;
    } else if (atToday) {
      status = 'Viddha';
      observanceJd = atTomorrow ? nextSunriseJd : sunriseJd;
    } else if (atTomorrow) {
      status = 'Shuddha';
      observanceJd = nextSunriseJd;
    } else {
      status = 'Kshaya';
      observanceJd = nextSunriseJd;
    }
    final phase = ((tithiNumber - 1) % 15) + 1;
    final phaseName = phase == 15 ? 'Purnima/Amavasya' : _tithiNames[phase - 1];
    return {
      'tithi_number': tithiNumber,
      'tithi_name': _tithiNames[(tithiNumber - 1) % 15],
      'status': status,
      'status_label': status,
      'analysis_scope': 'structural_sunrise_tithi_state',
      'phase_tithi_number': phase,
      'phase_tithi_name': phaseName,
      'tithi_at_sunrise_today': atToday,
      'tithi_at_sunrise_tomorrow': atTomorrow,
      'previous_tithi_pierces_today_sunrise': pierced,
      'is_tithi_vriddhi': atToday && atTomorrow,
      'is_tithi_kshaya': !atToday && !atTomorrow,
      'observance_day_jd': observanceJd,
      'tithi_start_jd': tithiStartJd,
      'tithi_end_jd': tithiEndJd,
      'previous_tithi_end_jd': prevTithiEndJd,
    };
  }

  /// Sankashti, Pradosh, Masik Shivaratri, and Skanda Sashti parana.
  /// Ekadashi parana stays on the existing Ekadashi payload.
  static Map<String, dynamic>? vrataParana({
    required int tithiNumber,
    required String paksha,
    required double tithiStartJd,
    required double tithiEndJd,
    required double sunriseJd,
    required double sunsetJd,
    required double nextSunriseJd,
    double? moonriseJd,
    double? pradoshaStartJd,
    double? pradoshaEndJd,
    double? nishitaStartJd,
    double? nishitaEndJd,
  }) {
    final phase = ((tithiNumber - 1) % 15) + 1;
    if (phase == 4 && paksha == 'Krishna') {
      if (moonriseJd == null ||
          tithiStartJd > moonriseJd ||
          tithiEndJd <= moonriseJd) {
        return null;
      }
      return {
        'family_key': 'sankashti_chaturthi',
        'family_name': 'Sankashti Chaturthi',
        'parana_basis': 'moonrise',
        'parana_basis_label': 'Break the fast after moonrise',
        'parana_after_jd': moonriseJd,
      };
    }
    if (phase == 13 && pradoshaStartJd != null && pradoshaEndJd != null) {
      final overlapStart = math.max(tithiStartJd, pradoshaStartJd);
      final overlapEnd = math.min(tithiEndJd, pradoshaEndJd);
      if (overlapEnd <= overlapStart) return null;
      return {
        'family_key': 'pradosha_vrata',
        'family_name': 'Pradosh Vrat',
        'parana_basis': 'pradosha_end',
        'parana_basis_label': 'Break the fast after the Pradosha puja',
        'parana_after_jd': overlapEnd,
        'observance_window': {
          'start_jd': overlapStart,
          'end_jd': overlapEnd,
        },
      };
    }
    if (phase == 14 &&
        paksha == 'Krishna' &&
        nishitaStartJd != null &&
        nishitaEndJd != null) {
      final overlapStart = math.max(tithiStartJd, nishitaStartJd);
      final overlapEnd = math.min(tithiEndJd, nishitaEndJd);
      if (overlapEnd <= overlapStart) return null;
      return {
        'family_key': 'masik_shivaratri',
        'family_name': 'Masik Shivaratri',
        'parana_basis': 'next_sunrise_before_tithi_end',
        'parana_basis_label':
            'Break the fast after the next sunrise, before the tithi ends',
        'parana_after_jd': nextSunriseJd,
        'parana_window_end_jd': tithiEndJd > nextSunriseJd ? tithiEndJd : null,
      };
    }
    if (phase == 6 && paksha == 'Shukla') {
      final atSunrise = tithiStartJd <= sunriseJd && tithiEndJd > sunriseJd;
      final beginsBeforeSunset =
          tithiStartJd > sunriseJd && tithiStartJd < sunsetJd;
      if (!atSunrise && !beginsBeforeSunset) return null;
      return {
        'family_key': 'skanda_shashthi',
        'family_name': 'Skanda Sashti',
        'parana_basis': 'sunset_after_shashthi_observance',
        'parana_basis_label': 'Break the fast after sunset puja',
        'parana_after_jd': sunsetJd,
      };
    }
    return null;
  }

  static String _nakshatraName(int index) {
    const names = [
      'Ashwini',
      'Bharani',
      'Krittika',
      'Rohini',
      'Mrigashirsha',
      'Ardra',
      'Punarvasu',
      'Pushya',
      'Ashlesha',
      'Magha',
      'Purva Phalguni',
      'Uttara Phalguni',
      'Hasta',
      'Chitra',
      'Swati',
      'Vishakha',
      'Anuradha',
      'Jyeshtha',
      'Mula',
      'Purva Ashadha',
      'Uttara Ashadha',
      'Shravana',
      'Dhanishtha',
      'Shatabhisha',
      'Purva Bhadrapada',
      'Uttara Bhadrapada',
      'Revati',
    ];
    return names[index % 27];
  }

  static String _phaseName(String key) => switch (key) {
        'new_moon' => 'New Moon',
        'waxing_crescent' => 'Waxing Crescent',
        'first_quarter' => 'First Quarter',
        'waxing_gibbous' => 'Waxing Gibbous',
        'full_moon' => 'Full Moon',
        'waning_gibbous' => 'Waning Gibbous',
        'last_quarter' => 'Last Quarter',
        'waning_crescent' => 'Waning Crescent',
        _ => key,
      };

  static String _visibilityName(String key) => switch (key) {
        'invisible_except_eclipse' => 'Invisible except during an eclipse',
        'late_morning_to_post_dusk' => 'Late morning through after dusk',
        'afternoon_and_early_night' => 'Afternoon and early night',
        'late_afternoon_and_most_of_night' =>
          'Late afternoon and most of the night',
        'sunset_to_sunrise' => 'Sunset to sunrise',
        'most_of_night_and_early_morning' =>
          'Most of the night and early morning',
        'late_night_and_morning' => 'Late night and morning',
        'pre_dawn_to_early_afternoon' => 'Before dawn through early afternoon',
        _ => key,
      };

  static double _norm(double value) {
    var angle = value % 360.0;
    if (angle < 0) angle += 360.0;
    return angle;
  }

  static String signName(int index) => _signNames[index % 12];
}
