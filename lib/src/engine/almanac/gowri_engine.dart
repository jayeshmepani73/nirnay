import 'package:intl/intl.dart';

/// South-Indian Gowri table and upagraha Kala Velas.
///
/// Mirrors `Muhurta/Regional/GowriPanchangamCalculator.php`.
/// Weekday index is 0 = Sunday.
class GowriEngine {
  static final DateFormat _time = DateFormat('hh:mm:ss a');
  static final DateFormat _iso = DateFormat('dd/MM/yyyy hh:mm:ss a');

  static const _planets = [
    'Sun',
    'Moon',
    'Mars',
    'Mercury',
    'Jupiter',
    'Venus',
    'Saturn',
  ];

  static const _quality = {
    'Amirdha': ('best', true),
    'Dhanam': ('wealth', true),
    'Uthi': ('good', true),
    'Laabam': ('gain', true),
    'Sugam': ('good', true),
    'Rogam': ('evil', false),
    'Soram': ('bad', false),
    'Visham': ('bad', false),
  };

  static const _dayLabels = [
    [
      'Uthi',
      'Amirdha',
      'Rogam',
      'Laabam',
      'Dhanam',
      'Sugam',
      'Soram',
      'Visham'
    ],
    [
      'Amirdha',
      'Visham',
      'Rogam',
      'Laabam',
      'Dhanam',
      'Sugam',
      'Soram',
      'Uthi'
    ],
    [
      'Rogam',
      'Laabam',
      'Dhanam',
      'Sugam',
      'Soram',
      'Uthi',
      'Visham',
      'Amirdha'
    ],
    [
      'Laabam',
      'Dhanam',
      'Sugam',
      'Soram',
      'Visham',
      'Uthi',
      'Amirdha',
      'Rogam'
    ],
    [
      'Dhanam',
      'Sugam',
      'Soram',
      'Uthi',
      'Amirdha',
      'Visham',
      'Rogam',
      'Laabam'
    ],
    [
      'Sugam',
      'Soram',
      'Uthi',
      'Visham',
      'Amirdha',
      'Rogam',
      'Laabam',
      'Dhanam'
    ],
    [
      'Soram',
      'Uthi',
      'Visham',
      'Amirdha',
      'Rogam',
      'Laabam',
      'Dhanam',
      'Sugam'
    ],
  ];

  static const _nightLabels = [
    [
      'Dhanam',
      'Sugam',
      'Soram',
      'Visham',
      'Uthi',
      'Amirdha',
      'Rogam',
      'Laabam'
    ],
    [
      'Sugam',
      'Soram',
      'Uthi',
      'Amirdha',
      'Visham',
      'Rogam',
      'Laabam',
      'Dhanam'
    ],
    [
      'Soram',
      'Uthi',
      'Visham',
      'Amirdha',
      'Rogam',
      'Laabam',
      'Dhanam',
      'Sugam'
    ],
    [
      'Uthi',
      'Amirdha',
      'Rogam',
      'Laabam',
      'Dhanam',
      'Sugam',
      'Soram',
      'Visham'
    ],
    [
      'Amirdha',
      'Visham',
      'Rogam',
      'Laabam',
      'Dhanam',
      'Sugam',
      'Soram',
      'Uthi'
    ],
    [
      'Rogam',
      'Laabam',
      'Dhanam',
      'Sugam',
      'Soram',
      'Uthi',
      'Visham',
      'Amirdha'
    ],
    [
      'Laabam',
      'Dhanam',
      'Sugam',
      'Soram',
      'Uthi',
      'Visham',
      'Amirdha',
      'Soram'
    ],
  ];

  static Map<String, dynamic> calculateGowri({
    required DateTime sunrise,
    required DateTime sunset,
    required DateTime nextSunrise,
    required int weekdayIndex,
  }) {
    final daySeconds =
        sunset.difference(sunrise).inMicroseconds / 1000000.0 / 8.0;
    final nightSeconds =
        nextSunrise.difference(sunset).inMicroseconds / 1000000.0 / 8.0;
    final dayLabels = _dayLabels[weekdayIndex.clamp(0, 6)];
    final nightLabels = _nightLabels[weekdayIndex.clamp(0, 6)];

    final day = <Map<String, dynamic>>[];
    final night = <Map<String, dynamic>>[];
    for (var i = 0; i < 8; i++) {
      final meta = _quality[dayLabels[i]]!;
      day.add(_row(sunrise.add(_micro(i * daySeconds)), daySeconds, {
        'division': i + 1,
        'label': dayLabels[i],
        'quality': meta.$1,
        'is_auspicious': meta.$2,
        'is_day': true,
      }));
      final nightMeta = _quality[nightLabels[i]]!;
      night.add(_row(sunset.add(_micro(i * nightSeconds)), nightSeconds, {
        'division': i + 1,
        'label': nightLabels[i],
        'quality': nightMeta.$1,
        'is_auspicious': nightMeta.$2,
        'is_day': false,
      }));
    }

    return {
      'source': 'Published Gowri/Pambu table convention',
      'day': day,
      'night': night,
      'auspicious_labels': ['Amirdha', 'Dhanam', 'Uthi', 'Laabam', 'Sugam'],
      'inauspicious_labels': ['Rogam', 'Soram', 'Visham'],
    };
  }

  static Map<String, dynamic> calculateKalaVela({
    required DateTime sunrise,
    required DateTime sunset,
    required DateTime nextSunrise,
    required int weekdayIndex,
  }) {
    final daySeconds =
        sunset.difference(sunrise).inMicroseconds / 1000000.0 / 8.0;
    final nightSeconds =
        nextSunrise.difference(sunset).inMicroseconds / 1000000.0 / 8.0;
    final day = <Map<String, dynamic>>[];
    final night = <Map<String, dynamic>>[];
    for (var i = 0; i < 8; i++) {
      final dayPlanet = i < 7 ? _planets[(weekdayIndex + i) % 7] : null;
      day.add(_row(sunrise.add(_micro(i * daySeconds)), daySeconds, {
        'division': i + 1,
        'planetary_lord': dayPlanet,
        'planetary_lord_en': dayPlanet,
        'is_optional_eighth_portion': i == 7,
      }));
      final nightPlanet = i < 7 ? _planets[(weekdayIndex + 4 + i) % 7] : null;
      night.add(_row(sunset.add(_micro(i * nightSeconds)), nightSeconds, {
        'division': i + 1,
        'planetary_lord': nightPlanet,
        'planetary_lord_en': nightPlanet,
        'is_optional_eighth_portion': i == 7,
      }));
    }

    List<Map<String, dynamic>> named(String planet) {
      final matches = <Map<String, dynamic>>[];
      for (final portion in [...day, ...night]) {
        if (portion['planetary_lord_en'] != planet) continue;
        matches.add({
          'division': portion['division'],
          'start': portion['start'],
          'end': portion['end'],
          'start_iso': portion['start_iso'],
          'end_iso': portion['end_iso'],
        });
      }
      return matches;
    }

    return {
      'named_kala_velas': {
        'kala': named('Sun'),
        'mrityu': named('Mars'),
        'ardhaprahara': named('Mercury'),
        'yamaghantaka': named('Jupiter'),
        'gulika': named('Saturn'),
      },
      'day': day,
      'night': night,
    };
  }

  static Map<String, dynamic> _row(
    DateTime start,
    double durationSeconds,
    Map<String, dynamic> payload,
  ) {
    final end = start.add(_micro(durationSeconds));
    return {
      ...payload,
      'start': _time.format(start),
      'end': _time.format(end),
      'start_iso': _iso.format(start),
      'end_iso': _iso.format(end),
      'duration_seconds': durationSeconds,
    };
  }

  static Duration _micro(double seconds) =>
      Duration(microseconds: (seconds * 1000000).round());
}
