// Date helpers for the relationship engine: the `dateutil.parser.parse`,
// `relativedelta(years=n)` and `ZoneInfo` behaviour the Python class uses.
part of 'master_engine.dart';

final RegExp _duIso = RegExp(
  r'^\s*(\d{4})-(\d{2})-(\d{2})'
  r'(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d+))?)?)?'
  r'\s*(Z|UTC|[+-]\d{2}:?\d{2})?\s*$',
);

/// `dateutil.parser.parse(text)` for ISO-style dates
/// (`YYYY-MM-DD[( |T)HH:MM[:SS[.fff]]][Z|±HH[:]MM]`), the shapes this engine
/// produces and reads. dateutil also reads free-form text (and fills missing
/// fields from today's date); those shapes are not ported and raise
/// ValueError here, as dateutil does for text it cannot read. A zero offset
/// or `Z` gives a UTC value, as dateutil's `tzutc` does.
PyDateTime dateutilParse(String text) {
  final m = _duIso.firstMatch(text);
  if (m == null) {
    throw PyValueError('Unknown string format: $text');
  }
  int g(int i) => m.group(i) == null ? 0 : int.parse(m.group(i)!);
  var us = 0;
  final frac = m.group(7);
  if (frac != null) {
    // dateutil keeps the first six fractional digits.
    final six =
        (frac.length > 6 ? frac.substring(0, 6) : frac).padRight(6, '0');
    us = int.parse(six);
  }
  final dt = PyDateTime(g(1), g(2), g(3), g(4), g(5), g(6), us);
  final tz = m.group(8);
  if (tz == null) {
    return dt;
  }
  if (tz == 'Z' || tz == 'UTC') {
    return dt.withWallOffset(0, 'UTC');
  }
  final sign = tz[0] == '-' ? -1 : 1;
  final digits = tz.substring(1).replaceAll(':', '');
  final off = sign *
      pyTimedeltaMicros(
        hours: int.parse(digits.substring(0, 2)),
        minutes: int.parse(digits.substring(2, 4)),
      );
  if (off == 0) {
    return dt.withWallOffset(0, 'UTC');
  }
  return dt.withWallOffset(off);
}

/// `dt + relativedelta(years=n)`: same wall fields, the day clamped to the
/// month length.
PyDateTime addYears(PyDateTime dt, int n) {
  final y = dt.year + n;
  if (y < 1 || y > 9999) {
    throw PyValueError('year $y is out of range');
  }
  final dim = pyDaysInMonth(y, dt.month);
  return dt.replace(year: y, day: dt.day > dim ? dim : dt.day);
}

/// `naive.replace(tzinfo=ZoneInfo(name))` (fold 0): an ambiguous wall time
/// takes the earlier (pre-transition) offset and a skipped wall time keeps
/// the pre-transition offset too. An unknown zone raises (ZoneInfo raises
/// ZoneInfoNotFoundError, which the engine does not catch).
PyDateTime zoneInfoReplace(PyDateTime naive, String name) {
  final PyTzZone zone;
  try {
    zone = PyTzZone(name);
  } on PyValueError {
    throw PyKeyError('No time zone found with key $name');
  }
  final std = zone.localize(naive);
  final dst = zone.localize(naive, isDst: true);
  if (std.utcOffsetMicros == dst.utcOffsetMicros) {
    return std;
  }
  final roundTrip = zone.fromUtcMicros(std.utcMicros);
  if (roundTrip.wallMicros == std.wallMicros) {
    // Ambiguous: fold 0 is the first occurrence.
    return dst;
  }
  return std;
}
