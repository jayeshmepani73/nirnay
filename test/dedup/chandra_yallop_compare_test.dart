// lib/src/engine/chandra_yallop.dart and its astrology adapter against
// panchang-core scripts/lib/chandra_yallop.php output
// (tool/panchang_core_ref/gen_chandra_yallop*.php).
import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/chandra_yallop.dart' as a;
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jc;
import 'package:nirnay_flutter/src/engine/chandra_yallop.dart' as s;

import '../astrology/parity_support.dart';
import 'compare_support.dart';

List<Object?> _l(Object? v) => v! as List<Object?>;
double _d(Object? v) => decodeRef(v)! as double;

void main() {
  final ready = ensureJme();
  final skip = ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH';
  final diffs = <String>[];
  void same(Object? php, Object? dart, String what) {
    final d = deepDiff(decodeRef(php), dart);
    if (d.isNotEmpty) {
      diffs.add('$what: ${d.take(3).join('; ')}');
    }
  }

  tearDown(() {
    expect(diffs, isEmpty, reason: diffs.take(8).join('\n'));
    diffs.clear();
  });

  test('evening evaluation, 2026 x 6 locations x 4 lags', skip: skip, () {
    final jme = jc.jmeInstance;
    final ref = loadJson('test/fixtures/dedup/chandra_yallop_php.json.gz');
    const base = 2461041.5;
    for (final c in _l(ref['cases'])) {
      final r = _l(c);
      final label = r[0]! as String;
      final day = r[1]! as int;
      final lag = _d(r[2]);
      final (_, lat, lon, _) = locations.firstWhere((l) => l.$1 == label);
      final sunset = base + day + 0.5 - lon / 360 + 0.25;
      final what = '$label day $day lag $lag';
      same(
          r[3],
          s.chandraYallopEvaluateEvening(
              jme, sunset, sunset + lag, lat, lon, 0),
          'lib/src $what');
      same(r[3], a.chandraYallopEvaluateEvening(sunset, sunset + lag, lat, lon),
          'astrology $what');
    }
  });

  test('helpers', skip: skip, () {
    final ref = loadJson(
            'test/fixtures/dedup/chandra_yallop_units_php.json.gz')['cases']!
        as Map<String, Object?>;
    same(
      ref['consts'],
      [
        a.chandraYallopWgs84AKm,
        a.chandraYallopWgs84F,
        a.chandraYallopAuKm,
        a.chandraYallopMoonRadiusFactor,
        a.chandraYallopDanjonArclDeg,
        a.chandraYallopPolyC0,
        a.chandraYallopPolyC1,
        a.chandraYallopPolyC2,
        a.chandraYallopPolyC3,
        a.chandraYallopBaseFlags(),
      ],
      'constants',
    );
    for (final c in _l(ref['norm'])) {
      final r = _l(c);
      same(r[1], a.chandraYallopNormDeg(_d(r[0])), 'norm ${r[0]}');
    }
    for (final c in _l(ref['geo'])) {
      final r = _l(c);
      final v = _l(decodeRef(r[0]));
      final j = v[0]! as double;
      final b = v[1]! as int;
      same(r[1], a.chandraYallopEquatorial(j, b), 'equatorial $v');
      same(r[2], a.chandraYallopEcliptic(j, b), 'ecliptic $v');
      same(r[3], a.chandraYallopLstDeg(j, v[2]! as double), 'lst $v');
      same(r[4], a.chandraYallopPhenoMoon(j), 'pheno $v');
      same(r[5], a.chandraYallopDirectedWaxing(j), 'waxing $v');
    }
    for (final c in _l(ref['pure'])) {
      final r = _l(c);
      final v = [for (final x in _l(decodeRef(r[0]))) x! as double];
      same(r[1], a.chandraYallopWgs84Rho(v[4], v[5]), 'rho $v');
      same(
          r[2],
          a.chandraYallopTopocentricMoon(v[0], v[1], v[2], v[3], v[4], v[5]),
          'topocentric $v');
      same(r[3], a.chandraYallopAltAz(v[0], v[1], v[3], v[4]), 'altaz $v');
      same(
          r[4], a.chandraYallopAngularSepDeg(v[0], v[1], v[6], v[7]), 'sep $v');
      same(r[5], a.chandraYallopSdGeocentricArcmin(v[8]), 'sd $v');
      same(
          r[6], a.chandraYallopWidthPrimeArcmin(v[8], v[9], v[10]), 'width $v');
      same(r[7], a.chandraYallopPolyArcvDeg(v[11]), 'poly $v');
    }
    for (final c in _l(ref['classify'])) {
      final r = _l(c);
      final v = _l(decodeRef(r[0]));
      final q = v[0]! as double;
      final cat = v[1]! as String;
      final guard = v[2]! as bool;
      same(r[1], a.chandraYallopClassifyQ(q), 'classify $v');
      same(r[2], a.chandraYallopMinQForCategory(cat), 'minq $v');
      same(r[3], a.chandraYallopPasses(q, cat, guard), 'passes $v');
      same(r[4], a.chandraYallopQBoundaryMargin(q, cat), 'margin $v');
      same(r[5], a.chandraYallopCoordinateConsistencySensitivity(q), 'sens $v');
      same(r[6], a.chandraYallopCoordinateConsistencySensitivity(q, 0.1),
          'sens2 $v');
    }
  });
}
