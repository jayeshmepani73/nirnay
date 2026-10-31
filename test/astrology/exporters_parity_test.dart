import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/exporters/json_exporter.dart' as je;
import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/layer9_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;
Map<String, Object?> _m(Object? v) => v! as Map<String, Object?>;

/// Fixture value -> Dart value, keeping non-string map keys.
Object? decAny(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('dt')) {
    return dt(v);
  }
  if (v is Map && v.containsKey('tuple')) {
    final t = [for (final x in _l(v['tuple'])) decAny(x)];
    return switch (t.length) {
      2 => (t[0], t[1]),
      3 => (t[0], t[1], t[2]),
      _ => throw StateError('tuple ${t.length}'),
    };
  }
  if (v is Map && v.containsKey('bigint')) {
    return BigInt.parse(v['bigint']! as String);
  }
  if (v is Map && v.containsKey('map')) {
    final keys = [for (final e in _l(v['map'])) decAny(_l(e)[0])];
    final allStr = keys.every((k) => k is String);
    final out = allStr ? <String, Object?>{} : <Object?, Object?>{};
    for (final e in _l(v['map'])) {
      out[decAny(_l(e)[0])] = decAny(_l(e)[1]);
    }
    return out;
  }
  if (v is List) {
    return [for (final x in v) decAny(x)];
  }
  return v;
}

Map<String, double> pmap(Object? v) => {
      for (final e in (decAny(v)! as Map).entries)
        e.key as String: e.value as double,
    };

Map<String, double>? pmapOrNull(Object? v) => v == null ? null : pmap(v);

void check(Object? res, void Function(String td) fn, String where) {
  final tmp = Directory.systemTemp.createTempSync('exp');
  final real = tmp.resolveSymbolicLinksSync();
  final out = StringBuffer();
  Object? err;
  try {
    runZoned(
      () => fn(real),
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => out.writeln(line),
      ),
    );
  } on Object catch (e) {
    err = {'error': errorName(e)};
  }
  final files = <List<String>>[];
  for (final f in Directory(real).listSync(recursive: true)) {
    if (f is File) {
      files.add([f.path.substring(real.length + 1), f.readAsStringSync()]);
    }
  }
  files.sort((a, b) => pyStrCompare(a[0], b[0]));
  tmp.deleteSync(recursive: true);
  final r = _m(res);
  expect(err, r['err'], reason: '$where err');
  expect(out.toString().replaceAll(real, '<T>'), r['stdout'], reason: where);
  expect(files, r['files'], reason: where);
}

void main() {
  final s = _m(g['exporters']);
  test('exporters/json_exporter.py export_chart', () {
    for (final c in _l(s['charts'])) {
      final a = _m(decAny(_m(c)['args']));
      check(
        _m(c)['res'],
        (td) => je.exportChart(
          a['div']! as int,
          (a['pl']! as Map).cast<String, double>(),
          a['asc']! as double,
          planetaryStates: a['states'] as Map<String, Object?>?,
          d1Planets: (a['d1'] as Map?)?.cast<String, double>(),
          d9Planets: (a['d9'] as Map?)?.cast<String, double>(),
          yogas: a['yogas'],
          outDir: td,
          filename: a['fname'] as String?,
          chartName: a['cname'] as String?,
        ),
        'chart $a',
      );
    }
  });
  test('exporters/json_exporter.py export_bhava_chart', () {
    for (final c in _l(s['bhava'])) {
      final a = _m(decAny(_m(c)['args']));
      check(
        _m(c)['res'],
        (td) => je.exportBhavaChart(
          (a['cusps']! as List).cast<double>(),
          (a['mapping']! as Map).cast<String, int>(),
          (a['pl']! as Map).cast<String, double>(),
          midpoints: (a['mids'] as List?)?.cast<double>(),
          outDir: td,
        ),
        'bhava $a',
      );
    }
  });
  test('exporters/json_exporter.py export_shadbala', () {
    for (final c in _l(s['shad'])) {
      final a = decAny(_m(c)['args'])! as Map;
      check(
        _m(c)['res'],
        (td) => je.exportShadbala(a.cast<String, Object?>(), outDir: td),
        'shad $a',
      );
    }
  });
  test('exporters/json_exporter.py file exports', () {
    for (final c in _l(s['gen'])) {
      final m = _m(c);
      final data = decAny(m['data']);
      final fname = m['fname']! as String;
      final which = m['which']! as int;
      check(
        m['res'],
        (td) {
          switch (which) {
            case 0:
              je.exportDashaTimeline(data, filename: fname, outDir: td);
            case 1:
              je.exportGenericData(fname, data, outDir: '$td/o');
            case 2:
              je.exportSudarshana(data, outDir: td);
            case 3:
              je.exportTripataki(data, outDir: td);
            case 4:
              je.exportArgala(data, outDir: td);
            default:
              je.exportMarriageAnalysis(
                (data! as Map).cast<String, Object?>(),
                outDir: td,
              );
          }
        },
        'gen $which $fname',
      );
    }
  });
}
