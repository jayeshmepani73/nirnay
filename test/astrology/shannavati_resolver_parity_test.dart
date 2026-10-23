// Parity of lib/astrology/panchanga/shraddha/shannavati_resolver.dart against
// astrology/panchanga/shraddha/shannavati_resolver.py goldens.
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/panchanga/festival_rule_engine.dart';
import 'package:nirnay_flutter/astrology/panchanga/shraddha/shannavati_resolver.dart';
import 'package:nirnay_flutter/astrology/panchanga/shraddha/shannavati_tradition_profile.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadCases('test/fixtures/astrology/panchanga/shannavati_resolver.json.gz');

List<Object?> _l(Object? v) => v! as List<Object?>;

// Golden-encoded value -> the Dart value the ported code receives.
Object? _dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final e in _l(v['map'])) _l(e)[0]! as String: _dec(_l(e)[1]),
    };
  }
  if (v is List) {
    return [for (final x in v) _dec(x)];
  }
  return v;
}

Map<String, Object?> _map(Object? v) => _dec(v)! as Map<String, Object?>;

PyDateTime _date(String iso) {
  final p = iso.split('-').map(int.parse).toList();
  return PyDateTime(p[0], p[1], p[2]);
}

String _iso(PyDateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

PyDateTime _shift(PyDateTime d, int n) => d.addMicros(n * 86400000000);

void main() {
  final snaps = {
    for (final s in _l(g['snr_snaps'])) _l(s)[0]! as String: _l(s)[1],
  };
  Map<String, Object?> snap(String cal, PyDateTime d) {
    final raw = snaps['$cal|${_iso(d)}'];
    if (raw == null) {
      throw StateError('no golden snapshot for $cal ${_iso(d)}');
    }
    return _map(raw);
  }

  test('shannavati_resolver resolve_for_date on real snapshots',
      skip: ensureJme() ? false : 'de440.bsp not found', () {
    final resolver = ShannavatiResolver(FestivalRuleEngine(Object()));
    for (final c in _l(g['snr_cases'])) {
      final r = _l(c);
      final cal = r[0]! as String;
      final date = _date(r[1]! as String);
      final profile = ShannavatiTraditionProfile.of(r[2]! as String);
      final mode = r[3]! as String;
      final fests = _dec(r[4]) as List<Object?>?;
      expectSame(
        r[5],
        () => resolver.resolveForDate(
          date,
          snap(cal, date),
          snap(cal, _shift(date, 1)),
          yesterday:
              mode == 'no_yesterday' ? null : snap(cal, _shift(date, -1)),
          fetchHistoricalSnapshot:
              mode == 'no_fetch' ? null : (d) => snap(cal, d),
          profile: profile,
          resolvedFestivals: fests,
        ),
        'resolve $cal ${r[1]} ${r[2]} $mode',
      );
    }
  });
}
