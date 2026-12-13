// Python -> Dart parity of the panchang facts (panchang_facts.py port).
//
// For every instant of the parity goldens the Dart facts (nirnay's JME
// stack, de440.bsp as the Python astrology repo) must equal the Python
// facts / derivation / not_derived byte for byte (json.dumps).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/core/py_json.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/activity_rules/panchang_facts.dart';

import '../astrology/parity_support.dart' show ensureJme;
import 'support.dart';

typedef J = Map<String, Object?>;

void main() {
  ensureSpec();
  final golden = loadGz('test/fixtures/muhurta_activity_rules/'
      'parity_goldens.json.gz')! as J;
  final instants = (golden['instants']! as List<Object?>).cast<J>();
  final hasKernel = ensureJme();
  var matched = 0;

  for (final inst in instants) {
    test('facts ${inst['id']}', () {
      final birth = (inst['birth']! as J).cast<String, Object>();
      final dart = panchangFacts(
        birth,
        masaSystem: inst['masa_system'] as String?,
        solarReckoning: 'sidereal',
      );
      expect(pyJsonDumps(dart), pyJsonDumps(inst['panchang']));
      matched++;
    }, skip: hasKernel ? false : 'de440.bsp kernel not available');
  }

  tearDownAll(() {
    // ignore: avoid_print
    print('facts parity: $matched / ${instants.length} instants identical');
  });
}
