import 'dart:math' as math;

import 'package:nirnay_flutter/src/core/math.dart';

/// Combinational special yogas from `SpecialYogaCalculator.php`.
///
/// Longitude callbacks are sidereal degrees. Wall-clock strings use a fixed
/// UTC offset (default Asia/Kolkata, +05:30), not an IANA zone.
class SpecialYogaEngine {
  SpecialYogaEngine({
    required this.moonLongitude,
    required this.sunLongitude,
    this.utcOffset = const Duration(hours: 5, minutes: 30),
  });

  final double Function(double jd) moonLongitude;
  final double Function(double jd) sunLongitude;
  final Duration utcOffset;

  static const List<List<int>> _sarvarthaSiddhiRules = [
    [3, 7, 11, 12, 20, 25],
    [3, 4, 7, 16, 21],
    [0, 2, 8, 12, 25],
    [2, 3, 4, 12, 16, 24, 25],
    [6, 7, 16, 26],
    [0, 6, 16, 21, 26],
    [3, 14, 21],
  ];

  static const List<List<int>> _amritSiddhiRules = [
    [12],
    [4],
    [0],
    [16],
    [7],
    [26],
    [3],
  ];

  static const List<int> _dwiPushkaraNakshatras = [4, 13, 22];
  static const List<int> _triPushkaraNakshatras = [2, 6, 11, 15, 20, 24];
  static const List<int> _pushkaraTithis = [2, 7, 12];
  static const List<int> _pushkaraWeekdays = [0, 2, 6];
  static const List<int> _raviYogaDistances = [4, 6, 9, 10, 13, 20];
  static const List<int> _aadalCounts = [2, 7, 9, 14, 16, 21, 23, 28];
  static const List<int> _vidaalCounts = [3, 6, 10, 13, 17, 20, 24, 27];
  static const List<int> _gandaMulaNakshatras = [0, 8, 9, 17, 18, 26];

  static const Map<int, List<int>> _jwalamukhiRules = {
    1: [18],
    5: [1],
    8: [2],
    9: [3],
    10: [8],
  };

  /// 27-nakshatra indexes with Abhijit inserted as 27 between 20 and 21.
  static const List<int> _abhijitOrder = [
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    19,
    20,
    27,
    21,
    22,
    23,
    24,
    25,
    26,
  ];

  static const List<String> _anandadiYogaNames = [
    'Ananda',
    'Kaladanda',
    'Dhumra',
    'Dhata/Prajapati',
    'Saumya',
    'Dhvanksha',
    'Dhvaja',
    'Srivatsa',
    'Vajra',
    'Mudgara',
    'Chhatra',
    'Mitra',
    'Manasa',
    'Padma',
    'Lumbaka',
    'Utpata',
    'Mrityu',
    'Kana',
    'Siddhi',
    'Shubha',
    'Amrita',
    'Mushala',
    'Gada',
    'Matanga',
    'Rakshasa',
    'Chara',
    'Sthira',
    'Vardhamana',
  ];

  static const List<String> _anandadiYogaEffects = [
    'Siddhi',
    'Mrityu',
    'Asukha',
    'Saubhagya',
    'Bahu Sukha',
    'Dhanakshaya',
    'Saubhagya',
    'Saukhyasampatti',
    'Loss / Kshaya',
    'Lakshmikshaya',
    'Rajasanmana',
    'Pushti',
    'Saubhagya',
    'Dhanagama',
    'Dhanakshaya',
    'Prananasha',
    'Mrityu',
    'Klesha',
    'Karyasiddhi',
    'Kalyana',
    'Rajasanmana',
    'Dhanakshaya',
    'Bhaya',
    'Kulavriddhi',
    'Mahakashta',
    'Karyasiddhi',
    'Griharambha',
    'Vivaha',
  ];

  static const List<int> _anandadiWeekdayStart28Index = [
    0,
    4,
    8,
    12,
    16,
    20,
    24,
  ];

  static const List<List<String>> _amritadiYogaTable = [
    ['Siddha', 'Siddha', 'Siddha', 'Marana', 'Amrita', 'Amrita', 'Siddha'],
    [
      'Prabalarishta',
      'Siddha',
      'Siddha',
      'Siddha',
      'Siddha',
      'Siddha',
      'Siddha'
    ],
    ['Siddha', 'Marana', 'Siddha', 'Amrita', 'Marana', 'Siddha', 'Siddha'],
    ['Siddha', 'Amrita', 'Amrita', 'Siddha', 'Marana', 'Marana', 'Amrita'],
    ['Siddha', 'Siddha', 'Siddha', 'Siddha', 'Marana', 'Siddha', 'Siddha'],
    ['Siddha', 'Siddha', 'Marana', 'Siddha', 'Marana', 'Siddha', 'Siddha'],
    ['Siddha', 'Amrita', 'Siddha', 'Siddha', 'Amrita', 'Siddha', 'Siddha'],
    ['Siddha', 'Siddha', 'Siddha', 'Siddha', 'Siddha', 'Marana', 'Siddha'],
    ['Siddha', 'Siddha', 'Siddha', 'Siddha', 'Siddha', 'Marana', 'Marana'],
    ['Marana', 'Marana', 'Siddha', 'Siddha', 'Amrita', 'Marana', 'Amrita'],
    ['Siddha', 'Siddha', 'Siddha', 'Amrita', 'Siddha', 'Siddha', 'Siddha'],
    ['Amrita', 'Siddha', 'Amrita', 'Amrita', 'Marana', 'Siddha', 'Marana'],
    ['Siddha', 'Siddha', 'Siddha', 'Marana', 'Siddha', 'Amrita', 'Marana'],
    [
      'Siddha',
      'Prabalarishta',
      'Siddha',
      'Siddha',
      'Siddha',
      'Siddha',
      'Marana'
    ],
    ['Siddha', 'Amrita', 'Siddha', 'Siddha', 'Amrita', 'Siddha', 'Siddha'],
    ['Marana', 'Marana', 'Marana', 'Siddha', 'Amrita', 'Siddha', 'Siddha'],
    ['Marana', 'Siddha', 'Siddha', 'Amrita', 'Siddha', 'Siddha', 'Siddha'],
    [
      'Marana',
      'Siddha',
      'Marana',
      'Siddha',
      'Prabalarishta',
      'Marana',
      'Siddha'
    ],
    ['Amrita', 'Siddha', 'Amrita', 'Marana', 'Siddha', 'Amrita', 'Siddha'],
    [
      'Siddha',
      'Marana',
      'Siddha',
      'Amrita',
      'Siddha',
      'Prabalarishta',
      'Siddha'
    ],
    [
      'Amrita',
      'Marana',
      'Prabalarishta',
      'Amrita',
      'Siddha',
      'Siddha',
      'Siddha'
    ],
    ['Amrita', 'Amrita', 'Siddha', 'Siddha', 'Siddha', 'Marana', 'Siddha'],
    [
      'Marana',
      'Siddha',
      'Siddha',
      'Prabalarishta',
      'Siddha',
      'Siddha',
      'Siddha'
    ],
    ['Siddha', 'Siddha', 'Marana', 'Siddha', 'Marana', 'Siddha', 'Amrita'],
    ['Siddha', 'Siddha', 'Marana', 'Amrita', 'Siddha', 'Siddha', 'Marana'],
    ['Amrita', 'Siddha', 'Amrita', 'Siddha', 'Siddha', 'Siddha', 'Siddha'],
    [
      'Amrita',
      'Siddha',
      'Siddha',
      'Marana',
      'Siddha',
      'Siddha',
      'Prabalarishta'
    ],
  ];

  static const List<String> _nakshatraNames = [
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

  static const List<String> _tithiNames = [
    '',
    'First Lunar Day of Bright Half',
    'Second Lunar Day of Bright Half',
    'Third Lunar Day of Bright Half',
    'Fourth Lunar Day of Bright Half',
    'Fifth Lunar Day of Bright Half',
    'Sixth Lunar Day of Bright Half',
    'Seventh Lunar Day of Bright Half',
    'Eighth Lunar Day of Bright Half',
    'Ninth Lunar Day of Bright Half',
    'Tenth Lunar Day of Bright Half',
    'Eleventh Lunar Day of Bright Half',
    'Twelfth Lunar Day of Bright Half',
    'Thirteenth Lunar Day of Bright Half',
    'Fourteenth Lunar Day of Bright Half',
    'Full Moon',
    'First Lunar Day of Dark Half',
    'Second Lunar Day of Dark Half',
    'Third Lunar Day of Dark Half',
    'Fourth Lunar Day of Dark Half',
    'Fifth Lunar Day of Dark Half',
    'Sixth Lunar Day of Dark Half',
    'Seventh Lunar Day of Dark Half',
    'Eighth Lunar Day of Dark Half',
    'Ninth Lunar Day of Dark Half',
    'Tenth Lunar Day of Dark Half',
    'Eleventh Lunar Day of Dark Half',
    'Twelfth Lunar Day of Dark Half',
    'Thirteenth Lunar Day of Dark Half',
    'Fourteenth Lunar Day of Dark Half',
    'New Moon',
  ];

  static const List<String> _varaNames = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const List<String> _rasiNames = [
    'Aries',
    'Taurus',
    'Gemini',
    'Cancer',
    'Leo',
    'Virgo',
    'Libra',
    'Scorpio',
    'Sagittarius',
    'Capricorn',
    'Aquarius',
    'Pisces',
  ];

  /// IntervalTracker::nakshatra28Boundaries, copied verbatim.
  static const List<double> _nakshatra28Boundaries = [
    0.0,
    13.333333333333334,
    26.666666666666668,
    40.0,
    53.333333333333336,
    66.66666666666667,
    80.0,
    93.33333333333334,
    106.66666666666667,
    120.0,
    133.33333333333334,
    146.66666666666669,
    160.0,
    173.33333333333334,
    186.66666666666669,
    200.0,
    213.33333333333334,
    226.66666666666669,
    240.0,
    253.33333333333334,
    266.6666666666667,
    276.6666666666667,
    280.8888888888889,
    293.33333333333337,
    306.6666666666667,
    320.0,
    333.33333333333337,
    346.6666666666667,
    360.0,
  ];

  // Hasta = 12, Magha = 9. Amavasya cannot put the Moon in Magha while the Sun is in Hasta.
  static const Map<String, _GajachchhayaVariant> _gajachchhayaVariants = {
    'trayodashi_hasta_magha': _GajachchhayaVariant(
      ruleSystem: 'krishna_trayodashi_sun_hasta_moon_magha',
      description: 'Krishna Trayodashi with Sun in Hasta and Moon in Magha',
      requiresBhadrapadaPitruPaksha: false,
      tithiPhases: [13],
      requireKrishnaPaksha: true,
      moonNakshatraIndex: 9,
    ),
    'amavasya_hasta_hasta': _GajachchhayaVariant(
      ruleSystem: 'krishna_amavasya_sun_hasta_moon_hasta',
      description: 'Krishna Amavasya with Sun and Moon in Hasta',
      requiresBhadrapadaPitruPaksha: false,
      tithiPhases: [15],
      requireKrishnaPaksha: true,
      moonNakshatraIndex: 12,
    ),
    'pitru_paksha_bhadrapada_krishna_trayodashi': _GajachchhayaVariant(
      ruleSystem: 'bhadrapada_krishna_trayodashi_sun_hasta_moon_magha',
      description:
          'Bhadrapada Krishna Trayodashi / Pitru Paksha with Sun in Hasta and Moon in Magha',
      requiresBhadrapadaPitruPaksha: true,
      tithiPhases: [13],
      requireKrishnaPaksha: true,
      moonNakshatraIndex: 9,
    ),
  };

  Map<String, dynamic> calculateSpecialYogas({
    required double jdStart,
    required double jdEnd,
    required int tithiNumber,
    required int weekdayIndex,
    String? date,
  }) {
    final varaName = _varaName(weekdayIndex);
    final tithiName = _tithiName(tithiNumber);
    final nakshatraIntervals = _collectNakshatraIntervals(jdStart, jdEnd);
    final tithiIntervals = _collectTithiIntervals(jdStart, jdEnd);
    final sunNakshatraIntervals = _collectSunNakshatraIntervals(jdStart, jdEnd);
    final weekdayRules =
        weekdayIndex >= 0 && weekdayIndex < _sarvarthaSiddhiRules.length
            ? _sarvarthaSiddhiRules[weekdayIndex]
            : const <int>[];
    final amritRules =
        weekdayIndex >= 0 && weekdayIndex < _amritSiddhiRules.length
            ? _amritSiddhiRules[weekdayIndex]
            : const <int>[];

    final payload = <String, dynamic>{
      'sarvartha_siddhi': _buildYogaNode(
        'Sarvartha Siddhi Yoga',
        'weekday_nakshatra',
        _filterNakshatraWindows(nakshatraIntervals, weekdayRules),
      ),
      'amrit_siddhi': _buildYogaNode(
        'Amrit Siddhi Yoga',
        'weekday_nakshatra',
        _filterNakshatraWindows(nakshatraIntervals, amritRules),
      ),
      'ravi_pushya': _buildYogaNode(
        'Ravi Pushya Yoga',
        'weekday_nakshatra',
        weekdayIndex == 0
            ? _filterNakshatraWindows(nakshatraIntervals, const [7])
            : <Map<String, dynamic>>[],
      ),
      'guru_pushya': _buildYogaNode(
        'Guru Pushya Yoga',
        'weekday_nakshatra',
        weekdayIndex == 4
            ? _filterNakshatraWindows(nakshatraIntervals, const [7])
            : <Map<String, dynamic>>[],
      ),
      'dwipushkar': _buildYogaNode(
        'Dwipushkar Yoga',
        'weekday_tithi_nakshatra',
        _matchPushkaraWindows(
          tithiIntervals,
          nakshatraIntervals,
          weekdayIndex,
          _pushkaraTithis,
          _dwiPushkaraNakshatras,
        ),
      ),
      'tripushkar': _buildYogaNode(
        'Tripushkar Yoga',
        'weekday_tithi_nakshatra',
        _matchPushkaraWindows(
          tithiIntervals,
          nakshatraIntervals,
          weekdayIndex,
          _pushkaraTithis,
          _triPushkaraNakshatras,
        ),
      ),
      'ganda_mula': _buildYogaNode(
        'Ganda Mula',
        'nakshatra',
        _filterNakshatraWindows(nakshatraIntervals, _gandaMulaNakshatras),
      ),
      'vinchhudo': _buildYogaNode(
        'Vinchhudo',
        'moon_sign',
        _collectMoonSignWindows(jdStart, jdEnd, 7),
      ),
      'ravi_yoga': _buildYogaNode(
        'Ravi Yoga',
        'sun_moon_nakshatra_distance',
        _matchRaviYogaWindows(nakshatraIntervals, sunNakshatraIntervals),
      ),
      'aadal': _buildYogaNode(
        'Aadal Yoga',
        'sun_moon_nakshatra_count_with_abhijit',
        _matchAadalVidaalWindows(
          nakshatraIntervals,
          sunNakshatraIntervals,
          _aadalCounts,
          'Aadal',
        ),
      ),
      'vidaal': _buildYogaNode(
        'Vidaal Yoga',
        'sun_moon_nakshatra_count_with_abhijit',
        _matchAadalVidaalWindows(
          nakshatraIntervals,
          sunNakshatraIntervals,
          _vidaalCounts,
          'Vidaal',
        ),
      ),
      'jwalamukhi': _buildYogaNode(
        'Jwalamukhi Yoga',
        'tithi_nakshatra',
        _matchJwalamukhiWindows(tithiIntervals, nakshatraIntervals),
      ),
    };

    final activeKeys = <String>[];
    for (final entry in payload.entries) {
      final node = entry.value;
      if (node is Map && node['is_present'] == true) {
        activeKeys.add(entry.key);
      }
    }

    payload['summary'] = {
      'active_yoga_keys': activeKeys,
      'sunrise_tithi': tithiName,
      'weekday': varaName,
      'date': date ?? _formatDate(jdStart),
    };
    return payload;
  }

  Map<String, dynamic> calculateAnandadiYoga({
    required double jdStart,
    required double jdEnd,
    required int weekdayIndex,
    double? currentJd,
  }) {
    final varaName = _varaName(weekdayIndex);
    final startIndex =
        weekdayIndex >= 0 && weekdayIndex < _anandadiWeekdayStart28Index.length
            ? _anandadiWeekdayStart28Index[weekdayIndex]
            : 0;
    final windows = <Map<String, dynamic>>[];

    for (final interval in _collectNakshatra28Intervals(jdStart, jdEnd)) {
      final orderIndex = interval['order_index'] as int;
      final yogaIndex = (orderIndex - startIndex + 28) % 28;
      final name = _anandadiYogaNames[yogaIndex];
      final effect = _anandadiYogaEffects[yogaIndex];
      final startJd = interval['start_jd'] as double;
      final endJd = interval['end_jd'] as double;
      windows.add({
        'index': yogaIndex + 1,
        'name': name,
        'name_key': name,
        'effect': effect,
        'effect_key': effect,
        'nakshatra': interval['name'],
        'nakshatra_order_index': orderIndex,
        'start_jd': startJd,
        'end_jd': endJd,
        'start': _formatDateTime(startJd),
        'end': _formatDateTime(endJd),
      });
    }

    return {
      'rule_system': 'sripati_jyotisha_ratnamala_28_nakshatra',
      'is_complete_system': true,
      'system_size': 28,
      'weekday': varaName,
      'weekday_index': weekdayIndex,
      'weekday_start_nakshatra': _nakshatra28Name(startIndex),
      'current': _activeWindow(windows, currentJd),
      'window_count': windows.length,
      'windows': windows,
    };
  }

  Map<String, dynamic> calculateAmritadiYoga({
    required double jdStart,
    required double jdEnd,
    required int weekdayIndex,
    double? currentJd,
  }) {
    final varaName = _varaName(weekdayIndex);
    final windows = <Map<String, dynamic>>[];

    for (final interval in _collectNakshatraIntervals(jdStart, jdEnd)) {
      final nakshatraIndex = interval['index'] as int;
      final classification = nakshatraIndex >= 0 &&
              nakshatraIndex < _amritadiYogaTable.length &&
              weekdayIndex >= 0 &&
              weekdayIndex < _amritadiYogaTable[nakshatraIndex].length
          ? _amritadiYogaTable[nakshatraIndex][weekdayIndex]
          : 'Siddha';
      final startJd = interval['start_jd'] as double;
      final endJd = interval['end_jd'] as double;
      windows.add({
        'classification': classification,
        'classification_key': classification,
        'is_auspicious':
            classification == 'Amrita' || classification == 'Siddha',
        'nakshatra': interval['name'],
        'nakshatra_index': nakshatraIndex,
        'weekday': varaName,
        'start_jd': startJd,
        'end_jd': endJd,
        'start': _formatDateTime(startJd),
        'end': _formatDateTime(endJd),
      });
    }

    return {
      'rule_system': 'amritadi_yoga_27_nakshatra_7_weekday',
      'is_complete_system': true,
      'system_size': 189,
      'weekday': varaName,
      'weekday_index': weekdayIndex,
      'current': _activeWindow(windows, currentJd),
      'window_count': windows.length,
      'windows': windows,
      'classifications': ['Amrita', 'Siddha', 'Marana', 'Prabalarishta'],
    };
  }

  Map<String, dynamic> calculateMaitreyaYoga({
    required double jdStart,
    required double jdEnd,
    required int weekdayIndex,
    List<Map<String, dynamic>> lagnaTable = const [],
  }) {
    final varaName = _varaName(weekdayIndex);
    final rules = _maitreyaRules();
    if (weekdayIndex != 2) {
      return {
        'rule_system': 'weekday_nakshatra_lagna_debt_repayment',
        'is_complete_system': true,
        'is_present': false,
        'window_count': 0,
        'windows': <Map<String, dynamic>>[],
        'rules': rules,
      };
    }

    final windows = <Map<String, dynamic>>[];
    final nakshatraIntervals = _collectNakshatraIntervals(jdStart, jdEnd);
    for (final rule in rules) {
      for (final nakshatraInterval in nakshatraIntervals) {
        if (nakshatraInterval['index'] != rule['nakshatra_index']) {
          continue;
        }
        for (final lagnaWindow in lagnaTable) {
          if (!_strictIntEquals(
            lagnaWindow['sign_index'],
            rule['lagna_sign_index'] as int,
          )) {
            continue;
          }
          final startJd = math.max(
            _asDouble(nakshatraInterval['start_jd']),
            _asDouble(lagnaWindow['start_jd']),
          );
          final endJd = math.min(
            _asDouble(nakshatraInterval['end_jd']),
            _asDouble(lagnaWindow['end_jd']),
          );
          if (startJd >= endJd) {
            continue;
          }
          windows.add({
            'combination': rule['combination'],
            'weekday': varaName,
            'nakshatra': nakshatraInterval['name'],
            'lagna': _rasiNames[rule['lagna_sign_index'] as int],
            'start_jd': startJd,
            'end_jd': endJd,
            'start': _formatDateTime(startJd),
            'end': _formatDateTime(endJd),
          });
        }
      }
    }

    return {
      'rule_system': 'weekday_nakshatra_lagna_debt_repayment',
      'is_complete_system': true,
      'is_present': windows.isNotEmpty,
      'window_count': windows.length,
      'windows': windows,
      'rules': rules,
    };
  }

  Map<String, dynamic> calculateGajachchhayaYoga({
    required double jdStart,
    required double jdEnd,
    Map<String, dynamic> hinduMonth = const {},
  }) {
    final tithiIntervals = _collectTithiIntervals(jdStart, jdEnd);
    final moonNakshatraIntervals = _collectNakshatraIntervals(jdStart, jdEnd);
    final sunNakshatraIntervals = _collectSunNakshatraIntervals(jdStart, jdEnd);
    final monthContext = {
      'amanta': _phpString(
        hinduMonth['Month_Amanta_En'],
        hinduMonth['Month_Amanta'],
      ),
      'purnimanta': _phpString(
        hinduMonth['Month_Purnimanta_En'],
        hinduMonth['Month_Purnimanta'],
      ),
    };

    final variantPayload = <String, Map<String, dynamic>>{};
    for (final entry in _gajachchhayaVariants.entries) {
      final variant = entry.value;
      final monthQualified = !variant.requiresBhadrapadaPitruPaksha ||
          monthContext['amanta'] == 'Bhadrapada' ||
          monthContext['purnimanta'] == 'Bhadrapada';
      final windows = monthQualified
          ? _matchGajachchhayaWindows(
              tithiIntervals,
              moonNakshatraIntervals,
              sunNakshatraIntervals,
              variant.tithiPhases,
              variant.requireKrishnaPaksha,
              variant.moonNakshatraIndex,
            )
          : <Map<String, dynamic>>[];
      variantPayload[entry.key] = {
        'rule_system': variant.ruleSystem,
        'description': variant.description,
        'requires_bhadrapada_pitru_paksha':
            variant.requiresBhadrapadaPitruPaksha,
        'month_qualified': monthQualified,
        'is_present': windows.isNotEmpty,
        'window_count': windows.length,
        'windows': windows,
      };
    }

    return {
      'is_complete_known_variant_set': true,
      'variant_count': variantPayload.length,
      'month_context': monthContext,
      'is_present': _anyVariantPresent(variantPayload),
      'variants': variantPayload,
    };
  }

  List<Map<String, dynamic>> _maitreyaRules() => [
        {
          'weekday_index': 2,
          'nakshatra_index': 0,
          'lagna_sign_index': 0,
          'combination':
              '${_varaNames[2]} + ${_nakshatraNames[0]} + ${_rasiNames[0]} Lagna',
        },
        {
          'weekday_index': 2,
          'nakshatra_index': 16,
          'lagna_sign_index': 7,
          'combination':
              '${_varaNames[2]} + ${_nakshatraNames[16]} + ${_rasiNames[7]} Lagna',
        },
      ];

  // Mirrors IntervalTracker::collectTithiIntervals.
  List<Map<String, dynamic>> _collectTithiIntervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, dynamic>>[];
    var cursor = jdStart;
    for (var guard = 0; guard < 4 && cursor < jdEnd; guard++) {
      final interval = _tithiIntervalAt(cursor + 0.000001);
      final index = interval['index'] as int;
      intervals.add({
        'index': index,
        'phase_index': ((index - 1) % 15) + 1,
        'name': _tithiName(index),
        'start_jd': interval['start_jd'],
        'end_jd': interval['end_jd'],
      });
      cursor = (interval['end_jd'] as double) + 0.000001;
    }
    return intervals;
  }

  // Mirrors IntervalTracker::getTithiIntervalAtJd.
  Map<String, dynamic> _tithiIntervalAt(double jd) {
    final angle = _elongation(jd);
    final tithiIndex = (angle / 12.0).floor() + 1;
    final startAngle = ((tithiIndex - 1) % 30) * 12.0;
    final endAngle = (tithiIndex % 30) * 12.0;
    return {
      'index': tithiIndex,
      'start_jd': _findAngleCrossing(jd, startAngle, -1, _elongation),
      'end_jd': _findAngleCrossing(jd, endAngle, 1, _elongation),
    };
  }

  // Mirrors IntervalTracker::collectNakshatraIntervals.
  List<Map<String, dynamic>> _collectNakshatraIntervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, dynamic>>[];
    var cursor = jdStart;
    for (var guard = 0; guard < 4 && cursor < jdEnd; guard++) {
      final moonLon = _moon(cursor + 0.000001);
      final nakshatraIndex = (moonLon / (360.0 / 27.0)).floor() % 27;
      final startAngle = nakshatraIndex * (360.0 / 27.0);
      final targetAngle = (nakshatraIndex + 1) * (360.0 / 27.0);
      final startJd = _findAngleCrossing(cursor, startAngle, -1, _moon);
      final endJd = _findAngleCrossing(cursor, targetAngle, 1, _moon);
      intervals.add({
        'index': nakshatraIndex,
        'name': _nakshatraNames[nakshatraIndex],
        'start_jd': startJd,
        'end_jd': endJd,
      });
      if (endJd <= cursor) {
        cursor += 0.1;
      } else {
        cursor = endJd + 0.000001;
      }
    }
    return intervals;
  }

  // Mirrors IntervalTracker::collectNakshatra28Intervals.
  List<Map<String, dynamic>> _collectNakshatra28Intervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, dynamic>>[];
    var cursor = jdStart;
    for (var guard = 0; guard < 5 && cursor < jdEnd; guard++) {
      final moonLon = _moon(cursor + 0.000001);
      final orderIndex = _nakshatra28IndexFromLongitude(moonLon);
      final targetAngle = _nextNakshatra28BoundaryAfter(moonLon);
      final endJd = _findAngleCrossing(cursor, targetAngle, 1, _moon);
      final segmentEnd = math.min(endJd, jdEnd);
      if (segmentEnd <= cursor) {
        break;
      }
      intervals.add({
        'order_index': orderIndex,
        'name': _nakshatra28Name(orderIndex),
        'start_jd': cursor,
        'end_jd': segmentEnd,
      });
      cursor = segmentEnd + 0.000001;
    }
    return intervals;
  }

  // Mirrors IntervalTracker::collectSunNakshatraIntervals.
  List<Map<String, dynamic>> _collectSunNakshatraIntervals(
    double jdStart,
    double jdEnd,
  ) {
    final intervals = <Map<String, dynamic>>[];
    var cursor = jdStart;
    for (var guard = 0; guard < 2 && cursor < jdEnd; guard++) {
      final sunLon = _sun(cursor + 0.000001);
      final nakshatraIndex = (sunLon / (360.0 / 27.0)).floor() % 27;
      final targetAngle = (nakshatraIndex + 1) * (360.0 / 27.0);
      final endJd = _findAngleCrossing(cursor, targetAngle, 1, _sun);
      final segmentEnd = math.min(endJd, jdEnd);
      intervals.add({
        'index': nakshatraIndex,
        'name': _nakshatraNames[nakshatraIndex],
        'start_jd': cursor,
        'end_jd': segmentEnd,
      });
      cursor = segmentEnd + 0.000001;
    }
    return intervals;
  }

  // Mirrors IntervalTracker::collectMoonSignWindows.
  List<Map<String, dynamic>> _collectMoonSignWindows(
    double jdStart,
    double jdEnd,
    int targetSignIndex,
  ) {
    final windows = <Map<String, dynamic>>[];
    var cursor = jdStart;
    for (var guard = 0; guard < 3 && cursor < jdEnd; guard++) {
      final moonLon = _moon(cursor + 0.000001);
      final signIndex = AstroMath.getSign(moonLon);
      final targetAngle = ((signIndex + 1) % 12) * 30.0;
      final endJd = _findAngleCrossing(cursor, targetAngle, 1, _moon);
      final segmentEnd = math.min(endJd, jdEnd);
      if (signIndex == targetSignIndex && segmentEnd > cursor) {
        windows.add({
          'start_jd': cursor,
          'end_jd': segmentEnd,
          'start': _formatDateTime(cursor),
          'end': _formatDateTime(segmentEnd),
          'moon_sign': _rasiNames[signIndex],
        });
      }
      cursor = segmentEnd + 0.000001;
    }
    return windows;
  }

  // Mirrors IntervalTracker::nakshatra28IndexFromLongitude.
  int _nakshatra28IndexFromLongitude(double longitude) {
    final normalized = AstroMath.normalize(longitude);
    for (var i = 0; i < 28; i++) {
      final start = _nakshatra28Boundaries[i];
      final end = _nakshatra28Boundaries[i + 1];
      if (normalized >= start && normalized < end) {
        return i;
      }
    }
    return 27;
  }

  // Mirrors IntervalTracker::nextNakshatra28BoundaryAfter.
  double _nextNakshatra28BoundaryAfter(double longitude) {
    final normalized = AstroMath.normalize(longitude);
    for (final boundary in _nakshatra28Boundaries) {
      if (boundary > normalized + 1e-9) {
        return boundary;
      }
    }
    return 360;
  }

  // Mirrors TransitEngine::findAngleCrossing.
  double _findAngleCrossing(
    double jd0,
    double targetAngle,
    int direction,
    double Function(double jd) angleFn,
  ) {
    final angle = angleFn(jd0);
    var f0 = _signedDiff(angle, targetAngle);
    if (f0 == 0.0) {
      return jd0;
    }

    var distance = direction > 0
        ? AstroMath.normalize(targetAngle - angle)
        : AstroMath.normalize(angle - targetAngle);
    if (distance == 0.0) {
      distance = 360.0;
    }
    var speedBound = 15.5;
    final probeAngle = angleFn(jd0 + direction * 0.25);
    final estimatedRate = _signedDiff(probeAngle, angle) / (direction * 0.25);
    if (estimatedRate > 0.0 && estimatedRate < 10.0) {
      speedBound = math.max(0.25, estimatedRate * 1.35 + 0.05);
    }
    final safeJumpDays = (distance / speedBound) * 0.75;
    var jd1 = jd0 + direction * safeJumpDays;
    f0 = _signedDiff(angleFn(jd1), targetAngle);

    final step = 0.25 * direction;
    const maxSteps = 500;
    var jd2 = jd1;
    var f1 = f0;

    for (var i = 0; i < maxSteps; i++) {
      jd2 = jd1 + step;
      f1 = _signedDiff(angleFn(jd2), targetAngle);
      if (f0 == 0.0) {
        return jd1;
      }
      if (f0 == 0.0 ||
          ((f1 - f0).abs() < 180.0 &&
              ((f0 < 0 && f1 > 0) || (f0 > 0 && f1 < 0)))) {
        break;
      }
      jd1 = jd2;
      f0 = f1;
    }

    var low = jd1 < jd2 ? jd1 : jd2;
    var high = jd1 > jd2 ? jd1 : jd2;
    var fLow = _signedDiff(angleFn(low), targetAngle);
    var fHigh = _signedDiff(angleFn(high), targetAngle);
    // Secant interpolation converges quickly for smooth longitude motion;
    // midpoint fallback keeps the bracket safe when progress stalls.
    for (var i = 0; i < 20; i++) {
      final range = high - low;
      if (range < 1e-6) {
        break;
      }
      final denominator = fHigh - fLow;
      var mid = denominator == 0.0
          ? (low + high) / 2.0
          : low - fLow * range / denominator;
      final margin = range * 0.05;
      if (mid <= low + margin || mid >= high - margin) {
        mid = (low + high) / 2.0;
      }
      final fMid = _signedDiff(angleFn(mid), targetAngle);
      if (fMid.abs() < 1e-6) {
        return mid;
      }
      if ((fLow < 0 && fMid > 0) || (fLow > 0 && fMid < 0)) {
        high = mid;
        fHigh = fMid;
      } else {
        low = mid;
        fLow = fMid;
      }
    }
    return (low + high) / 2.0;
  }

  // Mirrors TransitEngine::signedDiff.
  double _signedDiff(double angle, double target) {
    var diff = AstroMath.normalize(angle - target);
    if (diff > 180.0) {
      diff -= 360.0;
    }
    return diff;
  }

  List<Map<String, dynamic>> _matchPushkaraWindows(
    List<Map<String, dynamic>> tithiIntervals,
    List<Map<String, dynamic>> nakshatraIntervals,
    int weekdayIndex,
    List<int> targetTithis,
    List<int> targetNakshatras,
  ) {
    if (!_pushkaraWeekdays.contains(weekdayIndex)) {
      return [];
    }
    final windows = <Map<String, dynamic>>[];
    for (final tithiInterval in tithiIntervals) {
      if (!targetTithis.contains(tithiInterval['phase_index'] as int)) {
        continue;
      }
      for (final nakshatraInterval in nakshatraIntervals) {
        if (!targetNakshatras.contains(nakshatraInterval['index'] as int)) {
          continue;
        }
        final startJd = math.max(
          _asDouble(tithiInterval['start_jd']),
          _asDouble(nakshatraInterval['start_jd']),
        );
        final endJd = math.min(
          _asDouble(tithiInterval['end_jd']),
          _asDouble(nakshatraInterval['end_jd']),
        );
        if (startJd >= endJd) {
          continue;
        }
        windows.add({
          'start_jd': startJd,
          'end_jd': endJd,
          'start': _formatDateTime(startJd),
          'end': _formatDateTime(endJd),
          'tithi': tithiInterval['name'],
          'nakshatra': nakshatraInterval['name'],
        });
      }
    }
    return windows;
  }

  List<Map<String, dynamic>> _matchRaviYogaWindows(
    List<Map<String, dynamic>> moonNakshatraIntervals,
    List<Map<String, dynamic>> sunNakshatraIntervals,
  ) {
    final windows = <Map<String, dynamic>>[];
    for (final moonInterval in moonNakshatraIntervals) {
      for (final sunInterval in sunNakshatraIntervals) {
        final startJd = math.max(
          _asDouble(moonInterval['start_jd']),
          _asDouble(sunInterval['start_jd']),
        );
        final endJd = math.min(
          _asDouble(moonInterval['end_jd']),
          _asDouble(sunInterval['end_jd']),
        );
        if (startJd >= endJd) {
          continue;
        }
        final distance = ((moonInterval['index'] as int) -
                    (sunInterval['index'] as int) +
                    27) %
                27 +
            1;
        if (!_raviYogaDistances.contains(distance)) {
          continue;
        }
        windows.add({
          'start_jd': startJd,
          'end_jd': endJd,
          'start': _formatDateTime(startJd),
          'end': _formatDateTime(endJd),
          'nakshatra': moonInterval['name'],
          'sun_nakshatra': sunInterval['name'],
          'distance_from_sun_nakshatra': distance,
        });
      }
    }
    return windows;
  }

  List<Map<String, dynamic>> _matchAadalVidaalWindows(
    List<Map<String, dynamic>> moonNakshatraIntervals,
    List<Map<String, dynamic>> sunNakshatraIntervals,
    List<int> targetCounts,
    String label,
  ) {
    final windows = <Map<String, dynamic>>[];
    for (final moonInterval in moonNakshatraIntervals) {
      for (final sunInterval in sunNakshatraIntervals) {
        final startJd = math.max(
          _asDouble(moonInterval['start_jd']),
          _asDouble(sunInterval['start_jd']),
        );
        final endJd = math.min(
          _asDouble(moonInterval['end_jd']),
          _asDouble(sunInterval['end_jd']),
        );
        if (startJd >= endJd) {
          continue;
        }
        final count = _countNakshatrasWithAbhijit(
          sunInterval['index'] as int,
          moonInterval['index'] as int,
        );
        if (!targetCounts.contains(count)) {
          continue;
        }
        windows.add({
          'start_jd': startJd,
          'end_jd': endJd,
          'start': _formatDateTime(startJd),
          'end': _formatDateTime(endJd),
          'nakshatra': moonInterval['name'],
          'sun_nakshatra': sunInterval['name'],
          'count_with_abhijit': count,
          'classification': label,
        });
      }
    }
    return windows;
  }

  List<Map<String, dynamic>> _matchJwalamukhiWindows(
    List<Map<String, dynamic>> tithiIntervals,
    List<Map<String, dynamic>> nakshatraIntervals,
  ) {
    final windows = <Map<String, dynamic>>[];
    for (final tithiInterval in tithiIntervals) {
      final targetNakshatras =
          _jwalamukhiRules[tithiInterval['phase_index'] as int];
      if (targetNakshatras == null) {
        continue;
      }
      for (final nakshatraInterval in nakshatraIntervals) {
        if (!targetNakshatras.contains(nakshatraInterval['index'] as int)) {
          continue;
        }
        final startJd = math.max(
          _asDouble(tithiInterval['start_jd']),
          _asDouble(nakshatraInterval['start_jd']),
        );
        final endJd = math.min(
          _asDouble(tithiInterval['end_jd']),
          _asDouble(nakshatraInterval['end_jd']),
        );
        if (startJd >= endJd) {
          continue;
        }
        windows.add({
          'start_jd': startJd,
          'end_jd': endJd,
          'start': _formatDateTime(startJd),
          'end': _formatDateTime(endJd),
          'tithi': tithiInterval['name'],
          'nakshatra': nakshatraInterval['name'],
        });
      }
    }
    return windows;
  }

  List<Map<String, dynamic>> _matchGajachchhayaWindows(
    List<Map<String, dynamic>> tithiIntervals,
    List<Map<String, dynamic>> moonNakshatraIntervals,
    List<Map<String, dynamic>> sunNakshatraIntervals,
    List<int> targetTithiPhases,
    bool requireKrishnaPaksha,
    int moonNakshatraIndex,
  ) {
    final windows = <Map<String, dynamic>>[];
    for (final tithiInterval in tithiIntervals) {
      final phaseIndex = tithiInterval['phase_index'] as int;
      final tithiIndex = tithiInterval['index'] as int;
      if (!targetTithiPhases.contains(phaseIndex)) {
        continue;
      }
      final isKrishna = tithiIndex > 15;
      if (requireKrishnaPaksha && !isKrishna) {
        continue;
      }
      for (final moonInterval in moonNakshatraIntervals) {
        if (moonInterval['index'] as int != moonNakshatraIndex) {
          continue;
        }
        for (final sunInterval in sunNakshatraIntervals) {
          if (sunInterval['index'] as int != 12) {
            continue;
          }
          final startJd = math.max(
            _asDouble(tithiInterval['start_jd']),
            math.max(
              _asDouble(moonInterval['start_jd']),
              _asDouble(sunInterval['start_jd']),
            ),
          );
          final endJd = math.min(
            _asDouble(tithiInterval['end_jd']),
            math.min(
              _asDouble(moonInterval['end_jd']),
              _asDouble(sunInterval['end_jd']),
            ),
          );
          if (startJd >= endJd) {
            continue;
          }
          windows.add({
            'start_jd': startJd,
            'end_jd': endJd,
            'start': _formatDateTime(startJd),
            'end': _formatDateTime(endJd),
            'tithi': tithiInterval['name'],
            'paksha': isKrishna ? 'Krishna' : 'Shukla',
            'moon_nakshatra': moonInterval['name'],
            'sun_nakshatra': sunInterval['name'],
          });
        }
      }
    }
    return windows;
  }

  // Mirrors SpecialYogaCalculator::countNakshatrasWithAbhijit.
  int _countNakshatrasWithAbhijit(
    int sunNakshatraIndex,
    int moonNakshatraIndex,
  ) {
    final startIndex = _abhijitOrder.indexOf(sunNakshatraIndex);
    final endIndex = _abhijitOrder.indexOf(moonNakshatraIndex);
    if (startIndex < 0 || endIndex < 0) {
      throw StateError('Invalid nakshatra index for Abhijit count.');
    }
    if (startIndex <= endIndex) {
      final count = (endIndex - startIndex + 1) % _abhijitOrder.length;
      if (count == 0) {
        return _abhijitOrder.length;
      }
      return count;
    }
    return _abhijitOrder.length - startIndex + endIndex + 1;
  }

  // Mirrors SpecialYogaCalculator::nakshatra28Name.
  String _nakshatra28Name(int orderIndex) {
    if (orderIndex == 21) {
      return 'Abhijit';
    }
    if (orderIndex >= 22 && orderIndex <= 27) {
      return _nakshatraNames[orderIndex - 1];
    }
    if (orderIndex >= 0 && orderIndex < _nakshatraNames.length) {
      return _nakshatraNames[orderIndex];
    }
    throw ArgumentError.value(orderIndex, 'orderIndex');
  }

  List<Map<String, dynamic>> _filterNakshatraWindows(
    List<Map<String, dynamic>> nakshatraIntervals,
    List<int> targetIndexes,
  ) {
    final windows = <Map<String, dynamic>>[];
    for (final interval in nakshatraIntervals) {
      if (!targetIndexes.contains(interval['index'] as int)) {
        continue;
      }
      final startJd = interval['start_jd'] as double;
      final endJd = interval['end_jd'] as double;
      windows.add({
        'start_jd': startJd,
        'end_jd': endJd,
        'start': _formatDateTime(startJd),
        'end': _formatDateTime(endJd),
        'nakshatra': interval['name'],
      });
    }
    return windows;
  }

  // Mirrors SpecialYogaCalculator::buildSpecialYogaPayload.
  Map<String, dynamic> _buildYogaNode(
    String name,
    String basis,
    List<Map<String, dynamic>> windows,
  ) =>
      {
        'name': name,
        'name_key': name,
        'basis': basis,
        'is_present': windows.isNotEmpty,
        'window_count': windows.length,
        'windows': windows,
      };

  // Mirrors SpecialYogaCalculator::activeWindow.
  Map<String, dynamic>? _activeWindow(
    List<Map<String, dynamic>> windows,
    double? currentJd,
  ) {
    if (windows.isEmpty) {
      return null;
    }
    if (currentJd == null) {
      return windows.first;
    }
    for (final window in windows) {
      final startJd = _asDouble(window['start_jd']);
      final endJd = _asDouble(window['end_jd']);
      if (currentJd >= startJd && currentJd < endJd) {
        return window;
      }
    }
    return windows.first;
  }

  bool _anyVariantPresent(Map<String, Map<String, dynamic>> variants) {
    for (final variant in variants.values) {
      if (variant['is_present'] == true) {
        return true;
      }
    }
    return false;
  }

  double _moon(double jd) => AstroMath.normalize(moonLongitude(jd));

  double _sun(double jd) => AstroMath.normalize(sunLongitude(jd));

  double _elongation(double jd) => AstroMath.normalize(_moon(jd) - _sun(jd));

  String _varaName(int weekdayIndex) {
    if (weekdayIndex < 0 || weekdayIndex >= _varaNames.length) {
      throw ArgumentError.value(
        weekdayIndex,
        'weekdayIndex',
        'Weekday index must be 0..6 (Sunday..Saturday).',
      );
    }
    return _varaNames[weekdayIndex];
  }

  String _tithiName(int tithiNumber) {
    if (tithiNumber < 1 || tithiNumber >= _tithiNames.length) {
      throw ArgumentError.value(
        tithiNumber,
        'tithiNumber',
        'Tithi number must be 1..30.',
      );
    }
    return _tithiNames[tithiNumber];
  }

  String _formatDateTime(double jd) {
    final wall = _jdToOffsetWallClock(jd);
    final hour24 = wall.hour;
    final suffix = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '${_two(wall.day)}/${_two(wall.month)}/${wall.year.toString().padLeft(4, '0')} '
        '${_two(hour12)}:${_two(wall.minute)}:${_two(wall.second)} $suffix';
  }

  String _formatDate(double jd) {
    final wall = _jdToOffsetWallClock(jd);
    return '${wall.year.toString().padLeft(4, '0')}-${_two(wall.month)}-${_two(wall.day)}';
  }

  DateTime _jdToOffsetWallClock(double jd) {
    final offsetSeconds = utcOffset.inMicroseconds / 1000000.0;
    final unixSeconds = (jd - 2440587.5) * 86400.0 + offsetSeconds;
    return DateTime.utc(1970, 1, 1).add(Duration(seconds: unixSeconds.floor()));
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  double _asDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return 0;
  }

  bool _strictIntEquals(Object? value, int expected) =>
      value is int && value == expected;

  /// PHP `(string) ($primary ?? $secondary ?? '')`: only null falls through.
  String _phpString(Object? primary, Object? secondary) {
    if (primary != null) {
      return primary.toString();
    }
    if (secondary != null) {
      return secondary.toString();
    }
    return '';
  }
}

class _GajachchhayaVariant {
  const _GajachchhayaVariant({
    required this.ruleSystem,
    required this.description,
    required this.requiresBhadrapadaPitruPaksha,
    required this.tithiPhases,
    required this.requireKrishnaPaksha,
    required this.moonNakshatraIndex,
  });

  final String ruleSystem;
  final String description;
  final bool requiresBhadrapadaPitruPaksha;
  final List<int> tithiPhases;
  final bool requireKrishnaPaksha;
  final int moonNakshatraIndex;
}

/// Today-payload grouping from `PanchangService` / `calculateSpecialYogas` delegates.
///
/// [currentJd] selects Anandadi and Amritadi `current` (PHP calculation instant).
/// When omitted, `current` is the first window, matching a null PHP `$currentJd`.
/// [date] is `summary.date`; when omitted it is the offset-local date of [jdStart].
Map<String, dynamic> buildSpecialYogaPayload({
  required double jdStart,
  required double jdEnd,
  required int weekdayIndex,
  required int tithiNumber,
  required double Function(double jd) moonLongitude,
  required double Function(double jd) sunLongitude,
  List<Map<String, dynamic>> lagnaTable = const [],
  Map<String, dynamic> hinduMonth = const {},
  double? currentJd,
  String? date,
  Duration utcOffset = const Duration(hours: 5, minutes: 30),
}) {
  final engine = SpecialYogaEngine(
    moonLongitude: moonLongitude,
    sunLongitude: sunLongitude,
    utcOffset: utcOffset,
  );
  return {
    'Special_Yogas': engine.calculateSpecialYogas(
      jdStart: jdStart,
      jdEnd: jdEnd,
      tithiNumber: tithiNumber,
      weekdayIndex: weekdayIndex,
      date: date,
    ),
    'Anandadi_Yoga': engine.calculateAnandadiYoga(
      jdStart: jdStart,
      jdEnd: jdEnd,
      weekdayIndex: weekdayIndex,
      currentJd: currentJd,
    ),
    'Amritadi_Yoga': engine.calculateAmritadiYoga(
      jdStart: jdStart,
      jdEnd: jdEnd,
      weekdayIndex: weekdayIndex,
      currentJd: currentJd,
    ),
    'Maitreya_Yoga': engine.calculateMaitreyaYoga(
      jdStart: jdStart,
      jdEnd: jdEnd,
      weekdayIndex: weekdayIndex,
      lagnaTable: lagnaTable,
    ),
    'Gajachchhaya_Yoga': engine.calculateGajachchhayaYoga(
      jdStart: jdStart,
      jdEnd: jdEnd,
      hinduMonth: hinduMonth,
    ),
  };
}
