/// Port of `astrology/panchanga/residences/vaasa_calculator.py`.
library;

import '../../astronomy/ephemeris.dart' show pyIntOf;
import '../../astronomy/sun_service.dart';
import '../../core/enums.dart';
import '../../core/py_compat.dart';

Object? _get(Map<String, Object?> m, String key, [Object? dflt]) =>
    m.containsKey(key) ? m[key] : dflt;

const String _fmt = '%d/%m/%Y %I:%M:%S %p';

/// Vaasa Calculator - Handles planetary residences (Shiva, Agni, Chandra,
/// Rahu, Yogini). Ported 1:1 from PHP panchang-core.
class VaasaCalculator {
  VaasaCalculator(this.sunService);

  final SunService sunService;

  static const Map<int, String> shivaVaasaLabels = {
    1: 'In Cemetery',
    2: 'With Gowri',
    3: 'In Assembly',
    4: 'At Work / Play',
    5: 'At Kailash',
    6: 'Mounted on Vrishabha (Nandi)',
    7: 'At Dinner / Meditation',
  };

  static const Map<int, String> shivaVaasaEffects = {
    1: 'Death / severe inauspiciousness',
    2: 'Happiness and wealth',
    3: 'Grief',
    4: 'Difficulty',
    5: 'Happiness',
    6: 'Success',
    7: 'Trouble / peeda',
  };

  static const Map<int, int> shivaVaasaMethod1 = {
    1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7, 8: 1, 9: 2, 10: 3, //
    11: 4, 12: 5, 13: 6, 14: 7, 15: 1, 16: 1, 17: 2, 18: 3, 19: 4, 20: 5,
    21: 6, 22: 7, 23: 1, 24: 2, 25: 3, 26: 4, 27: 5, 28: 6, 29: 7, 30: 2,
  };

  static const Map<int, int> shivaVaasaMethod2 = {
    0: 1, 1: 5, 2: 2, 3: 6, 4: 3, 5: 7, 6: 4, //
  };

  static const Map<int, String> agniVaasaLabels = {
    1: 'Prithvi (Earth)',
    2: 'Akaasha (Space)',
    3: 'Paathaala (Nadir)',
  };

  static const Map<int, String> agniVaasaEffects = {
    1: 'Bestows comfort',
    2: 'Life threatening / highly adverse',
    3: 'Destroys wealth',
  };

  static const List<int> yoginiVaasaMap = [
    0, 3, 7, 5, 1, 2, 5, 6, 0, 3, 7, 5, 1, 2, 5, //
    0, 3, 7, 5, 1, 2, 5, 6, 0, 3, 7, 5, 1, 2, 6,
  ];

  static const Map<int, String> chandraVaasaPadaAbodes = {
    1: 'Deva',
    2: 'Nara',
    3: 'Pashava',
    4: 'Rakshasa',
  };

  static const Map<int, String> chandraVaasaPadaQuality = {
    1: 'Auspicious',
    2: 'Neutral',
    3: 'Mixed',
    4: 'Inauspicious',
  };

  static const Map<int, String> chandraVaasaRashiDirections = {
    0: 'East', 1: 'South', 2: 'West', 3: 'North', //
    4: 'East', 5: 'South', 6: 'West', 7: 'North',
    8: 'East', 9: 'South', 10: 'West', 11: 'North',
  };

  static const Map<int, String> directionLabels = {
    0: 'East',
    1: 'South',
    2: 'West',
    3: 'North',
    4: 'South-West',
    5: 'North-West',
    6: 'North-East',
    7: 'South-East',
  };

  static const Map<int, String> _rahuDirectionMap = {
    0: 'South-West',
    1: 'East',
    2: 'North',
    3: 'North-West',
    4: 'South-East',
    5: 'South-East',
    6: 'East',
  };

  String _fmtJd(Object? jd, String tz) =>
      sunService.jdToDatetimePublic(pyFloatOf(jd), tz).strftime(_fmt);

  Map<String, Object?> _shivaMethod(int idx) => {
        'index': idx,
        'state': idx == 6
            ? 'Mounted on the Bull (Nandi)'
            : pyMapGet(shivaVaasaLabels, idx),
        'state_key': pyMapGet(shivaVaasaLabels, idx),
        'effect': pyMapGet(shivaVaasaEffects, idx),
        'effect_key': pyMapGet(shivaVaasaEffects, idx),
      };

  Map<String, Object?> calculateShivaVaasa(
    int tithiNumber,
    double tithiEndJd,
    String tz,
  ) {
    final m1Idx = shivaVaasaMethod1[tithiNumber] ?? 1;
    final m2Idx = shivaVaasaMethod2[pyIntMod(tithiNumber * 2 + 5, 7)] ?? 1;

    final validUntilDt = sunService.jdToDatetimePublic(tithiEndJd, tz);

    return {
      'tithi_number': tithiNumber,
      'tithi_name': Tithi.of(tithiNumber).getName(),
      'valid_until': validUntilDt.strftime(_fmt),
      'valid_until_jd': tithiEndJd,
      'method_1': _shivaMethod(m1Idx),
      'method_2': _shivaMethod(m2Idx),
    };
  }

  Map<String, Object?> calculateAgniVaasa(
    int tithiNumber,
    int weekdayIndex,
    double tithiEndJd,
    String tz,
  ) {
    final idx =
        const [1, 2, 3, 1][pyIntMod(tithiNumber + 1 + (weekdayIndex + 1), 4)];
    final validUntilDt = sunService.jdToDatetimePublic(tithiEndJd, tz);

    return {
      'tithi_number': tithiNumber,
      'tithi_name': Tithi.of(tithiNumber).getName(),
      'weekday': Vara.of(weekdayIndex).getName(),
      'index': idx,
      'state': agniVaasaLabels[idx],
      'state_key': agniVaasaLabels[idx],
      'effect': agniVaasaEffects[idx],
      'effect_key': agniVaasaEffects[idx],
      'valid_until': validUntilDt.strftime(_fmt),
      'valid_until_jd': tithiEndJd,
    };
  }

  Map<String, Object?> calculateChandraVaasa(
    List<Map<String, Object?>> padaIntervals,
    String tz, {
    double? moonLongitude,
    double? currentJd,
  }) {
    final windows = <Map<String, Object?>>[];
    for (final interval in padaIntervals) {
      final pada = pyIntOf(pyMapGet(interval, 'pada')!);
      final abode = pyMapGet(chandraVaasaPadaAbodes, pada);
      final quality = pyMapGet(chandraVaasaPadaQuality, pada);

      windows.add({
        'abode': abode,
        'abode_key': abode,
        'quality': quality,
        'quality_key': quality,
        'nakshatra': pyMapGet(interval, 'nakshatra'),
        'nakshatra_index': pyMapGet(interval, 'nakshatra_index'),
        'pada': pada,
        'start_jd': pyMapGet(interval, 'start_jd'),
        'end_jd': pyMapGet(interval, 'end_jd'),
        'start': _fmtJd(pyMapGet(interval, 'start_jd'), tz),
        'end': _fmtJd(pyMapGet(interval, 'end_jd'), tz),
      });
    }

    final dirWindows = _buildChandraVaasaDirectionWindows(padaIntervals, tz);

    var moonSignIdx = -1;
    if (moonLongitude != null) {
      moonSignIdx = pyInt(pyFloorDiv(moonLongitude, 30));
    } else if (dirWindows.isNotEmpty) {
      moonSignIdx = dirWindows[0]['moon_sign_index']! as int;
    } else if (padaIntervals.isNotEmpty) {
      moonSignIdx = _inferMoonSignIndexFromPadaInterval(padaIntervals[0]);
    }

    final direction = chandraVaasaRashiDirections[moonSignIdx] ?? 'None';

    return {
      'rule_system': 'moon_rashi_direction_4_direction',
      'source_family': 'drik_nivas_shool_panchang_style',
      'is_complete_system': true,
      'moon_sign_index': moonSignIdx,
      'moon_sign': 0 <= moonSignIdx && moonSignIdx <= 11
          ? Rasi.of(moonSignIdx).getName()
          : null,
      'direction': direction,
      'direction_key': direction,
      'current': _activeWindow(dirWindows, currentJd),
      'window_count': dirWindows.length,
      'windows': dirWindows,
      'nakshatra_pada_vaasa': {
        'rule_system': 'nakshatra_pada_abode_4_part',
        'source_family': 'modern_nivas_shool_panchang_style',
        'current': _activeWindow(windows, currentJd),
        'window_count': windows.length,
        'windows': windows,
      },
    };
  }

  Map<String, Object?> calculateRahuVaasa(int weekdayIndex) {
    final direction = _rahuDirectionMap[weekdayIndex] ?? 'None';

    return {
      'rule_system': 'weekday_rahu_direction_7_day',
      'is_complete_system': true,
      'weekday': Vara.of(weekdayIndex).getName(),
      'direction': direction,
      'direction_key': direction,
      'guidance':
          'Rahu is considered to reside in the indicated direction for this weekday.',
    };
  }

  Map<String, Object?> calculateYoginiVaasa(int tithiNumber) {
    final idx = pyIntMod(tithiNumber - 1, 30);
    final dirIdx = yoginiVaasaMap[idx];
    final direction = directionLabels[dirIdx];

    return {
      'tithi_number': tithiNumber,
      'tithi_name': Tithi.of(tithiNumber).getName(),
      'direction_index': dirIdx,
      'direction': direction,
      'direction_key': direction,
    };
  }

  int _inferMoonSignIndexFromPadaInterval(Map<String, Object?> interval) {
    if (interval.isEmpty) {
      return -1;
    }
    final nakIdx = pyIntOf(_get(interval, 'nakshatra_index', 0)!);
    final pada = pyIntOf(_get(interval, 'pada', 1)!).clamp(1, 4);
    final absPadaIdx = nakIdx * 4 + (pada - 1);
    return pyIntMod(pyIntFloorDiv(absPadaIdx, 9), 12);
  }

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

  List<Map<String, Object?>> _buildChandraVaasaDirectionWindows(
    List<Map<String, Object?>> padaIntervals,
    String tz,
  ) {
    final windows = <Map<String, Object?>>[];
    for (final interval in padaIntervals) {
      if (!interval.containsKey('start_jd') ||
          !interval.containsKey('end_jd')) {
        continue;
      }

      final moonSignIdx = _inferMoonSignIndexFromPadaInterval(interval);
      if (!(0 <= moonSignIdx && moonSignIdx <= 11)) {
        continue;
      }

      final direction = chandraVaasaRashiDirections[moonSignIdx]!;

      if (windows.isNotEmpty &&
          windows.last['moon_sign_index'] == moonSignIdx &&
          windows.last['direction_key'] == direction) {
        windows.last['end_jd'] = pyFloatOf(interval['end_jd']);
        windows.last['end'] = _fmtJd(interval['end_jd'], tz);
        continue;
      }

      windows.add({
        'moon_sign_index': moonSignIdx,
        'moon_sign': Rasi.of(moonSignIdx).getName(),
        'direction': direction,
        'direction_key': direction,
        'start_jd': pyFloatOf(interval['start_jd']),
        'end_jd': pyFloatOf(interval['end_jd']),
        'start': _fmtJd(interval['start_jd'], tz),
        'end': _fmtJd(interval['end_jd'], tz),
      });
    }
    return windows;
  }
}
