/// Port of `config.py`: the reference profile and run settings.
///
/// Python computes `AYANAMSA_DEG` at import; here `AYANAMSA_DEG` computes it on
/// first use, after `configureJmeCompat`.
// ignore_for_file: constant_identifier_names, non_constant_identifier_names
library;

import '../astronomy/ephemeris.dart' show toJdUtc;
import '../astronomy/jme_compat.dart' as jme;
import 'constants.dart' show SIDM_MAP;
import 'py_compat.dart' show PyValueError;

/// Time input modes:
/// - Modern recorded birth time: use a normal IANA timezone only, e.g.
///   "Asia/Kolkata".
/// - Historical Local Mean Time: keep timezone as a fallback label, set
///   time_system="LMT", and set utc_offset_seconds to the longitude-derived
///   UTC offset.
/// - If utc_offset_seconds is present, it overrides timezone for natal JD/sun
///   timing.
const Map<String, Object> BIRTH = {
  'year': 2002,
  'month': 9,
  'day': 16,
  'hour': 23,
  'minute': 55,
  'second': 40,
  'timezone': 'Asia/Kolkata',
  'latitude': 23.250000,
  'longitude': 69.666667,
  'altitude': 110.0,
  'place': 'Bhuj, Gujarat, India',
};

/// Current-moment features (transits, hora, panchapakshi). Precise Bhuj.
const Map<String, Object> CURRENT = {
  'latitude': 23.2472446,
  'longitude': 69.668339,
  'altitude': 0.0,
  'timezone': 'Asia/Kolkata',
};

const String NAME = 'Jayesh Mepani';
const String AYANAMSA = 'TRUE_LAHIRI';

double? _ayanamsaDeg;

/// True Citra (TRUE_LAHIRI): Spica at 180° on the true equinox of date.
/// At the reference birth instant the value is 23.874740° = 23° 52′ 29.06″.
double get AYANAMSA_DEG {
  if (_ayanamsaDeg != null) {
    return _ayanamsaDeg!;
  }
  final (jdBirth, _) = toJdUtc(BIRTH);
  final siderealMode = SIDM_MAP[AYANAMSA.toUpperCase()];
  if (siderealMode == null) {
    throw PyValueError('Unknown ayanamsa: $AYANAMSA');
  }
  jme.setSidMode(siderealMode);
  return _ayanamsaDeg = jme.getAyanamsaUt(jdBirth);
}

/// Panchanga-only global calendar mode. Accepted values: "Amanta",
/// "Purnimanta".
const String PANCHANGA_CALENDAR_TYPE = 'Amanta';
const String PANCHANGA_LOCALE = 'en';

/// Canonical Ṣaṇṇavati default. Other presentation profiles may be added
/// without changing the astronomical/tithi engine.
const String PANCHANG_SHANNAVATI_PROFILE = 'dharma_sindhu';

/// Festival tradition used when a rule has tradition variants (panchang-core
/// config('panchang.festivals.default_tradition')).
const String PANCHANG_DEFAULT_TRADITION = 'Vaishnava';

const List<int> DIVISIONS = [
  1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 16, 20, 24, 27, 30, 40, 45, 60, //
  72, 81, 108, 144, 150, 300,
];
