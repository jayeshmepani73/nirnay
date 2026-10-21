// Parity of astronomy/*.py modules outside the layer goldens
// (tool/astrology_parity/gen_astronomy_goldens.py writes one gzip fixture
// per module under test/fixtures/astrology/astronomy/).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/chandra_yallop.dart';

import 'parity_support.dart';

final Map<String, Object?> g = {
  for (final f
      in Directory('test/fixtures/astrology/astronomy').listSync()
        ..sort((a, b) => a.path.compareTo(b.path)))
    if (f.path.endsWith('.json.gz')) ...loadCases(f.path),
};

List<Object?> _l(Object? v) => v! as List<Object?>;

void main() {
  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('astronomy/chandra_yallop.py', skip: skip, () {
    expectSame(
      g['cy_consts'],
      () => [
        chandraYallopWgs84AKm,
        chandraYallopWgs84F,
        chandraYallopAuKm,
        chandraYallopMoonRadiusFactor,
        chandraYallopDanjonArclDeg,
        chandraYallopPolyC0,
        chandraYallopPolyC1,
        chandraYallopPolyC2,
        chandraYallopPolyC3,
        chandraYallopBaseFlags(),
      ],
      'constants',
    );
    for (final c in _l(g['cy_norm'])) {
      final r = _l(c);
      expectSame(r[1], () => chandraYallopNormDeg(f(r[0])), 'norm $r');
    }
    for (final c in _l(g['cy_geo'])) {
      final r = _l(c);
      final a = _l(r[0]);
      final j = f(a[0]);
      final b = a[1]! as int;
      expectSame(r[1], () => chandraYallopEquatorial(j, b), 'equatorial $a');
      expectSame(r[2], () => chandraYallopEcliptic(j, b), 'ecliptic $a');
      expectSame(r[3], () => chandraYallopLstDeg(j, f(a[2])), 'lst $a');
      expectSame(r[4], () => chandraYallopPhenoMoon(j), 'pheno $a');
      expectSame(r[5], () => chandraYallopDirectedWaxing(j), 'waxing $a');
    }
    for (final c in _l(g['cy_pure'])) {
      final r = _l(c);
      final v = [for (final x in _l(r[0])) f(x)];
      expectSame(r[1], () => chandraYallopWgs84Rho(v[4], v[5]), 'rho $v');
      expectSame(
        r[2],
        () => chandraYallopTopocentricMoon(v[0], v[1], v[2], v[3], v[4], v[5]),
        'topocentric $v',
      );
      expectSame(
          r[3], () => chandraYallopAltAz(v[0], v[1], v[3], v[4]), 'altaz $v');
      expectSame(
        r[4],
        () => chandraYallopAngularSepDeg(v[0], v[1], v[6], v[7]),
        'sep $v',
      );
      expectSame(r[5], () => chandraYallopSdGeocentricArcmin(v[8]), 'sd $v');
      expectSame(
        r[6],
        () => chandraYallopWidthPrimeArcmin(v[8], v[9], v[10]),
        'width $v',
      );
      expectSame(r[7], () => chandraYallopPolyArcvDeg(v[11]), 'poly $v');
    }
    for (final c in _l(g['cy_classify'])) {
      final r = _l(c);
      final a = _l(r[0]);
      final q = f(a[0]);
      final cat = a[1];
      final guard = a[2]! as bool;
      expectSame(r[1], () {
        final (x, y) = chandraYallopClassifyQ(q);
        return [x, y];
      }, 'classify $a');
      expectSame(r[2], () => chandraYallopMinQForCategory(cat), 'minq $a');
      expectSame(r[3], () => chandraYallopPasses(q, cat, guard), 'passes $a');
      expectSame(r[4], () => chandraYallopQBoundaryMargin(q, cat), 'margin $a');
      expectSame(r[5], () => chandraYallopCoordinateConsistencySensitivity(q),
          'sens $a');
      expectSame(
        r[6],
        () => chandraYallopCoordinateConsistencySensitivity(q, 0.1),
        'sens2 $a',
      );
    }
    for (final c in _l(g['cy_evening'])) {
      final r = _l(c);
      final v = [for (final x in _l(r[0])) f(x)];
      expectSame(
          r[1],
          () => chandraYallopEvaluateEvening(v[0], v[1], v[2], v[3]),
          'evening $v');
      expectSame(
        r[2],
        () => chandraYallopEvaluateEvening(v[0], v[1], v[2], v[3], v[4]),
        'evening elev $v',
      );
    }
  });
}
