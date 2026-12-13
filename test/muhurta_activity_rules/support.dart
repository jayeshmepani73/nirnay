// Shared helpers of the muhurta activity-rule parity tests: loading the
// vendored spec from the asset directory and the tagged JSON codec of the
// Python golden generators (tool/muhurta_activity_rules/).
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart'
    show pyReprFloat, pyStrCompare;
import 'package:nirnay_flutter/astrology/core/py_fraction.dart';
import 'package:nirnay_flutter/astrology/core/py_json.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/activity_rules.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/py_values.dart';

/// Loads the vendored spec from `assets/muhurta_activity_rules/` once.
void ensureSpec() {
  if (specLoaded) {
    return;
  }
  final texts = {
    for (final n in specFileNames)
      n: File('$specAssetDir/$n').readAsStringSync(),
  };
  loadSpecData(texts, File('$specAssetDir/MANIFEST.json').readAsStringSync());
}

/// A gzipped JSON fixture.
Object? loadGz(String path) =>
    jsonDecode(utf8.decode(gzip.decode(File(path).readAsBytesSync())));

const _big = 4611686018427387904; // 2**62

/// The tagged encoding of the Python generators (`enc` there).
Object? enc(Object? v) {
  if (v == null || v is bool || v is String) {
    return v;
  }
  if (v is int) {
    return v.abs() < _big ? v : {'__t': 'int', 'v': '$v'};
  }
  if (v is BigInt) {
    return {'__t': 'int', 'v': '$v'};
  }
  if (v is double) {
    return {'__t': 'float', 'v': pyReprFloat(v)};
  }
  if (v is PyFraction) {
    return {'__t': 'Fraction', 'n': '${v.numerator}', 'd': '${v.denominator}'};
  }
  if (v is CivilDate) {
    return {'__t': 'date', 'v': v.isoformat()};
  }
  if (v is PyTuple) {
    return {
      '__t': 'tuple',
      'v': [for (final x in v.items) enc(x)]
    };
  }
  if (v is Set) {
    final items = [for (final x in v) enc(x)];
    final keyed = [for (final x in items) (pyJsonDumps(x), x)]
      ..sort((a, b) => pyStrCompare(a.$1, b.$1));
    return {
      '__t': 'set',
      'v': [for (final k in keyed) k.$2]
    };
  }
  if (v is List) {
    return [for (final x in v) enc(x)];
  }
  if (v is Map) {
    if (v.keys.every((k) => k is String) && !v.containsKey('__t')) {
      return {for (final e in v.entries) e.key as String: enc(e.value)};
    }
    return {
      '__t': 'kdict',
      'v': [
        for (final e in v.entries) [enc(e.key), enc(e.value)],
      ],
    };
  }
  throw ArgumentError('cannot encode ${v.runtimeType}');
}

/// Canonical text (Python `json.dumps(enc(v))`).
String canon(Object? v) => pyJsonDumps(enc(v));

/// sha256 hex of the canonical text.
String canonSha(Object? v) => sha256.convert(ascii.encode(canon(v))).toString();

/// Decodes a tagged value into the Dart engine's value types; spec
/// references resolve to the loaded spec objects themselves.
Object? dec(Object? e) {
  if (e is List) {
    return [for (final x in e) dec(x)];
  }
  if (e is! Map) {
    return e;
  }
  final ref = e['__ref'];
  if (ref != null) {
    final id = e['id'];
    final obj = switch (ref) {
      'CONFIG' => config,
      'PROFILE' => profiles[id],
      'REC' => rec[id],
      'GROUP' => groups[id],
      'DERIVED' => derived[id],
      _ => throw ArgumentError('ref $ref'),
    };
    final patch = e['patch'];
    if (patch is Map) {
      return {...obj! as Map<String, Object?>, ..._decMap(patch)}
        ..removeWhere((_, v) => v is _Deleted);
    }
    return obj;
  }
  final t = e['__t'];
  if (t == null) {
    return _decMap(e);
  }
  final v = e['v'];
  return switch (t) {
    'int' => int.tryParse(v! as String) ?? BigInt.parse(v as String),
    'float' => double.parse(v! as String),
    'Fraction' => PyFraction(
        BigInt.parse(e['n']! as String), BigInt.parse(e['d']! as String)),
    'date' => parseCivilDate(v),
    'tuple' => PyTuple([for (final x in v! as List<Object?>) dec(x)]),
    'set' => <Object?>{for (final x in v! as List<Object?>) dec(x)},
    'kdict' => <Object?, Object?>{
        for (final kv in (v! as List<Object?>).cast<List<Object?>>())
          dec(kv[0]): dec(kv[1]),
      },
    'deleted' => const _Deleted(),
    _ => throw ArgumentError('tag $t'),
  };
}

Map<String, Object?> _decMap(Map<Object?, Object?> e) => {
      for (final x in e.entries) x.key! as String: dec(x.value),
    };

class _Deleted {
  const _Deleted();
}
