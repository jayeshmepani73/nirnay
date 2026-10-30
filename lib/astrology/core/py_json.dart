// Python `json.dumps` / `str.isalnum` / pathlib helpers used by the
// exporters, matching CPython 3.13 output byte for byte.
import 'dart:io';

import 'py_alnum_data.dart';
import 'py_compat.dart';

/// Python `str.isalnum()` for a single code point.
bool pyIsAlnumRune(int r) {
  var lo = 0;
  var hi = pyAlnumRanges.length ~/ 2 - 1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    if (r < pyAlnumRanges[2 * mid]) {
      hi = mid - 1;
    } else if (r > pyAlnumRanges[2 * mid + 1]) {
      lo = mid + 1;
    } else {
      return true;
    }
  }
  return false;
}

String _escapeAscii(String s) {
  final b = StringBuffer('"');
  for (final u in s.codeUnits) {
    switch (u) {
      case 0x22:
        b.write(r'\"');
      case 0x5C:
        b.write(r'\\');
      case 0x0A:
        b.write(r'\n');
      case 0x0D:
        b.write(r'\r');
      case 0x09:
        b.write(r'\t');
      case 0x08:
        b.write(r'\b');
      case 0x0C:
        b.write(r'\f');
      default:
        if (u >= 0x20 && u <= 0x7E) {
          b.writeCharCode(u);
        } else {
          b.write(r'\u');
          b.write(u.toRadixString(16).padLeft(4, '0'));
        }
    }
  }
  b.write('"');
  return b.toString();
}

String _floatStr(double v) {
  if (v.isNaN) {
    return 'NaN';
  }
  if (v.isInfinite) {
    return v > 0 ? 'Infinity' : '-Infinity';
  }
  return pyReprFloat(v);
}

/// Tuples (Dart records of 2 to 4 positional fields) as lists.
List<Object?>? _recordItems(Object? v) => switch (v) {
      (final Object? a, final Object? b) => [a, b],
      (final Object? a, final Object? b, final Object? c) => [a, b, c],
      (final Object? a, final Object? b, final Object? c, final Object? d) => [
          a,
          b,
          c,
          d,
        ],
      _ => null,
    };

String _typeName(Object? v) => switch (v) {
      PyDateTime() => 'datetime',
      Record() => 'tuple',
      Set() => 'set',
      _ => v.runtimeType.toString(),
    };

/// Python `json.dumps(obj, indent=indent, default=default)` with the
/// default `ensure_ascii=True`, `allow_nan=True` and no key sorting.
String pyJsonDumps(
  Object? obj, {
  int? indent,
  Object? Function(Object? o)? defaultFn,
}) {
  final b = StringBuffer();
  _encodeInto(b, obj, indent, defaultFn);
  return b.toString();
}

/// Python `with open(path, "w") as f: json.dump(obj, f, ...)`: the file is
/// created first and, when encoding fails, keeps the text written before
/// the failing value, as `json.dump` streams its chunks.
void pyJsonDumpFile(
  String path,
  Object? obj, {
  int? indent,
  Object? Function(Object? o)? defaultFn,
}) {
  final file = File(path)..writeAsStringSync('');
  final b = StringBuffer();
  try {
    _encodeInto(b, obj, indent, defaultFn);
  } finally {
    file.writeAsStringSync(b.toString());
  }
}

void _encodeInto(
  StringBuffer b,
  Object? obj,
  int? indent,
  Object? Function(Object? o)? defaultFn,
) {
  final itemSep = indent == null ? ', ' : ',';

  String key(Object? k) {
    if (k is String) {
      return k;
    }
    if (k is bool) {
      return k ? 'true' : 'false';
    }
    if (k == null) {
      return 'null';
    }
    if (k is int) {
      return '$k';
    }
    if (k is double) {
      return _floatStr(k);
    }
    throw PyTypeError(
      'keys must be str, int, float, bool or None, not ${_typeName(k)}',
    );
  }

  void enc(Object? v, int level) {
    if (v is String) {
      b.write(_escapeAscii(v));
      return;
    }
    if (v == null) {
      b.write('null');
      return;
    }
    if (v == true) {
      b.write('true');
      return;
    }
    if (v == false) {
      b.write('false');
      return;
    }
    if (v is int) {
      b.write('$v');
      return;
    }
    if (v is BigInt) {
      b.write('$v');
      return;
    }
    if (v is double) {
      b.write(_floatStr(v));
      return;
    }
    final items = v is List ? v : _recordItems(v);
    if (items != null) {
      if (items.isEmpty) {
        b.write('[]');
        return;
      }
      b.write('[');
      final nl = indent == null ? '' : '\n${' ' * (indent * (level + 1))}';
      var first = true;
      for (final x in items) {
        if (!first) {
          b.write(itemSep);
        }
        first = false;
        b.write(nl);
        enc(x, level + 1);
      }
      if (indent != null) {
        b.write('\n${' ' * (indent * level)}');
      }
      b.write(']');
      return;
    }
    if (v is Map) {
      if (v.isEmpty) {
        b.write('{}');
        return;
      }
      final nl = indent == null ? '' : '\n${' ' * (indent * (level + 1))}';
      var first = true;
      for (final e in v.entries) {
        final k = key(e.key);
        if (first) {
          b.write('{');
        } else {
          b.write(itemSep);
        }
        first = false;
        b.write(nl);
        b.write(_escapeAscii(k));
        b.write(': ');
        enc(e.value, level + 1);
      }
      if (indent != null) {
        b.write('\n${' ' * (indent * level)}');
      }
      b.write('}');
      return;
    }
    if (defaultFn == null) {
      throw PyTypeError(
        'Object of type ${_typeName(v)} is not JSON serializable',
      );
    }
    enc(defaultFn(v), level);
  }

  enc(obj, 0);
}

/// Python `PurePath(base).joinpath(*parts).with_suffix(suffix)` for an
/// absolute POSIX [base] already in normal form.
String pyPathJoinWithSuffix(String base, List<String> parts, String suffix) {
  final tail = [
    for (final c in base.split('/'))
      if (c.isNotEmpty && c != '.') c,
  ];
  for (final p in parts) {
    if (p.startsWith('/')) {
      tail.clear();
    }
    for (final c in p.split('/')) {
      if (c.isNotEmpty && c != '.') {
        tail.add(c);
      }
    }
  }
  final shown = '/${tail.join('/')}';
  final name = tail.isEmpty ? '' : tail.last;
  final i = name.lastIndexOf('.');
  final stem = 0 < i && i < name.length - 1 ? name.substring(0, i) : name;
  if (stem.isEmpty) {
    throw PyValueError('PosixPath(${pyReprStr(shown)}) has an empty name');
  }
  tail[tail.length - 1] = stem + suffix;
  return '/${tail.join('/')}';
}
