// Shared helpers for comparing lib/src and lib/astrology implementations.
import 'dart:typed_data';

/// Locations used for every comparison: (label, latitude, longitude, tz).
const List<(String, double, double, String)> locations = [
  ('Bhuj', 23.2472446, 69.668339, 'Asia/Kolkata'),
  ('Delhi', 28.6139, 77.209, 'Asia/Kolkata'),
  ('Chennai', 13.0827, 80.2707, 'Asia/Kolkata'),
  ('London', 51.5074, -0.1278, 'Europe/London'),
  ('NewYork', 40.7128, -74.006, 'America/New_York'),
  ('Sydney', -33.8688, 151.2093, 'Australia/Sydney'),
];

int _bits(double d) => (ByteData(8)..setFloat64(0, d)).getUint64(0);

/// Paths at which [a] and [b] differ; doubles compare bit for bit, and an
/// int never equals a double.
List<String> deepDiff(Object? a, Object? b, [String path = r'$']) {
  if (a is double && b is double) {
    return _bits(a) == _bits(b) ? const [] : ['$path: $a != $b'];
  }
  if (a is Map && b is Map) {
    final out = <String>[];
    for (final k in {...a.keys, ...b.keys}) {
      if (!a.containsKey(k) || !b.containsKey(k)) {
        out.add('$path.$k: ${a.containsKey(k) ? 'only first' : 'only second'}');
      } else {
        out.addAll(deepDiff(a[k], b[k], '$path.$k'));
      }
    }
    return out;
  }
  if (a is List && b is List) {
    if (a.length != b.length) {
      return ['$path: length ${a.length} != ${b.length}'];
    }
    return [
      for (var i = 0; i < a.length; i++) ...deepDiff(a[i], b[i], '$path[$i]')
    ];
  }
  if (a.runtimeType != b.runtimeType || a != b) {
    return ['$path: $a (${a.runtimeType}) != $b (${b.runtimeType})'];
  }
  return const [];
}

/// Runs [f], returning its value or the thrown error's type name.
Object? attempt(Object? Function() f) {
  try {
    return f();
  } on Object catch (e) {
    return 'raised ${e.runtimeType}';
  }
}

/// Decodes a reference fixture value: {"f": text} floats, {"map": pairs} maps.
Object? decodeRef(Object? v) {
  if (v is Map && v.containsKey('f')) {
    return switch (v['f']) {
      'nan' => double.nan,
      'inf' => double.infinity,
      '-inf' => double.negativeInfinity,
      final s => double.parse(s! as String),
    };
  }
  if (v is Map && v.containsKey('map')) {
    return <Object?, Object?>{
      for (final e in v['map']! as List<Object?>)
        (e! as List<Object?>)[0]: decodeRef((e as List<Object?>)[1]),
    };
  }
  if (v is List) {
    return [for (final x in v) decodeRef(x)];
  }
  return v;
}
