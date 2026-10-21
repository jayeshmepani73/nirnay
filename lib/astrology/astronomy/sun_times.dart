/// Port of `astronomy/sun_times.py`.
library;

import '../core/py_compat.dart';
import '../core/py_tz.dart';
import 'ephemeris.dart' show getTzinfo;
import 'jme_compat.dart' as jme;

/// Python `float(x)` for the numeric and text values a birth map carries.
double pyFloatOf(Object v) {
  if (v is double) {
    return v;
  }
  if (v is int) {
    return v.toDouble();
  }
  if (v is String) {
    final parsed = double.tryParse(v.trim());
    if (parsed == null) {
      throw PyValueError('could not convert string to float: ${v.trim()}');
    }
    return parsed;
  }
  throw ArgumentError('float() argument must be a string or a real number');
}

/// `datetime.date` as a validated (year, month, day).
(int, int, int) pyDate(int year, int month, int day) {
  final d = PyDateTime(year, month, day);
  return (d.year, d.month, d.day);
}

/// `date + timedelta(days=n)`.
(int, int, int) pyDateAddDays((int, int, int) date, int days) {
  final d = PyDateTime(date.$1, date.$2, date.$3).addMicros(days * 86400000000);
  return (d.year, d.month, d.day);
}

/// `(date1 - date2).days`.
int pyDateDiffDays((int, int, int) a, (int, int, int) b) =>
    PyDateTime(a.$1, a.$2, a.$3)
        .differenceMicros(PyDateTime(b.$1, b.$2, b.$3)) ~/
    86400000000;

/// `datetime.date()` of an aware or naive value.
(int, int, int) pyDateOf(PyDateTime dt) => (dt.year, dt.month, dt.day);

/// Python ordering of two aware (or two naive) datetimes: negative, zero or
/// positive as `a < b`, `a == b` or `a > b`.
int pyDateTimeCompare(PyDateTime a, PyDateTime b) {
  final d = a.differenceMicros(b);
  return d < 0 ? -1 : (d > 0 ? 1 : 0);
}

/// `tz.localize(naive)` for a pytz zone, `naive.replace(tzinfo=tz)` for the
/// fixed offset `get_tzinfo` returns for a configured UTC offset.
PyDateTime localizeOrReplace(Object tz, PyDateTime naive) {
  if (tz is PyTzZone) {
    return tz.localize(naive);
  }
  final (offset, name) = tz as (int, String);
  return naive.withWallOffset(offset, name);
}

/// `aware.astimezone(tz)` for either kind of zone `get_tzinfo` returns.
PyDateTime astimezone(PyDateTime aware, Object tz) {
  if (tz is PyTzZone) {
    return tz.fromUtcMicros(aware.utcMicros);
  }
  final (offset, name) = tz as (int, String);
  return aware.withOffset(offset, name);
}

double _localMidnightJd((int, int, int) date, Object tz) {
  final localMidnight =
      localizeOrReplace(tz, PyDateTime(date.$1, date.$2, date.$3));
  final utcDt = localMidnight.toUtc();
  final hourDecimal = utcDt.hour + utcDt.minute / 60.0 + utcDt.second / 3600.0;
  return jme.julday(utcDt.year, utcDt.month, utcDt.day, hourDecimal);
}

PyDateTime _jdUtToDatetime(double jdUt, Object tz) {
  final (year, month, day, hour) = jme.revjul(jdUt, jme.GREG_CAL);
  final wholeHour = pyInt(hour);
  final minuteFloat = (hour - wholeHour) * 60.0;
  final minute = pyInt(minuteFloat);
  final secondFloat = (minuteFloat - minute) * 60.0;
  var second = pyInt(secondFloat);
  var microsecond = pyInt((secondFloat - second) * 1000000.0);
  if (microsecond >= 1000000) {
    second += 1;
    microsecond -= 1000000;
  }
  final utcDt = PyDateTime(
    year,
    month,
    day,
    wholeHour,
    minute,
    second,
    microsecond,
    0,
    'UTC',
  );
  return astimezone(utcDt, tz);
}

/// The Sun rise or set at or nearest to [date] in local time.
PyDateTime sunEventForDate(
  (int, int, int) date,
  Object tz,
  double latitude,
  double longitude,
  int eventFlag, [
  double altitude = 0.0,
]) {
  final geopos = [longitude, latitude, altitude];
  final localStartJd = _localMidnightJd(date, tz);
  final candidates = <PyDateTime>[];

  for (final offset in const [-0.5, 0.0, 0.5]) {
    final (retflag, tret) = jme.riseTrans(
      localStartJd + offset,
      jme.SUN,
      eventFlag,
      geopos,
      atpress: 0,
      attemp: 0,
      flags: jme.FLG_JME,
    );
    if (retflag < 0) {
      continue;
    }
    candidates.add(_jdUtToDatetime(tret[0], tz));
  }

  final sameDay = [
    for (final e in candidates)
      if (pyDateOf(e) == date) e,
  ];
  if (sameDay.isNotEmpty) {
    var best = sameDay.first;
    for (final e in sameDay.skip(1)) {
      if (pyDateTimeCompare(e, best) < 0) {
        best = e;
      }
    }
    return best;
  }
  if (candidates.isNotEmpty) {
    var best = candidates.first;
    var bestKey = pyDateDiffDays(pyDateOf(best), date).abs();
    for (final e in candidates.skip(1)) {
      final k = pyDateDiffDays(pyDateOf(e), date).abs();
      if (k < bestKey) {
        best = e;
        bestKey = k;
      }
    }
    return best;
  }
  throw jme.JmeRuntimeError(
    'JPL Moshier Ephemeris could not calculate the requested Sun event.',
  );
}

double _altitudeOf(Map<String, Object> birth) => pyFloatOf(
      birth.containsKey('altitude')
          ? birth['altitude']!
          : (birth.containsKey('elevation') ? birth['elevation']! : 0.0),
    );

/// Sunrise and sunset for the birth date and location, as aware datetimes.
(PyDateTime, PyDateTime) getSunriseSunset(Map<String, Object> birth) {
  final tz = getTzinfo(birth);
  final date = pyDate(
    pyMapGet(birth, 'year') as int,
    pyMapGet(birth, 'month') as int,
    pyMapGet(birth, 'day') as int,
  );
  final altitude = _altitudeOf(birth);

  final sunrise = sunEventForDate(
    date,
    tz,
    pyFloatOf(pyMapGet(birth, 'latitude')),
    pyFloatOf(pyMapGet(birth, 'longitude')),
    jme.CALC_RISE,
    altitude,
  );
  final sunset = sunEventForDate(
    date,
    tz,
    pyFloatOf(pyMapGet(birth, 'latitude')),
    pyFloatOf(pyMapGet(birth, 'longitude')),
    jme.CALC_SET,
    altitude,
  );
  return (sunrise, sunset);
}

/// Birth time as an aware datetime.
PyDateTime getBirthDatetime(Map<String, Object> birth) {
  final tz = getTzinfo(birth);
  final dt = PyDateTime(
    pyMapGet(birth, 'year') as int,
    pyMapGet(birth, 'month') as int,
    pyMapGet(birth, 'day') as int,
    pyMapGet(birth, 'hour') as int,
    pyMapGet(birth, 'minute') as int,
    pyMapGet(birth, 'second') as int,
  );
  return localizeOrReplace(tz, dt);
}

/// Whether the birth falls between sunrise and sunset.
bool isDayBirth(Map<String, Object> birth) {
  final (sunrise, sunset) = getSunriseSunset(birth);
  final birthDt = getBirthDatetime(birth);
  return pyDateTimeCompare(sunrise, birthDt) <= 0 &&
      pyDateTimeCompare(birthDt, sunset) < 0;
}

/// Day or night interval in seconds, its start, and whether it is a day birth.
(double, PyDateTime, bool) getIntervalAndStart(Map<String, Object> birth) {
  final (sunrise, sunset) = getSunriseSunset(birth);
  final birthDt = getBirthDatetime(birth);

  double interval;
  PyDateTime start;
  if (pyDateTimeCompare(sunrise, birthDt) <= 0 &&
      pyDateTimeCompare(birthDt, sunset) < 0) {
    interval = pyTotalSeconds(sunset.differenceMicros(sunrise));
    start = sunrise;
  } else {
    final nextDay = pyDateAddDays(
      pyDate(
        pyMapGet(birth, 'year') as int,
        pyMapGet(birth, 'month') as int,
        pyMapGet(birth, 'day') as int,
      ),
      1,
    );
    final tz = getTzinfo(birth);
    final nextSunrise = sunEventForDate(
      nextDay,
      tz,
      pyFloatOf(pyMapGet(birth, 'latitude')),
      pyFloatOf(pyMapGet(birth, 'longitude')),
      jme.CALC_RISE,
      _altitudeOf(birth),
    );
    interval = pyTotalSeconds(nextSunrise.differenceMicros(sunset));
    start = sunset;
  }
  return (interval, start, isDayBirth(birth));
}
