/// Port of `astrology/panchanga/residences/shoola_calculator.py`.
library;

import '../../astronomy/ephemeris.dart' show pyIntOf;
import '../../astronomy/sun_service.dart';
import '../../core/enums.dart';
import '../../core/py_compat.dart';

/// Shoola Calculator - Handles directional inauspiciousness (Disha Shool,
/// Nakshatra Shool). Ported 1:1 from PHP panchang-core.
class ShoolaCalculator {
  ShoolaCalculator(this.sunService);

  final SunService sunService;

  static const Map<String, List<int>> nakshatraShoolDirections = {
    'East': [18, 21, 17],
    'West': [3, 7],
    'North': [12, 11],
    'South': [24, 0, 5, 22],
  };

  static const Map<String, Map<String, List<Object>>> yatraDirectionRules = {
    'East': {
      'tithis': [1, 9],
      'weekdays': [1, 6],
      'nakshatras': ['Jyeshtha', 'Dhanishtha'],
      'lagnas': ['Libra', 'Aquarius'],
    },
    'South-East': {
      'tithis': [3, 11],
      'weekdays': [4, 6],
      'nakshatras': [],
      'lagnas': ['Capricorn'],
    },
    'South': {
      'tithis': [5, 13],
      'weekdays': [4],
      'nakshatras': ['Ashwini', 'Shravana'],
      'lagnas': ['Scorpio', 'Pisces'],
    },
    'South-West': {
      'tithis': [4, 12],
      'weekdays': [1, 5],
      'nakshatras': [],
      'lagnas': ['Cancer'],
    },
    'West': {
      'tithis': [6, 14],
      'weekdays': [0, 5],
      'nakshatras': ['Rohini', 'Pushya'],
      'lagnas': ['Leo', 'Sagittarius'],
    },
    'North-West': {
      'tithis': [7, 15],
      'weekdays': [0, 2],
      'nakshatras': [],
      'lagnas': ['Aries'],
    },
    'North': {
      'tithis': [2, 10],
      'weekdays': [2, 3],
      'nakshatras': ['Purva Phalguni', 'Hasta'],
      'lagnas': ['Taurus', 'Virgo'],
    },
    'North-East': {
      'tithis': [8, 30],
      'weekdays': [3],
      'nakshatras': [],
      'lagnas': ['Gemini'],
    },
  };

  static const List<String> yatraAuspiciousNakshatras = [
    'Ashwini',
    'Rohini',
    'Mrigashira',
    'Punarvasu',
    'Pushya',
    'Magha',
    'Hasta',
    'Anuradha',
    'Mula',
    'Shravana',
    'Dhanishtha',
    'Uttara Bhadrapada',
    'Revati',
  ];

  static const List<int> yatraAuspiciousTithis = [2, 3, 5, 7, 10, 11, 13];

  static const Map<int, String> _directionMap = {
    0: 'West',
    1: 'East',
    2: 'North',
    3: 'North',
    4: 'South',
    5: 'West',
    6: 'East',
  };

  Map<String, Object?> calculateDishaShool(int weekdayIndex) {
    final direction = _directionMap[weekdayIndex] ?? 'None';
    final hasDishaShool = direction != 'None';

    return {
      'weekday': Vara.of(weekdayIndex).getName(),
      'direction_to_avoid': direction,
      'direction_to_avoid_key': direction,
      'has_disha_shool': hasDishaShool,
      'is_safe_for_all_directions': !hasDishaShool,
      'guidance': hasDishaShool
          ? 'Avoid travel in the indicated direction if possible.'
          : 'No Disha Shool for this weekday.',
    };
  }

  Map<String, Object?> calculateNakshatraShool(
    List<Map<String, Object?>> nakshatraIntervals,
    String tz,
  ) {
    final windows = <Map<String, Object?>>[];
    for (final interval in nakshatraIntervals) {
      final direction =
          _nakshatraShoolDirection(pyIntOf(pyMapGet(interval, 'index')!));
      if (direction == null) {
        continue;
      }

      windows.add({
        'direction': direction,
        'direction_key': direction,
        'nakshatra': pyMapGet(interval, 'name'),
        'start_jd': pyMapGet(interval, 'start_jd'),
        'end_jd': pyMapGet(interval, 'end_jd'),
        'start': sunService
            .jdToDatetimePublic(pyFloatOf(pyMapGet(interval, 'start_jd')), tz)
            .strftime('%d/%m/%Y %I:%M:%S %p'),
        'end': sunService
            .jdToDatetimePublic(pyFloatOf(pyMapGet(interval, 'end_jd')), tz)
            .strftime('%d/%m/%Y %I:%M:%S %p'),
      });
    }

    return {
      'rule_system': 'simple_travel_nakshatra_direction_table',
      'source_family': 'popular_travel_muhurta_panchang_table',
      'is_complete_system': true,
      'is_present': windows.isNotEmpty,
      'current': windows.isNotEmpty ? windows[0] : null,
      'window_count': windows.length,
      'windows': windows,
    };
  }

  Map<String, Object?> calculateYatraScreening(
    int tithiNumber,
    int weekdayIndex,
    int nakshatraIndex,
    int lagnaSignIndex,
  ) {
    final tithiName = Tithi.of(_normalizeTithiNumber(tithiNumber)).getName();
    final weekdayName = Vara.of(weekdayIndex).getName();
    final nakshatraName = Nakshatra.of(pyIntMod(nakshatraIndex, 27)).getName();
    final lagnaName = Rasi.of(pyIntMod(lagnaSignIndex, 12)).getName();
    final normalizedTithi = _normalizeDirectionalTithiNumber(tithiNumber);
    final directionGrid = <Map<String, Object?>>[];
    final recommendedDirections = <String>[];
    final blockedDirections = <String>[];

    for (final MapEntry(key: direction, value: rules)
        in yatraDirectionRules.entries) {
      final blockedByTithi = rules['tithis']!.contains(normalizedTithi);
      final blockedByWeekday = rules['weekdays']!.contains(weekdayIndex);
      final blockedByNakshatra = rules['nakshatras']!.contains(nakshatraName);
      final blockedByLagna = rules['lagnas']!.contains(lagnaName);
      final isAllowed = !(blockedByTithi ||
          blockedByWeekday ||
          blockedByNakshatra ||
          blockedByLagna);
      final row = <String, Object?>{
        'direction': direction,
        'direction_key': direction,
        'is_allowed': isAllowed,
        'blocked_by': {
          'tithi': blockedByTithi,
          'weekday': blockedByWeekday,
          'nakshatra': blockedByNakshatra,
          'lagna': blockedByLagna,
        },
        'matching_rules': {
          'tithis': rules['tithis'],
          'weekdays': [
            for (final idx in rules['weekdays']!) Vara.of(idx as int).getName(),
          ],
          'nakshatras': rules['nakshatras'],
          'lagnas': rules['lagnas'],
        },
      };
      directionGrid.add(row);
      if (isAllowed) {
        recommendedDirections.add(direction);
      } else {
        blockedDirections.add(direction);
      }
    }

    return {
      'rule_system': 'travel_direction_composite_tithi_vara_nakshatra_lagna',
      'source_family': 'popular_travel_muhurta_nivas_shool_table',
      'is_complete_system': true,
      'scope': 'pleasure_and_business_travel_only',
      'urgent_same_day_return_exception': true,
      'urgent_same_day_return_guidance':
          'Emergency or same-day-return travel may ignore this direction screen.',
      'pre_sunrise_emergency_window':
          'If travel is urgent and unavoidable, departure between 4 AM and sunrise is preferred.',
      'current_inputs': {
        'tithi_number': normalizedTithi,
        'tithi_name': tithiName,
        'weekday': weekdayName,
        'nakshatra': nakshatraName,
        'lagna': lagnaName,
      },
      'general_auspicious_travel_nakshatras': yatraAuspiciousNakshatras,
      'general_auspicious_travel_tithis': yatraAuspiciousTithis,
      'recommended_directions': recommendedDirections,
      'blocked_directions': blockedDirections,
      'direction_grid': directionGrid,
    };
  }

  String? _nakshatraShoolDirection(int nakshatraIndex) {
    for (final MapEntry(key: direction, value: naks)
        in nakshatraShoolDirections.entries) {
      if (naks.contains(nakshatraIndex)) {
        return direction;
      }
    }
    return null;
  }

  int _normalizeDirectionalTithiNumber(int tithiNumber) {
    final normalized = pyIntMod(tithiNumber - 1, 30) + 1;
    return normalized <= 0 ? normalized + 30 : normalized;
  }

  int _normalizeTithiNumber(int tithiNumber) {
    final normalized = pyIntMod(tithiNumber - 1, 30) + 1;
    return normalized <= 0 ? normalized + 30 : normalized;
  }
}
