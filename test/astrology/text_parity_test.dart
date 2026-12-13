// Parity: Python str.upper(), str.lower(), str.strip() and astronomy/jme_compat.py
// _house_system against goldens (tool/astrology_parity/gen_text_goldens.py).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';

import 'parity_support.dart';

final Map<String, Object?> g =
    loadJson('test/fixtures/astrology/text_goldens.json.gz');
List<Object?> _l(Object? v) => v! as List<Object?>;

void main() {
  test('pyUpper over every code point', () {
    for (final row in _l(g['upper'])) {
      final r = _l(row);
      expect(pyUpper(r[0]! as String), r[1], reason: 'chunk');
    }
  });
  test('pyLower over every code point and Final_Sigma', () {
    for (final row in _l(g['lower'])) {
      final r = _l(row);
      final s = r[0]! as String;
      expect(
        pyLower(s),
        r[1],
        reason: s.length < 20 ? s.runes.toList().toString() : 'chunk',
      );
    }
  });
  test('pyStrip then pyUpper', () {
    for (final row in _l(g['strip'])) {
      final r = _l(row);
      final s = r[0]! as String;
      expect(pyStrip(s), r[1], reason: s.runes.toList().toString());
      expect(pyUpper(pyStrip(s)), r[2], reason: s.runes.toList().toString());
    }
  });
  test('houseSystemCode', () {
    for (final row in _l(g['house'])) {
      final r = _l(row);
      final s = r[0]! as String;
      expectSame(r[1], () => houseSystemCode(s), s.runes.toList().toString());
    }
  });
}
