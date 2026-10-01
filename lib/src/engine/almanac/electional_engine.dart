import 'dart:math' as math;

// Weekday 0 = Sunday. Display strings are the English Localization source text.

const List<String> weekdayNames = <String>[
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

const List<String> tithiNames = <String>[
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

const List<String> nakshatraNames = <String>[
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

const List<String> rasiNames = <String>[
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

const List<String> yogaNames = <String>[
  'Vishkumbha',
  'Priti',
  'Ayushman',
  'Saubhagya',
  'Shobhana',
  'Atiganda',
  'Sukarma',
  'Dhriti',
  'Shula',
  'Ganda',
  'Vriddhi',
  'Dhruva',
  'Vyaghata',
  'Harshana',
  'Vajra',
  'Siddhi',
  'Vyatipata',
  'Variyana',
  'Parigha',
  'Shiva',
  'Siddha',
  'Sadhya',
  'Shubha',
  'Shukla',
  'Brahma',
  'Indra',
  'Vaidhriti',
];

const double secondsPerHour = 3600;
const double _panchakStepDays = 1 / 24;
const double _jdUnixEpoch = 2440587.5;

String weekdayName(int weekdayIndex) {
  final slot = _positiveMod(weekdayIndex, 7);
  return weekdayNames[slot];
}

String tithiName(int tithiNumber) {
  if (tithiNumber < 1 || tithiNumber > 30) {
    return 'Tithi $tithiNumber';
  }
  return tithiNames[tithiNumber];
}

String nakshatraName(int nakshatraIndex) =>
    nakshatraNames[_positiveMod(nakshatraIndex, 27)];

String rasiName(int signIndex) => rasiNames[_positiveMod(signIndex, 12)];

String yogaNameFromIndex(int yogaIndex) {
  final slot = yogaIndex - 1;
  if (slot < 0 || slot >= yogaNames.length) {
    return 'Yoga $yogaIndex';
  }
  return yogaNames[slot];
}

String localizeNakshatraName(String englishName) {
  final needle = englishName.toLowerCase();
  for (final name in nakshatraNames) {
    if (name.toLowerCase() == needle) {
      return name;
    }
  }
  return englishName;
}

String localizeRasiName(String englishName) {
  final needle = englishName.toLowerCase();
  for (final name in rasiNames) {
    if (name.toLowerCase() == needle) {
      return name;
    }
  }
  return englishName;
}

int _positiveMod(int value, int modulus) {
  final remainder = value % modulus;
  return remainder < 0 ? remainder + modulus : remainder;
}

double normalizeDegrees(double degrees) {
  var value = degrees % 360;
  if (value < 0) {
    value += 360;
  }
  return value;
}

int signIndexFromLongitude(double longitude) => (longitude / 30).floor() % 12;

double angularDistance(double first, double second) {
  var diff = (first - second).abs() % 360;
  if (diff > 180) {
    diff = 360 - diff;
  }
  return diff;
}

Duration resolveUtcOffset(
  String tz, [
  Duration fallback = const Duration(hours: 5, minutes: 30),
]) {
  final key = tz.trim();
  final lower = key.toLowerCase();
  if (lower == 'asia/kolkata' || lower == 'asia/calcutta' || lower == 'ist') {
    return const Duration(hours: 5, minutes: 30);
  }
  if (lower == 'utc' ||
      lower == 'gmt' ||
      lower == 'etc/utc' ||
      lower == 'etc/gmt') {
    return Duration.zero;
  }
  final match =
      RegExp(r'^(?:UTC|GMT)?([+-])(\d{1,2})(?::?(\d{2}))?$').firstMatch(key);
  if (match == null) {
    return fallback;
  }
  final sign = match.group(1) == '-' ? -1 : 1;
  final hours = int.parse(match.group(2)!);
  final minutes = int.parse(match.group(3) ?? '0');
  return Duration(hours: sign * hours, minutes: sign * minutes);
}

DateTime civilFromJd(double jd, Duration utcOffset) {
  final unixSeconds = (jd - _jdUnixEpoch) * 86400;
  var wholeSeconds = unixSeconds.floor();
  var microseconds = ((unixSeconds - wholeSeconds) * 1000000).round();
  if (microseconds >= 1000000) {
    wholeSeconds += 1;
    microseconds -= 1000000;
  } else if (microseconds < 0) {
    wholeSeconds -= 1;
    microseconds += 1000000;
  }
  final utc = DateTime.fromMicrosecondsSinceEpoch(
    wholeSeconds * 1000000 + microseconds,
    isUtc: true,
  );
  return utc.add(utcOffset);
}

int weekdayIndexFromJd(double jd, Duration utcOffset) =>
    civilFromJd(jd, utcOffset).weekday % 7;

String formatIndian12hFromJd(double jd, Duration utcOffset) =>
    _formatCivil(civilFromJd(jd, utcOffset));

String _formatCivil(DateTime local) {
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final year = local.year.toString().padLeft(4, '0');
  final hour24 = local.hour;
  final isAm = hour24 < 12;
  var hour12 = hour24 % 12;
  if (hour12 == 0) {
    hour12 = 12;
  }
  final hour = hour12.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  final second = local.second.toString().padLeft(2, '0');
  final suffix = isAm ? 'AM' : 'PM';
  return '$day/$month/$year $hour:$minute:$second $suffix';
}

double? _asDouble(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return null;
}

double? _numericBoundary(Map<dynamic, dynamic> window, String key) {
  final explicit = _asDouble(window['${key}_jd']);
  if (explicit != null) {
    return explicit;
  }
  final plain = window[key];
  if (plain is num) {
    return plain.toDouble();
  }
  return null;
}

int _asInt(Object? value, int fallback) {
  if (value is num) {
    return value.toInt();
  }
  return fallback;
}

DateTime? _parseDisplayDateTime(String value) {
  final trimmed = value.trim();
  final clock = RegExp(
    r'^(\d{2})/(\d{2})/(\d{4}) (\d{2}):(\d{2}):(\d{2})(?: (AM|PM))?$',
  ).firstMatch(trimmed);
  if (clock == null) {
    return null;
  }
  var hour = int.parse(clock.group(4)!);
  final marker = clock.group(7);
  if (marker == 'AM' && hour == 12) {
    hour = 0;
  } else if (marker == 'PM' && hour != 12) {
    hour += 12;
  }
  return DateTime.utc(
    int.parse(clock.group(3)!),
    int.parse(clock.group(2)!),
    int.parse(clock.group(1)!),
    hour,
    int.parse(clock.group(5)!),
    int.parse(clock.group(6)!),
  );
}

DateTime? _civilBoundary(Map<dynamic, dynamic> window, String key) {
  final iso = window['${key}_iso'];
  if (iso is String && iso.isNotEmpty) {
    return _parseDisplayDateTime(iso);
  }
  final plain = window[key];
  if (plain is String && plain.isNotEmpty) {
    return _parseDisplayDateTime(plain);
  }
  return null;
}

bool _instantInWindow({
  required double? currentJd,
  required Duration utcOffset,
  double? startJd,
  double? endJd,
  DateTime? startCivil,
  DateTime? endCivil,
}) {
  if (currentJd == null) {
    return false;
  }
  if (startJd != null && endJd != null) {
    return currentJd >= startJd && currentJd < endJd;
  }
  if (startCivil != null && endCivil != null) {
    final at = civilFromJd(currentJd, utcOffset);
    return !at.isBefore(startCivil) && at.isBefore(endCivil);
  }
  return false;
}

bool _crossedForward(double before, double after, double target) {
  final start = normalizeDegrees(before);
  final end = normalizeDegrees(after);
  final wrapped = end < start && (start - end) > 180;
  if (target >= 360 || target == 0) {
    return wrapped;
  }
  final boundary = normalizeDegrees(target);
  if (!wrapped) {
    if (end < start) {
      return false;
    }
    return start < boundary && end >= boundary;
  }
  return start < boundary || end >= boundary;
}

double _refineCrossing(
  double before,
  double after,
  double target,
  double Function(double jd) moonLongitude,
) {
  var lo = before;
  var hi = after;
  for (var guard = 0; guard < 56; guard++) {
    if (hi - lo < 1e-8) {
      break;
    }
    final mid = (lo + hi) / 2;
    if (_crossedForward(moonLongitude(lo), moonLongitude(mid), target)) {
      hi = mid;
    } else {
      lo = mid;
    }
  }
  return hi;
}

double _findForwardCrossing(
  double jd,
  double target,
  double Function(double jd) moonLongitude,
) {
  const horizon = 8.0;
  var left = jd;
  var leftLongitude = moonLongitude(left);
  var right = jd;
  final limit = jd + horizon;
  while (right < limit) {
    right += _panchakStepDays;
    final rightLongitude = moonLongitude(right);
    if (_crossedForward(leftLongitude, rightLongitude, target)) {
      return _refineCrossing(left, right, target, moonLongitude);
    }
    left = right;
    leftLongitude = rightLongitude;
  }
  return limit;
}

double _findBackwardCrossing(
  double jd,
  double target,
  double Function(double jd) moonLongitude,
) {
  const horizon = 8.0;
  var right = jd;
  var rightLongitude = moonLongitude(right);
  var left = jd;
  final limit = jd - horizon;
  while (left > limit) {
    left -= _panchakStepDays;
    final leftLongitude = moonLongitude(left);
    if (_crossedForward(leftLongitude, rightLongitude, target)) {
      return _refineCrossing(left, right, target, moonLongitude);
    }
    right = left;
    rightLongitude = leftLongitude;
  }
  return limit;
}

bool _inLongitudeRange(double longitude, double rangeStart, double rangeEnd) {
  final normalized = normalizeDegrees(longitude);
  return normalized >= rangeStart && normalized < rangeEnd;
}

List<Map<String, dynamic>> _scanLongitudeRange(
  double jdStart,
  double jdEnd,
  double rangeStart,
  double rangeEnd,
  double Function(double jd) moonLongitude,
) {
  final windows = <Map<String, dynamic>>[];
  var cursor = jdStart;
  for (var guard = 0; guard < 4 && cursor < jdEnd; guard++) {
    final longitude = normalizeDegrees(moonLongitude(cursor + 0.000001));
    if (_inLongitudeRange(longitude, rangeStart, rangeEnd)) {
      final trueStart =
          _findBackwardCrossing(cursor, rangeStart, moonLongitude);
      final endJd = _findForwardCrossing(cursor, rangeEnd, moonLongitude);
      final segmentEnd = math.min(endJd, jdEnd);
      windows.add(<String, dynamic>{
        'start_jd': trueStart,
        'end_jd': endJd,
        'visible_start_jd': cursor,
        'visible_end_jd': segmentEnd,
      });
      cursor = segmentEnd + 0.000001;
      continue;
    }
    final target = longitude < rangeStart ? rangeStart : rangeEnd;
    final nextJd = _findForwardCrossing(cursor, target, moonLongitude);
    if (nextJd <= cursor || nextJd >= jdEnd) {
      break;
    }
    final endJd = _findForwardCrossing(nextJd, rangeEnd, moonLongitude);
    final segmentEnd = math.min(endJd, jdEnd);
    windows.add(<String, dynamic>{
      'start_jd': nextJd,
      'end_jd': endJd,
      'visible_start_jd': math.max(nextJd, jdStart),
      'visible_end_jd': segmentEnd,
    });
    cursor = segmentEnd + 0.000001;
  }
  return windows;
}

List<Map<String, dynamic>> collectNakshatraIntervals(
  double jdStart,
  double jdEnd,
  double Function(double jd) moonLongitude,
) {
  final intervals = <Map<String, dynamic>>[];
  var cursor = jdStart;
  const span = 360 / 27;
  for (var guard = 0; guard < 4 && cursor < jdEnd; guard++) {
    final longitude = normalizeDegrees(moonLongitude(cursor + 0.000001));
    final index = (longitude / span).floor() % 27;
    final startAngle = index * span;
    final endAngle = (index + 1) * span;
    final startJd = _findBackwardCrossing(cursor, startAngle, moonLongitude);
    final endJd = _findForwardCrossing(
        cursor, endAngle >= 360 ? 360 : endAngle, moonLongitude);
    intervals.add(<String, dynamic>{
      'index': index,
      'name': nakshatraName(index),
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

List<Map<String, dynamic>> collectNakshatraPadaIntervals(
  double jdStart,
  double jdEnd,
  double Function(double jd) moonLongitude,
) {
  final intervals = <Map<String, dynamic>>[];
  var cursor = jdStart;
  const span = 360 / 27;
  const padaSpan = span / 4;
  for (var guard = 0; guard < 12 && cursor < jdEnd; guard++) {
    final longitude = normalizeDegrees(moonLongitude(cursor + 0.000001));
    final nakshatraIndex = (longitude / span).floor().clamp(0, 26);
    final nakshatraStart = nakshatraIndex * span;
    var pada = ((longitude - nakshatraStart) / padaSpan).floor() + 1;
    if (pada < 1) {
      pada = 1;
    }
    if (pada > 4) {
      pada = 4;
    }
    final startAngle = nakshatraStart + ((pada - 1) * padaSpan);
    var targetAngle = nakshatraStart + (pada * padaSpan);
    if (targetAngle >= 360) {
      targetAngle = 360;
    }
    final startJd = _findBackwardCrossing(cursor, startAngle, moonLongitude);
    final endJd = _findForwardCrossing(cursor, targetAngle, moonLongitude);
    intervals.add(<String, dynamic>{
      'nakshatra_index': nakshatraIndex,
      'nakshatra': nakshatraName(nakshatraIndex),
      'pada': pada,
      'start_jd': startJd,
      'end_jd': endJd,
    });
    if (endJd <= cursor) {
      cursor += 0.05;
    } else {
      cursor = endJd + 0.000001;
    }
  }
  return intervals;
}

class _YatraDirectionRule {
  const _YatraDirectionRule({
    required this.direction,
    required this.tithis,
    required this.weekdays,
    required this.nakshatras,
    required this.lagnas,
  });

  final String direction;
  final List<int> tithis;
  final List<int> weekdays;
  final List<String> nakshatras;
  final List<String> lagnas;
}

/// Directional inauspiciousness: Disha Shool, Nakshatra Shool, and yatra screening.
class ShoolaCalculator {
  const ShoolaCalculator({
    this.utcOffset = const Duration(hours: 5, minutes: 30),
  });

  final Duration utcOffset;

  static const Map<String, List<int>> nakshatraShoolDirections =
      <String, List<int>>{
    'East': <int>[18, 21, 17],
    'West': <int>[3, 7],
    'North': <int>[12, 11],
    'South': <int>[24, 0, 5, 22],
  };

  static const List<_YatraDirectionRule> _yatraDirectionRules =
      <_YatraDirectionRule>[
    _YatraDirectionRule(
      direction: 'East',
      tithis: <int>[1, 9],
      weekdays: <int>[1, 6],
      nakshatras: <String>['Jyeshtha', 'Dhanishtha'],
      lagnas: <String>['Libra', 'Aquarius'],
    ),
    _YatraDirectionRule(
      direction: 'South-East',
      tithis: <int>[3, 11],
      weekdays: <int>[4, 6],
      nakshatras: <String>[],
      lagnas: <String>['Capricorn'],
    ),
    _YatraDirectionRule(
      direction: 'South',
      tithis: <int>[5, 13],
      weekdays: <int>[4],
      nakshatras: <String>['Ashwini', 'Shravana'],
      lagnas: <String>['Scorpio', 'Pisces'],
    ),
    _YatraDirectionRule(
      direction: 'South-West',
      tithis: <int>[4, 12],
      weekdays: <int>[1, 5],
      nakshatras: <String>[],
      lagnas: <String>['Cancer'],
    ),
    _YatraDirectionRule(
      direction: 'West',
      tithis: <int>[6, 14],
      weekdays: <int>[0, 5],
      nakshatras: <String>['Rohini', 'Pushya'],
      lagnas: <String>['Leo', 'Sagittarius'],
    ),
    _YatraDirectionRule(
      direction: 'North-West',
      tithis: <int>[7, 15],
      weekdays: <int>[0, 2],
      nakshatras: <String>[],
      lagnas: <String>['Aries'],
    ),
    _YatraDirectionRule(
      direction: 'North',
      tithis: <int>[2, 10],
      weekdays: <int>[2, 3],
      nakshatras: <String>['Purva Phalguni', 'Hasta'],
      lagnas: <String>['Taurus', 'Virgo'],
    ),
    _YatraDirectionRule(
      direction: 'North-East',
      tithis: <int>[8, 30],
      weekdays: <int>[3],
      nakshatras: <String>[],
      lagnas: <String>['Gemini'],
    ),
  ];

  static const List<String> yatraAuspiciousNakshatras = <String>[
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

  static const List<int> yatraAuspiciousTithis = <int>[2, 3, 5, 7, 10, 11, 13];

  static const Map<int, String> _dishaDirections = <int, String>{
    0: 'West',
    1: 'East',
    2: 'North',
    3: 'North',
    4: 'South',
    5: 'West',
    6: 'East',
  };

  Duration _offset(String tz) => resolveUtcOffset(tz, utcOffset);

  Map<String, dynamic> calculateDishaShool(int weekdayIndex) {
    final direction = _dishaDirections[weekdayIndex] ?? 'None';
    final hasDishaShool = direction != 'None';
    return <String, dynamic>{
      'weekday': weekdayName(weekdayIndex),
      'direction_to_avoid': direction,
      'direction_to_avoid_key': direction,
      'has_disha_shool': hasDishaShool,
      'is_safe_for_all_directions': !hasDishaShool,
      'guidance': hasDishaShool
          ? 'Avoid travel in the indicated direction if possible.'
          : 'No Disha Shool for this weekday.',
    };
  }

  Map<String, dynamic> calculateNakshatraShool(
    List<Map<String, dynamic>> nakshatraIntervals,
    String tz,
  ) {
    final offset = _offset(tz);
    final windows = <Map<String, dynamic>>[];
    for (final interval in nakshatraIntervals) {
      final direction = _nakshatraShoolDirection(_asInt(interval['index'], -1));
      if (direction == null) {
        continue;
      }
      final startJd = _asDouble(interval['start_jd']) ?? 0;
      final endJd = _asDouble(interval['end_jd']) ?? 0;
      windows.add(<String, dynamic>{
        'direction': direction,
        'direction_key': direction,
        'nakshatra': interval['name'],
        'start_jd': interval['start_jd'],
        'end_jd': interval['end_jd'],
        'start': formatIndian12hFromJd(startJd, offset),
        'end': formatIndian12hFromJd(endJd, offset),
      });
    }
    return <String, dynamic>{
      'rule_system': 'simple_travel_nakshatra_direction_table',
      'source_family': 'popular_travel_muhurta_panchang_table',
      'is_complete_system': true,
      'is_present': windows.isNotEmpty,
      'current': windows.isEmpty ? null : windows.first,
      'window_count': windows.length,
      'windows': windows,
    };
  }

  Map<String, dynamic> calculateYatraScreening(
    int tithiNumber,
    int weekdayIndex,
    int nakshatraIndex,
    int lagnaSignIndex,
  ) {
    final normalizedForName = _normalizeTithiNumber(tithiNumber);
    final normalizedTithi = _normalizeDirectionalTithiNumber(tithiNumber);
    final nakshatra = nakshatraName(nakshatraIndex);
    final lagna = rasiName(lagnaSignIndex);
    final directionGrid = <Map<String, dynamic>>[];
    final recommendedDirections = <String>[];
    final blockedDirections = <String>[];

    for (final rule in _yatraDirectionRules) {
      final blockedByTithi = rule.tithis.contains(normalizedTithi);
      final blockedByWeekday = rule.weekdays.contains(weekdayIndex);
      final blockedByNakshatra = rule.nakshatras.contains(nakshatra);
      final blockedByLagna = rule.lagnas.contains(lagna);
      final isAllowed = !(blockedByTithi ||
          blockedByWeekday ||
          blockedByNakshatra ||
          blockedByLagna);
      directionGrid.add(<String, dynamic>{
        'direction': rule.direction,
        'direction_key': rule.direction,
        'is_allowed': isAllowed,
        'blocked_by': <String, dynamic>{
          'tithi': blockedByTithi,
          'weekday': blockedByWeekday,
          'nakshatra': blockedByNakshatra,
          'lagna': blockedByLagna,
        },
        'matching_rules': <String, dynamic>{
          'tithis': rule.tithis,
          'weekdays': <String>[
            for (final idx in rule.weekdays) weekdayName(idx)
          ],
          'nakshatras': <String>[
            for (final name in rule.nakshatras) localizeNakshatraName(name),
          ],
          'lagnas': <String>[
            for (final name in rule.lagnas) localizeRasiName(name)
          ],
        },
      });
      if (isAllowed) {
        recommendedDirections.add(rule.direction);
      } else {
        blockedDirections.add(rule.direction);
      }
    }

    return <String, dynamic>{
      'rule_system': 'travel_direction_composite_tithi_vara_nakshatra_lagna',
      'source_family': 'popular_travel_muhurta_nivas_shool_table',
      'is_complete_system': true,
      'scope': 'pleasure_and_business_travel_only',
      'urgent_same_day_return_exception': true,
      'urgent_same_day_return_guidance':
          'Emergency or same-day-return travel may ignore this direction screen.',
      'pre_sunrise_emergency_window':
          'If travel is urgent and unavoidable, departure between 4 AM and sunrise is preferred.',
      'current_inputs': <String, dynamic>{
        'tithi_number': normalizedTithi,
        'tithi_name': tithiName(normalizedForName),
        'weekday': weekdayName(weekdayIndex),
        'nakshatra': nakshatra,
        'lagna': lagna,
      },
      'general_auspicious_travel_nakshatras': <String>[
        for (final name in yatraAuspiciousNakshatras)
          localizeNakshatraName(name),
      ],
      'general_auspicious_travel_tithis': yatraAuspiciousTithis,
      'recommended_directions': recommendedDirections,
      'blocked_directions': blockedDirections,
      'direction_grid': directionGrid,
    };
  }

  String? _nakshatraShoolDirection(int nakshatraIndex) {
    for (final entry in nakshatraShoolDirections.entries) {
      if (entry.value.contains(nakshatraIndex)) {
        return entry.key;
      }
    }
    return null;
  }

  int _normalizeDirectionalTithiNumber(int tithiNumber) {
    var normalized = ((tithiNumber - 1) % 30) + 1;
    if (normalized <= 0) {
      normalized += 30;
    }
    return normalized;
  }

  int _normalizeTithiNumber(int tithiNumber) =>
      _normalizeDirectionalTithiNumber(tithiNumber);
}

/// Planetary residences: Shiva, Agni, Chandra, Rahu, and Yogini.
class VaasaCalculator {
  const VaasaCalculator({
    this.utcOffset = const Duration(hours: 5, minutes: 30),
  });

  final Duration utcOffset;

  static const Map<int, String> shivaVaasaLabels = <int, String>{
    1: 'In Cemetery',
    2: 'With Gowri',
    3: 'In Assembly',
    4: 'At Work / Play',
    5: 'At Kailash',
    6: 'Mounted on Vrishabha (Nandi)',
    7: 'At Dinner / Meditation',
  };

  static const Map<int, String> shivaVaasaEffects = <int, String>{
    1: 'Death / severe inauspiciousness',
    2: 'Happiness and wealth',
    3: 'Grief',
    4: 'Difficulty',
    5: 'Happiness',
    6: 'Success',
    7: 'Trouble / peeda',
  };

  static const List<int> shivaVaasaMethod1 = <int>[
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    1,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    2,
  ];

  static const Map<int, int> shivaVaasaMethod2 = <int, int>{
    0: 1,
    1: 5,
    2: 2,
    3: 6,
    4: 3,
    5: 7,
    6: 4,
  };

  static const Map<int, String> agniVaasaLabels = <int, String>{
    1: 'Prithvi (Earth)',
    2: 'Akaasha (Space)',
    3: 'Paathaala (Nadir)',
  };

  static const Map<int, String> agniVaasaEffects = <int, String>{
    1: 'Bestows comfort',
    2: 'Life threatening / highly adverse',
    3: 'Destroys wealth',
  };

  static const List<int> yoginiVaasaMap = <int>[
    0,
    3,
    7,
    5,
    1,
    2,
    5,
    6,
    0,
    3,
    7,
    5,
    1,
    2,
    5,
    0,
    3,
    7,
    5,
    1,
    2,
    5,
    6,
    0,
    3,
    7,
    5,
    1,
    2,
    6,
  ];

  static const Map<int, String> chandraVaasaPadaAbodes = <int, String>{
    1: 'Deva',
    2: 'Nara',
    3: 'Pashava',
    4: 'Rakshasa',
  };

  static const Map<int, String> chandraVaasaPadaQuality = <int, String>{
    1: 'Auspicious',
    2: 'Neutral',
    3: 'Mixed',
    4: 'Inauspicious',
  };

  static const Map<int, String> chandraVaasaRashiDirections = <int, String>{
    0: 'East',
    1: 'South',
    2: 'West',
    3: 'North',
    4: 'East',
    5: 'South',
    6: 'West',
    7: 'North',
    8: 'East',
    9: 'South',
    10: 'West',
    11: 'North',
  };

  static const List<String> directionLabels = <String>[
    'East',
    'South',
    'West',
    'North',
    'South-West',
    'North-West',
    'North-East',
    'South-East',
  ];

  static const Map<int, String> _rahuDirections = <int, String>{
    0: 'South-West',
    1: 'East',
    2: 'North',
    3: 'North-West',
    4: 'South-East',
    5: 'South-East',
    6: 'East',
  };

  static const List<int> _agniCycle = <int>[1, 2, 3, 1];

  Duration _offset(String tz) => resolveUtcOffset(tz, utcOffset);

  Map<String, dynamic> calculateShivaVaasa(
      int tithiNumber, double tithiEndJd, String tz) {
    final method1Index =
        tithiNumber >= 1 && tithiNumber < shivaVaasaMethod1.length
            ? shivaVaasaMethod1[tithiNumber]
            : 1;
    final method2Slot = _positiveMod(tithiNumber * 2 + 5, 7);
    final method2Index = shivaVaasaMethod2[method2Slot] ?? 1;
    final offset = _offset(tz);
    return <String, dynamic>{
      'tithi_number': tithiNumber,
      'tithi_name': tithiName(tithiNumber),
      'valid_until': formatIndian12hFromJd(tithiEndJd, offset),
      'valid_until_jd': tithiEndJd,
      'method_1': _shivaState(method1Index),
      'method_2': _shivaState(method2Index),
    };
  }

  Map<String, dynamic> calculateAgniVaasa(
    int tithiNumber,
    int weekdayIndex,
    double tithiEndJd,
    String tz,
  ) {
    final slot = _positiveMod(tithiNumber + 1 + (weekdayIndex + 1), 4);
    final index = _agniCycle[slot];
    final offset = _offset(tz);
    return <String, dynamic>{
      'tithi_number': tithiNumber,
      'tithi_name': tithiName(tithiNumber),
      'weekday': weekdayName(weekdayIndex),
      'index': index,
      'state': agniVaasaLabels[index],
      'state_key': agniVaasaLabels[index],
      'effect': agniVaasaEffects[index],
      'effect_key': agniVaasaEffects[index],
      'valid_until': formatIndian12hFromJd(tithiEndJd, offset),
      'valid_until_jd': tithiEndJd,
    };
  }

  Map<String, dynamic> calculateChandraVaasa(
    List<Map<String, dynamic>> padaIntervals,
    String tz, {
    double? moonLongitude,
    double? currentJd,
  }) {
    final offset = _offset(tz);
    final windows = <Map<String, dynamic>>[];
    for (final interval in padaIntervals) {
      final pada = _asInt(interval['pada'], 1);
      final abode = chandraVaasaPadaAbodes[pada] ?? 'Deva';
      final quality = chandraVaasaPadaQuality[pada] ?? 'Auspicious';
      final startJd = _asDouble(interval['start_jd']) ?? 0;
      final endJd = _asDouble(interval['end_jd']) ?? 0;
      windows.add(<String, dynamic>{
        'abode': abode,
        'abode_key': abode,
        'quality': quality,
        'quality_key': quality,
        'nakshatra': interval['nakshatra'],
        'nakshatra_index': interval['nakshatra_index'],
        'pada': pada,
        'start_jd': interval['start_jd'],
        'end_jd': interval['end_jd'],
        'start': formatIndian12hFromJd(startJd, offset),
        'end': formatIndian12hFromJd(endJd, offset),
      });
    }

    final directionWindows =
        _buildChandraVaasaDirectionWindows(padaIntervals, offset);
    final moonSignIndex = moonLongitude != null
        ? signIndexFromLongitude(moonLongitude)
        : (directionWindows.isEmpty
            ? _inferMoonSignIndexFromPadaInterval(
                padaIntervals.isEmpty ? null : padaIntervals.first,
              )
            : _asInt(directionWindows.first['moon_sign_index'], -1));
    final direction = chandraVaasaRashiDirections[moonSignIndex] ?? 'None';
    final moonSign = moonSignIndex >= 0 && moonSignIndex <= 11
        ? rasiName(moonSignIndex)
        : null;

    return <String, dynamic>{
      'rule_system': 'moon_rashi_direction_4_direction',
      'source_family': 'drik_nivas_shool_panchang_style',
      'is_complete_system': true,
      'moon_sign_index': moonSignIndex,
      'moon_sign': moonSign,
      'direction': direction,
      'direction_key': direction,
      'current': _activeWindow(directionWindows, currentJd),
      'window_count': directionWindows.length,
      'windows': directionWindows,
      'nakshatra_pada_vaasa': <String, dynamic>{
        'rule_system': 'nakshatra_pada_abode_4_part',
        'source_family': 'modern_nivas_shool_panchang_style',
        'current': _activeWindow(windows, currentJd),
        'window_count': windows.length,
        'windows': windows,
      },
    };
  }

  Map<String, dynamic> calculateRahuVaasa(int weekdayIndex) {
    final direction = _rahuDirections[weekdayIndex] ?? 'None';
    return <String, dynamic>{
      'rule_system': 'weekday_rahu_direction_7_day',
      'is_complete_system': true,
      'weekday': weekdayName(weekdayIndex),
      'direction': direction,
      'direction_key': direction,
      'guidance':
          'Rahu is considered to reside in the indicated direction for this weekday.',
    };
  }

  Map<String, dynamic> calculateYoginiVaasa(int tithiNumber) {
    var idx = (tithiNumber - 1) % 30;
    if (idx < 0 || idx >= yoginiVaasaMap.length) {
      idx = 0;
    }
    final directionIndex = yoginiVaasaMap[idx];
    final direction = directionLabels[directionIndex];
    return <String, dynamic>{
      'tithi_number': tithiNumber,
      'tithi_name': tithiName(tithiNumber),
      'direction_index': directionIndex,
      'direction': direction,
      'direction_key': direction,
    };
  }

  Map<String, dynamic> _shivaState(int index) => <String, dynamic>{
        'index': index,
        'state': shivaVaasaLabels[index],
        'state_key': shivaVaasaLabels[index],
        'effect': shivaVaasaEffects[index],
        'effect_key': shivaVaasaEffects[index],
      };

  int _inferMoonSignIndexFromPadaInterval(Map<String, dynamic>? interval) {
    if (interval == null) {
      return -1;
    }
    final nakshatraIndex = _asInt(interval['nakshatra_index'], 0);
    var pada = _asInt(interval['pada'], 1);
    if (pada < 1) {
      pada = 1;
    }
    if (pada > 4) {
      pada = 4;
    }
    final absolutePadaIndex = nakshatraIndex * 4 + (pada - 1);
    return (absolutePadaIndex ~/ 9) % 12;
  }

  Map<String, dynamic>? _activeWindow(
      List<Map<String, dynamic>> windows, double? currentJd) {
    if (windows.isEmpty) {
      return null;
    }
    if (currentJd == null) {
      return windows.first;
    }
    for (final window in windows) {
      final startJd = _asDouble(window['start_jd']) ?? 0;
      final endJd = _asDouble(window['end_jd']) ?? 0;
      if (currentJd >= startJd && currentJd < endJd) {
        return window;
      }
    }
    return windows.first;
  }

  List<Map<String, dynamic>> _buildChandraVaasaDirectionWindows(
    List<Map<String, dynamic>> padaIntervals,
    Duration offset,
  ) {
    final windows = <Map<String, dynamic>>[];
    for (final interval in padaIntervals) {
      if (!_hasJd(interval, 'start_jd') || !_hasJd(interval, 'end_jd')) {
        continue;
      }
      final moonSignIndex = _inferMoonSignIndexFromPadaInterval(interval);
      if (moonSignIndex < 0 || moonSignIndex > 11) {
        continue;
      }
      final direction = chandraVaasaRashiDirections[moonSignIndex]!;
      final endJd = _asDouble(interval['end_jd'])!;
      if (windows.isNotEmpty &&
          windows.last['moon_sign_index'] == moonSignIndex &&
          windows.last['direction_key'] == direction) {
        windows.last['end_jd'] = endJd;
        windows.last['end'] = formatIndian12hFromJd(endJd, offset);
        continue;
      }
      final startJd = _asDouble(interval['start_jd'])!;
      windows.add(<String, dynamic>{
        'moon_sign_index': moonSignIndex,
        'moon_sign': rasiName(moonSignIndex),
        'direction': direction,
        'direction_key': direction,
        'start_jd': startJd,
        'end_jd': endJd,
        'start': formatIndian12hFromJd(startJd, offset),
        'end': formatIndian12hFromJd(endJd, offset),
      });
    }
    return windows;
  }

  bool _hasJd(Map<String, dynamic> interval, String key) =>
      _asDouble(interval[key]) != null;
}

/// Universal transit-only muhurta tables. Weekday keys are 0 = Sunday.
class ElectionalRuleBook {
  static const List<int> universalBadTithis = <int>[4, 9, 14, 29, 30];

  static const List<String> universalBadChoghadiya = <String>[
    'Kaal',
    'Rog',
    'Udveg'
  ];

  static const List<String> universalGoodChoghadiya = <String>[
    'Amrit',
    'Shubh',
    'Labh'
  ];

  static const List<String> universalGoodHoras = <String>[
    'Moon',
    'Mercury',
    'Jupiter',
    'Venus'
  ];

  static const List<String> universalBadYogas = <String>[
    'Vyatipata',
    'Vaidhriti'
  ];

  static const List<String> universalGoodKaranas = <String>[
    'Bava',
    'Balava',
    'Kaulava',
    'Taitila',
    'Gara',
    'Vanija',
  ];

  static const List<String> universalBadKaranas = <String>[
    'Vishti',
    'Shakuni',
    'Chatushpada',
    'Naga',
  ];

  static const Map<String, double> combustionOrbs = <String, double>{
    'Moon': 12,
    'Mars': 17,
    'Mercury': 14,
    'Jupiter': 11,
    'Venus': 10,
    'Saturn': 15,
  };

  static const Map<String, double> combustionOrbsRetro = <String, double>{
    'Mercury': 12,
    'Venus': 8,
  };

  static const Map<String, Map<int, List<int>>> varaTithiYogas =
      <String, Map<int, List<int>>>{
    'mrityu': <int, List<int>>{
      0: <int>[1, 6, 11],
      2: <int>[1, 6, 11],
      1: <int>[2, 7, 12],
      5: <int>[2, 7, 12],
      3: <int>[3, 8, 13],
      4: <int>[4, 9, 14],
      6: <int>[5, 10, 15],
    },
    'dagdha': <int, List<int>>{
      0: <int>[12],
      1: <int>[11],
      2: <int>[5],
      3: <int>[3],
      4: <int>[6],
      5: <int>[8],
      6: <int>[9],
    },
    'visha': <int, List<int>>{
      0: <int>[4],
      1: <int>[6],
      2: <int>[7],
      3: <int>[2],
      4: <int>[8],
      5: <int>[9],
    },
    'hutashana': <int, List<int>>{
      0: <int>[12],
      1: <int>[6],
      2: <int>[7],
      3: <int>[8],
      4: <int>[9],
      5: <int>[10],
      6: <int>[11],
    },
    'krakacha': <int, List<int>>{
      0: <int>[12],
      1: <int>[11],
      2: <int>[10],
      3: <int>[9],
      4: <int>[8],
      5: <int>[7],
      6: <int>[6],
    },
    'samvarta': <int, List<int>>{
      0: <int>[7],
      3: <int>[1],
    },
  };
}

/// Muhurta dosha evaluator. Vara arguments are 0 = Sunday unless a method says otherwise.
class ElectionalEvaluator {
  static const Map<int, Map<String, String>> panchakaTypes =
      <int, Map<String, String>>{
    1: <String, String>{
      'name': 'Mrityu',
      'english': 'Death',
      'severity': 'critical'
    },
    2: <String, String>{'name': 'Agni', 'english': 'Fire', 'severity': 'high'},
    3: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none'
    },
    4: <String, String>{
      'name': 'Raja',
      'english': 'King',
      'severity': 'medium'
    },
    5: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none'
    },
    6: <String, String>{
      'name': 'Chora',
      'english': 'Thief',
      'severity': 'high'
    },
    7: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none'
    },
    8: <String, String>{
      'name': 'Roga',
      'english': 'Disease',
      'severity': 'high'
    },
    9: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none'
    },
    0: <String, String>{
      'name': 'Rahita',
      'english': 'Auspicious',
      'severity': 'none'
    },
  };

  static const Map<int, int> vishaGhatiConstants = <int, int>{
    1: 50,
    2: 4,
    3: 30,
    4: 40,
    5: 14,
    6: 21,
    7: 30,
    8: 20,
    9: 32,
    10: 30,
    11: 20,
    12: 1,
    13: 21,
    14: 20,
    15: 14,
    16: 14,
    17: 10,
    18: 14,
    19: 20,
    20: 20,
    21: 20,
    22: 10,
    23: 10,
    24: 18,
    25: 16,
    26: 30,
    27: 30,
  };

  static const Map<int, List<int>> dagdhaTithiMap = <int, List<int>>{
    0: <int>[12, 17, 22],
    1: <int>[7, 27],
    2: <int>[2, 25],
    3: <int>[10, 15, 20],
    4: <int>[5, 23],
    5: <int>[1, 26],
    6: <int>[11, 16, 21],
    7: <int>[6, 28],
    8: <int>[3, 24],
    9: <int>[9, 14, 19],
    10: <int>[4, 29],
    11: <int>[8, 13, 18, 30],
  };

  static const Map<int, List<int>> dagdhaYogaMap = <int, List<int>>{
    0: <int>[12],
    1: <int>[11],
    2: <int>[5],
    3: <int>[3],
    4: <int>[6],
    5: <int>[8],
    6: <int>[9],
  };

  static const Map<String, List<int>> bhadraAbodes = <String, List<int>>{
    'earth': <int>[3, 4, 10, 11],
    'heaven': <int>[0, 1, 2, 9],
    'underworld': <int>[5, 6, 7, 8],
  };

  static const List<String> _doshaOrder = <String>[
    'mrityu',
    'dagdha',
    'visha',
    'hutashana',
    'krakacha',
    'samvarta',
  ];

  static const Map<String, Map<String, String>> _varaTithiDefinitions =
      <String, Map<String, String>>{
    'mrityu': <String, String>{
      'label': 'Mrityu',
      'english': 'Death',
      'severity': 'critical'
    },
    'dagdha': <String, String>{
      'label': 'Dagdha',
      'english': 'Burnt',
      'severity': 'high'
    },
    'visha': <String, String>{
      'label': 'Visha',
      'english': 'Poison',
      'severity': 'high'
    },
    'hutashana': <String, String>{
      'label': 'Hutashana',
      'english': 'Fire',
      'severity': 'high'
    },
    'krakacha': <String, String>{
      'label': 'Krakacha',
      'english': 'Saw',
      'severity': 'critical'
    },
    'samvarta': <String, String>{
      'label': 'Samvarta',
      'english': 'Dissolution',
      'severity': 'critical'
    },
  };

  /// [varaNumber] is 0 = Sunday. Nakshatra and lagna are 1-based, matching the PHP sum.
  static Map<String, dynamic> calculatePanchakaDosha(
    int tithiNumber,
    int varaNumber,
    int nakshatraNumber,
    int lagnaNumber,
  ) {
    final varaSequence = varaNumber + 1;
    final sum = tithiNumber + varaSequence + nakshatraNumber + lagnaNumber;
    final remainder = sum % 9;
    final info = panchakaTypes[remainder]!;
    final hasDosha = remainder == 1 ||
        remainder == 2 ||
        remainder == 4 ||
        remainder == 6 ||
        remainder == 8;
    final panchakaName = info['name']!;
    final description = hasDosha
        ? '$panchakaName - Inauspicious'
        : '$panchakaName - Auspicious';
    final normalizedTithi = _normalizeTithiNumber(tithiNumber);
    return <String, dynamic>{
      'source': 'Muhurta Chintamani / Brihat Samhita',
      'tithi': tithiNumber,
      'tithi_name': tithiName(normalizedTithi),
      'tithi_number_base': 1,
      'vara': varaSequence,
      'vara_name': weekdayName(varaNumber),
      'vara_number_base': 1,
      'nakshatra': nakshatraNumber,
      'nakshatra_name': nakshatraName(nakshatraNumber - 1),
      'nakshatra_number_base': 1,
      'lagna': lagnaNumber,
      'lagna_name': rasiName(lagnaNumber - 1),
      'lagna_number_base': 1,
      'sum': sum,
      'remainder': remainder,
      'panchaka_name': panchakaName,
      'panchaka_english': info['english'],
      'severity': info['severity'],
      'has_dosha': hasDosha,
      'is_panchaka_rahita': !hasDosha,
      'description': description,
    };
  }

  /// Older sunrise Panchaka. [varaNumber], nakshatra, and lagna are already 1-based.
  static Map<String, dynamic> calculatePanchakaRahita(
    int tithiNumber,
    int varaNumber,
    int nakshatraNumber,
    int lagnaNumber,
  ) {
    final total = tithiNumber + varaNumber + nakshatraNumber + lagnaNumber;
    final remainder = total % 9;
    const doshas = <int, String>{
      1: 'Mrityu Panchaka',
      2: 'Agni Panchaka',
      4: 'Raja Panchaka',
      6: 'Chora Panchaka',
      7: 'Roga Panchaka',
    };
    final String name;
    final bool isGood;
    if (doshas.containsKey(remainder)) {
      name = doshas[remainder]!;
      isGood = false;
    } else if (remainder == 0 || remainder == 8) {
      name = 'Nish-Panchaka';
      isGood = true;
    } else {
      name = 'Shubha Panchaka';
      isGood = true;
    }
    return <String, dynamic>{
      'sum': total,
      'remainder': remainder,
      'panchaka_name': name,
      'is_auspicious': isGood,
    };
  }

  static Map<String, dynamic> calculateDagdhaTithi(
      int tithiNumber, int moonSignIdx) {
    final dagdhaTithis = dagdhaTithiMap[moonSignIdx] ?? const <int>[];
    final isDagdha = dagdhaTithis.contains(tithiNumber);
    return <String, dynamic>{
      'source': 'Muhurta Chintamani',
      'tithi_number': tithiNumber,
      'tithi_name': tithiName(_normalizeTithiNumber(tithiNumber)),
      'tithi_number_base': 1,
      'moon_sign_idx': moonSignIdx,
      'moon_sign_index_base': 0,
      'moon_sign_number': moonSignIdx + 1,
      'moon_sign_number_base': 1,
      'moon_sign_name': rasiName(moonSignIdx),
      'dagdha_tithis_for_sign': dagdhaTithis,
      'dagdha_tithi_names_for_sign': <String>[
        for (final idx in dagdhaTithis) tithiName(idx),
      ],
      'is_dagdha': isDagdha,
      'has_dosha': isDagdha,
      'severity': isDagdha ? 'high' : 'none',
      'description':
          isDagdha ? 'Dagdha Tithi - Inauspicious' : 'Not Dagdha Tithi',
    };
  }

  static Map<String, dynamic> calculateDagdhaYoga(
      int varaNumber, int tithiNumber) {
    final dagdhaTithis = dagdhaYogaMap[varaNumber] ?? const <int>[];
    final isDagdha = dagdhaTithis.contains(tithiNumber);
    return <String, dynamic>{
      'source': 'Classical Muhurta texts',
      'vara_number': varaNumber,
      'vara_name': weekdayName(varaNumber),
      'vara_index_base': 0,
      'vara_sequence_number': varaNumber + 1,
      'vara_sequence_number_base': 1,
      'tithi_number': tithiNumber,
      'tithi_name': tithiName(_normalizeTithiNumber(tithiNumber)),
      'tithi_number_base': 1,
      'dagdha_tithis_for_vara': dagdhaTithis,
      'dagdha_tithi_names_for_vara': <String>[
        for (final idx in dagdhaTithis) tithiName(idx),
      ],
      'is_dagdha': isDagdha,
      'has_dosha': isDagdha,
      'severity': isDagdha ? 'high' : 'none',
      'description':
          isDagdha ? 'Dagdha Yoga - Inauspicious' : 'Not Dagdha Yoga',
    };
  }

  static Map<String, dynamic> calculateVaraTithiDoshas(
      int varaNumber, int tithiNumber) {
    final normalizedTithi = _normalizeTithiNumber(tithiNumber);
    final results = <String, dynamic>{};
    final active = <String, dynamic>{};
    for (final key in _doshaOrder) {
      final definition = _varaTithiDefinitions[key]!;
      final ruleTithis =
          ElectionalRuleBook.varaTithiYogas[key]?[varaNumber] ?? const <int>[];
      final isPresent = ruleTithis.contains(normalizedTithi);
      final doshaName = definition['label']!;
      final payload = <String, dynamic>{
        'dosha_key': key,
        'dosha_name': doshaName,
        'dosha_english': definition['english'],
        'vara_number': varaNumber,
        'vara_name': weekdayName(varaNumber),
        'tithi_number': normalizedTithi,
        'tithi_name': tithiName(normalizedTithi),
        'matching_tithis_for_vara': ruleTithis,
        'is_present': isPresent,
        'has_dosha': isPresent,
        'severity': isPresent ? definition['severity'] : 'none',
        'source': 'Muhurta Chintamani',
        'description': isPresent
            ? '$doshaName - Inauspicious'
            : '$doshaName - Not applicable',
      };
      results[key] = payload;
      if (isPresent) {
        active[key] = payload;
      }
    }
    return <String, dynamic>{
      'tithi_number': normalizedTithi,
      'tithi_name': tithiName(normalizedTithi),
      'vara_number': varaNumber,
      'vara_name': weekdayName(varaNumber),
      'active_count': active.length,
      'active_keys': active.keys.toList(),
      'has_any_dosha': active.isNotEmpty,
      'active': active,
      'all': results,
    };
  }

  static Map<String, dynamic> calculateNityaYogaObservations(
      int yogaIndex, String yogaName) {
    const prohibitedForMarriage = <int>[1, 6, 9, 10, 13, 15, 17, 19, 27];
    const krantiDosha = <int>[17, 27];
    final isProhibited = prohibitedForMarriage.contains(yogaIndex);
    final isKrantiDosha = krantiDosha.contains(yogaIndex);
    final String avoidanceScope;
    final String severity;
    final String description;
    if (isKrantiDosha) {
      avoidanceScope = 'entire_yoga';
      severity = 'critical';
      description = 'Kranti Dosha (Vyatipata/Vaidhriti)';
    } else if (isProhibited) {
      avoidanceScope = 'marriage_and_major_rites';
      severity = 'high';
      description = 'Traditionally prohibited Nitya Yoga';
    } else {
      avoidanceScope = 'none';
      severity = 'none';
      description = 'No special Nitya Yoga dosha';
    }
    return <String, dynamic>{
      'yoga_index': yogaIndex,
      'yoga_name': yogaName,
      'is_marriage_prohibited': isProhibited,
      'is_kranti_dosha': isKrantiDosha,
      'avoidance_scope': avoidanceScope,
      'severity': severity,
      'source': 'Muhurta Chintamani / Drik Panchang prohibited Nitya Yoga list',
      'description': description,
    };
  }

  static Map<String, dynamic> calculateBhadra(int moonSignIdx) {
    var abodeType = 'unknown';
    if (bhadraAbodes['earth']!.contains(moonSignIdx)) {
      abodeType = 'Earth';
    } else if (bhadraAbodes['heaven']!.contains(moonSignIdx)) {
      abodeType = 'Heaven';
    } else if (bhadraAbodes['underworld']!.contains(moonSignIdx)) {
      abodeType = 'Underworld';
    }
    return <String, dynamic>{
      'abode_name': abodeType,
      'is_auspicious': abodeType != 'Earth',
    };
  }

  static Map<String, dynamic> calculateRiktaTithi(
      int tithiNumber, bool isKrishnaPaksha) {
    const riktaTithis = <int>[4, 9, 14];
    final isRikta = riktaTithis.contains(tithiNumber);
    final pakshaName =
        isKrishnaPaksha ? 'Krishna Paksha (waning)' : 'Shukla Paksha (waxing)';
    return <String, dynamic>{
      'source': 'Muhurta Chintamani / Gargiya Jyotisha',
      'tithi_number': tithiNumber,
      'tithi_name': tithiName(_normalizeTithiNumber(tithiNumber)),
      'tithi_number_base': 1,
      'is_krishna_paksha': isKrishnaPaksha,
      'paksha_name': pakshaName,
      'is_rikta': isRikta,
      'is_special_avoid': false,
      'has_dosha': isRikta,
      'severity': isRikta ? 'high' : 'none',
      'description': isRikta ? 'Rikta Tithi - Inauspicious' : 'Not Rikta Tithi',
    };
  }

  static Map<String, dynamic> calculateVarjyam(
    int nakshatraNumber, [
    double nakshatraStartTime = 0,
    double nakshatraDurationMinutes = 0,
  ]) {
    final vishaGhati = vishaGhatiConstants[nakshatraNumber] ?? 0;
    final hasDosha = vishaGhati > 0;
    return <String, dynamic>{
      'source': 'Visha Ghati constants',
      'nakshatra_number': nakshatraNumber,
      'nakshatra_name': nakshatraName(nakshatraNumber - 1),
      'nakshatra_number_base': 1,
      'visha_ghati_start_constant': vishaGhati,
      'visha_ghati_duration_ghatis': 4,
      'is_special_varjyam': false,
      'has_dosha': hasDosha,
      'severity': hasDosha ? 'high' : 'none',
      'description':
          hasDosha ? 'Varjyam (Visha Ghati) - Inauspicious' : 'No Varjyam',
    };
  }

  static Map<String, dynamic> calculateAmritaKaal(
    int varaNumber,
    double sunrise,
    double sunset,
    double nextSunrise,
    double currentTime,
  ) =>
      <String, dynamic>{
        'is_in_amrita_kaal': false,
        'is_auspicious': false,
        'description': 'Not in Amrita Kaal',
      };

  static Map<String, dynamic> calculateAbhijitCancellation(
    double sunrise,
    double sunset,
    int varaNumber,
    double currentTime,
  ) {
    final dayDurationSeconds = (sunset - sunrise) * secondsPerHour;
    final muhurtaDurationSeconds = dayDurationSeconds / 15;
    final abhijitStart =
        sunrise + (7 * muhurtaDurationSeconds / secondsPerHour);
    final abhijitEnd = abhijitStart + (muhurtaDurationSeconds / secondsPerHour);
    final isInAbhijit = currentTime >= abhijitStart && currentTime < abhijitEnd;
    final isWednesday = varaNumber == 3;
    final hasCancellationPower = isInAbhijit && !isWednesday;
    final String note;
    if (hasCancellationPower) {
      note = 'Abhijit Muhurta - High Dosha Cancellation Power';
    } else if (isInAbhijit) {
      note = 'Abhijit power cancelled (Wednesday)';
    } else {
      note = 'Not in Abhijit Muhurta';
    }
    return <String, dynamic>{
      'source': 'Muhurta Chintamani / Muhurta Martanda',
      'sunrise': sunrise,
      'sunset': sunset,
      'vara_number': varaNumber,
      'vara_name': weekdayName(varaNumber),
      'current_time': currentTime,
      'abhijit_start': abhijitStart,
      'abhijit_end': abhijitEnd,
      'abhijit_duration_minutes': muhurtaDurationSeconds / 60,
      'muhurta_number': '8th of 15 (Abhijit)',
      'is_in_abhijit': isInAbhijit,
      'is_wednesday': isWednesday,
      'has_cancellation_power': hasCancellationPower,
      'cancellation_note': note,
      'cancellable_doshas': <String, dynamic>{
        'rikta_tithi': true,
        'nakshatra_dosha': true,
        'yoga_dosha': true,
        'karana_dosha': true,
        'minor_graha_dosha': true,
        'varjyam': false,
        'grahan': false,
      },
      'description': note,
    };
  }

  static Map<String, dynamic> generateRejectionReport(
      Map<String, dynamic> evaluationResults) {
    final rejections = <Map<String, dynamic>>[];
    final highSeverity = <Map<String, dynamic>>[];
    for (final entry in evaluationResults.entries) {
      final result = entry.value;
      if (result is! Map) {
        continue;
      }
      if (result['has_dosha'] != true) {
        continue;
      }
      final severity = result['severity'] ?? 'medium';
      final rejection = <String, dynamic>{
        'dosha_name': entry.key,
        'dosha_name_key': entry.key,
        'severity': severity,
        'source': 'Rule engine',
        'description': result['description'] ?? 'Inauspicious combination',
        'cancellation_possible': false,
        'cancellation_method': null,
      };
      rejections.add(rejection);
      if (severity == 'high' || severity == 'critical') {
        highSeverity.add(rejection);
      }
    }
    final accepted = rejections.isEmpty;
    return <String, dynamic>{
      'source': 'Transit-only evaluation',
      'overall_verdict':
          accepted ? 'Accepted' : 'Rejected but remedies can be tried',
      'confidence_level': 'low',
      'rejection_count': rejections.length,
      'warning_count': 0,
      'acceptance_count': accepted ? 1 : 0,
      'critical_rejections': <Map<String, dynamic>>[],
      'high_severity_rejections': highSeverity,
      'medium_severity_warnings': <Map<String, dynamic>>[],
      'low_severity_acceptances': <Map<String, dynamic>>[],
      'detailed_rejections': rejections,
      'detailed_warnings': <Map<String, dynamic>>[],
      'detailed_acceptances': <Map<String, dynamic>>[],
      'remedies_available': false,
      'recommendation': accepted
          ? 'Muhurta is auspicious. Proceed with confidence.'
          : 'Muhurta has significant doshas. Remedies may help but alternative preferred.',
    };
  }

  /// Transit-only snapshot of [ElectionalRuleBook]. The PHP book stores tables only.
  static Map<String, dynamic> calculateTransitSuitability({
    int? tithiNumber,
    int? varaNumber,
    String? yogaName,
    String? karanaName,
    String? choghadiyaName,
    String? horaName,
    double? sunLongitude,
    Map<String, double>? planetLongitudes,
    Map<String, bool>? planetRetrograde,
  }) {
    final checks = <String, dynamic>{};
    final failed = <String>[];

    if (tithiNumber != null) {
      final isBad = ElectionalRuleBook.universalBadTithis.contains(tithiNumber);
      checks['tithi'] = <String, dynamic>{
        'tithi_number': tithiNumber,
        'is_universal_bad_tithi': isBad,
      };
      if (isBad) {
        failed.add('tithi');
      }
    }

    if (choghadiyaName != null) {
      final isBad =
          ElectionalRuleBook.universalBadChoghadiya.contains(choghadiyaName);
      final isGood =
          ElectionalRuleBook.universalGoodChoghadiya.contains(choghadiyaName);
      checks['choghadiya'] = <String, dynamic>{
        'name': choghadiyaName,
        'is_universal_bad_choghadiya': isBad,
        'is_universal_good_choghadiya': isGood,
      };
      if (isBad) {
        failed.add('choghadiya');
      }
    }

    if (horaName != null) {
      checks['hora'] = <String, dynamic>{
        'name': horaName,
        'is_universal_good_hora':
            ElectionalRuleBook.universalGoodHoras.contains(horaName),
      };
    }

    if (yogaName != null) {
      final isBad = ElectionalRuleBook.universalBadYogas.contains(yogaName);
      checks['yoga'] = <String, dynamic>{
        'name': yogaName,
        'is_universal_bad_yoga': isBad,
      };
      if (isBad) {
        failed.add('yoga');
      }
    }

    if (karanaName != null) {
      final isBad = ElectionalRuleBook.universalBadKaranas.contains(karanaName);
      final isGood =
          ElectionalRuleBook.universalGoodKaranas.contains(karanaName);
      checks['karana'] = <String, dynamic>{
        'name': karanaName,
        'is_universal_bad_karana': isBad,
        'is_universal_good_karana': isGood,
      };
      if (isBad) {
        failed.add('karana');
      }
    }

    if (tithiNumber != null && varaNumber != null) {
      final varaTithi = calculateVaraTithiDoshas(varaNumber, tithiNumber);
      checks['vara_tithi_yogas'] = <String, dynamic>{
        'active_keys': varaTithi['active_keys'],
        'has_any_dosha': varaTithi['has_any_dosha'],
      };
      if (varaTithi['has_any_dosha'] == true) {
        failed.add('vara_tithi_yoga');
      }
    }

    if (sunLongitude != null && planetLongitudes != null) {
      final planets = <Map<String, dynamic>>[];
      const order = <String>[
        'Moon',
        'Mars',
        'Mercury',
        'Jupiter',
        'Venus',
        'Saturn'
      ];
      final names = <String>[
        ...order.where(planetLongitudes.containsKey),
        ...planetLongitudes.keys.where((name) => !order.contains(name)),
      ];
      for (final name in names) {
        final longitude = planetLongitudes[name];
        if (longitude == null) {
          continue;
        }
        final retrograde = planetRetrograde?[name] ?? false;
        final orb = retrograde
            ? (ElectionalRuleBook.combustionOrbsRetro[name] ??
                ElectionalRuleBook.combustionOrbs[name])
            : ElectionalRuleBook.combustionOrbs[name];
        if (orb == null) {
          continue;
        }
        final separation = angularDistance(longitude, sunLongitude);
        final isCombust = separation <= orb;
        planets.add(<String, dynamic>{
          'planet': name,
          'orb': orb,
          'separation': separation,
          'is_retrograde': retrograde,
          'is_combust': isCombust,
        });
        if (isCombust) {
          failed.add('combustion:$name');
        }
      }
      checks['combustion'] = planets;
    }

    return <String, dynamic>{
      'scope': 'transit_only',
      'rule_system': 'electional_rule_book_universal_transit_checks',
      'is_complete_system': true,
      'checks': checks,
      'failed_checks': failed,
      'is_suitable': failed.isEmpty,
      'notes': const <String>[
        'No natal or person-specific inputs are used.',
        'Evaluation is derived only from current Panchang and transit state for the configured location/time.',
      ],
    };
  }

  static Map<String, dynamic> evaluateCurrentBhadra(
    double? currentJd,
    List<Map<String, dynamic>> bhadraPeriods, {
    Duration utcOffset = const Duration(hours: 5, minutes: 30),
  }) {
    Map<String, dynamic>? active;
    String? activePart;
    for (final period in bhadraPeriods) {
      final open = _instantInWindow(
        currentJd: currentJd,
        utcOffset: utcOffset,
        startJd: _asDouble(period['start_jd']),
        endJd: _asDouble(period['end_jd']),
        startCivil: _civilBoundary(period, 'start_time'),
        endCivil: _civilBoundary(period, 'end_time'),
      );
      if (!open) {
        continue;
      }
      active = period;
      final parts = period['parts'];
      if (parts is Map) {
        for (final partKey in <String>['mukha', 'madhya', 'puchha']) {
          final part = parts[partKey];
          if (part is! Map) {
            continue;
          }
          final partOpen = _instantInWindow(
            currentJd: currentJd,
            utcOffset: utcOffset,
            startJd: _asDouble(part['start_jd']),
            endJd: _asDouble(part['end_jd']),
            startCivil: _civilBoundary(part, 'start_time'),
            endCivil: _civilBoundary(part, 'end_time'),
          );
          if (partOpen) {
            activePart = partKey;
            break;
          }
        }
      }
      break;
    }
    final hasDosha = activePart == 'mukha' || activePart == 'madhya';
    final String severity;
    if (activePart == 'mukha') {
      severity = 'critical';
    } else if (activePart == 'madhya') {
      severity = 'high';
    } else {
      severity = 'none';
    }
    final String description;
    if (active == null) {
      description =
          'Bhadra (Vishti Karana) is not active at the evaluation time.';
    } else if (hasDosha) {
      description = 'Bhadra is active in a blocked portion now.';
    } else {
      description =
          'Only Bhadra Puchha is active now; this portion is relatively safe.';
    }
    return <String, dynamic>{
      'source':
          'Muhurta Martanda / Bhadra (Vishti Karana) window from Panchang day calculation',
      'is_active': active != null,
      'active_part': activePart,
      'active_period': active,
      'has_dosha': hasDosha,
      'severity': severity,
      'is_auspicious': !hasDosha,
      'description': description,
    };
  }

  static Map<String, dynamic> evaluateCurrentVarjyam(
    double? currentJd,
    Map<String, dynamic>? varjyam, {
    Duration utcOffset = const Duration(hours: 5, minutes: 30),
  }) {
    final windows = <Map<String, dynamic>>[];
    if (varjyam != null) {
      final nested = varjyam['windows'];
      if (nested is List && nested.isNotEmpty) {
        for (final window in nested) {
          if (window is Map) {
            windows.add(Map<String, dynamic>.from(window));
          }
        }
      } else if (varjyam.isNotEmpty) {
        windows.add(varjyam);
      }
    }
    Map<String, dynamic>? activeWindow;
    for (final window in windows) {
      final open = _instantInWindow(
        currentJd: currentJd,
        utcOffset: utcOffset,
        startJd: _asDouble(window['window_start_jd']) ??
            _asDouble(window['start_jd']),
        endJd:
            _asDouble(window['window_end_jd']) ?? _asDouble(window['end_jd']),
        startCivil: _civilBoundary(window, 'varjyam_start'),
        endCivil: _civilBoundary(window, 'varjyam_end'),
      );
      if (open) {
        activeWindow = window;
        break;
      }
    }
    final isActive = activeWindow != null;
    return <String, dynamic>{
      'source': 'Varjyam (Tyajyam) window from Panchang day calculation',
      'is_active': isActive,
      'is_available': windows.isNotEmpty,
      'period_is_auspicious': false,
      'is_current_time_safe': !isActive,
      'is_currently_blocking': isActive,
      'has_dosha': isActive,
      'active_window': activeWindow,
      'window_count': windows.length,
      'severity': isActive ? 'high' : 'none',
      'is_auspicious': false,
      'description': isActive
          ? 'Varjyam is active at the evaluation time.'
          : 'Varjyam is not active at the evaluation time.',
    };
  }

  static Map<String, dynamic> evaluateCurrentNamedWindow({
    required double? currentJd,
    required Map<String, dynamic>? window,
    required String startKey,
    required String endKey,
    required String label,
    required String source,
    Duration utcOffset = const Duration(hours: 5, minutes: 30),
  }) {
    final start = window == null ? null : _numericBoundary(window, startKey);
    final end = window == null ? null : _numericBoundary(window, endKey);
    final startCivil = window == null ? null : _civilBoundary(window, startKey);
    final endCivil = window == null ? null : _civilBoundary(window, endKey);
    final isActive = _instantInWindow(
      currentJd: currentJd,
      utcOffset: utcOffset,
      startJd: start,
      endJd: end,
      startCivil: startCivil,
      endCivil: endCivil,
    );
    if (start == null &&
        end == null &&
        startCivil == null &&
        endCivil == null) {
      return <String, dynamic>{
        'source': source,
        'label': label,
        'is_active': false,
        'is_available': false,
        'period_is_auspicious': true,
        'is_currently_auspicious': false,
        'is_auspicious': false,
        'description':
            '$label Named window is not available for the evaluation time.',
      };
    }
    return <String, dynamic>{
      'source': source,
      'label': label,
      'is_active': isActive,
      'is_available': true,
      'period_is_auspicious': true,
      'is_currently_auspicious': isActive,
      'is_auspicious': true,
      'window': <String, dynamic>{
        'start_iso': startCivil != null
            ? _formatCivil(startCivil)
            : (start == null ? null : formatIndian12hFromJd(start, utcOffset)),
        'end_iso': endCivil != null
            ? _formatCivil(endCivil)
            : (end == null ? null : formatIndian12hFromJd(end, utcOffset)),
      },
      'description': isActive
          ? '$label Window is active at the evaluation time.'
          : '$label Window is not active at the evaluation time.',
    };
  }

  static int _normalizeTithiNumber(int tithiNumber) {
    final normalized = tithiNumber % 30;
    if (normalized == 0) {
      return 30;
    }
    return normalized < 0 ? normalized + 30 : normalized;
  }
}

/// Moon in Dhanishta pada 3 through Revati (longitude [300, 360)).
class PanchakCalculator {
  const PanchakCalculator({
    this.utcOffset = const Duration(hours: 5, minutes: 30),
  });

  final Duration utcOffset;

  static const Map<int, String> weekdayTypes = <int, String>{
    0: 'Roga Panchaka',
    1: 'Raja Panchaka',
    2: 'Agni Panchaka',
    5: 'Chora Panchaka',
    6: 'Mrityu Panchaka',
  };

  Map<String, dynamic> calculatePanchak(
    double jdStart,
    double jdEnd,
    String tz, {
    List<Map<String, dynamic>>? windows,
    double Function(double jd)? moonLongitude,
    Duration? utcOffset,
  }) {
    final offset = utcOffset ?? resolveUtcOffset(tz, this.utcOffset);
    final rawWindows = windows ??
        (moonLongitude == null
            ? const <Map<String, dynamic>>[]
            : _scanLongitudeRange(jdStart, jdEnd, 300, 360, moonLongitude));
    final decorated = <Map<String, dynamic>>[];
    for (final raw in rawWindows) {
      decorated.add(_decorateWindow(raw, jdStart, jdEnd, offset));
    }
    return <String, dynamic>{
      'rule_system': 'moon_dhanishta_pada_3_to_revati',
      'weekday_type_rule_system': 'panchak_start_weekday_type_table',
      'is_complete_system': true,
      'moon_longitude_start': 300,
      'moon_longitude_end': 360,
      'is_present': decorated.isNotEmpty,
      'window_count': decorated.length,
      'current_weekday_type':
          decorated.isEmpty ? null : decorated.first['weekday_type'],
      'current_weekday_type_key':
          decorated.isEmpty ? null : decorated.first['weekday_type_key'],
      'windows': decorated,
    };
  }

  Map<String, dynamic> _decorateWindow(
    Map<String, dynamic> raw,
    double jdStart,
    double jdEnd,
    Duration offset,
  ) {
    final window = Map<String, dynamic>.from(raw);
    final startJd = _asDouble(raw['start_jd']) ?? jdStart;
    final endJd = _asDouble(raw['end_jd']) ?? jdEnd;
    final visibleStart = _asDouble(raw['visible_start_jd']) ??
        (startJd < jdStart ? jdStart : startJd);
    final visibleEnd =
        _asDouble(raw['visible_end_jd']) ?? (endJd > jdEnd ? jdEnd : endJd);
    final entryWeekday = weekdayIndexFromJd(startJd, offset);
    final typeKey = weekdayTypes[entryWeekday] ?? 'Shubha Panchaka';
    window
      ..['start_jd'] = startJd
      ..['end_jd'] = endJd
      ..['start'] = formatIndian12hFromJd(startJd, offset)
      ..['end'] = formatIndian12hFromJd(endJd, offset)
      ..['visible_start_jd'] = visibleStart
      ..['visible_end_jd'] = visibleEnd
      ..['visible_start'] = formatIndian12hFromJd(visibleStart, offset)
      ..['visible_end'] = formatIndian12hFromJd(visibleEnd, offset)
      ..['range'] = 'Dhanishta Pada 3 through Revati'
      ..['range_key'] = 'dhanishta_pada_3_to_revati'
      ..['start_weekday'] = weekdayName(entryWeekday)
      ..['current_running_weekday'] =
          weekdayName(weekdayIndexFromJd(visibleStart, offset))
      ..['weekday_type'] = typeKey
      ..['weekday_type_key'] = typeKey
      ..['classification_lock'] = 'entry_weekday';
    return window;
  }
}

/// Day electional block. Weekday arguments are 0 = Sunday. Nakshatra and lagna indexes are 0-based.
Map<String, dynamic> buildElectionalPayload({
  required int weekdayIndex,
  required int tithiNumber,
  required int nakshatraIndex,
  required int lagnaSignIndex,
  required int moonSignIndex,
  required int yogaIndex,
  required double sunriseDecimalHours,
  required double sunsetDecimalHours,
  required double currentTimeDecimalHours,
  required double tithiEndJd,
  int? sunriseTithiNumber,
  int? sunriseNakshatraIndex,
  int? sunriseNakshatraNumber,
  int? sunriseLagnaSignIndex,
  int? nakshatraNumber,
  double? moonLongitude,
  String? yogaName,
  String? karanaName,
  String? choghadiyaName,
  String? horaName,
  bool isKrishnaPaksha = false,
  double? nextSunriseDecimalHours,
  double? sunriseTithiEndJd,
  double? jdStart,
  double? jdEnd,
  double? currentJd,
  String tz = 'Asia/Kolkata',
  Duration? utcOffset,
  String? inputNowIso,
  String? sunriseIso,
  String? date,
  String? sunriseDisplay,
  String? sunsetDisplay,
  String? sunsetIso,
  String? nextSunriseDisplay,
  String? nextSunriseIso,
  String? currentTimeDisplay,
  List<Map<String, dynamic>>? nakshatraIntervals,
  List<Map<String, dynamic>>? padaIntervals,
  List<Map<String, dynamic>>? panchakWindows,
  double Function(double jd)? moonLongitudeAt,
  Map<String, double>? planetLongitudes,
  Map<String, bool>? planetRetrograde,
  double? sunLongitude,
  List<Map<String, dynamic>>? bhadraPeriods,
  Map<String, dynamic>? varjyam,
  Map<String, dynamic>? amritaKaal,
}) {
  final offset = utcOffset ?? resolveUtcOffset(tz);
  final shoola = ShoolaCalculator(utcOffset: offset);
  final vaasa = VaasaCalculator(utcOffset: offset);
  final panchakCalculator = PanchakCalculator(utcOffset: offset);
  final inputNowLabel = inputNowIso ??
      (currentJd == null ? '' : formatIndian12hFromJd(currentJd, offset));
  final sunriseLabel = sunriseIso ??
      (jdStart == null ? '' : formatIndian12hFromJd(jdStart, offset));
  final sunriseTithi = sunriseTithiNumber ?? tithiNumber;
  final sunriseNakIndex = sunriseNakshatraIndex ?? nakshatraIndex;
  final sunriseLagna = sunriseLagnaSignIndex ?? lagnaSignIndex;
  final sunriseTithiEnd = sunriseTithiEndJd ?? tithiEndJd;
  final currentNakNumber = nakshatraNumber ?? nakshatraIndex + 1;
  final sunriseNakNumber = sunriseNakshatraNumber ?? sunriseNakIndex + 1;
  final resolvedYogaName = yogaName ?? yogaNameFromIndex(yogaIndex);
  final scanStart = jdStart ?? currentJd ?? 0;
  final scanEnd = jdEnd ?? (scanStart + 1);

  final resolvedNakshatraIntervals = nakshatraIntervals ??
      (moonLongitudeAt == null || jdStart == null || jdEnd == null
          ? const <Map<String, dynamic>>[]
          : collectNakshatraIntervals(jdStart, jdEnd, moonLongitudeAt));
  final resolvedPadaIntervals = padaIntervals ??
      (moonLongitudeAt == null || jdStart == null || jdEnd == null
          ? const <Map<String, dynamic>>[]
          : collectNakshatraPadaIntervals(jdStart, jdEnd, moonLongitudeAt));

  final dishaShool = shoola.calculateDishaShool(weekdayIndex);
  final nakshatraShool =
      shoola.calculateNakshatraShool(resolvedNakshatraIntervals, tz);
  final yatraNow = shoola.calculateYatraScreening(
    tithiNumber,
    weekdayIndex,
    nakshatraIndex,
    lagnaSignIndex,
  );
  final yatraSunrise = shoola.calculateYatraScreening(
    sunriseTithi,
    weekdayIndex,
    sunriseNakIndex,
    sunriseLagna,
  );
  final rahuVaasa = vaasa.calculateRahuVaasa(weekdayIndex);
  final chandraVaasa = vaasa.calculateChandraVaasa(
    resolvedPadaIntervals,
    tz,
    moonLongitude: moonLongitude,
    currentJd: currentJd,
  );
  final shivaNow = vaasa.calculateShivaVaasa(tithiNumber, tithiEndJd, tz);
  final shivaSunrise =
      vaasa.calculateShivaVaasa(sunriseTithi, sunriseTithiEnd, tz);
  final agniNow =
      vaasa.calculateAgniVaasa(tithiNumber, weekdayIndex, tithiEndJd, tz);
  final agniSunrise =
      vaasa.calculateAgniVaasa(sunriseTithi, weekdayIndex, sunriseTithiEnd, tz);
  final yoginiNow = vaasa.calculateYoginiVaasa(tithiNumber);
  final yoginiSunrise = vaasa.calculateYoginiVaasa(sunriseTithi);
  final panchak = panchakCalculator.calculatePanchak(
    scanStart,
    scanEnd,
    tz,
    windows: panchakWindows,
    moonLongitude: panchakWindows == null ? moonLongitudeAt : null,
    utcOffset: offset,
  );
  final panchakaRuntime = ElectionalEvaluator.calculatePanchakaDosha(
    tithiNumber,
    weekdayIndex,
    currentNakNumber,
    lagnaSignIndex + 1,
  );
  // Package sunrise Panchaka keeps the lagna of the evaluation instant.
  final panchakaSunrise = ElectionalEvaluator.calculatePanchakaRahita(
    sunriseTithi,
    weekdayIndex + 1,
    sunriseNakNumber,
    lagnaSignIndex + 1,
  );
  final varaTithi =
      ElectionalEvaluator.calculateVaraTithiDoshas(weekdayIndex, tithiNumber);
  final nityaYoga = ElectionalEvaluator.calculateNityaYogaObservations(
      yogaIndex, resolvedYogaName);
  final dagdhaTithi =
      ElectionalEvaluator.calculateDagdhaTithi(tithiNumber, moonSignIndex);
  final dagdhaYoga =
      ElectionalEvaluator.calculateDagdhaYoga(weekdayIndex, tithiNumber);
  final riktaTithi =
      ElectionalEvaluator.calculateRiktaTithi(tithiNumber, isKrishnaPaksha);
  final abhijit = ElectionalEvaluator.calculateAbhijitCancellation(
    sunriseDecimalHours,
    sunsetDecimalHours,
    weekdayIndex,
    currentTimeDecimalHours,
  );
  final bhadra = ElectionalEvaluator.evaluateCurrentBhadra(
    currentJd,
    bhadraPeriods ?? const <Map<String, dynamic>>[],
    utcOffset: offset,
  );
  final varjyamEvaluation = ElectionalEvaluator.evaluateCurrentVarjyam(
    currentJd,
    varjyam,
    utcOffset: offset,
  );
  final amritaEvaluation = ElectionalEvaluator.evaluateCurrentNamedWindow(
    currentJd: currentJd,
    window: amritaKaal,
    startKey: 'amrita_kaal_start',
    endKey: 'amrita_kaal_end',
    label: 'Amrita Kaal',
    source: 'Classical Panchanga Calculation Texts',
    utcOffset: offset,
  );
  final transitSuitability = ElectionalEvaluator.calculateTransitSuitability(
    tithiNumber: tithiNumber,
    varaNumber: weekdayIndex,
    yogaName: resolvedYogaName,
    karanaName: karanaName,
    choghadiyaName: choghadiyaName,
    horaName: horaName,
    sunLongitude: sunLongitude,
    planetLongitudes: planetLongitudes,
    planetRetrograde: planetRetrograde,
  );
  final varaForReport = <String, dynamic>{
    ...varaTithi,
    'has_dosha': varaTithi['has_any_dosha'] == true,
    'severity': varaTithi['has_any_dosha'] == true ? 'high' : 'none',
    'description': varaTithi['has_any_dosha'] == true
        ? 'Vara-Tithi dosha present'
        : 'No Vara-Tithi dosha',
  };
  final nityaForReport = <String, dynamic>{
    ...nityaYoga,
    'has_dosha': nityaYoga['is_marriage_prohibited'] == true ||
        nityaYoga['is_kranti_dosha'] == true,
    'severity': nityaYoga['severity'],
    'description': nityaYoga['description'],
  };
  final evaluationResults = <String, dynamic>{
    'panchaka_dosha': panchakaRuntime,
    'dagdha_tithi': dagdhaTithi,
    'dagdha_yoga': dagdhaYoga,
    'bhadra': bhadra,
    'rikta_tithi': riktaTithi,
    'varjyam': varjyamEvaluation,
    'amrita_kaal': amritaEvaluation,
    'abhijit_cancellation': abhijit,
    'vara_tithi_doshas': varaForReport,
    'nitya_yoga_observations': nityaForReport,
  };

  return <String, dynamic>{
    'Disha_Shool': dishaShool,
    'Nakshatra_Shool': nakshatraShool,
    'Yatra_Screening': <String, dynamic>{
      'current_at_input_now': <String, dynamic>{
        ...yatraNow,
        'calculated_for': 'input_now',
        'input_now_iso': inputNowLabel,
      },
      'at_sunrise': <String, dynamic>{
        ...yatraSunrise,
        'calculated_for': 'sunrise',
        'sunrise_iso': sunriseLabel,
      },
    },
    'Rahu_Vaasa': rahuVaasa,
    'Chandra_Vaasa': chandraVaasa,
    'Shiva_Vaasa': <String, dynamic>{
      ...shivaNow,
      'calculated_for': 'input_now',
      'input_now_iso': inputNowLabel,
      'at_sunrise': <String, dynamic>{
        ...shivaSunrise,
        'calculated_for': 'sunrise',
        'sunrise_iso': sunriseLabel,
      },
    },
    'Agni_Vaasa': <String, dynamic>{
      ...agniNow,
      'calculated_for': 'input_now',
      'input_now_iso': inputNowLabel,
      'at_sunrise': <String, dynamic>{
        ...agniSunrise,
        'calculated_for': 'sunrise',
        'sunrise_iso': sunriseLabel,
      },
    },
    'Yogini_Vaasa': <String, dynamic>{
      ...yoginiNow,
      'calculated_for': 'input_now',
      'input_now_iso': inputNowLabel,
      'at_sunrise': <String, dynamic>{
        ...yoginiSunrise,
        'calculated_for': 'sunrise',
        'sunrise_iso': sunriseLabel,
      },
    },
    'Panchak': panchak,
    'Panchaka_Rahita': <String, dynamic>{
      ...panchakaRuntime,
      'is_auspicious': panchakaRuntime['has_dosha'] != true,
      'calculated_for': 'input_now',
      'input_now_iso': inputNowLabel,
      'at_sunrise': <String, dynamic>{
        ...panchakaSunrise,
        'calculated_for': 'sunrise',
        'sunrise_iso': sunriseLabel,
        'tithi': sunriseTithi,
        'tithi_name': tithiName(sunriseTithi),
        'nakshatra': sunriseNakNumber,
        'nakshatra_name': nakshatraName(sunriseNakIndex),
      },
    },
    'Vara_Tithi_Doshas': varaTithi,
    'Nitya_Yoga_Observations': nityaYoga,
    'Dagdha_Tithi': dagdhaTithi,
    'Dagdha_Yoga': dagdhaYoga,
    'Rikta_Tithi': riktaTithi,
    'Abhijit_Cancellation': abhijit,
    'Muhurta_Evaluation': <String, dynamic>{
      'scope': 'transit_only',
      'notes': const <String>[
        'No natal or person-specific inputs are used.',
        'Evaluation is derived only from current Panchang and transit state for the configured location/time.',
      ],
      'title': 'Complete Muhurta Evaluation - Centralized package output',
      'input_now': inputNowLabel,
      'date': date ?? '',
      'input_parameters': <String, dynamic>{
        'tithi_number': tithiNumber,
        'tithi_name': tithiName(tithiNumber),
        'tithi_number_base': 1,
        'vara_number': weekdayIndex,
        'vara_name': weekdayName(weekdayIndex),
        'vara_index_base': 0,
        'vara_sequence_number': weekdayIndex + 1,
        'vara_sequence_number_base': 1,
        'nakshatra_number': currentNakNumber,
        'nakshatra_name': nakshatraName(nakshatraIndex),
        'nakshatra_number_base': 1,
        'lagna_number': lagnaSignIndex + 1,
        'lagna_name': rasiName(lagnaSignIndex),
        'lagna_number_base': 1,
        'moon_sign_idx': moonSignIndex,
        'moon_sign_name': rasiName(moonSignIndex),
        'moon_sign_index_base': 0,
        'moon_sign_number': moonSignIndex + 1,
        'moon_sign_number_base': 1,
        'is_krishna_paksha': isKrishnaPaksha,
        'sunrise': sunriseDisplay,
        'sunrise_iso': sunriseLabel,
        'sunrise_decimal_hours': sunriseDecimalHours,
        'sunset': sunsetDisplay,
        'sunset_iso': sunsetIso,
        'sunset_decimal_hours': sunsetDecimalHours,
        'next_sunrise': nextSunriseDisplay,
        'next_sunrise_iso': nextSunriseIso,
        'next_sunrise_decimal_hours': nextSunriseDecimalHours,
        'current_time': currentTimeDisplay,
        'current_time_iso': inputNowLabel,
        'current_time_decimal_hours': currentTimeDecimalHours,
      },
      'evaluation_results': evaluationResults,
      'transit_suitability': transitSuitability,
      'rejection_report':
          ElectionalEvaluator.generateRejectionReport(evaluationResults),
    },
  };
}
