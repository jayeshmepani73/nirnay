/// Published Panchang Sandhya uses a fixed 24-minute ghati only for Madhyahna.
/// Pratah and Sayahna use three dynamic night ghatis (ratrimana / 30), not the
/// unused 2+1 fixed pratah/sayam ghati constants.
const double ghatikaInMinutes = 24;
const double madhyahnaSandhyaHalfGhatikas = 1.5;
const double sandhyaDynamicNightGhatikas = 3;

/// Julian Dates are returned as numbers. The caller formats clock times.
const String sandhyaPraharaTimeNote =
    'Times are Julian Dates; the caller formats them.';

const double _unixEpochJd = 2440587.5;
const double _secondsPerDay = 86400;

/// [sunrise], [solarNoon], [sunset], and [nextSunrise] are Julian Dates
/// (`num`) or [DateTime] instants. Parameter order is sunrise, solar noon,
/// sunset, next sunrise.
///
/// Returns `pratah_sandhya`, `madhyahna_sandhya`, and `sayahna_sandhya`.
/// Each window has `name`, `start_jd`, `end_jd`, and `duration_seconds`.
Map<String, dynamic> calculateSandhya(
  Object sunrise,
  Object solarNoon,
  Object sunset,
  Object nextSunrise,
) {
  final sunriseJd = _instantToJd(sunrise);
  final solarNoonJd = _instantToJd(solarNoon);
  final sunsetJd = _instantToJd(sunset);
  final nextSunriseJd = _instantToJd(nextSunrise);

  if (sunsetJd <= sunriseJd) {
    throw ArgumentError(
        'Sunset must be after sunrise for Sandhya calculation.');
  }
  if (nextSunriseJd <= sunsetJd) {
    throw ArgumentError(
      'Next sunrise must be after sunset for Sandhya calculation.',
    );
  }

  const ghatiSeconds = ghatikaInMinutes * 60;
  final nightSeconds = (nextSunriseJd - sunsetJd) * _secondsPerDay;
  final nightGhatiSeconds = nightSeconds / 30.0;
  final sandhyaDurationSeconds =
      sandhyaDynamicNightGhatikas * nightGhatiSeconds;
  const madhyahnaHalfSeconds = madhyahnaSandhyaHalfGhatikas * ghatiSeconds;
  final sandhyaDurationJd = sandhyaDurationSeconds / _secondsPerDay;
  const madhyahnaHalfJd = madhyahnaHalfSeconds / _secondsPerDay;

  return <String, dynamic>{
    'source': 'Published Panchang dynamic night-ghati Sandhya convention',
    'calculation_basis': 'dynamic_ratrimana_30_ghati_sandhya',
    'fixed_ghati_minutes': ghatikaInMinutes,
    'dynamic_night_ghati_seconds': nightGhatiSeconds,
    'sandhya_ghatikas': sandhyaDynamicNightGhatikas,
    'time_note': sandhyaPraharaTimeNote,
    'pratah_sandhya': _sandhyaWindow(
      'Pratah Sandhya',
      sunriseJd - sandhyaDurationJd,
      sunriseJd,
      sandhyaDurationSeconds,
    ),
    'madhyahna_sandhya': _sandhyaWindow(
      'Madhyahna Sandhya',
      solarNoonJd - madhyahnaHalfJd,
      solarNoonJd + madhyahnaHalfJd,
      madhyahnaHalfSeconds * 2,
    ),
    'sayahna_sandhya': _sandhyaWindow(
      'Sayahna Sandhya',
      sunsetJd,
      sunsetJd + sandhyaDurationJd,
      sandhyaDurationSeconds,
    ),
  };
}

/// Four equal day praharas and four equal night praharas.
///
/// [sunrise], [sunset], and [nextSunrise] are Julian Dates (`num`) or
/// [DateTime]. Day and night are each split into four equal parts of the
/// actual interval, matching `DailyPeriodsCalculator::calculatePrahara`.
List<Map<String, dynamic>> calculatePrahara(
  Object sunrise,
  Object sunset,
  Object nextSunrise,
) {
  final sunriseJd = _instantToJd(sunrise);
  final sunsetJd = _instantToJd(sunset);
  final nextSunriseJd = _instantToJd(nextSunrise);

  const dayNames = <String>[
    'Pratah Prahara',
    'Sangava Prahara',
    'Madhyahna Prahara',
    'Aparahna Prahara',
  ];
  const nightNames = <String>[
    'Pradosha Prahara',
    'Nishitha Prahara',
    'Triyama Prahara',
    'Usha Prahara',
  ];

  final daySeconds = (sunsetJd - sunriseJd) * _secondsPerDay;
  final nightSeconds = (nextSunriseJd - sunsetJd) * _secondsPerDay;
  final dayQuarter = daySeconds / 4.0;
  final nightQuarter = nightSeconds / 4.0;
  final praharas = <Map<String, dynamic>>[];

  for (var i = 0; i < 4; i++) {
    praharas.add(
      _praharaRow(
        period: 'Day',
        praharaNumber: i + 1,
        name: dayNames[i],
        startJd: sunriseJd + (i * dayQuarter) / _secondsPerDay,
        durationSeconds: dayQuarter,
      ),
    );
  }
  for (var i = 0; i < 4; i++) {
    praharas.add(
      _praharaRow(
        period: 'Night',
        praharaNumber: i + 5,
        name: nightNames[i],
        startJd: sunsetJd + (i * nightQuarter) / _secondsPerDay,
        durationSeconds: nightQuarter,
      ),
    );
  }

  return praharas;
}

Map<String, dynamic> _sandhyaWindow(
  String name,
  double startJd,
  double endJd,
  double durationSeconds,
) =>
    <String, dynamic>{
      'name': name,
      'start_jd': startJd,
      'end_jd': endJd,
      'duration_seconds': durationSeconds,
    };

Map<String, dynamic> _praharaRow({
  required String period,
  required int praharaNumber,
  required String name,
  required double startJd,
  required double durationSeconds,
}) =>
    <String, dynamic>{
      'period': period,
      'prahara_number': praharaNumber,
      'name': name,
      'start_jd': startJd,
      'end_jd': startJd + durationSeconds / _secondsPerDay,
      'duration_seconds': durationSeconds,
      'time_note': sandhyaPraharaTimeNote,
    };

double _instantToJd(Object instant) {
  if (instant is DateTime) {
    return instant.toUtc().microsecondsSinceEpoch / 1e6 / _secondsPerDay +
        _unixEpochJd;
  }
  if (instant is num) {
    if (!instant.isFinite) {
      throw ArgumentError('Julian Date must be finite.');
    }
    return instant.toDouble();
  }
  throw ArgumentError(
    'Expected a Julian Date number or DateTime, got ${instant.runtimeType}.',
  );
}
