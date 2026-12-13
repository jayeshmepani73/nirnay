/// Python numeric, formatting and datetime semantics reproduced in Dart.
///
/// Every helper here mirrors a specific CPython behaviour so that ported
/// astrology code gives bit-identical doubles and identical strings.
library;

import 'package:flutter/foundation.dart' show immutable;

import 'dart:typed_data';

import 'py_localtime.dart';
import 'py_lower_data.dart';
import 'py_title_data.dart';
import 'py_upper_data.dart';

/// Python `OverflowError`.
class PyOverflowError implements Exception {
  PyOverflowError(this.message);
  final String message;
  @override
  String toString() => 'OverflowError: $message';
}

/// `datetime.datetime.fromtimestamp(t, pytz.UTC)` as microseconds since
/// 0001-01-01. CPython splits the float into seconds and microseconds,
/// rounding half to even, and checks the year through C `gmtime`.
int pyFromTimestampUtcMicros(double d) {
  if (d.isNaN) {
    throw PyValueError('Invalid value NaN (not a number)');
  }
  var intpart = d.truncateToDouble();
  var floatpart = _roundHalfEven((d - intpart) * 1e6);
  if (floatpart >= 1e6) {
    floatpart -= 1e6;
    intpart += 1.0;
  } else if (floatpart < 0) {
    floatpart += 1e6;
    intpart -= 1.0;
  }
  if (!(intpart >= -9223372036854775808.0 && intpart < 9223372036854775808.0)) {
    throw PyOverflowError('timestamp out of range for platform time_t');
  }
  final secs = intpart.toInt();
  // gmtime's proleptic Gregorian year (days from civil, Hinnant).
  final z = pyIntFloorDiv(secs, 86400) + 719468;
  final era = pyIntFloorDiv(z, 146097);
  final doe = z - era * 146097;
  final yoe = (doe - doe ~/ 1460 + doe ~/ 36524 - doe ~/ 146096) ~/ 365;
  final doy = doe - (365 * yoe + yoe ~/ 4 - yoe ~/ 100);
  final mp = (5 * doy + 2) ~/ 153;
  final year = yoe + era * 400 + (mp >= 10 ? 1 : 0);
  if (year - 1900 > 2147483647 || year - 1900 < -2147483648) {
    throw PyOSError(75, 'Value too large for defined data type');
  }
  if (year < 1 || year > 9999) {
    throw PyValueError('year $year is out of range');
  }
  return (secs + 62135596800) * 1000000 + floatpart.toInt();
}

/// C `_PyTime_Round` with `_PyTime_ROUND_HALF_EVEN`.
double _roundHalfEven(double x) {
  var rounded = x.roundToDouble();
  if ((x - rounded).abs() == 0.5) {
    rounded = 2.0 * (x / 2.0).roundToDouble();
  }
  return rounded;
}

/// Python `OSError` from a failed C library call.
class PyOSError implements Exception {
  PyOSError(this.errno, this.strerror);
  final int errno;
  final String strerror;
  @override
  String toString() => 'OSError: [Errno $errno] $strerror';
}

/// Python `ValueError`.
class PyValueError implements Exception {
  PyValueError(this.message);
  final String message;
  @override
  String toString() => 'ValueError: $message';
}

/// Python float `a % b` (CPython `float_rem`): the result takes the sign of
/// the divisor, and a zero result is `copysign(0.0, b)`.
double pyMod(double a, double b) {
  if (b == 0.0) {
    throw UnsupportedError('float modulo by zero');
  }
  var mod = _fmod(a, b);
  if (mod != 0.0) {
    if ((b < 0) != (mod < 0)) {
      mod += b;
    }
  } else {
    mod = b.isNegative ? -0.0 : 0.0;
  }
  return mod;
}

/// Python float `a // b` (CPython `float_floor_div` via `_float_div_mod`).
double pyFloorDiv(double a, double b) {
  if (b == 0.0) {
    throw UnsupportedError('float floor division by zero');
  }
  var mod = _fmod(a, b);
  var div = (a - mod) / b;
  if (mod != 0.0) {
    if ((b < 0) != (mod < 0)) {
      mod += b;
      div -= 1.0;
    }
  }
  double floordiv;
  if (div != 0.0) {
    floordiv = div.floorToDouble();
    if (div - floordiv > 0.5) {
      floordiv += 1.0;
    }
  } else {
    final q = a / b;
    floordiv = q.isNegative ? -0.0 : 0.0;
  }
  return floordiv;
}

/// Python int `a // b`: floor division.
int pyIntFloorDiv(int a, int b) {
  if (b == 0) {
    throw UnsupportedError('integer division by zero');
  }
  final q = a ~/ b;
  if ((a % b != 0) && ((a < 0) != (b < 0))) {
    return q - 1;
  }
  return q;
}

/// Python int `a % b`: result takes the sign of the divisor.
int pyIntMod(int a, int b) {
  if (b == 0) {
    throw UnsupportedError('integer modulo by zero');
  }
  final r = a.remainder(b);
  if (r != 0 && ((r < 0) != (b < 0))) {
    return r + b;
  }
  return r;
}

/// C `fmod`, exact (Dart `remainder` on doubles is the IEEE fmod).
double _fmod(double a, double b) => a.remainder(b);

/// Python `int(x)` on a float: truncation toward zero.
int pyInt(double x) {
  if (x.isNaN) {
    throw PyValueError('cannot convert float NaN to integer');
  }
  if (x.isInfinite) {
    throw UnsupportedError('cannot convert float infinity to integer');
  }
  if (x.abs() >= 9223372036854775808.0) {
    // Python returns an arbitrary-precision int here; a Dart int would
    // saturate silently, so refuse instead of returning a wrong value.
    throw UnsupportedError('int($x) exceeds 64 bits');
  }
  return x.truncate();
}

/// Python `a / b` for two ints: the exact quotient correctly rounded to the
/// nearest double (half to even), even when |a| or |b| exceed 2**53.
double pyIntTrueDiv(int a, int b) {
  if (b == 0) {
    throw UnsupportedError('division by zero');
  }
  const limit = 9007199254740992; // 2**53
  if (a.abs() <= limit && b.abs() <= limit) {
    return a / b;
  }
  final neg = (a < 0) != (b < 0);
  var n = BigInt.from(a).abs();
  var d = BigInt.from(b).abs();
  if (n == BigInt.zero) {
    return neg ? -0.0 : 0.0;
  }
  // Scale so the integer quotient has exactly 55 bits (53 + guard + 1).
  var shift = 55 - (n.bitLength - d.bitLength);
  if (shift > 0) {
    n <<= shift;
  } else {
    d <<= -shift;
  }
  var q = n ~/ d;
  var r = n - q * d;
  if (q.bitLength > 55) {
    // One bit too many: fold the low bit into the remainder sticky.
    r = r + (q & BigInt.one) * d;
    q >>= 1;
    shift -= 1;
  } else if (q.bitLength < 55) {
    n <<= 1;
    shift += 1;
    q = n ~/ d;
    r = n - q * d;
  }
  // q has 55 bits: keep 53, round on the 2 low bits plus the sticky remainder.
  final low = (q & BigInt.from(3)).toInt();
  var m = q >> 2;
  final sticky = r != BigInt.zero;
  if (low > 2 || (low == 2 && (sticky || m.isOdd))) {
    m += BigInt.one;
  }
  final value = m.toDouble() * _pow2(2 - shift);
  return neg ? -value : value;
}

double _pow2(int e) {
  var r = 1.0;
  if (e >= 0) {
    for (var i = 0; i < e; i++) {
      r *= 2.0;
    }
  } else {
    for (var i = 0; i < -e; i++) {
      r /= 2.0;
    }
  }
  return r;
}

/// Python `round(x)` with no digits: round half to even, returns int.
int pyRound(double x) {
  if (x.isNaN) {
    throw PyValueError('cannot convert float NaN to integer');
  }
  final f = x.floorToDouble();
  final diff = x - f;
  if (diff > 0.5) {
    return f.toInt() + 1;
  }
  if (diff < 0.5) {
    return f.toInt();
  }
  final fi = f.toInt();
  return fi.isEven ? fi : fi + 1;
}

/// Python `round(x, ndigits)` for floats: correctly rounded through the
/// exact decimal value, half to even, as CPython `double_round` does.
double pyRoundDigits(double x, int ndigits) {
  if (x.isNaN || x.isInfinite || x == 0.0) {
    return x;
  }
  final s = _formatFixedExact(x, ndigits);
  final r = double.parse(s);
  if (r == 0.0) {
    return x.isNegative ? -0.0 : 0.0;
  }
  return r;
}

// ---------------------------------------------------------------------------
// Exact decimal expansion of a double.
// ---------------------------------------------------------------------------

/// Returns (negative, digits, exp10) with value == digits * 10^exp10 exactly.
(bool, BigInt, int) _exactDecimal(double x) {
  final bd = ByteData(8)..setFloat64(0, x);
  final bits = bd.getUint64(0);
  final neg = (bits >> 63) != 0;
  final expBits = (bits >> 52) & 0x7ff;
  final frac = bits & 0xfffffffffffff;
  BigInt mant;
  int e2;
  if (expBits == 0) {
    mant = BigInt.from(frac);
    e2 = -1074;
  } else {
    mant = BigInt.from(frac) + (BigInt.one << 52);
    e2 = expBits - 1075;
  }
  if (e2 >= 0) {
    return (neg, mant << e2, 0);
  }
  // mant / 2^k == mant * 5^k / 10^k
  final k = -e2;
  return (neg, mant * BigInt.from(5).pow(k), -k);
}

/// Rounds digits*10^exp10 to an integer multiple of 10^target, half-even.
BigInt _roundToExp(BigInt digits, int exp10, int target) {
  if (exp10 >= target) {
    return digits * BigInt.from(10).pow(exp10 - target);
  }
  final div = BigInt.from(10).pow(target - exp10);
  var q = digits ~/ div;
  final r = digits - q * div;
  final twice = r * BigInt.two;
  if (twice > div || (twice == div && q.isOdd)) {
    q += BigInt.one;
  }
  return q;
}

String _formatFixedExact(double x, int prec) {
  final (neg, digits, exp10) = _exactDecimal(x);
  final q = _roundToExp(digits, exp10, -prec);
  var s = q.toString();
  if (prec > 0) {
    if (s.length <= prec) {
      s = s.padLeft(prec + 1, '0');
    }
    s = '${s.substring(0, s.length - prec)}.${s.substring(s.length - prec)}';
  }
  return neg ? '-$s' : s;
}

/// Python `f'{x:.{prec}f}'`.
String pyFormatF(double x, int prec) {
  if (x.isNaN) {
    return 'nan';
  }
  if (x.isInfinite) {
    return x > 0 ? 'inf' : '-inf';
  }
  return _formatFixedExact(x, prec);
}

/// Python `f'{x:.{prec}e}'`.
String pyFormatE(double x, int prec) {
  if (x.isNaN) {
    return 'nan';
  }
  if (x.isInfinite) {
    return x > 0 ? 'inf' : '-inf';
  }
  final (mant, exp, neg) = _sciDigits(x, prec + 1);
  var s = mant.substring(0, 1);
  if (prec > 0) {
    s = '$s.${mant.substring(1)}';
  }
  return '${neg ? '-' : ''}${s}e${_expStr(exp)}';
}

/// Significant digits (exactly [sig] of them, half-even) and decimal exponent
/// such that value = d.ddd * 10^exp.
(String, int, bool) _sciDigits(double x, int sig) {
  final (neg, digits, exp10) = _exactDecimal(x);
  if (digits == BigInt.zero) {
    return ('0' * sig, 0, neg);
  }
  final len = digits.toString().length;
  var exp = len - 1 + exp10;
  var q = _roundToExp(digits, exp10, exp - sig + 1);
  if (q.toString().length > sig) {
    exp += 1;
    q = _roundToExp(digits, exp10, exp - sig + 1);
  }
  return (q.toString(), exp, neg);
}

String _expStr(int exp) {
  final sign = exp < 0 ? '-' : '+';
  return '$sign${exp.abs().toString().padLeft(2, '0')}';
}

/// Python `f'{x:.{prec}g}'` (no `#` flag).
String pyFormatG(double x, int prec) {
  if (x.isNaN) {
    return 'nan';
  }
  if (x.isInfinite) {
    return x > 0 ? 'inf' : '-inf';
  }
  final p = prec == 0 ? 1 : prec;
  if (x == 0.0) {
    return x.isNegative ? '-0' : '0';
  }
  final (mant, exp, neg) = _sciDigits(x, p);
  String body;
  if (-4 <= exp && exp < p) {
    // fixed with p - 1 - exp decimals, then strip trailing zeros
    if (exp >= 0) {
      final intPart = mant.substring(0, exp + 1);
      final fracPart = mant.substring(exp + 1);
      body = fracPart.isEmpty ? intPart : '$intPart.$fracPart';
    } else {
      body = '0.${'0' * (-exp - 1)}$mant';
    }
    if (body.contains('.')) {
      body = body.replaceFirst(RegExp(r'0+$'), '');
      body = body.replaceFirst(RegExp(r'\.$'), '');
    }
  } else {
    var m = mant.substring(0, 1);
    final rest = mant.substring(1).replaceFirst(RegExp(r'0+$'), '');
    if (rest.isNotEmpty) {
      m = '$m.$rest';
    }
    body = '${m}e${_expStr(exp)}';
  }
  return neg ? '-$body' : body;
}

/// Python `repr(float)` / `str(float)`: shortest round-trip digits, with
/// scientific notation when the decimal exponent is < -4 or >= 16.
String pyReprFloat(double x) {
  if (x.isNaN) {
    return 'nan';
  }
  if (x.isInfinite) {
    return x > 0 ? 'inf' : '-inf';
  }
  if (x == 0.0) {
    return x.isNegative ? '-0.0' : '0.0';
  }
  final neg = x < 0;
  // Dart's toStringAsExponential() yields the shortest round-trip digits.
  final e = x.abs().toStringAsExponential();
  final parts = e.split('e');
  final digits = parts[0].replaceAll('.', '');
  final exp = int.parse(parts[1]);
  String body;
  if (exp < -4 || exp >= 16) {
    final m =
        digits.length > 1 ? '${digits[0]}.${digits.substring(1)}' : digits;
    body = '${m}e${_expStr(exp)}';
  } else if (exp >= 0) {
    if (digits.length <= exp + 1) {
      body = '${digits.padRight(exp + 1, '0')}.0';
    } else {
      body = '${digits.substring(0, exp + 1)}.${digits.substring(exp + 1)}';
    }
  } else {
    body = '0.${'0' * (-exp - 1)}$digits';
  }
  return neg ? '-$body' : body;
}

// ---------------------------------------------------------------------------
// datetime.timedelta / datetime arithmetic
// ---------------------------------------------------------------------------

/// `datetime.timedelta(...)` as integer microseconds, following CPython's
/// `_pydatetime.timedelta.__new__` exactly. Pass Dart `int` where Python
/// passes an `int` and `double` where Python passes a `float`; the two take
/// different branches, as they do in CPython.
int pyTimedeltaMicros({
  num days = 0,
  num seconds = 0,
  num microseconds = 0,
  num milliseconds = 0,
  num minutes = 0,
  num hours = 0,
  num weeks = 0,
}) {
  var d = 0;
  var s = 0;
  final daysN = days + weeks * 7;
  final secondsN = seconds + minutes * 60 + hours * 3600;
  final microsN = microseconds + milliseconds * 1000;

  double daysecondsfrac;
  if (daysN is double) {
    final (dayfrac, wholeDays) = _modf(daysN);
    final (dsf, dsw) = _modf(dayfrac * (24.0 * 3600.0));
    daysecondsfrac = dsf;
    s = dsw.toInt();
    d = wholeDays.toInt();
  } else {
    daysecondsfrac = 0.0;
    d = daysN as int;
  }

  double secondsfrac;
  int secondsI;
  if (secondsN is double) {
    final (sf, sw) = _modf(secondsN);
    secondsI = sw.toInt();
    secondsfrac = sf + daysecondsfrac;
  } else {
    secondsI = secondsN as int;
    secondsfrac = daysecondsfrac;
  }
  d += pyIntFloorDiv(secondsI, 86400);
  s += pyIntMod(secondsI, 86400);

  final usdouble = secondsfrac * 1e6;
  int us;
  if (microsN is double) {
    us = pyRound(microsN + usdouble);
    final sec = pyIntFloorDiv(us, 1000000);
    us = pyIntMod(us, 1000000);
    d += pyIntFloorDiv(sec, 86400);
    s += pyIntMod(sec, 86400);
  } else {
    var mi = microsN as int;
    final sec = pyIntFloorDiv(mi, 1000000);
    mi = pyIntMod(mi, 1000000);
    d += pyIntFloorDiv(sec, 86400);
    s += pyIntMod(sec, 86400);
    us = pyRound(mi + usdouble);
  }
  s += pyIntFloorDiv(us, 1000000);
  us = pyIntMod(us, 1000000);
  d += pyIntFloorDiv(s, 86400);
  s = pyIntMod(s, 86400);
  if (d.abs() > 999999999) {
    throw UnsupportedError('timedelta # of days is too large: $d');
  }
  return (d * 86400 + s) * 1000000 + us;
}

/// C `modf`: (fractional part, integral part), both carrying the sign of x.
(double, double) _modf(double x) {
  if (x.isInfinite) {
    return (x.isNegative ? -0.0 : 0.0, x);
  }
  final whole = x.truncateToDouble();
  var frac = x - whole;
  if (frac == 0.0 && x.isNegative) {
    frac = -0.0;
  }
  return (frac, whole);
}

/// `timedelta.total_seconds()` for an integer microsecond count.
double pyTotalSeconds(int micros) => pyIntTrueDiv(micros, 1000000);

/// `calendar.monthrange(year, month)[1]`.
int pyDaysInMonth(int year, int month) {
  const days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (month == 2 && _isLeap(year)) {
    return 29;
  }
  return days[month - 1];
}

const int _epochSeconds = 719163 * 86400;

// Microseconds from 0001-01-01 to 10000-01-01.
const int _maxWallMicros = 3652059 * 86400000000;

// CPython's utc_to_seconds: seconds since 0001-01-01 minus one day.
int _utcToSeconds(int y, int m, int d, int hh, int mm, int ss) {
  if (y < 1 || y > 9999) {
    throw PyValueError('year $y is out of range');
  }
  return ((_ymdToOrd(y, m, d) * 24 + hh) * 60 + mm) * 60 + ss;
}

// CPython's local(u): the local wall clock of instant u, as seconds.
int _localSeconds(int u) {
  final (y, m, d, hh, mm, ss) = pyLocaltime(u - _epochSeconds);
  return _utcToSeconds(y, m, d, hh, mm, ss);
}

// CPython's local_to_seconds with fold 0: solve t = local(u) for u.
int _localToSeconds(int t) {
  const maxFoldSeconds = 24 * 3600;
  var lt = _localSeconds(t);
  final a = lt - t;
  final u1 = t - a;
  final t1 = _localSeconds(u1);
  int b;
  if (t1 == t) {
    final u2 = u1 - maxFoldSeconds;
    lt = _localSeconds(u2);
    b = lt - u2;
    if (a == b) {
      return u1;
    }
  } else {
    b = t1 - u1;
  }
  final u2 = t - b;
  final t2 = _localSeconds(u2);
  if (t2 == t) {
    return u2;
  }
  if (t1 == t) {
    return u1;
  }
  return u1 > u2 ? u1 : u2;
}

bool _isLeap(int y) => y % 4 == 0 && (y % 100 != 0 || y % 400 == 0);

/// Python naive or aware `datetime` value. Fields are the wall-clock fields;
/// [utcOffsetMicros] is null for a naive value.
@immutable
class PyDateTime {
  PyDateTime(
    this.year,
    this.month,
    this.day, [
    this.hour = 0,
    this.minute = 0,
    this.second = 0,
    this.microsecond = 0,
    this.utcOffsetMicros,
    this.tzName,
    this.pytzZone,
  ]) {
    if (year < 1 || year > 9999) {
      throw PyValueError('year $year is out of range');
    }
    if (month < 1 || month > 12) {
      throw PyValueError('month must be in 1..12');
    }
    if (day < 1 || day > pyDaysInMonth(year, month)) {
      throw PyValueError('day is out of range for month');
    }
    if (hour < 0 || hour > 23) {
      throw PyValueError('hour must be in 0..23');
    }
    if (minute < 0 || minute > 59) {
      throw PyValueError('minute must be in 0..59');
    }
    if (second < 0 || second > 59) {
      throw PyValueError('second must be in 0..59');
    }
    if (microsecond < 0 || microsecond > 999999) {
      throw PyValueError('microsecond must be in 0..999999');
    }
  }

  /// Build from microseconds since 0001-01-01T00:00 (proleptic Gregorian).
  factory PyDateTime.fromOrdinalMicros(
    int micros, [
    int? utcOffsetMicros,
    String? tzName,
    String? pytzZone,
  ]) {
    final days = pyIntFloorDiv(micros, 86400000000);
    var rem = pyIntMod(micros, 86400000000);
    final ymd = _ordToYmd(days + 1);
    final h = rem ~/ 3600000000;
    rem -= h * 3600000000;
    final mi = rem ~/ 60000000;
    rem -= mi * 60000000;
    final s = rem ~/ 1000000;
    final us = rem - s * 1000000;
    return PyDateTime(
      ymd.$1,
      ymd.$2,
      ymd.$3,
      h,
      mi,
      s,
      us,
      utcOffsetMicros,
      tzName,
      pytzZone,
    );
  }

  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final int second;
  final int microsecond;
  final int? utcOffsetMicros;
  final String? tzName;

  /// The pytz zone whose tzinfo this value carries (pytz keeps one tzinfo
  /// per zone and offset, and `astimezone(dt.tzinfo)` converts by zone);
  /// null for naive values and fixed-offset `datetime.timezone` values.
  final String? pytzZone;

  bool get isAware => utcOffsetMicros != null;

  /// `tzname()`: the zone name, or Python's `datetime.timezone` default.
  String? tzname() =>
      utcOffsetMicros == null ? null : (tzName ?? _utcName(utcOffsetMicros!));

  /// Wall-clock microseconds since 0001-01-01.
  int get wallMicros =>
      (_ymdToOrd(year, month, day) - 1) * 86400000000 +
      hour * 3600000000 +
      minute * 60000000 +
      second * 1000000 +
      microsecond;

  /// UTC microseconds since 0001-01-01 (aware values only).
  int get utcMicros => wallMicros - (utcOffsetMicros ?? 0);

  /// `datetime + timedelta`.
  PyDateTime addMicros(int micros) {
    final w = wallMicros + micros;
    if (w < 0 || w >= _maxWallMicros) {
      throw PyOverflowError('date value out of range');
    }
    return PyDateTime.fromOrdinalMicros(w, utcOffsetMicros, tzName, pytzZone);
  }

  /// `dt1 - dt2` as integer microseconds.
  int differenceMicros(PyDateTime other) {
    if (isAware != other.isAware) {
      throw PyTypeError(
        "can't subtract offset-naive and offset-aware datetimes",
      );
    }
    if (isAware) {
      return utcMicros - other.utcMicros;
    }
    return wallMicros - other.wallMicros;
  }

  /// `datetime.timestamp()`. A naive value is read as system local time,
  /// as CPython does (via `localtime`, with fold 0).
  double timestamp() {
    if (isAware) {
      // utcMicros counts from ordinal 1, utc_to_seconds from ordinal 0.
      return pyTotalSeconds(utcMicros - (_epochSeconds - 86400) * 1000000);
    }
    final secs = _localToSeconds(
      _utcToSeconds(year, month, day, hour, minute, second),
    );
    return (secs - _epochSeconds).toDouble() + microsecond / 1e6;
  }

  /// `astimezone(pytz.UTC)`. A naive value is read as system local time,
  /// as CPython does (C `localtime`, fold 0).
  PyDateTime astimezoneUtc() {
    if (isAware) {
      return toUtc();
    }
    final u = _localToSeconds(
      _utcToSeconds(year, month, day, hour, minute, second),
    );
    final off = _localSeconds(u) - u;
    return PyDateTime.fromOrdinalMicros(wallMicros - off * 1000000, 0, 'UTC');
  }

  /// `astimezone(None)` of an aware value: system local time at the C
  /// `localtime` offset. The zone name is left unset.
  PyDateTime astimezoneLocal() {
    final u = pyIntFloorDiv(utcMicros, 1000000) + 86400;
    final off = (_localSeconds(u) - u) * 1000000;
    return PyDateTime.fromOrdinalMicros(utcMicros + off, off);
  }

  /// Python rich comparison (`<`, `<=`, ...): negative, zero or positive.
  /// Naive and aware values do not compare, as in Python.
  int compareTo(PyDateTime other) {
    if (isAware != other.isAware) {
      throw PyTypeError(
        "can't compare offset-naive and offset-aware datetimes",
      );
    }
    final a = isAware ? utcMicros : wallMicros;
    final b = isAware ? other.utcMicros : other.wallMicros;
    return a.compareTo(b);
  }

  /// `datetime.replace(...)`.
  PyDateTime replace({
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
    int? microsecond,
  }) =>
      PyDateTime(
        year ?? this.year,
        month ?? this.month,
        day ?? this.day,
        hour ?? this.hour,
        minute ?? this.minute,
        second ?? this.second,
        microsecond ?? this.microsecond,
        utcOffsetMicros,
        tzName,
        pytzZone,
      );

  /// `astimezone(timezone(offset))`.
  PyDateTime withOffset(int offsetMicros, [String? name]) {
    final base = isAware ? utcMicros : wallMicros;
    return PyDateTime.fromOrdinalMicros(
        base + offsetMicros, offsetMicros, name);
  }

  /// `dt.replace(tzinfo=tz)` for a fixed offset: same wall fields.
  PyDateTime withWallOffset(
    int offsetMicros, [
    String? name,
    String? pytzZone,
  ]) =>
      PyDateTime(
        year,
        month,
        day,
        hour,
        minute,
        second,
        microsecond,
        offsetMicros,
        name,
        pytzZone,
      );

  /// `astimezone(datetime.UTC)`.
  PyDateTime toUtc() => withOffset(0, 'UTC');

  /// `weekday()`: Monday == 0.
  int weekday() => pyIntMod(_ymdToOrd(year, month, day) + 6, 7);

  /// `strftime` for the directives used by the astrology code.
  String strftime(String fmt) {
    final b = StringBuffer();
    for (var i = 0; i < fmt.length; i++) {
      final c = fmt[i];
      if (c != '%' || i + 1 >= fmt.length) {
        b.write(c);
        continue;
      }
      final d = fmt[++i];
      switch (d) {
        case 'Y':
          // CPython on glibc: %Y is not zero-padded (year 1 -> '1').
          b.write(year.toString());
        case 'm':
          b.write(_two(month));
        case 'd':
          b.write(_two(day));
        case 'H':
          b.write(_two(hour));
        case 'M':
          b.write(_two(minute));
        case 'S':
          b.write(_two(second));
        case 'f':
          b.write(microsecond.toString().padLeft(6, '0'));
        case 'I':
          final h12 = hour % 12 == 0 ? 12 : hour % 12;
          b.write(_two(h12));
        case 'p':
          b.write(hour < 12 ? 'AM' : 'PM');
        case 'A':
          b.write(_weekdayNames[weekday()]);
        case 'a':
          b.write(_weekdayNames[weekday()].substring(0, 3));
        case 'B':
          b.write(_monthNames[month - 1]);
        case 'b':
          b.write(_monthNames[month - 1].substring(0, 3));
        case 'j':
          b.write(
            (_ymdToOrd(year, month, day) - _ymdToOrd(year, 1, 1) + 1)
                .toString()
                .padLeft(3, '0'),
          );
        case 'z':
          if (utcOffsetMicros != null) {
            b.write(_offsetStr(utcOffsetMicros!, ''));
          }
        case 'Z':
          if (utcOffsetMicros != null) {
            b.write(tzName ?? _utcName(utcOffsetMicros!));
          }
        case '%':
          b.write('%');
        default:
          throw UnsupportedError('strftime directive %$d is not ported');
      }
    }
    return b.toString();
  }

  /// `isoformat()` with the default separator and timespec.
  String isoformat([String sep = 'T']) {
    final b = StringBuffer()
      ..write(year.toString().padLeft(4, '0'))
      ..write('-${_two(month)}-${_two(day)}$sep')
      ..write('${_two(hour)}:${_two(minute)}:${_two(second)}');
    if (microsecond != 0) {
      b.write('.${microsecond.toString().padLeft(6, '0')}');
    }
    if (utcOffsetMicros != null) {
      b.write(_offsetStr(utcOffsetMicros!, ':'));
    }
    return b.toString();
  }

  @override
  String toString() => isoformat(' ');

  @override
  bool operator ==(Object other) =>
      other is PyDateTime &&
      isAware == other.isAware &&
      (isAware ? utcMicros == other.utcMicros : wallMicros == other.wallMicros);

  @override
  int get hashCode => isAware ? utcMicros.hashCode : wallMicros.hashCode;
}

String _two(int v) => v.toString().padLeft(2, '0');

String _offsetStr(int micros, String sep) {
  final sign = micros < 0 ? '-' : '+';
  var m = micros.abs();
  final h = m ~/ 3600000000;
  m -= h * 3600000000;
  final mi = m ~/ 60000000;
  m -= mi * 60000000;
  final s = m ~/ 1000000;
  final us = m - s * 1000000;
  var out = '$sign${_two(h)}$sep${_two(mi)}';
  if (s != 0 || us != 0) {
    out += '$sep${_two(s)}';
  }
  if (us != 0) {
    out += '.${us.toString().padLeft(6, '0')}';
  }
  return out;
}

String _utcName(int micros) =>
    micros == 0 ? 'UTC' : 'UTC${_offsetStr(micros, ':')}';

const _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

int _ymdToOrd(int y, int m, int d) {
  final y1 = y - 1;
  var days = y1 * 365 + y1 ~/ 4 - y1 ~/ 100 + y1 ~/ 400;
  for (var i = 1; i < m; i++) {
    days += pyDaysInMonth(y, i);
  }
  return days + d;
}

(int, int, int) _ordToYmd(int n) {
  // CPython _ord2ymd.
  n -= 1;
  final n400 = n ~/ 146097;
  n = n % 146097;
  var year = n400 * 400 + 1;
  final n100 = n ~/ 36524;
  n = n % 36524;
  final n4 = n ~/ 1461;
  n = n % 1461;
  final n1 = n ~/ 365;
  n = n % 365;
  year += n100 * 100 + n4 * 4 + n1;
  if (n1 == 4 || n100 == 4) {
    return (year - 1, 12, 31);
  }
  var month = 1;
  while (n >= pyDaysInMonth(year, month)) {
    n -= pyDaysInMonth(year, month);
    month++;
  }
  return (year, month, n + 1);
}

/// `math.floor` returning an int, as Python's `math.floor` does.
int pyFloor(double x) => x.floor();

/// `math.ceil(x)` for a float, with Python's errors for NaN and infinity.
int pyCeil(double x) {
  if (x.isNaN) {
    throw PyValueError('cannot convert float NaN to integer');
  }
  if (x.isInfinite) {
    throw PyOverflowError('cannot convert float infinity to integer');
  }
  return x.ceil();
}

/// `min` / `max` on doubles following Python's first-wins comparison.
double pyMin(double a, double b) => b < a ? b : a;
double pyMax(double a, double b) => b > a ? b : a;

/// Python `math.fmod`.
double pyFmod(double a, double b) => _fmod(a, b);

/// Python `list[i]`: negative indices count from the end; out of range
/// raises `IndexError` (here [RangeError]).
T pyListIndex<T>(List<T> list, int i) {
  final j = i < 0 ? list.length + i : i;
  if (j < 0 || j >= list.length) {
    throw RangeError('list index out of range');
  }
  return list[j];
}

/// Python `str[i]`: indexes by code point; negative indices count from the
/// end; out of range raises `IndexError` (here [RangeError]).
String pyStrIndex(String s, int i) {
  final cps = s.runes.toList();
  final j = i < 0 ? cps.length + i : i;
  if (j < 0 || j >= cps.length) {
    throw RangeError('string index out of range');
  }
  return String.fromCharCode(cps[j]);
}

/// Python `d[key]`: raises `KeyError` (here [PyKeyError]) when missing.
V pyMapGet<K, V>(Map<K, V> map, K key) {
  if (!map.containsKey(key)) {
    throw PyKeyError(key);
  }
  return map[key] as V;
}

/// Python `KeyError`.
class PyKeyError implements Exception {
  PyKeyError(this.keyValue);

  /// The missing key itself.
  final Object? keyValue;

  /// The key as text.
  String get key => '$keyValue';

  /// `str(KeyError(key))`: the repr of the key.
  String get message => switch (keyValue) {
        final String s => pyReprStr(s),
        null => 'None',
        final Object o => pyStrOf(o),
      };

  @override
  String toString() => 'KeyError: $key';
}

/// Python `str.split()` with no separator: split on runs of whitespace,
/// dropping empty pieces.
List<String> pySplit(String s) =>
    s.trim().isEmpty ? <String>[] : s.trim().split(RegExp(r'\s+'));

/// Python `str` ordering: by Unicode code point (Dart's `compareTo` orders
/// by UTF-16 code unit, which differs above U+FFFF).
int pyStrCompare(String a, String b) {
  final ra = a.runes.toList();
  final rb = b.runes.toList();
  final n = ra.length < rb.length ? ra.length : rb.length;
  for (var i = 0; i < n; i++) {
    if (ra[i] != rb[i]) {
      return ra[i] - rb[i];
    }
  }
  return ra.length - rb.length;
}

/// Python `ZeroDivisionError`.
class PyZeroDivisionError implements Exception {
  PyZeroDivisionError(this.message);
  final String message;
  @override
  String toString() => 'ZeroDivisionError: $message';
}

/// Python `TypeError`.
class PyTypeError implements Exception {
  PyTypeError(this.message);
  final String message;
  @override
  String toString() => 'TypeError: $message';
}

final RegExp _pyFloatText = RegExp(
  r'^[+-]?(?:(?:[0-9](?:_?[0-9])*)?\.[0-9](?:_?[0-9])*|[0-9](?:_?[0-9])*\.?)'
  r'(?:[eE][+-]?[0-9](?:_?[0-9])*)?$',
);
final RegExp _pyFloatSpecial =
    RegExp(r'^([+-]?)(inf|infinity|nan)$', caseSensitive: false);

bool _pyIsSpace(int r) =>
    (r >= 0x09 && r <= 0x0d) ||
    (r >= 0x1c && r <= 0x20) ||
    r == 0x85 ||
    r == 0xa0 ||
    r == 0x1680 ||
    (r >= 0x2000 && r <= 0x200a) ||
    r == 0x2028 ||
    r == 0x2029 ||
    r == 0x202f ||
    r == 0x205f ||
    r == 0x3000;

/// Python `str.strip()` (Unicode whitespace as CPython defines it).
String pyStrip(String v) {
  final r = v.runes.toList();
  var a = 0;
  var b = r.length;
  while (a < b && _pyIsSpace(r[a])) {
    a++;
  }
  while (b > a && _pyIsSpace(r[b - 1])) {
    b--;
  }
  return String.fromCharCodes(r.sublist(a, b));
}

final RegExp _nd = RegExp(r'\p{Nd}', unicode: true);

bool _isNd(int r) => _nd.hasMatch(String.fromCharCode(r));

/// Unicode decimal digits (category Nd) to ASCII, as CPython's float() and
/// int() accept them. Nd digits come in contiguous runs of ten from zero.
String pyAsciiDigits(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r < 0x80 || !_isNd(r)) {
      b.writeCharCode(r);
      continue;
    }
    var start = r;
    while (_isNd(start - 1)) {
      start--;
    }
    b.writeCharCode(0x30 + (r - start) % 10);
  }
  return b.toString();
}

/// Python `float(x)` for bool, int, float and str values; anything else
/// raises [PyTypeError] as Python does.
double pyFloatOf(Object? v) {
  if (v is bool) {
    return v ? 1.0 : 0.0;
  }
  if (v is double) {
    return v;
  }
  if (v is int) {
    return v.toDouble();
  }
  if (v is String) {
    final s = pyAsciiDigits(pyStrip(v));
    final special = _pyFloatSpecial.firstMatch(s);
    if (special != null) {
      final neg = special.group(1) == '-';
      if (special.group(2)!.toLowerCase() == 'nan') {
        return neg ? -double.nan : double.nan;
      }
      return neg ? double.negativeInfinity : double.infinity;
    }
    if (_pyFloatText.hasMatch(s)) {
      // Dart needs a digit after the point ("1." / "1.e5").
      return double.parse(
        s.replaceAll('_', '').replaceFirstMapped(
              RegExp(r'\.(?![0-9])'),
              (_) => '.0',
            ),
      );
    }
    throw PyValueError('could not convert string to float: ${pyReprStr(v)}');
  }
  throw PyTypeError(
    'float() argument must be a string or a real number, not '
    "'${v == null ? 'NoneType' : v.runtimeType}'",
  );
}

/// Python `repr(str)`: single quotes unless the text has a single and no
/// double quote; backslash, quote and C0/C1 control characters escaped.
String pyReprStr(String s) {
  final q = s.contains("'") && !s.contains('"') ? '"' : "'";
  final b = StringBuffer(q);
  for (final r in s.runes) {
    if (r == 0x5c) {
      b.write(r'\\');
    } else if (r == q.codeUnitAt(0)) {
      b.write('\\$q');
    } else if (r == 0x0a) {
      b.write(r'\n');
    } else if (r == 0x0d) {
      b.write(r'\r');
    } else if (r == 0x09) {
      b.write(r'\t');
    } else if (r < 0x20 || (r >= 0x7f && r < 0xa0)) {
      b.write('\\x${r.toRadixString(16).padLeft(2, '0')}');
    } else {
      b.writeCharCode(r);
    }
  }
  b.write(q);
  return b.toString();
}

/// Python truthiness for the JSON-like values ported code passes around.
bool pyTruthy(Object? v) => switch (v) {
      null => false,
      final bool b => b,
      final int i => i != 0,
      final double d => d != 0.0,
      final String s => s.isNotEmpty,
      final Iterable<Object?> it => it.isNotEmpty,
      final Map<Object?, Object?> m => m.isNotEmpty,
      _ => true,
    };

/// Python `str(x)` for bool, int, float and str values.
String pyStrOf(Object v) {
  if (v is bool) {
    return v ? 'True' : 'False';
  }
  if (v is double) {
    return pyReprFloat(v);
  }
  return '$v';
}

final RegExp _isoformatText = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{6}))?'
  r'(?:([+-])(\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{6}))?)?)?$',
);

/// `datetime.datetime.fromisoformat(s)` for text in the shape
/// `datetime.isoformat()` writes (`YYYY-MM-DDTHH:MM:SS[.ffffff][±HH:MM[:SS[.ffffff]]]`).
/// Any other shape Python also accepts is not ported and raises
/// [UnsupportedError]. An offset gives a `datetime.timezone` with Python's
/// default name (`UTC`, `UTC+05:30`, ...).
PyDateTime pyFromIsoformat(String s) {
  final m = _isoformatText.firstMatch(s);
  if (m == null) {
    throw UnsupportedError('fromisoformat input not ported: ${pyReprStr(s)}');
  }
  int g(int i) => int.parse(m.group(i)!);
  int? offset;
  String? name;
  if (m.group(8) != null) {
    final mag = pyTimedeltaMicros(
      hours: g(9),
      minutes: g(10),
      seconds: m.group(11) == null ? 0 : g(11),
      microseconds: m.group(12) == null ? 0 : g(12),
    );
    if (mag >= 86400000000) {
      throw UnsupportedError(
          'fromisoformat offset not ported: ${pyReprStr(s)}');
    }
    offset = m.group(8) == '-' ? -mag : mag;
    name = _utcName(offset);
  }
  return PyDateTime(
    g(1),
    g(2),
    g(3),
    g(4),
    g(5),
    g(6),
    m.group(7) == null ? 0 : g(7),
    offset,
    name,
  );
}

/// CPython 3.13 `list.sort()` with a `<` given by [lessThan], for lists
/// shorter than 64 (one run: `count_run`, then binary insertion). Comparators
/// that are not a strict weak order give exactly the order Python gives.
/// Longer lists need the merge phase, which is not ported.
void pyListSortLt<T>(List<T> a, bool Function(T x, T y) lessThan) {
  final n = a.length;
  if (n < 2) {
    return;
  }
  if (n >= 64) {
    throw UnsupportedError('list.sort of $n items (merge phase) not ported');
  }
  void reverse(int lo, int hi) {
    var i = lo;
    var j = hi - 1;
    while (i < j) {
      final t = a[i];
      a[i] = a[j];
      a[j] = t;
      i++;
      j--;
    }
  }

  // count_run
  var run = 1;
  for (; run < n; ++run) {
    if (lessThan(a[run], a[run - 1])) {
      break;
    }
  }
  if (run < n) {
    var descending = true;
    if (run > 1) {
      if (lessThan(a[0], a[run - 1])) {
        descending = false;
      } else {
        reverse(0, run);
      }
    }
    if (descending) {
      ++run;
      var neq = 0;
      void reverseLastNeq() {
        if (neq != 0) {
          ++neq;
          reverse(run - neq, run);
          neq = 0;
        }
      }

      for (; run < n; ++run) {
        if (lessThan(a[run], a[run - 1])) {
          reverseLastNeq();
        } else {
          if (lessThan(a[run - 1], a[run])) {
            break;
          }
          ++neq;
        }
      }
      reverseLastNeq();
      reverse(0, run);
      for (; run < n; ++run) {
        if (lessThan(a[run], a[run - 1])) {
          break;
        }
      }
    }
  }
  // binarysort(a, n, ok=run)
  for (var ok = run; ok < n; ++ok) {
    var l = 0;
    var r = ok;
    final pivot = a[ok];
    do {
      final m = (l + r) >> 1;
      if (lessThan(pivot, a[m])) {
        r = m;
      } else {
        l = m + 1;
      }
    } while (l < r);
    for (var m = ok; m > l; --m) {
      a[m] = a[m - 1];
    }
    a[l] = pivot;
  }
}

/// `list.sort(key=functools.cmp_to_key(cmp))` for lists shorter than 64.
void pyListSortCmp<T>(List<T> a, int Function(T x, T y) cmp) =>
    pyListSortLt<T>(a, (x, y) => cmp(x, y) < 0);

/// `sorted(items, key=key, reverse=reverse)`: a stable sort on keys compared
/// with [compare]; `reverse` keeps equal keys in their original order.
List<T> pySortedBy<T, K>(
  Iterable<T> items,
  K Function(T) key,
  int Function(K, K) compare, {
  bool reverse = false,
}) {
  final indexed = [
    for (final (i, x) in items.indexed) (i, key(x), x),
  ];
  indexed.sort((p, q) {
    final c = reverse ? compare(q.$2, p.$2) : compare(p.$2, q.$2);
    return c != 0 ? c : p.$1.compareTo(q.$1);
  });
  return [for (final e in indexed) e.$3];
}

/// Python type name of a JSON-like value, for error messages.
String pyTypeName(Object? v) => switch (v) {
      null => 'NoneType',
      bool() => 'bool',
      int() => 'int',
      double() => 'float',
      String() => 'str',
      Map() => 'dict',
      List() => 'list',
      _ => v.runtimeType.toString(),
    };

/// Python `repr(x)` for JSON-like values (None, bool, int, float, str, list,
/// tuple-free dict).
String pyRepr(Object? v) => switch (v) {
      null => 'None',
      final String s => pyReprStr(s),
      final bool b => b ? 'True' : 'False',
      final double d => pyReprFloat(d),
      final int i => '$i',
      final Map<Object?, Object?> m => '{${[
          for (final e in m.entries) '${pyRepr(e.key)}: ${pyRepr(e.value)}'
        ].join(', ')}}',
      final List<Object?> l => '[${[for (final x in l) pyRepr(x)].join(', ')}]',
      _ => throw UnsupportedError('repr of ${v.runtimeType} not ported'),
    };

/// Python `str(x)` for JSON-like values, including None, lists and dicts.
String pyStr(Object? v) =>
    v is String ? v : (v is PyDateTime ? v.toString() : pyRepr(v));

/// Python `int(x)` for JSON-like values; None, dicts and lists raise
/// TypeError as Python does.
int pyIntAny(Object? v) {
  if (v is bool) {
    return v ? 1 : 0;
  }
  if (v is int) {
    return v;
  }
  if (v is double) {
    return pyInt(v);
  }
  if (v is String) {
    final s = pyAsciiDigits(pyStrip(v));
    if (RegExp(r'^[+-]?[0-9]+(_[0-9]+)*$').hasMatch(s)) {
      return int.parse(s.replaceAll('_', ''));
    }
    throw PyValueError(
      'invalid literal for int() with base 10: ${pyReprStr(v)}',
    );
  }
  throw PyTypeError(
    'int() argument must be a string, a bytes-like object or a real number, '
    "not '${pyTypeName(v)}'",
  );
}

/// Python `AttributeError`.
class PyAttributeError implements Exception {
  PyAttributeError(this.message);
  final String message;
  @override
  String toString() => 'AttributeError: $message';
}

bool _inRanges(List<(int, int)> ranges, int cp) {
  var lo = 0;
  var hi = ranges.length - 1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    final (a, b) = ranges[mid];
    if (cp < a) {
      hi = mid - 1;
    } else if (cp > b) {
      lo = mid + 1;
    } else {
      return true;
    }
  }
  return false;
}

/// Python `str.lower()`: full Unicode case mapping per code point, with
/// CPython's Final_Sigma rule for U+03A3 (lowercased to U+03C2 when a cased
/// letter precedes it and none follows, skipping case-ignorable characters).
String pyLower(String s) {
  final cps = s.runes.toList();
  final b = StringBuffer();
  for (var i = 0; i < cps.length; i++) {
    final r = cps[i];
    if (r == 0x3A3) {
      var j = i - 1;
      while (j >= 0 && _inRanges(pyCaseIgnorableRanges, cps[j])) {
        j--;
      }
      var finalSigma = j >= 0 && _inRanges(pyCasedRanges, cps[j]);
      if (finalSigma) {
        j = i + 1;
        while (j < cps.length && _inRanges(pyCaseIgnorableRanges, cps[j])) {
          j++;
        }
        finalSigma = j == cps.length || !_inRanges(pyCasedRanges, cps[j]);
      }
      b.writeCharCode(finalSigma ? 0x3C2 : 0x3C3);
      continue;
    }
    final m = pyLowerMap[r];
    if (m == null) {
      b.writeCharCode(r);
    } else {
      m.forEach(b.writeCharCode);
    }
  }
  return b.toString();
}

/// Python `str.title()`: titlecase after an uncased character, lowercase
/// (with final-sigma handling) after a cased one.
String pyTitle(String s) {
  final cps = s.runes.toList();
  final lower = pyLower(s).runes.toList();
  final b = StringBuffer();
  var prevCased = false;
  var off = 0;
  for (var i = 0; i < cps.length; i++) {
    final r = cps[i];
    final n = r == 0x3A3 ? 1 : (pyLowerMap[r]?.length ?? 1);
    if (prevCased) {
      lower.sublist(off, off + n).forEach(b.writeCharCode);
    } else {
      final t = pyTitleOverrides[r] ?? pyUpperMap[r];
      if (t == null) {
        b.writeCharCode(r);
      } else {
        t.forEach(b.writeCharCode);
      }
    }
    off += n;
    prevCased = _inRanges(pyTitleCasedRanges, r);
  }
  return b.toString();
}

/// Python `str.upper()`: full Unicode case mapping per code point, including
/// one-to-many mappings such as 'ß' -> 'SS'.
String pyUpper(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    final m = pyUpperMap[r];
    if (m == null) {
      b.writeCharCode(r);
    } else {
      m.forEach(b.writeCharCode);
    }
  }
  return b.toString();
}

/// Python `sum(xs)` over floats with the default int start (CPython 3.12+):
/// Neumaier compensated summation, the compensation added at the end when
/// it is non-zero and finite.
double pySum(Iterable<double> xs) {
  var f = 0.0;
  var c = 0.0;
  for (final x in xs) {
    final t = f + x;
    if (f.abs() >= x.abs()) {
      c += (f - t) + x;
    } else {
      c += (x - t) + f;
    }
    f = t;
  }
  if (c != 0.0 && c.isFinite) {
    f += c;
  }
  return f;
}
