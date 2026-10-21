// Parity: astronomy/sun_service.py, astronomy/transit.py and
// astronomy/interval_tracker.py against Python goldens
// (tool/astrology_parity/gen_layer5_goldens.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/astronomy/interval_tracker.dart';
import 'package:nirnay_flutter/astrology/astronomy/jme_compat.dart' as jme;
import 'package:nirnay_flutter/astrology/astronomy/sun_service.dart';
import 'package:nirnay_flutter/astrology/astronomy/transit.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/panchanga/doshas/bhadra_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/doshas/bhadra_engine.dart';

import 'parity_support.dart';

final Map<String, Object?> g = (jsonDecode(
  File('test/fixtures/astrology/layer5_goldens.json').readAsStringSync(),
) as Map<String, Object?>)['cases']! as Map<String, Object?>;

List<Object?> _l(Object? v) => v! as List<Object?>;

Map<String, Object> _birth(Object? v) => {
      for (final e in _l((v! as Map)['map']))
        _l(e)[0]! as String: isFloat(_l(e)[1]) ? f(_l(e)[1]) : _l(e)[1]!,
    };

void main() {
  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('astronomy/sun_service.py', skip: skip, () {
    for (final c in _l(g['sun_service'])) {
      final r = _l(c);
      final b = _birth(r[0]);
      final s = SunService();
      expectSame(r[1], () => s.getSunriseSunset(b), 'srss $b');
      expectSame(r[2], () => s.getMoonriseMoonset(b), 'moon $b');
      expectSame(r[3], () => s.getSolarTransits(b), 'transits $b');
      expectSame(r[4], () => s.getTwilightTimes(b), 'twilight $b');
      expectSame(r[5], () => s.getBirthDatetime(b), 'birth dt $b');
      expectSame(r[6], () => s.isDayBirth(b), 'is day $b');
      expectSame(r[7], () => s.getIntervalAndStart(b), 'interval $b');
      expectSame(r[8], () => s.dateLocationCacheKey(b), 'key $b');
      expectSame(r[9], () => s.sunriseSunsetCache.keys.toList(), 'sk $b');
      expectSame(r[10], () => s.moonriseMoonsetCache.keys.toList(), 'mk $b');
    }
    final s = SunService();
    for (final c in _l(g['sun_jd'])) {
      final r = _l(c);
      final jd = f(r[0]);
      final tz = r[1]! as String;
      expectSame(r[2], () => s.jdToDatetimePublic(jd, tz), 'jd2dt $jd $tz');
      expectSame(
        r[3],
        () => s.toJulianDay(s.jdToDatetimePublic(jd, tz)),
        'dt2jd $jd $tz',
      );
    }
  });

  test('astronomy/transit.py', skip: skip, () {
    for (final c in _l(g['transit'])) {
      final r = _l(c);
      final te = TransitEngine();
      jme.setSidMode(r[1]! as int);
      final jd = f(r[0]);
      final fns = <String, double Function(double)>{
        'get_moon_sun_angle': te.getMoonSunAngle,
        'get_sun_longitude': te.getSunLongitude,
        'get_tropical_sun_longitude': te.getTropicalSunLongitude,
        'get_moon_longitude': te.getMoonLongitude,
        'get_sun_moon_sum': te.getSunMoonSum,
      };
      final vals = _l(r[5]);
      var i = 0;
      for (final fn in fns.values) {
        expectSame(vals[i++], () => fn(jd), 'fn $i $jd');
      }
      expectSame(
        r[6],
        () => te.findAngleCrossing(
          jd,
          f(r[3]),
          r[4]! as int,
          fns[r[2]! as String]!,
        ),
        'cross $r',
      );
      expect(te.bodyLongitudeCache.length, r[7], reason: 'cache size $r');
      expect(te.bodyLongitudeCache.keys.take(5).toList(), r[8]);
      expectSame(r[9], jme.getSidMode, 'sid mode restored');
    }
    jme.setSidMode(jme.sidmTrueCitra);
    final te =
        TransitEngine(bodyLongitudeCacheMax: 7, bodyLongitudeCacheTrimTo: 3);
    for (var i = 0; i < 20; i++) {
      te.calcBodyAtJd(2451545.0 + i * 0.1, jme.sun, jme.flgJme);
    }
    final t = _l(g['transit_trim']);
    expect(te.bodyLongitudeCache.keys.toList(), t[0]);
    expectSame(t[1], () => te.bodyLongitudeCache.values.toList(), 'trim');
    final te0 =
        TransitEngine(bodyLongitudeCacheMax: 3, bodyLongitudeCacheTrimTo: 0);
    for (var i = 0; i < 6; i++) {
      te0.calcBodyAtJd(2451545.0 + i, jme.moon, jme.flgJme);
    }
    expect(te0.bodyLongitudeCache.keys.toList(), g['transit_trim0']);
  });

  test('astronomy/interval_tracker.py', skip: skip, () {
    for (final c in _l(g['interval'])) {
      final r = _l(c);
      jme.setSidMode(jme.sidmTrueCitra);
      final it = IntervalTracker(TransitEngine(), SunService());
      final a = f(r[0]);
      final b = f(r[1]);
      final tz = r[2]! as String;
      final sign = r[3]! as int;
      final rs = f(r[4]);
      final re = f(r[5]);
      final lon = f(r[6]);
      final w = 'interval $a $b $tz';
      expectSame(r[7], () => it.collectTithiIntervals(a, b), 'tithi $w');
      expectSame(r[8], () => it.collectNakshatraIntervals(a, b), 'nak $w');
      expectSame(r[9], () => it.collectNakshatra28Intervals(a, b), 'n28 $w');
      expectSame(
          r[10], () => it.collectNakshatraPadaIntervals(a, b), 'pada $w');
      expectSame(r[11], () => it.collectSunNakshatraIntervals(a, b), 'sun $w');
      expectSame(r[12], () => it.collectYogaIntervals(a, b), 'yoga $w');
      expectSame(r[13], () => it.collectKaranaIntervals(a, b), 'karana $w');
      expectSame(
        r[14],
        () => it.collectMoonSignTransitions(a, b, tz),
        'msign $w',
      );
      expectSame(
        r[15],
        () => it.collectMoonSignWindows(a, b, sign, tz),
        'mwin $w',
      );
      expectSame(
        r[16],
        () => it.collectMoonLongitudeRangeWindows(a, b, rs, re, tz),
        'range $w $rs $re',
      );
      expectSame(r[17], () => it.nakshatra28IndexFromLongitude(lon), 'n28i');
      expectSame(r[18], () => it.nextNakshatra28BoundaryAfter(lon), 'n28b');
    }
    final it = IntervalTracker(TransitEngine(), SunService());
    for (final c in _l(g['n28_names'])) {
      final r = _l(c);
      expectSame(r[1], () => it.nakshatra28Name(r[0]! as int), 'n28 ${r[0]}');
    }
  });

  String? Function(double)? iso(Object? k) => switch (k) {
        'repr' => (jd) => 'iso${pyReprFloat(jd)}',
        'empty' => (jd) => '',
        _ => null,
      };

  test('panchanga/doshas/bhadra_engine.py', () {
    final be = BhadraEngine();
    for (final c in _l(g['bhadra_engine'])) {
      final r = _l(c);
      expectSame(
        r[5],
        () => be.calculateBhadra(
            f(r[0]), f(r[1]), f(r[2]), r[3]! as int, 8, 'Shukla',
            jdToIso: iso(r[4])),
        'engine $r',
      );
    }
  });

  test('panchanga/doshas/bhadra_calculator.py', skip: skip, () {
    for (final c in _l(g['bhadra_calculator'])) {
      final r = _l(c);
      jme.setSidMode(jme.sidmTrueCitra);
      final bc = BhadraCalculator(TransitEngine(), BhadraEngine());
      expectSame(
        r[3],
        () => bc.findBhadraPeriods(f(r[0]), f(r[1]), 8, 'Krishna',
            jdToIso: iso(r[2])),
        'calculator $r',
      );
    }
  });
}
