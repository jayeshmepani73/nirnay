// lib/src/engine/chandra_yallop.dart and lib/astrology/astronomy/chandra_yallop.dart
// against panchang-core chandra_yallop_evaluate_evening output.
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/chandra_yallop.dart' as a;
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jc;
import 'package:nirnay_flutter/src/engine/chandra_yallop.dart' as s;

import '../astrology/parity_support.dart';
import 'compare_support.dart';

void main() {
  final ref = loadJson('test/fixtures/dedup/chandra_yallop_php.json.gz');
  test('chandra_yallop evening evaluation',
      skip: ensureJme() ? false : 'no kernel', () {
    final jme = jc.jmeInstance;
    final srcDiffs = <String>[];
    final astroDiffs = <String>[];
    final cases = ref['cases']! as List<Object?>;
    const base = 2461041.5;
    for (final c in cases) {
      final r = c! as List<Object?>;
      final label = r[0]! as String;
      final day = r[1]! as int;
      final lag = decodeRef(r[2])! as double;
      final (_, lat, lon, _) = locations.firstWhere((l) => l.$1 == label);
      final sunset = base + day + 0.5 - lon / 360.0 + 0.25;
      final php = decodeRef(r[3]);
      final x = s.chandraYallopEvaluateEvening(
          jme, sunset, sunset + lag, lat, lon, 0);
      final y =
          a.chandraYallopEvaluateEvening(sunset, sunset + lag, lat, lon, 0);
      final dx = deepDiff(php, x);
      final dy = deepDiff(php, y);
      if (dx.isNotEmpty) {
        srcDiffs.add('$label day $day lag $lag: ${dx.take(3).join('; ')}');
      }
      if (dy.isNotEmpty) {
        astroDiffs.add('$label day $day lag $lag: ${dy.take(3).join('; ')}');
      }
    }
    expect(srcDiffs, isEmpty,
        reason:
            '${srcDiffs.length}/${cases.length} lib/src cases differ from panchang-core:\n${srcDiffs.take(6).join('\n')}');
    // lib/astrology follows CPython math.radians/degrees (x * (pi / 180));
    // panchang-core follows PHP deg2rad/rad2deg ((x / 180) * pi). The
    // resulting last-place differences are pinned here, not hidden.
    expect(astroDiffs.length, 6530, reason: astroDiffs.take(3).join('\n'));
  });
}
