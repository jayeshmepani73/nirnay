// Parity of lib/astrology/panchanga/festival_rule_engine.dart against
// astrology/panchanga/festival_rule_engine.py goldens.
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/panchanga/festival_rule_engine.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadCases('test/fixtures/astrology/panchanga/festival_rule_engine.json.gz');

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

void main() {
  final rules = {
    for (final r in _l(g['fre_rules'])) _l(r)[0]! as String: _l(r)[1],
  };
  final snaps = {
    for (final s in _l(g['fre_snaps'])) _l(s)[0]! as String: _l(s)[1],
  };
  Map<String, Object?> snap(String cal, PyDateTime d) {
    final raw = snaps['$cal|${_iso(d)}'];
    if (raw == null) {
      throw StateError('no golden snapshot for $cal ${_iso(d)}');
    }
    return _map(raw);
  }

  test('festival_rule_engine resolve_major_festival on real snapshots',
      skip: ensureJme() ? false : 'de440.bsp not found', () {
    for (final c in _l(g['fre_major'])) {
      final r = _l(c);
      final mode = r[0]! as String;
      final key = r[1]! as String;
      final date = _date(r[2]! as String);
      final cal = mode == 'plain' ? 'Amanta' : mode;
      final engine =
          mode == 'plain' ? FestivalRuleEngine() : FestivalRuleEngine(Object());
      expectSame(
        r[3],
        () => engine.resolveMajorFestival(
          key.substring(2),
          _map(rules[key]),
          date,
          snap(cal, date),
          snap(cal, date.addMicros(86400000000)),
          (d) => snap(cal, d),
        ),
        'major $mode $key ${r[2]}',
      );
    }
  });

  test('festival_rule_engine special truth tables', () {
    final engine = FestivalRuleEngine(Object());
    for (final c in _l(g['fre_tables'])) {
      final r = _l(c);
      final a = _l(_dec(r[0]));
      final rule = a[1]! as Map<String, Object?>;
      expectSame(
        r[1],
        () => engine.resolveSpecialFestivalCandidate(
          _date(a[0]! as String),
          rule,
          [for (final x in _l(a[2])) x! as Map<String, Object?>],
          a[3]! as Map<String, Object?>,
          a[4]! as Map<String, Object?>,
        ),
        'table $a',
      );
      expectSame(
        r[2],
        () => engine.usesExclusiveTruthTable(rule),
        'exclusive $rule',
      );
    }
  });

  test('festival_rule_engine phuldolotsava helpers', () {
    final engine = FestivalRuleEngine(Object());
    for (final c in _l(g['fre_phul'])) {
      final r = _l(c);
      final rule = _map(rules[r[0]]);
      final d = _date(r[1]! as String);
      expectSame(
        r[2],
        () => engine.phuldolotsavaCandidateRole(snap('Amanta', d), rule),
        'role $r',
      );
      expectSame(
        r[3],
        () => engine.hasSunriseNakshatra(
          snap('Amanta', d),
          pyStr(
            rule.containsKey('nakshatra')
                ? rule['nakshatra']
                : 'Uttara Phalguni',
          ),
        ),
        'sunrise nakshatra $r',
      );
    }
  });
}
