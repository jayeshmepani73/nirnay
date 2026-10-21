// Parity of panchanga/muhurta/* calculators against Python goldens
// (tool/astrology_parity/gen_layer4_goldens.py writes muhurta_goldens.json).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/chogadiya_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/daily_periods_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/hora_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/inauspicious_periods_calculator.dart';
import 'package:nirnay_flutter/astrology/panchanga/muhurta/lagna_table_calculator.dart';
import 'package:nirnay_flutter/astrology/core/py_compat.dart';
import 'package:nirnay_flutter/astrology/core/py_tz.dart';

import 'parity_support.dart';

final Map<String, Object?> g = (jsonDecode(
  File('test/fixtures/astrology/muhurta_goldens.json').readAsStringSync(),
) as Map<String, Object?>)['cases']! as Map<String, Object?>;

List<Object?> _l(Object? v) => v! as List<Object?>;

void main() {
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

  final ready = ensureJme();
  final skip =
      ready ? false : 'de440.bsp not found; set JME_KERNEL_PATH to run';

  test('panchanga/muhurta/lagna_table_calculator.py', skip: skip, () {
    final ltc = LagnaTableCalculator();
    for (final c in _l(g['lagna_table'])) {
      final r = _l(c);
      final kind = r[0]! as String;
      PyDateTime make(Object? e) {
        final naive = dt(e);
        return switch (kind) {
          'pytz' => PyTzZone(r[1]! as String).localize(naive),
          'fixed' => naive.withWallOffset((r[1]! as int) * 1000000),
          _ => naive,
        };
      }

      final dts = [for (final e in _l(r[2])) make(e)];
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
}
