/// Port of `astrology/panchanga/yogas/special_yoga_calculator.py`.
library;

import '../../astronomy/interval_tracker.dart';
import '../../astronomy/sun_service.dart';
import '../../core/enums.dart';
import '../../core/py_compat.dart';

const String _fmt = '%d/%m/%Y %I:%M:%S %p';

/// Python `list.index(x)`.
int _listIndex(List<int> list, int x) {
  final i = list.indexOf(x);
  if (i < 0) {
    throw PyValueError('$x is not in list');
  }
  return i;
}

Object? _get(Map<String, Object?> m, String key, [Object? dflt]) =>
    m.containsKey(key) ? m[key] : dflt;

/// Special Yoga Calculator - Handles complex combinatorial yoga rule systems.
/// Ported 1:1 from PHP panchang-core.
class SpecialYogaCalculator {
  SpecialYogaCalculator(this.sunService, this.intervalTracker);

  final SunService sunService;
  final IntervalTracker intervalTracker;

  static const Map<int, List<int>> sarvarthaSiddhiRules = {
    0: [3, 7, 11, 12, 20, 25],
    1: [3, 4, 7, 16, 21],
    2: [0, 2, 8, 12, 25],
    3: [2, 3, 4, 12, 16, 24, 25],
    4: [6, 7, 16, 26],
    5: [0, 6, 16, 21, 26],
    6: [3, 14, 21],
  };

  static const Map<int, List<int>> amritSiddhiRules = {
    0: [12],
    1: [4],
    2: [0],
    3: [16],
    4: [7],
    5: [26],
    6: [3],
  };

  static const List<int> dwiPushkaraNakshatras = [4, 13, 22];
  static const List<int> triPushkaraNakshatras = [2, 6, 11, 15, 20, 24];
  static const List<int> pushkaraTithis = [2, 7, 12];
  static const List<int> pushkaraWeekdays = [0, 2, 6];
  static const List<int> raviYogaDistances = [4, 6, 9, 10, 13, 20];
  static const List<int> aadalCounts = [2, 7, 9, 14, 16, 21, 23, 28];
  static const List<int> vidaalCounts = [3, 6, 10, 13, 17, 20, 24, 27];

  static const Map<int, List<int>> jwalamukhiRules = {
    1: [18],
    5: [1],
    8: [2],
    9: [3],
    10: [8],
  };

  static const List<int> abhijitOrder = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, //
    14, 15, 16, 17, 18, 19, 20, 27, 21, 22, 23, 24, 25, 26,
  ];

  static const List<String> anandadiYogaNames = [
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

  static const List<String> anandadiYogaEffects = [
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

  static const Map<int, int> anandadiWeekdayStart28Index = {
    0: 0, 1: 4, 2: 8, 3: 12, 4: 16, 5: 20, 6: 24, //
  };

  static const Map<int, List<String>> amritadiYogaTable = {
    0: ['Siddha', 'Siddha', 'Siddha', 'Marana', 'Amrita', 'Amrita', 'Siddha'],
    1: [
      'Prabalarishta',
      'Siddha',
      'Siddha',
      'Siddha',
      'Siddha',
      'Siddha',
      'Siddha',
    ],
    2: ['Siddha', 'Marana', 'Siddha', 'Amrita', 'Marana', 'Siddha', 'Siddha'],
    3: ['Siddha', 'Amrita', 'Amrita', 'Siddha', 'Marana', 'Marana', 'Amrita'],
    4: ['Siddha', 'Siddha', 'Siddha', 'Siddha', 'Marana', 'Siddha', 'Siddha'],
    5: ['Siddha', 'Siddha', 'Marana', 'Siddha', 'Marana', 'Siddha', 'Siddha'],
    6: ['Siddha', 'Amrita', 'Siddha', 'Siddha', 'Amrita', 'Siddha', 'Siddha'],
    7: ['Siddha', 'Siddha', 'Siddha', 'Siddha', 'Siddha', 'Marana', 'Siddha'],
    8: ['Siddha', 'Siddha', 'Siddha', 'Siddha', 'Siddha', 'Marana', 'Marana'],
    9: ['Marana', 'Marana', 'Siddha', 'Siddha', 'Amrita', 'Marana', 'Amrita'],
    10: ['Siddha', 'Siddha', 'Siddha', 'Amrita', 'Siddha', 'Siddha', 'Siddha'],
    11: ['Amrita', 'Siddha', 'Amrita', 'Amrita', 'Marana', 'Siddha', 'Marana'],
    12: ['Siddha', 'Siddha', 'Siddha', 'Marana', 'Siddha', 'Amrita', 'Marana'],
    13: [
      'Siddha',
      'Prabalarishta',
      'Siddha',
      'Siddha',
      'Siddha',
      'Siddha',
      'Marana',
    ],
    14: ['Siddha', 'Amrita', 'Siddha', 'Siddha', 'Amrita', 'Siddha', 'Siddha'],
    15: ['Marana', 'Marana', 'Marana', 'Siddha', 'Amrita', 'Siddha', 'Siddha'],
    16: ['Marana', 'Siddha', 'Siddha', 'Amrita', 'Siddha', 'Siddha', 'Siddha'],
    17: [
      'Marana',
      'Siddha',
      'Marana',
      'Siddha',
      'Prabalarishta',
      'Marana',
      'Siddha',
    ],
    18: ['Amrita', 'Siddha', 'Amrita', 'Marana', 'Siddha', 'Amrita', 'Siddha'],
    19: [
      'Siddha',
      'Marana',
      'Siddha',
      'Amrita',
      'Siddha',
      'Prabalarishta',
      'Siddha',
    ],
    20: [
      'Amrita',
      'Marana',
      'Prabalarishta',
      'Amrita',
      'Siddha',
      'Siddha',
      'Siddha',
    ],
    21: ['Amrita', 'Amrita', 'Siddha', 'Siddha', 'Siddha', 'Marana', 'Siddha'],
    22: [
      'Marana',
      'Siddha',
      'Siddha',
      'Prabalarishta',
      'Siddha',
      'Siddha',
      'Siddha',
    ],
    23: ['Siddha', 'Siddha', 'Marana', 'Siddha', 'Marana', 'Siddha', 'Amrita'],
    24: ['Siddha', 'Siddha', 'Marana', 'Amrita', 'Siddha', 'Siddha', 'Marana'],
    25: ['Amrita', 'Siddha', 'Amrita', 'Siddha', 'Siddha', 'Siddha', 'Siddha'],
    26: [
      'Amrita',
      'Siddha',
      'Siddha',
      'Marana',
      'Siddha',
      'Siddha',
      'Prabalarishta',
    ],
  };

  String _clock(double jd, String tz) =>
      sunService.jdToDatetimePublic(jd, tz).strftime(_fmt);

  Map<String, Object?> calculateMaitreyaYoga(
    double jdStart,
    double jdEnd,
    int weekdayIndex,
    List<Map<String, Object?>> lagnaTable,
    String tz,
  ) {
    const rawRules = [
      {'weekday_index': 2, 'nakshatra_index': 0, 'lagna_sign_index': 0},
      {'weekday_index': 2, 'nakshatra_index': 16, 'lagna_sign_index': 7},
    ];
    final rules = <Map<String, Object?>>[];
    for (final rule in rawRules) {
      rules.add({
        ...rule,
        'combination': '${Vara.of(rule['weekday_index']!).getName()} + '
            '${Nakshatra.of(rule['nakshatra_index']!).getName()} + '
            '${Rasi.of(rule['lagna_sign_index']!).getName()} Lagna',
      });
    }
    final windows = <Map<String, Object?>>[];
    if (weekdayIndex == 2) {
      for (final rule in rules) {
        for (final nak
            in intervalTracker.collectNakshatraIntervals(jdStart, jdEnd)) {
          if (nak['index'] != rule['nakshatra_index']) {
            continue;
          }
          for (final lagna in lagnaTable) {
            if (lagna['sign_index'] != rule['lagna_sign_index']) {
              continue;
            }
            final startJd = pyMax(
              pyFloatOf(pyMapGet(nak, 'start_jd')),
              pyFloatOf(pyMapGet(lagna, 'start_jd')),
            );
            final endJd = pyMin(
              pyFloatOf(pyMapGet(nak, 'end_jd')),
              pyFloatOf(pyMapGet(lagna, 'end_jd')),
            );
            if (startJd >= endJd) {
              continue;
            }
            windows.add({
              'combination': rule['combination'],
              'weekday': Vara.of(weekdayIndex).getName(),
              'nakshatra': nak['name'],
              'lagna': Rasi.of(rule['lagna_sign_index']! as int).getName(),
              'start_jd': startJd,
              'end_jd': endJd,
              'start': _clock(startJd, tz),
              'end': _clock(endJd, tz),
            });
          }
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

  static const Map<String, Map<String, Object>> _gajachchhayaVariants = {
    'trayodashi_hasta_magha': {
      'rule_system': 'krishna_trayodashi_sun_hasta_moon_magha',
      'description': 'Krishna Trayodashi with Sun in Hasta and Moon in Magha',
      'requires_bhadrapada_pitru_paksha': false,
      'tithi_phases': [13],
      'require_krishna_paksha': true,
      'moon_nakshatra_index': 9,
    },
    'amavasya_hasta_hasta': {
      'rule_system': 'krishna_amavasya_sun_hasta_moon_hasta',
      'description': 'Krishna Amavasya with Sun and Moon in Hasta',
      'requires_bhadrapada_pitru_paksha': false,
      'tithi_phases': [15],
      'require_krishna_paksha': true,
      'moon_nakshatra_index': 12,
    },
    'pitru_paksha_bhadrapada_krishna_trayodashi': {
      'rule_system': 'bhadrapada_krishna_trayodashi_sun_hasta_moon_magha',
      'description':
          'Bhadrapada Krishna Trayodashi / Pitru Paksha with Sun in Hasta and Moon in Magha',
      'requires_bhadrapada_pitru_paksha': true,
      'tithi_phases': [13],
      'require_krishna_paksha': true,
      'moon_nakshatra_index': 9,
    },
  };

  Map<String, Object?> calculateGajachchhayaYoga(
    double jdStart,
    double jdEnd,
    Map<String, Object?> hinduMonth,
    String tz,
  ) {
    final tithiIntervals =
        intervalTracker.collectTithiIntervals(jdStart, jdEnd);
    final moonIntervals =
        intervalTracker.collectNakshatraIntervals(jdStart, jdEnd);
    final sunIntervals =
        intervalTracker.collectSunNakshatraIntervals(jdStart, jdEnd);
    Object? firstTruthy(String a, String b) {
      final va = hinduMonth[a];
      if (pyTruthy(va)) {
        return va;
      }
      final vb = hinduMonth[b];
      return pyTruthy(vb) ? vb : '';
    }

    final monthContext = <String, Object?>{
      'amanta': firstTruthy('Month_Amanta_En', 'Month_Amanta'),
      'purnimanta': firstTruthy('Month_Purnimanta_En', 'Month_Purnimanta'),
    };
    final variantPayload = <String, Object?>{};
    for (final MapEntry(key: key, value: variant)
        in _gajachchhayaVariants.entries) {
      final monthQualified =
          !(variant['requires_bhadrapada_pitru_paksha']! as bool) ||
              monthContext['amanta'] == 'Bhadrapada' ||
              monthContext['purnimanta'] == 'Bhadrapada';
      final windows = monthQualified
          ? _matchGajachchhaya(
              tithiIntervals,
              moonIntervals,
              sunIntervals,
              variant['tithi_phases']! as List<int>,
              variant['require_krishna_paksha']! as bool,
              variant['moon_nakshatra_index']! as int,
              tz,
            )
          : <Map<String, Object?>>[];
      variantPayload[key] = {
        'rule_system': variant['rule_system'],
        'description': variant['description'],
        'requires_bhadrapada_pitru_paksha':
            variant['requires_bhadrapada_pitru_paksha'],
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
      'is_present': variantPayload.values.any(
        (item) => (item! as Map<String, Object?>)['is_present']! as bool,
      ),
      'variants': variantPayload,
    };
  }

  List<Map<String, Object?>> _matchGajachchhaya(
    List<Map<String, Object>> tithiIntervals,
    List<Map<String, Object>> moonIntervals,
    List<Map<String, Object>> sunIntervals,
    List<int> targetPhases,
    bool requireKrishna,
    int moonNakshatraIndex,
    String tz,
  ) {
    final windows = <Map<String, Object?>>[];
    for (final tithi in tithiIntervals) {
      final phase = tithi['phase_index']! as int;
      final tithiIndex = tithi['index']! as int;
      if (!targetPhases.contains(phase)) {
        continue;
      }
      final isKrishna = tithiIndex > 15;
      if (requireKrishna && !isKrishna) {
        continue;
      }
      for (final moon in moonIntervals) {
        if (moon['index']! as int != moonNakshatraIndex) {
          continue;
        }
        for (final sun in sunIntervals) {
          if (sun['index']! as int != 12) {
            continue;
          }
          final startJd = pyMax(
            pyMax(
              tithi['start_jd']! as double,
              moon['start_jd']! as double,
            ),
            sun['start_jd']! as double,
          );
          final endJd = pyMin(
            pyMin(tithi['end_jd']! as double, moon['end_jd']! as double),
            sun['end_jd']! as double,
          );
          if (startJd >= endJd) {
            continue;
          }
          windows.add({
            'start_jd': startJd,
            'end_jd': endJd,
            'start': _clock(startJd, tz),
            'end': _clock(endJd, tz),
            'tithi': tithi['name'],
            'paksha': isKrishna ? 'Krishna' : 'Shukla',
            'moon_nakshatra': moon['name'],
            'sun_nakshatra': sun['name'],
          });
        }
      }
    }
    return windows;
  }

  /// [date] stands for the Python `datetime.date`; only its year, month and
  /// day are read.
  Map<String, Object?> calculateSpecialYogas(
    PyDateTime date,
    double jdStart,
    double jdEnd,
    int tithiNumber,
    int weekdayIndex,
    String tz,
  ) {
    final nakInts = intervalTracker.collectNakshatraIntervals(jdStart, jdEnd);
    final tithiInts = intervalTracker.collectTithiIntervals(jdStart, jdEnd);
    final sunNakInts =
        intervalTracker.collectSunNakshatraIntervals(jdStart, jdEnd);

    final payload = <String, Map<String, Object?>>{
      'sarvartha_siddhi': _buildPayload(
        'Sarvartha Siddhi Yoga',
        'weekday_nakshatra',
        _matchWeekdayNakshatra(nakInts, weekdayIndex, sarvarthaSiddhiRules, tz),
      ),
      'amrit_siddhi': _buildPayload(
        'Amrit Siddhi Yoga',
        'weekday_nakshatra',
        _matchWeekdayNakshatra(nakInts, weekdayIndex, amritSiddhiRules, tz),
      ),
      'ravi_pushya': _buildPayload(
        'Ravi Pushya Yoga',
        'weekday_nakshatra',
        weekdayIndex == 0 ? _filterNakshatra(nakInts, const [7], tz) : [],
      ),
      'guru_pushya': _buildPayload(
        'Guru Pushya Yoga',
        'weekday_nakshatra',
        weekdayIndex == 4 ? _filterNakshatra(nakInts, const [7], tz) : [],
      ),
      'dwipushkar': _buildPayload(
        'Dwipushkar Yoga',
        'weekday_tithi_nakshatra',
        _matchPushkara(
          tithiInts,
          nakInts,
          weekdayIndex,
          pushkaraTithis,
          dwiPushkaraNakshatras,
          tz,
        ),
      ),
      'tripushkar': _buildPayload(
        'Tripushkar Yoga',
        'weekday_tithi_nakshatra',
        _matchPushkara(
          tithiInts,
          nakInts,
          weekdayIndex,
          pushkaraTithis,
          triPushkaraNakshatras,
          tz,
        ),
      ),
      'ganda_mula': _buildPayload(
        'Ganda Mula',
        'nakshatra',
        _filterNakshatra(nakInts, const [0, 8, 9, 17, 18, 26], tz),
      ),
      'vinchhudo': _buildPayload(
        'Vinchhudo',
        'moon_sign',
        intervalTracker.collectMoonSignWindows(jdStart, jdEnd, 7, tz),
      ),
      'ravi_yoga': _buildPayload(
        'Ravi Yoga',
        'sun_moon_nakshatra_distance',
        _matchRaviYoga(nakInts, sunNakInts, tz),
      ),
      'aadal': _buildPayload(
        'Aadal Yoga',
        'sun_moon_nakshatra_count_with_abhijit',
        _matchAadalVidaal(nakInts, sunNakInts, aadalCounts, tz, 'Aadal'),
      ),
      'vidaal': _buildPayload(
        'Vidaal Yoga',
        'sun_moon_nakshatra_count_with_abhijit',
        _matchAadalVidaal(nakInts, sunNakInts, vidaalCounts, tz, 'Vidaal'),
      ),
      'jwalamukhi': _buildPayload(
        'Jwalamukhi Yoga',
        'tithi_nakshatra',
        _matchJwalamukhi(tithiInts, nakInts, tz),
      ),
    };

    payload['summary'] = {
      'active_yoga_keys': [
        for (final e in payload.entries)
          if (pyTruthy(e.value['is_present'])) e.key,
      ],
      'sunrise_tithi': Tithi.of(tithiNumber).getName(),
      'weekday': Vara.of(weekdayIndex).getName(),
      'date': '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}',
    };
    return payload;
  }

  Map<String, Object?> calculateAnandadiYoga(
    double jdStart,
    double jdEnd,
    int weekdayIndex,
    String tz, [
    double? currentJd,
  ]) {
    final windows = <Map<String, Object?>>[];
    final startIdx = anandadiWeekdayStart28Index[weekdayIndex] ?? 0;
    for (final interval
        in intervalTracker.collectNakshatra28Intervals(jdStart, jdEnd)) {
      final yIdx =
          pyIntMod((interval['order_index']! as int) - startIdx + 28, 28);
      windows.add({
        'index': yIdx + 1,
        'name': anandadiYogaNames[yIdx],
        'name_key': anandadiYogaNames[yIdx],
        'effect': anandadiYogaEffects[yIdx],
        'effect_key': anandadiYogaEffects[yIdx],
        'nakshatra': interval['name'],
        'nakshatra_order_index': interval['order_index'],
        'start_jd': interval['start_jd'],
        'end_jd': interval['end_jd'],
        'start': _clock(pyFloatOf(interval['start_jd']), tz),
        'end': _clock(pyFloatOf(interval['end_jd']), tz),
      });
    }
    return {
      'rule_system': 'sripati_jyotisha_ratnamala_28_nakshatra',
      'is_complete_system': true,
      'system_size': 28,
      'weekday': Vara.of(weekdayIndex).getName(),
      'weekday_index': weekdayIndex,
      'weekday_start_nakshatra': _nakshatra28Name(startIdx),
      'current': _activeWindow(windows, currentJd),
      'window_count': windows.length,
      'windows': windows,
    };
  }

  Map<String, Object?> calculateAmritadiYoga(
    double jdStart,
    double jdEnd,
    int weekdayIndex,
    String tz, [
    double? currentJd,
  ]) {
    final windows = <Map<String, Object?>>[];
    for (final interval
        in intervalTracker.collectNakshatraIntervals(jdStart, jdEnd)) {
      final cls = pyListIndex(
        amritadiYogaTable[interval['index']! as int] ??
            List.filled(7, 'Siddha'),
        weekdayIndex,
      );
      windows.add({
        'classification': cls,
        'classification_key': cls,
        'is_auspicious': cls == 'Amrita' || cls == 'Siddha',
        'nakshatra': interval['name'],
        'nakshatra_index': interval['index'],
        'weekday': Vara.of(weekdayIndex).getName(),
        'start_jd': interval['start_jd'],
        'end_jd': interval['end_jd'],
        'start': _clock(interval['start_jd']! as double, tz),
        'end': _clock(interval['end_jd']! as double, tz),
      });
    }
    return {
      'rule_system': 'amritadi_yoga_27_nakshatra_7_weekday',
      'is_complete_system': true,
      'system_size': 189,
      'weekday': Vara.of(weekdayIndex).getName(),
      'weekday_index': weekdayIndex,
      'current': _activeWindow(windows, currentJd),
      'window_count': windows.length,
      'windows': windows,
      'classifications': ['Amrita', 'Siddha', 'Marana', 'Prabalarishta'],
    };
  }

  String _nakshatra28Name(int orderIndex) {
    if (orderIndex == 21) {
      return 'Abhijit';
    }
    if (orderIndex >= 22) {
      return Nakshatra.of(orderIndex - 1).getName();
    }
    return Nakshatra.of(orderIndex).getName();
  }

  List<Map<String, Object?>> _matchWeekdayNakshatra(
    List<Map<String, Object>> naks,
    int dayIdx,
    Map<int, List<int>> rules,
    String tz,
  ) =>
      _filterNakshatra(naks, rules[dayIdx] ?? const [], tz);

  List<Map<String, Object?>> _filterNakshatra(
    List<Map<String, Object>> naks,
    List<int> targets,
    String tz,
  ) {
    final windows = <Map<String, Object?>>[];
    for (final n in naks) {
      if (targets.contains(n['index'])) {
        windows.add({
          'start_jd': n['start_jd'],
          'end_jd': n['end_jd'],
          'start': _clock(n['start_jd']! as double, tz),
          'end': _clock(n['end_jd']! as double, tz),
          'nakshatra': n['name'],
        });
      }
    }
    return windows;
  }

  Map<String, Object?> _span(
    double sJd,
    double eJd,
    String tz,
    Map<String, Object?> extra,
  ) =>
      {
        'start_jd': sJd,
        'end_jd': eJd,
        'start': _clock(sJd, tz),
        'end': _clock(eJd, tz),
        ...extra,
      };

  List<Map<String, Object?>> _matchPushkara(
    List<Map<String, Object>> tithis,
    List<Map<String, Object>> naks,
    int dayIdx,
    List<int> targetsT,
    List<int> targetsN,
    String tz,
  ) {
    if (!pushkaraWeekdays.contains(dayIdx)) {
      return [];
    }
    final windows = <Map<String, Object?>>[];
    for (final t in tithis) {
      if (targetsT.contains(t['phase_index'])) {
        for (final n in naks) {
          if (targetsN.contains(n['index'])) {
            final sJd =
                pyMax(t['start_jd']! as double, n['start_jd']! as double);
            final eJd = pyMin(t['end_jd']! as double, n['end_jd']! as double);
            if (sJd < eJd) {
              windows.add(
                _span(sJd, eJd, tz, {
                  'tithi': t['name'],
                  'nakshatra': n['name'],
                }),
              );
            }
          }
        }
      }
    }
    return windows;
  }

  List<Map<String, Object?>> _matchRaviYoga(
    List<Map<String, Object>> moonNaks,
    List<Map<String, Object>> sunNaks,
    String tz,
  ) {
    final windows = <Map<String, Object?>>[];
    for (final m in moonNaks) {
      for (final s in sunNaks) {
        final sJd = pyMax(m['start_jd']! as double, s['start_jd']! as double);
        final eJd = pyMin(m['end_jd']! as double, s['end_jd']! as double);
        if (sJd < eJd) {
          final dist =
              pyIntMod((m['index']! as int) - (s['index']! as int) + 27, 27) +
                  1;
          if (raviYogaDistances.contains(dist)) {
            windows.add(
              _span(sJd, eJd, tz, {
                'nakshatra': m['name'],
                'sun_nakshatra': s['name'],
                'distance_from_sun_nakshatra': dist,
              }),
            );
          }
        }
      }
    }
    return windows;
  }

  List<Map<String, Object?>> _matchAadalVidaal(
    List<Map<String, Object>> moonNaks,
    List<Map<String, Object>> sunNaks,
    List<int> targets,
    String tz,
    String label,
  ) {
    final windows = <Map<String, Object?>>[];
    for (final m in moonNaks) {
      for (final s in sunNaks) {
        final sJd = pyMax(m['start_jd']! as double, s['start_jd']! as double);
        final eJd = pyMin(m['end_jd']! as double, s['end_jd']! as double);
        if (sJd < eJd) {
          final count =
              _countWithAbhijit(s['index']! as int, m['index']! as int);
          if (targets.contains(count)) {
            windows.add(
              _span(sJd, eJd, tz, {
                'nakshatra': m['name'],
                'sun_nakshatra': s['name'],
                'count_with_abhijit': count,
                'classification': label,
              }),
            );
          }
        }
      }
    }
    return windows;
  }

  List<Map<String, Object?>> _matchJwalamukhi(
    List<Map<String, Object>> tithis,
    List<Map<String, Object>> naks,
    String tz,
  ) {
    final windows = <Map<String, Object?>>[];
    for (final t in tithis) {
      final targets = jwalamukhiRules[t['phase_index']! as int];
      if (targets != null && targets.isNotEmpty) {
        for (final n in naks) {
          if (targets.contains(n['index'])) {
            final sJd =
                pyMax(t['start_jd']! as double, n['start_jd']! as double);
            final eJd = pyMin(t['end_jd']! as double, n['end_jd']! as double);
            if (sJd < eJd) {
              windows.add(
                _span(sJd, eJd, tz, {
                  'tithi': t['name'],
                  'nakshatra': n['name'],
                }),
              );
            }
          }
        }
      }
    }
    return windows;
  }

  int _countWithAbhijit(int sunIdx, int moonIdx) {
    final s = _listIndex(abhijitOrder, sunIdx);
    final e = _listIndex(abhijitOrder, moonIdx);
    if (s <= e) {
      return e - s + 1;
    }
    return abhijitOrder.length - s + e + 1;
  }

  Map<String, Object?> _buildPayload(
    String name,
    String basis,
    List<Map<String, Object?>> windows,
  ) =>
      {
        'name': name,
        'name_key': name,
        'basis': basis,
        'is_present': windows.isNotEmpty,
        'window_count': windows.length,
        'windows': windows,
      };

  Map<String, Object?>? _activeWindow(
    List<Map<String, Object?>> windows,
    double? currentJd,
  ) {
    if (windows.isEmpty) {
      return null;
    }
    if (currentJd == null) {
      return windows[0];
    }
    for (final w in windows) {
      if (pyFloatOf(_get(w, 'start_jd', 0)) <= currentJd &&
          currentJd < pyFloatOf(_get(w, 'end_jd', 0))) {
        return w;
      }
    }
    return windows[0];
  }
}
