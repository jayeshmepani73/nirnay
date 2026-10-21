// Parity of panchanga/muhurta/* calculators against Python goldens
// (tool/astrology_parity/gen_layer4_goldens.py writes one gzip fixture per
// module under test/fixtures/astrology/muhurta/).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/muhurta_service.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/chogadiya_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/daily_periods_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/gowri_panchangam_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/hora_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/inauspicious_periods_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/lagna_table_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/panchaka_rahita_table_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/muhurta.dart'
    as muhurta;
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/core/py_tz.dart';

import 'parity_support.dart';

final Map<String, Object?> g = {
  for (final f
      in Directory('test/fixtures/astrology/muhurta').listSync()
        ..sort((a, b) => a.path.compareTo(b.path)))
    if (f.path.endsWith('.json.gz')) ...loadCases(f.path),
};

List<Object?> _l(Object? v) => v! as List<Object?>;

void main() {
  test('panchanga/muhurta/__init__.py', () {
    final cases = _l(g['muhurta_init']);
    expect(cases, isNotEmpty);
    for (final c in cases) {
      final r = _l(c);
      expectSame(
        r[3],
        () => switch (r[0]) {
          'tarabala' => muhurta.calculateTarabala(r[1]! as int, r[2]! as int),
          'chandrabala' =>
            muhurta.calculateChandrabala(r[1]! as int, r[2]! as int),
          _ => muhurta.calculateAbhijitMuhurta(dt(r[1]), dt(r[2])),
        },
        '$r',
      );
    }
  });

  test('panchanga/muhurta/chogadiya_calculator.py', () {
    final cc = ChogadiyaCalculator();
    for (final c in _l(g['chogadiya'])) {
      final r = _l(c);
      final sr = dt(r[0]);
      final ss = dt(r[1]);
      final nsr = dt(r[2]);
      final cur = dt(r[3]);
      final vara = r[4]! as int;
      expectSame(
        r[5],
        () => cc.calculateChogadiya(sr, ss, nsr, cur, vara),
        'current $r',
      );
      expectSame(
        r[6],
        () => cc.calculateChogadiyaTable(sr, ss, nsr, vara),
        'table $r',
      );
    }
  });

  test('panchanga/muhurta/daily_periods_calculator.py', () {
    final dp = DailyPeriodsCalculator();
    for (final c in _l(g['daily_periods'])) {
      final r = _l(c);
      final sr = dt(r[0]);
      final ss = dt(r[1]);
      final nsr = dt(r[2]);
      final pss = dt(r[3]);
      final noon = dt(r[4]);
      final vara = r[5]! as int;
      final calls = <Object? Function()>[
        () => dp.calculateAbhijitMuhurta(sr, ss),
        () => dp.calculateBrahmaMuhurta(pss, sr),
        () => dp.calculateMuhurtaTable(sr, ss, nsr),
        () => dp.calculateDurMuhurta(sr, ss, nsr, vara),
        () => dp.calculateNishitaMuhurta(ss, nsr),
        () => dp.calculateVijayaMuhurta(sr, ss),
        () => dp.calculateGodhuliMuhurta(ss, nsr),
        () => dp.calculateSandhya(sr, ss, nsr, noon),
        () => dp.calculateDaylightFivefoldDivision(sr, ss),
        () => dp.calculateNighttimeFivefoldDivision(ss, nsr),
        () => dp.calculateTenKalaDivision(sr, ss, nsr),
        () => dp.calculatePrahara(sr, ss, nsr),
      ];
      final want = _l(r[6]);
      for (var i = 0; i < calls.length; i++) {
        expectSame(want[i], calls[i], 'call $i $r');
      }
    }
  });

  test('panchanga/muhurta/hora_calculator.py', () {
    final hc = HoraCalculator();
    for (final c in _l(g['hora'])) {
      final r = _l(c);
      final sr = dt(r[0]);
      final ss = dt(r[1]);
      final nsr = dt(r[2]);
      final cur = dt(r[3]);
      final vara = r[4]! as int;
      expectSame(
        r[5],
        () => hc.calculateHora(sr, ss, nsr, cur, vara),
        'current $r',
      );
      expectSame(
        r[6],
        () => hc.calculateHoraTable(sr, ss, nsr, vara),
        'table $r',
      );
    }
  });

  test('panchanga/muhurta/inauspicious_periods_calculator.py', () {
    expectSame(
      g['inauspicious_consts'],
      () => [
        InauspiciousPeriodsCalculator.periodGhatis,
        InauspiciousPeriodsCalculator.nakshatraAmritaVarjyamOffsets,
      ],
      'constants',
    );
    final ipc = InauspiciousPeriodsCalculator();
    for (final c in _l(g['inauspicious_times'])) {
      final r = _l(c);
      final sr = dt(r[0]);
      final ss = dt(r[1]);
      final nsr = dt(r[2]);
      final vara = r[3]! as int;
      final tithi = r[4]! as int;
      expectSame(
          r[5], () => ipc.calculateBadTimes(sr, ss, vara), 'bad times $r');
      expectSame(
        r[6],
        () => ipc.calculatePradoshaKaal(ss, nsr, tithi),
        'pradosha $r',
      );
    }
    for (final c in _l(g['inauspicious_windows'])) {
      final r = _l(c);
      final nak = r[0]! as int;
      final st = f(r[1]);
      final en = f(r[2]);
      final zone = r[3]! as String;
      expectSame(
        r[8],
        () => ipc.calculateVarjyam(nak, st, en, zone),
        'varjyam $r',
      );
      expectSame(
        r[9],
        () => ipc.calculateNakshatraPeriodWindows(
          r[6]! as String,
          nak,
          st,
          en,
          zone,
          f(r[4]),
          f(r[5]),
          includePartial: r[7]! as bool,
        ),
        'windows $r',
      );
    }
  });

  test('panchanga/muhurta/panchaka_rahita_table_calculator.py', () {
    expectSame(
      g['panchaka_consts'],
      () => PanchakaRahitaTableCalculator.panchakaDefs,
      'constants',
    );
    final prc = PanchakaRahitaTableCalculator();
    for (final c in _l(g['panchaka_rahita'])) {
      final r = _l(c);
      final dts = [for (final e in _l(r[2])) _make(r[0]! as String, r[1], e)];
      List<Map<String, Object?>> maps(Object? v) => [
            for (final m in _l(dec(v))) m! as Map<String, Object?>,
          ];
      final tzn = r[8]! as String;
      final tz = switch (r[7]! as String) {
        'str' => tzn,
        'pytz' => PyTzZone(tzn),
        'fixed' => ((r[9]! as int) * 1000000, 'FIX'),
        _ => null,
      };
      expectSame(
        r[10],
        () => prc.calculatePanchakaRahitaTable(
          dts[0],
          dts[1],
          dts[2],
          r[3]! as int,
          maps(r[4]),
          maps(r[5]),
          maps(r[6]),
          tz,
        ),
        'panchaka $r',
      );
    }
  });

  test('panchanga/muhurta/gowri_panchangam_calculator.py', () {
    expectSame(
      g['gowri_consts'],
      () => GowriPanchangamCalculator.weekdayPlanetOrder,
      'constants',
    );
    final gpc = GowriPanchangamCalculator();
    for (final c in _l(g['gowri'])) {
      final r = _l(c);
      final sr = dt(r[0]);
      final ss = dt(r[1]);
      final nsr = dt(r[2]);
      final vara = r[3]! as int;
      expectSame(
        r[4],
        () => gpc.calculateGowriPanchangam(sr, ss, nsr, vara),
        'gowri $r',
      );
      expectSame(
        r[5],
        () => gpc.calculateKalaVela(sr, ss, nsr, vara),
        'kala vela $r',
      );
    }
  });

  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('panchanga/muhurta/lagna_table_calculator.py', skip: skip, () {
    final ltc = LagnaTableCalculator();
    for (final c in _l(g['lagna_table'])) {
      final r = _l(c);
      final dts = [for (final e in _l(r[2])) _make(r[0]! as String, r[1], e)];
      final lat = f(r[3]);
      final lon = f(r[4]);
      final ayan = f(r[5]);
      expectSame(
        r[6],
        () => ltc.calculateLagna(dts[3], ayan, lat, lon),
        'lagna $r',
      );
      if (r[7] != null) {
        expectSame(
          r[7],
          () => ltc.calculateLagnaTable(dts[0], dts[1], dts[2], ayan, lat, lon),
          'table $r',
        );
      }
    }
  });

  // muhurta_service.py delegates every call; replay all goldens through it.
  test('panchanga/muhurta/muhurta_service.py', () {
    final svc = MuhurtaService();
    for (final c in _l(g['chogadiya'])) {
      final r = _l(c);
      final (sr, ss, nsr, cur) = (dt(r[0]), dt(r[1]), dt(r[2]), dt(r[3]));
      final vara = r[4]! as int;
      expectSame(r[5], () => svc.calculateChogadiya(sr, ss, nsr, cur, vara),
          'chogadiya $r');
      expectSame(r[6], () => svc.calculateChogadiyaTable(sr, ss, nsr, vara),
          'chogadiya table $r');
    }
    for (final c in _l(g['daily_periods'])) {
      final r = _l(c);
      final (sr, ss, nsr, pss, noon) =
          (dt(r[0]), dt(r[1]), dt(r[2]), dt(r[3]), dt(r[4]));
      final vara = r[5]! as int;
      final calls = <Object? Function()>[
        () => svc.calculateAbhijitMuhurta(sr, ss),
        () => svc.calculateBrahmaMuhurta(pss, sr),
        () => svc.calculateMuhurtaTable(sr, ss, nsr),
        () => svc.calculateDurMuhurta(sr, ss, nsr, vara),
        () => svc.calculateNishitaMuhurta(ss, nsr),
        () => svc.calculateVijayaMuhurta(sr, ss),
        () => svc.calculateGodhuliMuhurta(ss, nsr),
        () => svc.calculateSandhya(sr, ss, nsr, noon),
        () => svc.calculateDaylightFivefoldDivision(sr, ss),
        () => svc.calculateNighttimeFivefoldDivision(ss, nsr),
        () => svc.calculateTenKalaDivision(sr, ss, nsr),
        () => svc.calculatePrahara(sr, ss, nsr),
      ];
      final want = _l(r[6]);
      for (var i = 0; i < calls.length; i++) {
        expectSame(want[i], calls[i], 'daily $i $r');
      }
    }
    for (final c in _l(g['hora'])) {
      final r = _l(c);
      final (sr, ss, nsr, cur) = (dt(r[0]), dt(r[1]), dt(r[2]), dt(r[3]));
      final vara = r[4]! as int;
      expectSame(
          r[5], () => svc.calculateHora(sr, ss, nsr, cur, vara), 'hora $r');
      expectSame(r[6], () => svc.calculateHoraTable(sr, ss, nsr, vara),
          'hora table $r');
    }
    for (final c in _l(g['inauspicious_times'])) {
      final r = _l(c);
      final (sr, ss, nsr) = (dt(r[0]), dt(r[1]), dt(r[2]));
      expectSame(r[5], () => svc.calculateBadTimes(sr, ss, r[3]! as int),
          'bad times $r');
      expectSame(r[6], () => svc.calculatePradoshaKaal(ss, nsr, r[4]! as int),
          'pradosha $r');
    }
    var windows = 0;
    for (final c in _l(g['inauspicious_windows'])) {
      final r = _l(c);
      final nak = r[0]! as int;
      final (st, en) = (f(r[1]), f(r[2]));
      final zone = r[3]! as String;
      expectSame(
          r[8], () => svc.calculateVarjyam(nak, st, en, zone), 'varjyam $r');
      if (r[7] == true) {
        windows++;
        expectSame(
          r[9],
          () => svc.calculateNakshatraPeriodWindows(
              r[6]! as String, nak, st, en, zone, f(r[4]), f(r[5])),
          'windows $r',
        );
      }
    }
    expect(windows, greaterThan(0));
    for (final c in _l(g['panchaka_rahita'])) {
      final r = _l(c);
      final dts = [for (final e in _l(r[2])) _make(r[0]! as String, r[1], e)];
      List<Map<String, Object?>> maps(Object? v) => [
            for (final m in _l(dec(v))) m! as Map<String, Object?>,
          ];
      final tzn = r[8]! as String;
      final tz = switch (r[7]! as String) {
        'str' => tzn,
        'pytz' => PyTzZone(tzn),
        'fixed' => ((r[9]! as int) * 1000000, 'FIX'),
        _ => null,
      };
      expectSame(
        r[10],
        () => svc.calculatePanchakaRahitaTable(dts[0], dts[1], dts[2],
            r[3]! as int, maps(r[4]), maps(r[5]), maps(r[6]), tz),
        'panchaka $r',
      );
    }
    for (final c in _l(g['gowri'])) {
      final r = _l(c);
      final (sr, ss, nsr) = (dt(r[0]), dt(r[1]), dt(r[2]));
      final vara = r[3]! as int;
      expectSame(r[4], () => svc.calculateGowriPanchangam(sr, ss, nsr, vara),
          'gowri $r');
      expectSame(
          r[5], () => svc.calculateKalaVela(sr, ss, nsr, vara), 'kala vela $r');
    }
    if (ready) {
      for (final c in _l(g['lagna_table'])) {
        final r = _l(c);
        final dts = [
          for (final e in _l(r[2])) _make(r[0]! as String, r[1], e),
        ];
        final (lat, lon, ayan) = (f(r[3]), f(r[4]), f(r[5]));
        expectSame(
            r[6], () => svc.calculateLagna(dts[3], ayan, lat, lon), 'lagna $r');
        if (r[7] != null) {
          expectSame(
            r[7],
            () =>
                svc.calculateLagnaTable(dts[0], dts[1], dts[2], ayan, lat, lon),
            'lagna table $r',
          );
        }
      }
    }
  });
}

/// A golden naive datetime given the tzinfo the Python side attached.
PyDateTime _make(String kind, Object? zone, Object? e) {
  final naive = dt(e);
  return switch (kind) {
    'pytz' => PyTzZone(zone! as String).localize(naive),
    'fixed' => naive.withWallOffset((zone! as int) * 1000000),
    _ => naive,
  };
}

// Golden-encoded value -> the Dart value the ported code receives.
Object? dec(Object? v) {
  if (isFloat(v)) {
    return f(v);
  }
  if (v is Map && v.containsKey('map')) {
    return <String, Object?>{
      for (final e in _l(v['map'])) _l(e)[0]! as String: dec(_l(e)[1]),
    };
  }
  if (v is List) {
    return [for (final x in v) dec(x)];
  }
  return v;
}
