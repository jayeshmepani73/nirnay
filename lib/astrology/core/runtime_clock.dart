/// Port of `astrology/runtime_clock.py`: one UTC instant for a run.
library;

import 'dart:io' show Platform;

import 'py_compat.dart';

PyDateTime? _runNowUtc;

/// Thrown where Python raises `SystemExit`.
class PySystemExit implements Exception {
  PySystemExit(this.message);
  final String message;
  @override
  String toString() => 'SystemExit: $message';
}

/// Read `--now` or `ASTRO_NOW_UTC`, otherwise the current UTC instant, once.
///
/// [environment] defaults to the process environment; the app passes its own
/// map (or none) since a mobile process has no command line.
PyDateTime configureRun([
  List<String>? argv,
  Map<String, String>? environment,
]) {
  final args = List<String>.of(argv ?? const <String>[]);
  final env = environment ?? Platform.environment;
  var raw = env['ASTRO_NOW_UTC'];
  if (args.contains('--now')) {
    final index = args.indexOf('--now');
    if (index + 1 >= args.length) {
      throw PySystemExit('--now needs an ISO-8601 UTC instant');
    }
    raw = args[index + 1];
  }
  if (raw != null && raw.isNotEmpty) {
    _runNowUtc = parseUtcInstant(raw);
  } else {
    _runNowUtc = _nowUtc();
  }
  return _runNowUtc!;
}

PyDateTime _nowUtc() {
  final n = DateTime.now().toUtc();
  return PyDateTime(
    n.year,
    n.month,
    n.day,
    n.hour,
    n.minute,
    n.second,
    n.millisecond * 1000 + n.microsecond,
    0,
    'UTC',
  );
}

PyDateTime parseUtcInstant(String raw) {
  var text = raw.trim();
  if (text.endsWith('Z')) {
    text = '${text.substring(0, text.length - 1)}+00:00';
  }
  var parsed = pyFromIsoformat(text);
  if (!parsed.isAware) {
    parsed = PyDateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
      parsed.microsecond,
      0,
      'UTC',
    );
  }
  return parsed.toUtc();
}

PyDateTime runNowUtc() {
  _runNowUtc ??= configureRun();
  return _runNowUtc!;
}

/// Convert an aware datetime to UTC. A naive value is already a UTC clock.
PyDateTime ensureUtc(PyDateTime value) {
  if (!value.isAware) {
    return PyDateTime(
      value.year,
      value.month,
      value.day,
      value.hour,
      value.minute,
      value.second,
      value.microsecond,
      0,
      'UTC',
    );
  }
  return value.toUtc();
}

/// Makes [value] the run instant again (a later step of the same run).
void restoreRunNow(PyDateTime value) {
  _runNowUtc = value;
}

/// Test hook: forget the cached run instant.
void resetRunClockForTesting() {
  _runNowUtc = null;
}

final _isoRe = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})'
  r'(?:[T ](\d{2})(?::?(\d{2})(?::?(\d{2})(?:[.,](\d{1,6}))?)?)?'
  r'(?:([+-])(\d{2}):?(\d{2})(?::?(\d{2})(?:[.,](\d{1,6}))?)?)?)?$',
);

/// `datetime.datetime.fromisoformat` for the extended ISO-8601 forms the
/// project uses (date, time to microseconds, optional numeric offset).
/// Forms CPython accepts but this does not (week dates, ordinal dates,
/// fractional hours) raise [PyValueError] rather than guess.
PyDateTime pyFromIsoformat(String text) {
  final m = _isoRe.firstMatch(text);
  if (m == null) {
    throw PyValueError("Invalid isoformat string: '$text'");
  }
  int g(int i) => m.group(i) == null ? 0 : int.parse(m.group(i)!);
  int frac(int i) {
    final f = m.group(i);
    if (f == null) {
      return 0;
    }
    return int.parse(f.padRight(6, '0'));
  }

  int? offset;
  String? name;
  if (m.group(8) != null) {
    final sign = m.group(8) == '-' ? -1 : 1;
    offset = sign *
        (g(9) * 3600000000 + g(10) * 60000000 + g(11) * 1000000 + frac(12));
    if (offset == 0) {
      name = 'UTC';
    }
  }
  return PyDateTime(
    g(1),
    g(2),
    g(3),
    g(4),
    g(5),
    g(6),
    frac(7),
    offset,
    name,
  );
}
