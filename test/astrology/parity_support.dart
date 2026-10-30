import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/core/runtime_clock.dart';
import 'package:nirnay_flutter/astrology/relationship/master_engine.dart'
    show PyUnboundLocalError;

Map<String, Object?>? _goldens;

/// Golden file and kernel for this test isolate; a test file can point both
/// at the DE440s set before running the shared base checks.
String? goldensPath;
String? kernelPath;

Map<String, Object?> goldens() => _goldens ??= loadCases(
      goldensPath ??
          Platform.environment['ASTROLOGY_GOLDENS'] ??
          'test/fixtures/astrology/base_goldens.json.gz',
    );

List<Object?> cases(String key) => goldens()[key]! as List<Object?>;

/// The astrology default kernel (de440.bsp). Set JME_KERNEL_PATH to override.
String? parityKernel() {
  final env = Platform.environment['JME_KERNEL_PATH'];
  for (final p in [
    if (kernelPath != null) kernelPath!,
    if (env != null) env,
    '../astrology/data/de440.bsp',
    'assets/kernels/de440.bsp'
  ]) {
    if (File(p).existsSync()) {
      return File(p).absolute.path;
    }
  }
  return null;
}

bool _configured = false;

/// Configure JME exactly as astrology's import does. Returns false when the
/// de440.bsp kernel is not available.
bool ensureJme() {
  if (_configured) {
    return true;
  }
  final k = parityKernel();
  if (k == null) {
    return false;
  }
  configureJmeCompat(kernelPath: k);
  return _configured = true;
}

int bits(double d) {
  final b = ByteData(8)..setFloat64(0, d);
  return b.getUint64(0);
}

double f(Object? v) {
  final s = (v! as Map<String, Object?>)['f']! as String;
  switch (s) {
    case 'nan':
      return double.nan;
    case 'inf':
      return double.infinity;
    case '-inf':
      return double.negativeInfinity;
  }
  return double.parse(s);
}

bool isFloat(Object? v) => v is Map && v.containsKey('f');
bool isError(Object? v) => v is Map && v.containsKey('error');

String errorName(Object e) {
  if (e is PyValueError) {
    return 'ValueError';
  }
  if (e is PySystemExit) {
    return 'SystemExit';
  }
  if (e is EphemerisRangeError) {
    return 'EphemerisRangeError';
  }
  if (e is EphemerisError) {
    return 'EphemerisError';
  }
  if (e is JmeRuntimeError) {
    return 'RuntimeError';
  }
  if (e is PyKeyError) {
    return 'KeyError';
  }
  if (e is PyTypeError) {
    return 'TypeError';
  }
  if (e is PyOverflowError) {
    return 'OverflowError';
  }
  if (e is PyOSError) {
    return 'OSError';
  }
  if (e is PyZeroDivisionError) {
    return 'ZeroDivisionError';
  }
  if (e is PyAttributeError) {
    return 'AttributeError';
  }
  if (e is PyUnboundLocalError) {
    return 'UnboundLocalError';
  }
  if (e is RangeError) {
    return 'IndexError';
  }
  return e.runtimeType.toString();
}

/// Python-encoded datetime list -> PyDateTime.
PyDateTime dt(Object? v) {
  final l = (v! as Map<String, Object?>)['dt']! as List<Object?>;
  return PyDateTime(
    l[0]! as int,
    l[1]! as int,
    l[2]! as int,
    l[3]! as int,
    l[4]! as int,
    l[5]! as int,
    l[6]! as int,
    l[7] as int?,
    l[8] as String?,
  );
}

/// Canonicalise a Dart value to the Python fixture encoding.
/// Extra encoders for port-specific types (e.g. LalKitabRemedy -> dict).
Object? Function(Object? v)? encHook;

Object? enc(Object? v) {
  final hooked = encHook?.call(v);
  if (hooked != null) {
    return enc(hooked);
  }
  if (v is double) {
    return {'f': pyReprFloat(v)};
  }
  if (v is int || v is String || v is bool || v == null) {
    return v;
  }
  if (v is PyDateTime) {
    return {
      'dt': [
        v.year,
        v.month,
        v.day,
        v.hour,
        v.minute,
        v.second,
        v.microsecond,
        v.utcOffsetMicros,
        v.tzname(),
      ],
    };
  }
  if (v is List) {
    return [for (final x in v) enc(x)];
  }
  if (v is Map) {
    return {
      'map': [
        for (final e in v.entries) [enc(e.key), enc(e.value)],
      ],
    };
  }
  if (v is Set) {
    final items = [for (final x in v) enc(x)];
    items.sort((a, b) => _canon(a).compareTo(_canon(b)));
    return {'set': items};
  }
  if (v is Record) {
    return enc(recordToList(v));
  }
  throw ArgumentError('cannot encode ${v.runtimeType}');
}

List<Object?> recordToList(Record r) => switch (r) {
      (final Object? a, final Object? b) => [a, b],
      (final Object? a, final Object? b, final Object? c) => [a, b, c],
      (final Object? a, final Object? b, final Object? c, final Object? d) => [
          a,
          b,
          c,
          d,
        ],
      (
        final Object? a,
        final Object? b,
        final Object? c,
        final Object? d,
        final Object? e,
      ) =>
        [a, b, c, d, e],
      (
        final Object? a,
        final Object? b,
        final Object? c,
        final Object? d,
        final Object? e,
        final Object? f,
      ) =>
        [a, b, c, d, e, f],
      _ => throw ArgumentError('record arity not supported: $r'),
    };

/// Bit-exact deep comparison of a Dart result with a Python fixture value.
void expectSame(Object? expected, Object? Function() actualFn, String where) {
  Object? actual;
  Object? error;
  try {
    actual = actualFn();
  } on Object catch (e) {
    error = e;
  }
  if (isError(expected)) {
    expect(error, isNotNull,
        reason: '$where: Python raised, Dart returned $actual');
    final name = (expected! as Map)['error'];
    if (const {
      'ValueError',
      'SystemExit',
      'RuntimeError',
      'KeyError',
      'ZeroDivisionError',
      'IndexError',
      'AttributeError',
      'TypeError',
      'EphemerisError',
      'EphemerisRangeError',
    }.contains(name)) {
      expect(errorName(error!), name, reason: where);
    }
    final message = (expected as Map)['message'];
    if (message != null) {
      final actualMessage = switch (error) {
        final PyValueError e => e.message,
        final JmeRuntimeError e => e.message,
        final PyKeyError e => e.message,
        final PyTypeError e => e.message,
        final PyOSError e => '[Errno ${e.errno}] ${e.strerror}',
        final UnsupportedError e => e.message,
        final RangeError e => '${e.message}',
        final PyOverflowError e => e.message,
        final PyAttributeError e => e.message,
        final PyZeroDivisionError e => e.message,
        final PyUnboundLocalError e => e.message,
        _ => '$error',
      };
      expect(actualMessage, message, reason: where);
    }
    return;
  }
  if (error != null) {
    fail('$where: Dart threw $error, Python returned $expected');
  }
  _cmp(expected, enc(actual), where);
}

void _cmp(Object? e, Object? a, String where) {
  if (isFloat(e)) {
    expect(isFloat(a), isTrue, reason: '$where: expected float, got $a');
    final ev = f(e);
    final av = f(a);
    if (ev.isNaN) {
      expect(av.isNaN, isTrue, reason: where);
    } else {
      expect(
        bits(av),
        bits(ev),
        reason: '$where: ${(a! as Map)['f']} != ${(e! as Map)['f']}',
      );
    }
    return;
  }
  if (e is List) {
    expect(a, isA<List<Object?>>(), reason: where);
    final al = a! as List<Object?>;
    expect(al.length, e.length, reason: '$where: length');
    for (var i = 0; i < e.length; i++) {
      _cmp(e[i], al[i], '$where[$i]');
    }
    return;
  }
  if (e is Map) {
    expect(a, isA<Map<Object?, Object?>>(), reason: where);
    final am = a! as Map;
    expect(am.keys.toSet(), e.keys.toSet(), reason: where);
    for (final k in e.keys) {
      _cmp(e[k], am[k], '$where.$k');
    }
    return;
  }
  expect(a, e, reason: where);
}

/// Python `json.dumps(x, sort_keys=True)` with default separators, for the
/// encoded fixture values used as set sort keys.
String _canon(Object? v) {
  if (v is Map) {
    final keys = v.keys.map((k) => k as String).toList()..sort();
    return '{${keys.map((k) => '${jsonEncode(k)}: ${_canon(v[k])}').join(', ')}}';
  }
  if (v is List) {
    return '[${v.map(_canon).join(', ')}]';
  }
  return jsonEncode(v);
}

/// The `cases` map of a golden fixture; `.gz` files are gunzipped first.
Map<String, Object?> loadCases(String path) =>
    loadJson(path)['cases']! as Map<String, Object?>;

/// A golden fixture's top-level JSON object; `.gz` files are gunzipped.
Map<String, Object?> loadJson(String path) {
  final bytes = File(path).readAsBytesSync();
  final text = utf8.decode(path.endsWith('.gz') ? gzip.decode(bytes) : bytes);
  return jsonDecode(text) as Map<String, Object?>;
}

/// File name of the kernel the JME checks run against.
String kernelName() =>
    (parityKernel() ?? 'de440.bsp').split(Platform.pathSeparator).last;
