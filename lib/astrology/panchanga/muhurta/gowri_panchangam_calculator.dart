/// Port of `astrology/panchanga/muhurta/gowri_panchangam_calculator.py`.
library;

import '../../core/core.dart' show formatDateTime;
import '../../core/py_compat.dart';

/// `int(dt.timestamp())`.
int _ts(PyDateTime dt) => pyInt(dt.timestamp());

const _labelsDay = [
  ['Uthi', 'Amirdha', 'Rogam', 'Laabam', 'Dhanam', 'Sugam', 'Soram', 'Visham'],
  ['Amirdha', 'Visham', 'Rogam', 'Laabam', 'Dhanam', 'Sugam', 'Soram', 'Uthi'],
  ['Rogam', 'Laabam', 'Dhanam', 'Sugam', 'Soram', 'Uthi', 'Visham', 'Amirdha'],
  ['Laabam', 'Dhanam', 'Sugam', 'Soram', 'Visham', 'Uthi', 'Amirdha', 'Rogam'],
  ['Dhanam', 'Sugam', 'Soram', 'Uthi', 'Amirdha', 'Visham', 'Rogam', 'Laabam'],
  ['Sugam', 'Soram', 'Uthi', 'Visham', 'Amirdha', 'Rogam', 'Laabam', 'Dhanam'],
  ['Soram', 'Uthi', 'Visham', 'Amirdha', 'Rogam', 'Laabam', 'Dhanam', 'Sugam'],
];

const _labelsNight = [
  ['Dhanam', 'Sugam', 'Soram', 'Visham', 'Uthi', 'Amirdha', 'Rogam', 'Laabam'],
  ['Sugam', 'Soram', 'Uthi', 'Amirdha', 'Visham', 'Rogam', 'Laabam', 'Dhanam'],
  ['Soram', 'Uthi', 'Visham', 'Amirdha', 'Rogam', 'Laabam', 'Dhanam', 'Sugam'],
  ['Uthi', 'Amirdha', 'Rogam', 'Laabam', 'Dhanam', 'Sugam', 'Soram', 'Visham'],
  ['Amirdha', 'Visham', 'Rogam', 'Laabam', 'Dhanam', 'Sugam', 'Soram', 'Uthi'],
  ['Rogam', 'Laabam', 'Dhanam', 'Sugam', 'Soram', 'Uthi', 'Visham', 'Amirdha'],
  ['Laabam', 'Dhanam', 'Sugam', 'Soram', 'Uthi', 'Visham', 'Amirdha', 'Soram'],
];

const _gowriLabelsEn = <String, Map<String, Object>>{
  'Amirdha': {'quality': 'best', 'is_auspicious': true},
  'Dhanam': {'quality': 'wealth', 'is_auspicious': true},
  'Uthi': {'quality': 'good', 'is_auspicious': true},
  'Laabam': {'quality': 'gain', 'is_auspicious': true},
  'Sugam': {'quality': 'good', 'is_auspicious': true},
  'Rogam': {'quality': 'evil', 'is_auspicious': false},
  'Soram': {'quality': 'bad', 'is_auspicious': false},
  'Visham': {'quality': 'bad', 'is_auspicious': false},
};

/// Gowri Panchangam Calculator - Handles South Indian regional
/// calculations. Ported 1:1 from PHP panchang-core.
class GowriPanchangamCalculator {
  static const List<String> weekdayPlanetOrder = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ];

  Map<String, Object?> calculateGowriPanchangam(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) {
    final dayDuration = (_ts(sunset) - _ts(sunrise)) / 8.0;
    final nightDuration = (_ts(nextSunrise) - _ts(sunset)) / 8.0;

    final dayRows = <Map<String, Object?>>[];
    final labelsDay = pyListIndex(_labelsDay, varaIdx);

    for (var idx = 0; idx < labelsDay.length; idx++) {
      final lbl = labelsDay[idx];
      final start = _addFloatSeconds(sunrise, idx * dayDuration);
      dayRows.add(_buildTimedRow(start, dayDuration, {
        'division': idx + 1,
        'label': lbl,
        'quality': _gowriLabelsEn[lbl]!['quality'],
        'is_auspicious': _gowriLabelsEn[lbl]!['is_auspicious'],
        'is_day': true,
      }));
    }

    final nightRows = <Map<String, Object?>>[];
    final labelsNight = pyListIndex(_labelsNight, varaIdx);

    for (var idx = 0; idx < labelsNight.length; idx++) {
      final lbl = labelsNight[idx];
      final start = _addFloatSeconds(sunset, idx * nightDuration);
      nightRows.add(_buildTimedRow(start, nightDuration, {
        'division': idx + 1,
        'label': lbl,
        'quality': _gowriLabelsEn[lbl]!['quality'],
        'is_auspicious': _gowriLabelsEn[lbl]!['is_auspicious'],
        'is_day': false,
      }));
    }

    return {
      'source': 'Published Gowri/Pambu table convention',
      'day': dayRows,
      'night': nightRows,
      'auspicious_labels': ['Amirdha', 'Dhanam', 'Uthi', 'Laabam', 'Sugam'],
      'inauspicious_labels': ['Rogam', 'Soram', 'Visham'],
    };
  }

  Map<String, Object?> calculateKalaVela(
    PyDateTime sunrise,
    PyDateTime sunset,
    PyDateTime nextSunrise,
    int varaIdx,
  ) {
    final dayDuration = (_ts(sunset) - _ts(sunrise)) / 8.0;
    final nightDuration = (_ts(nextSunrise) - _ts(sunset)) / 8.0;

    final dayPortions = <Map<String, Object?>>[];
    for (var i = 0; i < 8; i++) {
      final start = _addFloatSeconds(sunrise, i * dayDuration);
      final planet =
          i < 7 ? weekdayPlanetOrder[pyIntMod(varaIdx + i, 7)] : null;
      dayPortions.add(_buildTimedRow(start, dayDuration, {
        'division': i + 1,
        'planetary_lord': planet,
        'is_optional_eighth_portion': i == 7,
        'planetary_lord_en': planet,
      }));
    }

    final nightPortions = <Map<String, Object?>>[];
    for (var i = 0; i < 8; i++) {
      final start = _addFloatSeconds(sunset, i * nightDuration);
      final planet =
          i < 7 ? weekdayPlanetOrder[pyIntMod(varaIdx + 4 + i, 7)] : null;
      nightPortions.add(_buildTimedRow(start, nightDuration, {
        'division': i + 1,
        'planetary_lord': planet,
        'is_optional_eighth_portion': i == 7,
        'planetary_lord_en': planet,
      }));
    }

    return {
      'named_kala_velas': {
        'kala': _extractKalaVelaWindows('Sun', dayPortions, nightPortions),
        'mrityu': _extractKalaVelaWindows('Mars', dayPortions, nightPortions),
        'ardhaprahara':
            _extractKalaVelaWindows('Mercury', dayPortions, nightPortions),
        'yamaghantaka':
            _extractKalaVelaWindows('Jupiter', dayPortions, nightPortions),
        'gulika': _extractKalaVelaWindows('Saturn', dayPortions, nightPortions),
      },
      'day': dayPortions,
      'night': nightPortions,
    };
  }

  List<Map<String, Object?>> _extractKalaVelaWindows(
    String planet,
    List<Map<String, Object?>> dayPortions,
    List<Map<String, Object?>> nightPortions,
  ) {
    final matches = <Map<String, Object?>>[];
    for (final portion in [...dayPortions, ...nightPortions]) {
      if (portion['planetary_lord_en'] == planet) {
        matches.add({
          'division': portion['division'],
          'start': portion['start'],
          'end': portion['end'],
          'start_iso': portion['start_iso'],
          'end_iso': portion['end_iso'],
        });
      }
    }
    return matches;
  }

  PyDateTime _addFloatSeconds(PyDateTime dt, double seconds) {
    final whole = pyInt(seconds);
    final fraction = seconds - whole;
    return dt.addMicros(
      pyTimedeltaMicros(
        seconds: whole,
        microseconds: pyInt(fraction * 1000000),
      ),
    );
  }

  Map<String, Object?> _buildTimedRow(
    PyDateTime start,
    double duration,
    Map<String, Object?> payload,
  ) {
    final end = _addFloatSeconds(start, duration);
    return {
      ...payload,
      'start': start.strftime('%I:%M:%S %p'),
      'end': end.strftime('%I:%M:%S %p'),
      'start_iso': formatDateTime(start),
      'end_iso': formatDateTime(end),
      'duration_seconds': duration,
    };
  }
}
