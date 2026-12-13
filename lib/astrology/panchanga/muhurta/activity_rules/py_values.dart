/// Python value semantics the activity-rule engine relies on.
///
/// The engine is a line-for-line port of a Python evaluator that works on
/// JSON values, so dict access, truthiness, equality (`True == 1`), `in`,
/// ordering and the type checks (`type(v) is int`) are reproduced here.
library;

import '../../../core/py_compat.dart'
    show PyKeyError, PyTypeError, pyStrCompare;
import '../../../core/py_fraction.dart';

/// A Python tuple (immutable sequence) returned by some engine helpers.
class PyTuple {
  const PyTuple(this.items);

  final List<Object?> items;

  Object? operator [](int i) => items[i];

  int get length => items.length;
}

/// A Python `datetime.date` (proleptic Gregorian, year 1..9999).
class CivilDate implements Comparable<CivilDate> {
  const CivilDate(this.year, this.month, this.day);

  /// `date.fromordinal(n)`.
  factory CivilDate.fromordinal(int n) {
    final d = DateTime.utc(1).add(Duration(days: n - 1));
    return CivilDate(d.year, d.month, d.day);
  }

  final int year;
  final int month;
  final int day;

  /// `date.toordinal()`: 0001-01-01 is day 1.
  int toordinal() =>
      DateTime.utc(year, month, day).difference(DateTime.utc(1)).inDays + 1;

  @override
  int compareTo(CivilDate o) => toordinal() - o.toordinal();

  /// `date.isoformat()`.
  String isoformat() => '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  /// `date(y, m, d)`, or null where Python raises ValueError.
  static CivilDate? tryCreate(int y, int m, int d) {
    if (y < 1 || y > 9999 || m < 1 || m > 12 || d < 1) {
      return null;
    }
    const days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    final leap = y % 4 == 0 && (y % 100 != 0 || y % 400 == 0);
    final max = m == 2 && leap ? 29 : days[m - 1];
    return d > max ? null : CivilDate(y, m, d);
  }
}

/// Python's type name of a JSON-like value (`type(v).__name__`).
String pyTypeName(Object? v) => switch (v) {
      null => 'NoneType',
      bool() => 'bool',
      int() => 'int',
      double() => 'float',
      String() => 'str',
      List() => 'list',
      Map() => 'dict',
      Set() => 'set',
      PyTuple() => 'tuple',
      PyFraction() => 'Fraction',
      CivilDate() => 'date',
      _ => 'object',
    };

/// Python truthiness.
bool truthy(Object? v) => switch (v) {
      null => false,
      bool() => v,
      int() => v != 0,
      double() => v != 0,
      String() => v.isNotEmpty,
      List() => v.isNotEmpty,
      Map() => v.isNotEmpty,
      Set() => v.isNotEmpty,
      PyTuple() => v.items.isNotEmpty,
      PyFraction() => v.numerator != BigInt.zero,
      _ => true,
    };

PyFraction? _numFraction(Object? v) => switch (v) {
      bool() => PyFraction.fromInt(v ? 1 : 0),
      int() => PyFraction.fromInt(v),
      double() when v.isFinite => PyFraction.fromDouble(v),
      PyFraction() => v,
      _ => null,
    };

bool _isNum(Object? v) =>
    v is bool || v is int || v is double || v is PyFraction;

/// Python `a == b` for JSON-like values (`True == 1`, `1 == 1.0`).
bool pyEq(Object? a, Object? b) {
  if (_isNum(a) && _isNum(b)) {
    if (a is double && a.isNaN || b is double && b.isNaN) {
      return false;
    }
    if (a is double && !a.isFinite || b is double && !b.isFinite) {
      return a == b;
    }
    return _numFraction(a)!.compareTo(_numFraction(b)!) == 0;
  }
  if (a is String || b is String) {
    return a is String && b is String && a == b;
  }
  if (a == null || b == null) {
    return a == null && b == null;
  }
  if (a is List && b is List || a is PyTuple && b is PyTuple) {
    final la = a is PyTuple ? a.items : a as List<Object?>;
    final lb = b is PyTuple ? b.items : b as List<Object?>;
    if (la.length != lb.length) {
      return false;
    }
    for (var i = 0; i < la.length; i++) {
      if (!pyEq(la[i], lb[i])) {
        return false;
      }
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) {
      return false;
    }
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || !pyEq(e.value, b[e.key])) {
        return false;
      }
    }
    return true;
  }
  if (a is Set && b is Set) {
    return a.length == b.length && a.every((x) => b.any((y) => pyEq(x, y)));
  }
  if (a is CivilDate && b is CivilDate) {
    return a.compareTo(b) == 0;
  }
  return identical(a, b) || a == b;
}

/// Python `x in container`.
bool pyIn(Object? x, Object? container) {
  if (container is String) {
    if (x is! String) {
      throw PyTypeError(
          "'in <string>' requires string as left operand, not ${pyTypeName(x)}");
    }
    return container.contains(x);
  }
  if (container is Map) {
    return container.keys.any((k) => pyEq(k, x));
  }
  if (container is List) {
    return container.any((e) => identical(e, x) || pyEq(e, x));
  }
  if (container is PyTuple) {
    return container.items.any((e) => identical(e, x) || pyEq(e, x));
  }
  if (container is Set) {
    return container.any((e) => pyEq(e, x));
  }
  throw PyTypeError(
      "argument of type '${pyTypeName(container)}' is not iterable");
}

/// Python `m[k]` on a dict (KeyError when absent) or a list.
Object? pyItem(Object? m, Object? k) {
  if (m is Map) {
    if (k is String || k is int) {
      if (m.containsKey(k)) {
        return m[k];
      }
    }
    for (final e in m.entries) {
      if (pyEq(e.key, k)) {
        return e.value;
      }
    }
    throw PyKeyError(k);
  }
  if (m is List && k is int) {
    return m[k < 0 ? m.length + k : k];
  }
  if (m is PyTuple && k is int) {
    return m.items[k < 0 ? m.length + k : k];
  }
  if (m == null) {
    throw PyTypeError("'NoneType' object is not subscriptable");
  }
  throw PyTypeError('${pyTypeName(m)} indices must be integers or slices, '
      'not ${pyTypeName(k)}');
}

/// Python `m.get(k, dflt)` on a dict.
Object? pyGet(Object? m, Object? k, [Object? dflt]) {
  if (m is! Map) {
    throw PyTypeError("'${pyTypeName(m)}' object has no attribute 'get'");
  }
  if (m.containsKey(k)) {
    return m[k];
  }
  for (final e in m.entries) {
    if (pyEq(e.key, k)) {
      return e.value;
    }
  }
  return dflt;
}

/// Python ordering `a < b` / `a > b` (-1, 0, 1) for the values the engine
/// compares; other combinations raise TypeError like Python.
int pyCompare(Object? a, Object? b, String op) {
  if (_isNum(a) && _isNum(b)) {
    if (a is double && !a.isFinite || b is double && !b.isFinite) {
      final x = a is double ? a : _numFraction(a)!.toDouble();
      final y = b is double ? b : _numFraction(b)!.toDouble();
      if (x.isNaN || y.isNaN) {
        throw const _NanCompare();
      }
      return x.compareTo(y);
    }
    return _numFraction(a)!.compareTo(_numFraction(b)!);
  }
  if (a is String && b is String) {
    return pyStrCompare(a, b);
  }
  throw PyTypeError("'$op' not supported between instances of "
      "'${pyTypeName(a)}' and '${pyTypeName(b)}'");
}

class _NanCompare implements Exception {
  const _NanCompare();
}

/// Python `a OP b` for OP in `<`, `<=`, `>`, `>=` (NaN compares false).
bool pyCmp(Object? a, Object? b, String op) {
  try {
    final c = pyCompare(a, b, op);
    return switch (op) {
      '<' => c < 0,
      '<=' => c <= 0,
      '>' => c > 0,
      _ => c >= 0,
    };
  } on _NanCompare {
    return false;
  }
}

/// `sorted(strings)` in Python code-point order.
List<String> sortedStrings(Iterable<Object?> xs) {
  final out = [for (final x in xs) x! as String]..sort(pyStrCompare);
  return out;
}
