/// Port of `astrology/core.py`.
library;

import 'py_compat.dart';
import 'zodiac_division.dart';

const double secondsPerHour = 3600;

/// Converts decimal degrees to (Degrees, Minutes, Seconds) tuple.
(int, int, double) toDms(double deg) {
  final d = pyInt(deg);
  final remD = (deg - d).abs();
  final m = pyInt(remD * 60);
  final s = (remD * 60 - m) * 60;
  return (d, m, s);
}

/// [toDms] keeping Python's int result for an int input: `(deg, 0, 0)`.
Object toDmsNum(num deg) => deg is int ? (deg, 0, 0) : toDms(deg.toDouble());

/// Normalize angle to 0-360 degrees.
double normalize(double x) => pyMod(x, 360);

/// Shortest distance between two angles on circle (0-180).
double getAngularDistance(double a, double b) {
  var diff = (a - b).abs();
  if (diff > 180) {
    diff = 360 - diff;
  }
  return diff;
}

/// Get sign index (0-11) from longitude.
int getSign(double lon) => pyIntMod(pyInt(lon / 30), 12);

/// Get degrees within the sign (0-30).
double getSignLon(double lon) => pyMod(lon, 30);

/// Calculates house number (1-12) based on sign and ascendant sign.
int getHouseNumFromLagna(int signIdx, int ascSignIdx) =>
    countSigns(signIdx, ascSignIdx);

/// Calculates inclusive sign count (1-12) between two signs.
int countSigns(int target, int start, {bool forward = true}) {
  if (forward) {
    return pyIntMod(target - start, 12) + 1;
  } else {
    return pyIntMod(start - target, 12) + 1;
  }
}

/// Calculates high-precision difference in minutes between two datetimes.
double getTimeDiffMinutesPrecise(PyDateTime dt1, PyDateTime dt2) {
  final diff = dt1.differenceMicros(dt2);
  return pyTotalSeconds(diff) / 60.0;
}

/// Calculates Navamsha sign index (0-11).
int getNavamsaSign(double lon) => navamsaSign(lon);

/// Converts a fractional period into Years, Months, Days.
(int, int, double) getDurationYmd(
  double totalYears, [
  double fractionOf120 = 1.0,
]) {
  final val = totalYears * fractionOf120;

  final years = pyInt(val);
  final remY = val - years;

  final startMonths = remY * 12;
  final months = pyInt(startMonths);
  final remM = startMonths - months;

  final days = remM * 30;

  return (years, months, days);
}

/// Adds Y, M, D to a date. D is float, so we add seconds too.
PyDateTime addPeriod(PyDateTime startDt, int y, int m, num dFloat) {
  // 1. Add Years
  PyDateTime dt;
  try {
    dt = startDt.replace(year: startDt.year + y);
  } on PyValueError {
    dt = startDt.replace(year: startDt.year + y, day: 28);
  }

  // 2. Add Months
  final yearDiff = pyIntFloorDiv(dt.month + m - 1, 12);
  final newMonth = pyIntMod(dt.month + m - 1, 12) + 1;
  final newYear = dt.year + yearDiff;

  // Clamp day
  final daysInMonth = pyDaysInMonth(newYear, newMonth);
  final newDay = dt.day < daysInMonth ? dt.day : daysInMonth;

  dt = dt.replace(year: newYear, month: newMonth, day: newDay);

  // 3. Add Days
  dt = dt.addMicros(pyTimedeltaMicros(days: dFloat));

  return dt;
}

// ===== NEW MATH HELPERS (Ported from panchang-core) =====

/// Calculates signed angular difference within (-180, 180].
double signedDiff(double angle, double target) {
  var diff = normalize(angle - target);
  if (diff > 180.0) {
    diff -= 360.0;
  }
  return diff;
}

/// Shortest arc between two longitudes (0-180).
double minimalAngularSeparation(double a, double b) {
  final delta = (normalize(a) - normalize(b)).abs();
  return pyMin(delta, 360.0 - delta);
}

/// Converts datetime to decimal hours (0-24).
double toDecimalHours(PyDateTime dt) =>
    dt.hour +
    dt.minute / 60.0 +
    (dt.second + dt.microsecond / 1000000) / 3600.0;

/// Calculates decimal hours passed from a base datetime.
double toDecimalHoursFromBase(PyDateTime dt, PyDateTime base) {
  final diff = pyTotalSeconds(dt.differenceMicros(base));
  return diff / 3600.0;
}

/// Formats time according to 12h or 24h notation.
String formatTime(PyDateTime dt, [String notation = '12h']) {
  if (notation == '24h') {
    return dt.strftime('%H:%M:%S');
  }
  return dt.strftime('%I:%M:%S %p');
}

/// Formats date and time according to Indian or ISO standards.
String formatDateTime(PyDateTime dt, [String fmt = 'indian_12h']) {
  if (fmt == 'indian_24h') {
    return dt.strftime('%d/%m/%Y %H:%M:%S');
  }
  if (fmt == 'iso8601') {
    return dt.isoformat();
  }
  // Default indian_12h
  return dt.strftime('%d/%m/%Y %I:%M:%S %p');
}

/// Formats an angle as decimal degrees or DMS string.
Object formatAngle(double angle, [String unit = 'degree']) {
  if (unit == 'dms') {
    final (d, m, s) = toDms(angle);
    return '$d° $m\' ${pyFormatF(s, 2)}"';
  }
  return normalize(angle);
}

/// Formats minutes using the panchang-core mixed duration convention.
String formatDuration(double minutes) {
  final h = (minutes / 60.0).floor();
  final m = pyMod(minutes, 60).floor();
  final s = pyMod(minutes * 60.0, 60);
  final sStr = pyFormatG(s, 14);
  if (h > 0) {
    return '${h}h ${m}m ${sStr}s';
  }
  return '${m}m ${sStr}s';
}
